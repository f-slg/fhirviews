#' Construir recursos FHIR desde una consulta SQL por bloques
#'
#' Como [fhir_desde_sql()], pero lee la consulta por bloques de filas y
#' entrega o escribe los recursos de cada bloque antes de leer el siguiente.
#' Sirve para consultas cuyo resultado, ya convertido en recursos, no cabe
#' con holgura en memoria.
#'
#' Cada bloque se convierte con las mismas reglas que [fhir_desde_tabla()] y
#' conserva el orden de la consulta. El `id` debe ser único en toda la
#' consulta, no solo en su bloque: por eso se guardan en memoria los `id` ya
#' vistos. Los errores de mapeo (clase `fhirviews_error_mapeo`) indican en
#' `fila` la posición en la consulta completa y en `bloque` el bloque.
#'
#' Con `archivo`, los recursos se escriben en un temporal de la misma carpeta
#' que reemplaza al destino solo si toda la consulta termina bien. Si algo
#' falla, no queda una salida parcial y el archivo previo no cambia.
#'
#' Con `procesar`, los efectos de los bloques anteriores a un error
#' permanecen: usa una transacción o un destino temporal si necesitas todo o
#' nada. La consulta sigue abierta mientras se ejecuta `procesar`, así que no
#' uses `con_db` dentro de esa función; abre otra conexión para escribir.
#'
#' El ahorro de memoria depende también del controlador. RSQLite lee las filas
#' a medida que se piden; duckdb trae primero a R la tabla completa de la
#' consulta, de modo que con DuckDB solo se ahorra la memoria de los recursos.
#'
#' SQLite permite valores de distinto tipo en una columna. RSQLite elige el
#' tipo con las filas que lee y avisa si convierte otras, de modo que el
#' resultado puede depender del bloque: fija el tipo con `CAST` en la consulta.
#'
#' @inheritParams fhir_mapa
#' @param procesar Función que recibe los recursos de un bloque
#'   ([fhir_recursos()]) y su número (`function(recursos, bloque)`). Su
#'   resultado se descarta.
#' @param archivo Ruta de un archivo NDJSON de salida. Indica `procesar` o
#'   `archivo`, no los dos.
#' @param tamano_lote Número máximo de filas por bloque.
#'
#' @return Invisiblemente, una lista con los totales `bloques` y `recursos`.
#'   Si la consulta no tiene filas, los dos son 0, no se llama a `procesar` y
#'   `archivo` queda vacío.
#' @seealso [fhir_desde_sql()], [vista_ejecutar_lotes()] para el recorrido
#'   inverso.
#' @encoding UTF-8
#' @export
#' @examplesIf requireNamespace("RSQLite", quietly = TRUE)
#' db <- DBI::dbConnect(RSQLite::SQLite(), ":memory:")
#' DBI::dbWriteTable(db, "pacientes", data.frame(
#'   clave = c("p1", "p2", "p3"), sexo = c("female", "male", "female")))
#' mapa <- fhir_mapa("Patient", c(id = "clave", gender = "sexo"))
#'
#' archivo <- tempfile(fileext = ".ndjson")
#' total <- fhir_desde_sql_lotes(
#'   db, "SELECT clave, sexo FROM pacientes ORDER BY clave", mapa,
#'   archivo = archivo, tamano_lote = 2)
#' total$recursos
#' readLines(archivo)
#'
#' unlink(archivo)
#' DBI::dbDisconnect(db)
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
  rlang::check_installed("DBI", reason = "para leer la consulta SQL.")

  if (!is.null(archivo)) {
    destino <- destino_ndjson(archivo)
    temporal <- tempfile(".fhirviews-", tmpdir = dirname(destino))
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
  ids <- vapply(recursos, function(r) r$id, character(1))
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
  local <- paste0("Fila ", e$fila, ".")
  e$fila <- e$fila + leidas
  e$body[e$body == local] <- paste0("Fila ", format(e$fila, scientific = FALSE), ".")
  e
}
