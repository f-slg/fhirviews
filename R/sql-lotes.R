#' @rdname spanish_names
#' @export
fhir_desde_sql_lotes <- function(con_db, sql, mapa, procesar = NULL,
                                 archivo = NULL, tamano_lote = 10000L,
                                 parametros = NULL, componente = NULL) {
  comprobar_mapa(mapa)
  if (!es_texto(sql)) error_mapeo("{.arg sql} debe ser una consulta de texto.")
  if (is.null(procesar) == is.null(archivo)) {
    error_mapeo("Indica {.arg procesar} o {.arg archivo}, uno de los dos.")
  }
  if (!is.null(procesar) && !is.function(procesar)) {
    error_mapeo("{.arg procesar} debe ser una funci\u00f3n.")
  }
  if (!is.numeric(tamano_lote) || length(tamano_lote) != 1L ||
      !is.finite(tamano_lote) || tamano_lote < 1 ||
      tamano_lote != floor(tamano_lote) || tamano_lote > .Machine$integer.max) {
    error_mapeo("{.arg tamano_lote} debe ser un entero positivo.")
  }
  if (!is.null(componente)) comprobar_componente_rust(componente)
  rlang::check_installed("DBI", reason = tr("para leer la consulta SQL."))

  if (!is.null(archivo)) {
    destino <- destino_ndjson(archivo)
    temporal <- tempfile(".fhirviews-", tmpdir = dirname(destino))
    # Los datos pueden ser de pacientes: el temporal solo lo lee su dueño y el
    # archivo final conserva los permisos que ya tenía
    permisos <- if (file.exists(destino)) file.mode(destino) else
      as.octmode("666") & !Sys.umask(NA)
    file.create(temporal)
    Sys.chmod(temporal, "600")
    salida <- file(temporal, open = "wb")
    on.exit({
      if (!is.null(salida)) close(salida)
      unlink(temporal)
    }, add = TRUE)
    procesar <- function(recursos, bloque) {
      writeLines(enc2utf8(attr(recursos, "fuente")), salida, useBytes = TRUE)
    }
  }

  totales <- recorrer_consulta(con_db, sql, mapa, procesar,
                               as.integer(tamano_lote), parametros, componente)

  if (!is.null(archivo)) {
    close(salida)
    salida <- NULL
    Sys.chmod(temporal, permisos, use_umask = FALSE)
    if (!isTRUE(file.rename(temporal, destino))) {
      error_mapeo("No se pudo guardar el archivo {.file {destino}}.")
    }
  }
  invisible(totales)
}

# Ruta absoluta de la salida. Se resuelven los enlaces simbolicos para que el
# reemplazo cambie el archivo enlazado y no el enlace.
destino_ndjson <- function(archivo) {
  if (!es_texto(archivo)) error_mapeo("{.arg archivo} debe ser una ruta de texto.")
  carpeta <- dirname(archivo)
  if (!dir.exists(carpeta)) error_mapeo("No existe la carpeta {.file {carpeta}}.")
  if (dir.exists(archivo)) error_mapeo("{.arg archivo} es una carpeta.")
  if (file.exists(archivo)) return(normalizePath(archivo, winslash = "/"))
  if (isTRUE(nzchar(Sys.readlink(archivo), keepNA = TRUE))) {
    error_mapeo("{.arg archivo} es un enlace a un archivo que no existe.")
  }
  file.path(normalizePath(carpeta, winslash = "/"), basename(archivo))
}

recorrer_consulta <- function(con_db, sql, mapa, procesar, tamano_lote,
                              parametros, componente) {
  consulta <- DBI::dbSendQuery(con_db, sql)
  on.exit(DBI::dbClearResult(consulta), add = TRUE)
  if (!is.null(parametros)) DBI::dbBind(consulta, parametros)
  # Tabla hash de los id ya vistos: comprobar un bloque no recorre los previos
  vistos <- new.env(hash = TRUE, parent = emptyenv())
  bloques <- 0
  leidas <- 0
  repeat {
    datos <- DBI::dbFetch(consulta, n = tamano_lote)
    n <- nrow(datos)
    # Sin filas solo hace falta comprobar las columnas de una consulta vacia
    if (n == 0L && leidas > 0) break
    recursos <- tryCatch(fhir_desde_tabla(datos, mapa, componente = componente),
                         fhirviews_error_mapeo = function(e) {
                           stop(error_fila_global(e, leidas, bloques + 1))
                         })
    rm(datos)
    if (n == 0L) break
    registrar_ids(recursos, vistos, leidas, bloques + 1)
    bloques <- bloques + 1
    procesar(recursos, bloques)
    rm(recursos)
    leidas <- leidas + n
    if (isTRUE(DBI::dbHasCompleted(consulta))) break
  }
  list(bloques = bloques, recursos = leidas)
}

registrar_ids <- function(recursos, vistos, leidas, bloque) {
  ids <- vapply(recursos, function(r) r[["id"]], character(1))
  repetidos <- unlist(mget(ids, envir = vistos, ifnotfound = FALSE),
                      use.names = FALSE)
  if (any(repetidos)) {
    e <- rlang::catch_cnd(error_mapeo(
      "Cada fila debe producir un id no vacio y unico.",
      fila = which(repetidos)[1], campo = "id"), "fhirviews_error_mapeo")
    stop(error_fila_global(e, leidas, bloque))
  }
  list2env(stats::setNames(rep(list(TRUE), length(ids)), ids), envir = vistos)
}

# Pasa la fila de un error, relativa a su bloque, a la de toda la consulta
error_fila_global <- function(e, leidas, bloque) {
  e$bloque <- bloque
  if (is.null(e$fila)) return(e)
  texto_fila <- function(fila) {
    sub("{fila}", format(fila, scientific = FALSE), tr("Fila {fila}."), fixed = TRUE)
  }
  local <- texto_fila(e$fila)
  e$fila <- e$fila + leidas
  e$body[e$body == local] <- texto_fila(e$fila)
  e
}
