#' @rdname spanish_names
#' @export
fhir_historial <- function(con, recurso = NULL, id = NULL, desde = NULL,
                           parametros = list(), max_paginas = Inf,
                           progreso = interactive()) {
  comprobar_conexion(con)
  parametros <- parametros_busqueda(parametros)
  if (!is.null(desde)) {
    parametros[["_since"]] <- parametros_exportacion(NULL, desde, NULL)[["_since"]]
  }
  recursos <- paginar(con, ruta_historial(ruta_propia(con, recurso), id), parametros,
                      max_paginas, progreso, con_entradas = TRUE)
  tabla <- tabla_historial(attr(recursos, "entradas"))
  total <- attr(recursos, "total")
  attr(recursos, "entradas") <- attr(recursos, "total") <- NULL
  attr(tabla, "recursos") <- recursos
  attr(tabla, "total") <- total
  tabla
}

#' @export
print.fhir_historial <- function(x, ...) {
  imprimir_historial(x, "recurso")
}

# Imprime la tabla sin la columna de recursos, que ocuparía varias pantallas
imprimir_historial <- function(x, columna) {
  tabla <- x
  class(tabla) <- "data.frame"
  oculta <- columna %in% names(tabla)
  tabla[[columna]] <- NULL
  print(tabla, right = FALSE)
  if (oculta) {
    cat(trf("# Los recursos est\u00e1n en la columna `%s`.\n", columna))
  }
  invisible(x)
}

#' @rdname spanish_names
#' @export
fhir_contar <- function(con, recurso, ..., parametros = list()) {
  comprobar_conexion(con)
  texto_simple(recurso, "recurso")
  p <- c(parametros_busqueda(list(...)), parametros_busqueda(parametros))
  # Estos parámetros solo cambian la presentación, no el número de
  # coincidencias, y algunos son incompatibles con _summary=count
  p <- p[!grepl("^_(summary|count|total|elements|sort|include|revinclude)(:|$)",
                names(p))]
  bundle <- peticion_json(con, "GET", recurso,
                          parametros = c(p, list(`_summary` = "count")))$datos
  if (!identical(bundle$resourceType, "Bundle")) {
    abortar(c(
      "El servidor no devolvi\u00f3 un Bundle.",
      "x" = "Devolvi\u00f3 {.val {bundle$resourceType %||% 'nada'}}."
    ), class = "fhirviews_error")
  }
  total <- bundle[["total"]]
  if (!is.numeric(total) || length(total) != 1L) {
    abortar(c(
      "El servidor no inform\u00f3 el total de coincidencias
       ({.field Bundle.total}).",
      "i" = "Quiz\u00e1 no admite {.code _summary=count}. Descarga los recursos con
             {.fn fhir_buscar} y cu\u00e9ntalos."
    ), class = "fhirviews_error")
  }
  total
}

#' @rdname spanish_names
#' @export
fhir_parchar <- function(con, recurso, id = NULL, parche, version = NULL) {
  comprobar_conexion(con)
  del_recurso <- NULL
  if (is.list(recurso)) {
    if (is.list(recurso[["meta"]])) {
      del_recurso <- recurso[["meta"]][["versionId"]]
    }
    if (is.null(recurso[["id"]])) {
      abortar("El recurso no tiene {.field id}: no se sabe cu\u00e1l actualizar.",
              class = "fhirviews_error")
    }
    id <- recurso[["id"]]
    recurso <- recurso[["resourceType"]]
  }
  ruta <- ruta_instancia(ruta_propia(con, recurso), id)
  cuerpo <- json_parche(parche)
  version <- version_esperada(version, del_recurso)
  res <- con_if_match(version, function(cabeceras) {
    peticion_json(con, "PATCH", ruta, cuerpo = cuerpo, cabeceras = cabeceras,
                  tipo_cuerpo = "application/json-patch+json")
  })
  representacion(con, res)
}

# --- Internas ----------------------------------------------------------------

# Tipo/id, a partir del tipo y el id o de una referencia relativa
ruta_instancia <- function(recurso, id = NULL) {
  texto_simple(recurso, "recurso")
  if (!is.null(id)) {
    recurso <- paste0(recurso, "/", texto_simple(texto_parametro(id), "id"))
  }
  if (!grepl("\\A[A-Za-z]+/[^/?#\\s]+\\z", recurso, perl = TRUE)) {
    abortar("Se espera un recurso concreto: un tipo y un {.field id}, o una
             referencia {.val Patient/123}.",
            class = "fhirviews_error", call = rlang::caller_env())
  }
  recurso
}

ruta_historial <- function(recurso, id) {
  if (is.list(recurso)) {
    id <- recurso[["id"]]
    recurso <- recurso[["resourceType"]]
    if (is.null(recurso) || is.null(id)) {
      abortar("El recurso debe tener {.field resourceType} e {.field id}.",
              class = "fhirviews_error", call = rlang::caller_env())
    }
  }
  if (is.null(recurso)) {
    if (!is.null(id)) {
      abortar("Con {.arg id} hay que indicar tambi\u00e9n {.arg recurso}.",
              class = "fhirviews_error", call = rlang::caller_env())
    }
    return("_history")
  }
  texto_simple(recurso, "recurso")
  if (is.null(id) && grepl("\\A[A-Za-z]+\\z", recurso, perl = TRUE)) {
    return(paste0(recurso, "/_history"))
  }
  paste0(ruta_instancia(recurso, id), "/_history")
}

# Una fila por entrada del Bundle de historial. Los borrados no traen recurso:
# su tipo, id y versión salen de `request`, `response` y `fullUrl`.
tabla_historial <- function(entradas) {
  valor <- function(e, ...) {
    for (campo in c(...)) {
      if (!is.list(e)) return(NA_character_)
      e <- e[[campo]]
    }
    if (is.null(e) || is.list(e) || length(e) != 1L) NA_character_ else
      as.character(e)
  }
  columna <- function(f) vapply(entradas, f, character(1), USE.NAMES = FALSE)
  # El primer valor que exista en cada fila
  primero <- function(...) {
    Reduce(function(a, b) ifelse(is.na(a), b, a), list(...))
  }
  # Parte (1: tipo, 2: id, 3: versión) de una URL Tipo/id[/_history/versión]
  de_url <- function(x, parte) {
    patron <- "^(?:.*/)?([A-Z][A-Za-z]*)/([^/?#]+)(?:/_history/([^/?#]+))?$"
    y <- ifelse(grepl(patron, x, perl = TRUE),
                sub(patron, paste0("\\", parte), x, perl = TRUE), NA_character_)
    y[!nzchar(y)] <- NA_character_
    y
  }
  pedida <- columna(function(e) valor(e, "request", "url"))
  ubicacion <- columna(function(e) valor(e, "response", "location"))
  completa <- columna(function(e) valor(e, "fullUrl"))
  etiqueta <- columna(function(e) valor(e, "response", "etag"))
  metodo <- columna(function(e) valor(e, "request", "method"))
  estado <- columna(function(e) valor(e, "response", "status"))
  recursos <- lapply(entradas, function(e) e[["resource"]])
  sin_recurso <- vapply(recursos, is.null, logical(1))
  partes <- function(n) {
    primero(de_url(pedida, n), de_url(ubicacion, n), de_url(completa, n))
  }

  tabla <- data.frame(
    tipo = primero(columna(function(e) valor(e, "resource", "resourceType")),
                   partes(1L)),
    id = primero(columna(function(e) valor(e, "resource", "id")), partes(2L)),
    version = primero(
      columna(function(e) valor(e, "resource", "meta", "versionId")),
      gsub("^(W/)?\"|\"$", "", etiqueta), partes(3L)
    ),
    actualizado = primero(
      columna(function(e) valor(e, "resource", "meta", "lastUpdated")),
      columna(function(e) valor(e, "response", "lastModified"))
    ),
    metodo = metodo,
    # El servidor puede enviar "200" o "200 OK"
    estado = as.integer(ifelse(grepl("^[0-9]{3}", estado),
                               substr(estado, 1L, 3L), NA_character_)),
    borrado = ifelse(is.na(metodo), sin_recurso, metodo == "DELETE"),
    stringsAsFactors = FALSE
  )
  # Con cero entradas ifelse() da lógicos
  textos <- c("tipo", "id", "version", "actualizado", "metodo")
  tabla[textos] <- lapply(tabla[textos], as.character)
  # Algunos servidores acompanan el borrado con un recurso casi vacio
  recursos[which(tabla$borrado)] <- list(NULL)
  tabla$recurso <- recursos
  class(tabla) <- c("fhir_historial", "data.frame")
  tabla
}

# JSON Patch (RFC 6902) a partir de una lista de operaciones o de texto JSON.
# El texto se comprueba pero se envía tal cual, para no tocar los decimales.
# Los mensajes no repiten los valores, que pueden ser datos de pacientes.
json_parche <- function(parche) {
  fallo <- function(mensaje) {
    abortar(c(
      mensaje,
      "i" = "Por ejemplo:
             {.code list(list(op = \"replace\", path = \"/gender\", value = \"female\"))}."
    ), class = "fhirviews_error", call = NULL, .envir = parent.frame())
  }
  json <- NULL
  if (is.character(parche) && length(parche) == 1L &&
      grepl("^\\s*[[{]", parche)) {
    json <- as.character(parche)
    parche <- parsear_json(json)
    if (grepl("^\\s*[{]", json)) {
      json <- paste0("[", json, "]")
      parche <- list(parche)
    }
  }
  if (!is.list(parche) || is.data.frame(parche) || length(parche) == 0L) {
    fallo(tr("{.arg parche} debe ser una lista de operaciones JSON Patch o su texto
           JSON, con al menos una operaci\u00f3n."))
  }
  # Una sola operación, sin la lista que la contiene
  if (any(c("op", "path") %in% names(parche))) parche <- list(parche)
  for (i in seq_along(parche)) {
    o <- parche[[i]]
    op <- if (is.list(o)) o[["op"]]
    if (!es_texto(op) ||
        !op %in% c("add", "remove", "replace", "move", "copy", "test")) {
      fallo(tr("Operaci\u00f3n {i} del parche: {.field op} debe ser {.val add},
             {.val remove}, {.val replace}, {.val move}, {.val copy} o
             {.val test}."))
    }
    for (campo in c("path", if (op %in% c("move", "copy")) "from")) {
      if (!es_puntero_json(o[[campo]])) {
        fallo(tr("Operaci\u00f3n {i} del parche ({.val {op}}): {.field {campo}} debe
               ser un puntero JSON que empiece con {.val /}, como
               {.val /name/0/family}."))
      }
    }
    # `value = NULL` es un null de JSON; lo que no vale es que falte
    if (op %in% c("add", "replace", "test") && !"value" %in% names(o)) {
      fallo(tr("Operaci\u00f3n {i} del parche ({.val {op}}): falta {.field value}."))
    }
    if (op == "move" &&
        startsWith(o[["path"]], paste0(o[["from"]], "/"))) {
      fallo(tr("Operaci\u00f3n {i} del parche: no se puede mover un elemento dentro de
             s\u00ed mismo."))
    }
  }
  json %||% as.character(a_json(unname(lapply(parche, unclass))))
}

# Puntero de RFC 6901: vacío (todo el documento) o /partes, con ~0 y ~1
es_puntero_json <- function(x) {
  is.character(x) && length(x) == 1L && !is.na(x) &&
    (!nzchar(x) || startsWith(x, "/")) && !grepl("~([^01]|$)", x)
}
