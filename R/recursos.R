#' @rdname spanish_names
#' @export
fhir_recursos <- function(x) {
  if (inherits(x, "fhir_recursos")) {
    return(revisar_fuente(x))
  }
  if (is.null(x)) {
    return(nuevo_fhir_recursos(list()))
  }
  if (is.character(x)) {
    if (all(is.na(x))) {
      abortar("{.arg x} no tiene ning\u00fan texto.",
              class = "fhirviews_error")
    }
    return(recursos_desde_texto(quitar_bom(x)))
  }
  if (inherits(x, "fhir_respuesta")) {
    texto <- attr(x, "texto")
    original <- attr(x, "texto_original")
    x <- unclass(x)
    attributes(x) <- list(names = names(x))
    # Si se modificó la respuesta, su texto ya no corresponde
    if (!identical(x, original)) texto <- NULL
    r <- recursos_desde_lista(x)
    fuente <- if (!is.null(texto) && nzchar(texto)) texto
    return(nuevo_fhir_recursos(r, fuente = fuente,
                               alineada = es_recurso_suelto(x)))
  }
  if (!is.list(x)) {
    abortar(c(
      "{.arg x} debe ser una lista, texto JSON o la ruta a un archivo.",
      "x" = "Se recibi\u00f3 un objeto de clase {.cls {class(x)}}."
    ), class = "fhirviews_error")
  }
  nuevo_fhir_recursos(recursos_desde_lista(x))
}

# `fuente` guarda el texto JSON del que salieron los recursos (si se leyeron
# de texto o de archivos) para que el motor lo use sin volver a convertirlos
# a JSON. Modificar la lista lo descarta; extraer un subconjunto con `[`
# conserva el texto de cada recurso (ver fuente_por_recurso()).
#
# `alineada` indica que cada texto de `fuente` es exactamente un recurso, en
# el mismo orden (no un Bundle ni un arreglo por separar), y que se puede
# escribir tal cual como una línea de NDJSON. El Bundle de fhir_crear_bundle()
# cuenta como un solo recurso.
#
# Con Bundles o arreglos, `fuente_textos` es un entorno donde se guarda el texto
# de cada recurso la primera vez que hace falta. Al ser un entorno, lo comparten
# las copias del objeto (un bucle de x[i] separa los Bundles una sola vez) y se
# libera con ellas.
nuevo_fhir_recursos <- function(x, fuente = NULL, alineada = FALSE) {
  if (is.null(x)) x <- list()
  structure(unname(x), class = c("fhir_recursos", "list"), fuente = fuente,
            fuente_original = if (!is.null(fuente)) unname(x),
            fuente_alineada = if (!is.null(fuente)) isTRUE(alineada),
            fuente_textos = if (!is.null(fuente) && !isTRUE(alineada))
              new.env(parent = emptyenv()))
}

# rapply(how = "replace") o purrr::modify() cambian los recursos y conservan los
# atributos. Usar entonces `fuente` devolvería los datos de antes del cambio, por
# ejemplo los nombres que se acaban de ocultar. `fuente_original` es la lista
# que salió de ese texto: no ocupa más memoria y, si no cambió nada, compararla
# solo compara punteros.
revisar_fuente <- function(x) {
  if (is.null(attr(x, "fuente"))) return(x)
  actual <- unclass(x)
  attributes(actual) <- NULL
  if (identical(actual, attr(x, "fuente_original"))) x else sin_fuente(x)
}

sin_fuente <- function(x) {
  attr(x, "fuente") <- NULL
  attr(x, "fuente_original") <- NULL
  attr(x, "fuente_alineada") <- NULL
  attr(x, "fuente_textos") <- NULL
  x
}

# Textos de `fuente` que se pueden escribir como NDJSON (uno por recurso), o
# NULL
fuente_alineada <- function(x) {
  fuente <- attr(x, "fuente")
  if (!isTRUE(attr(x, "fuente_alineada")) || length(fuente) != length(x)) {
    return(NULL)
  }
  fuente
}

# Texto JSON de cada recurso, separando los Bundles y arreglos de `fuente` si
# hace falta, o NULL si no hay fuente o no corresponde con los recursos
fuente_por_recurso <- function(x) {
  x <- revisar_fuente(x)
  textos <- fuente_alineada(x)
  memoria <- attr(x, "fuente_textos")
  if (!is.null(textos) || is.null(memoria)) {
    return(textos)
  }
  if (is.null(memoria$listo)) {
    textos <- tryCatch(motor_actual()$recursos_json(attr(x, "fuente")),
                       error = function(e) NULL)
    if (length(textos) == length(x)) memoria$textos <- textos
    memoria$listo <- TRUE
  }
  memoria$textos
}

# Un recurso que no es Bundle (un texto que da exactamente ese recurso)
es_recurso_suelto <- function(x) {
  is.list(x) && es_texto(x[["resourceType"]]) &&
    !identical(x[["resourceType"]], "Bundle")
}

recursos_desde_lista <- function(x) {
  if (!is.list(x)) {
    abortar(c(
      "No se reconoce un recurso FHIR en los datos.",
      "x" = "Se encontr\u00f3 un valor de clase {.cls {class(x)}} donde se
             esperaba un recurso (lista con {.field resourceType}) o un
             Bundle."
    ), class = "fhirviews_error", call = NULL)
  }
  if (!is.null(x[["resourceType"]])) {
    if (identical(x[["resourceType"]], "Bundle")) {
      entradas <- x[["entry"]]
      res <- lapply(entradas, function(e) e[["resource"]])
      return(res[!vapply(res, is.null, logical(1))])
    }
    return(list(x))
  }
  if (length(x) > 0L && !is.null(names(x)) && any(names(x) != "")) {
    abortar(c(
      "La lista no parece un recurso FHIR: le falta {.field resourceType}.",
      "i" = "Pasa un recurso, un Bundle o una lista sin nombres de recursos."
    ), class = "fhirviews_error")
  }
  unlist(lapply(x, function(e) {
    if (is.character(e)) recursos_desde_texto(e) else recursos_desde_lista(e)
  }), recursive = FALSE)
}

recursos_desde_texto <- function(x) {
  x <- x[!is.na(x)]
  es_json <- grepl("^\\s*[[{]", x)
  # Rutas de archivo: todo lo que no empieza como JSON
  if (length(x) > 0L && !any(es_json)) {
    faltan <- x[!file.exists(x)]
    if (length(faltan) > 0L) {
      abortar(c(
        "No se encontr\u00f3 {cli::qty(length(faltan))}el archivo{?s} {.file {faltan}}.",
        "i" = "Directorio de trabajo: {.file {getwd()}}."
      ), class = "fhirviews_error", call = NULL)
    }
    partes <- lapply(x, recursos_desde_archivo)
    return(do.call(c.fhir_recursos, partes))
  }
  if (length(x) > 1L) {
    if (!all(es_json | !nzchar(trimws(x)))) {
      abortar(c(
        "El vector mezcla texto JSON con otras cosas.",
        "i" = "Pasa rutas de archivo o un recurso JSON por elemento, no ambos."
      ), class = "fhirviews_error", call = NULL)
    }
    return(recursos_ndjson(x))
  }
  datos <- tryCatch(parsear_json(x), error = function(e) NULL)
  if (is.null(datos)) {
    return(recursos_ndjson(strsplit(x, "\r?\n")[[1]]))
  }
  nuevo_fhir_recursos(recursos_desde_lista(datos), fuente = x,
                      alineada = es_recurso_suelto(datos))
}

# Textos JSON (recursos, Bundles o arreglos) de los que recursos_desde_texto()
# sacaria los recursos, sin interpretarlos. NULL si la entrada no es clara o no
# es valida: en ese caso fhir_recursos() decide o da el error.
textos_json <- function(x) {
  x <- x[!is.na(x)]
  es_json <- grepl("^\\s*[[{]", x)
  if (length(x) == 0L) {
    return(NULL)
  }
  if (all(es_json)) {
    return(x)
  }
  if (any(es_json) || !all(file.exists(x)) || any(dir.exists(x))) {
    return(NULL)
  }
  partes <- lapply(x, function(ruta) {
    lineas <- leer_lineas(ruta)
    lineas <- lineas[nzchar(trimws(lineas))]
    if (!length(lineas) ||
        grepl("\\.ndjson(\\.gz)?$", ruta, ignore.case = TRUE)) {
      return(lineas)
    }
    paste(lineas, collapse = "\n")
  })
  unlist(partes)
}

# Un recurso JSON por elemento (o por línea de NDJSON)
recursos_ndjson <- function(lineas) {
  lineas <- lineas[nzchar(trimws(lineas))]
  recursos <- lapply(lineas, parsear_json)
  nuevo_fhir_recursos(unlist(lapply(recursos, recursos_desde_lista),
                             recursive = FALSE), fuente = lineas,
                      alineada = all(vapply(recursos, es_recurso_suelto,
                                            logical(1))))
}

recursos_desde_archivo <- function(ruta) {
  lineas <- leer_lineas(ruta)
  if (!any(nzchar(trimws(lineas)))) {
    return(nuevo_fhir_recursos(list(), fuente = character(), alineada = TRUE))
  }
  if (grepl("\\.ndjson(\\.gz)?$", ruta, ignore.case = TRUE)) {
    return(recursos_ndjson(lineas))
  }
  recursos_desde_texto(paste(lineas, collapse = "\n"))
}

# FHIR exige UTF-8. Otra codificacion da aqui un error claro, con su linea, y no
# uno del motor o textos con las tildes cambiadas.
leer_lineas <- function(ruta) {
  con <- gzfile(ruta, open = "rb")
  inicio <- tryCatch(readBin(con, "raw", 4L), finally = close(con))
  # Un texto UTF-16 o UTF-32 empieza por FF FE, FE FF o tiene bytes nulos
  if (any(inicio == as.raw(0L)) ||
      (length(inicio) > 1L && all(inicio[1:2] >= as.raw(0xfe)))) {
    error_codificacion(ruta, 1)
  }
  lineas <- comprobar_utf8(readLines(ruta, encoding = "UTF-8", warn = FALSE), ruta)
  lineas[seq_len(min(1L, length(lineas)))] <- quitar_bom(utils::head(lineas, 1L))
  lineas
}

# Marca que algunos programas de Windows ponen al inicio de un archivo UTF-8. Se
# compara por bytes: con patrones de texto fallaria si R no usa UTF-8.
quitar_bom <- function(x) {
  con_bom <- which(grepl("^\xef\xbb\xbf", x, useBytes = TRUE))
  for (i in con_bom) {
    x[i] <- rawToChar(charToRaw(x[i])[-(1:3)])
    Encoding(x[i]) <- "UTF-8"
  }
  x
}

comprobar_utf8 <- function(lineas, ruta, previas = 0) {
  malas <- which(!validUTF8(lineas))
  if (length(malas)) error_codificacion(ruta, previas + malas[1L])
  lineas
}

error_codificacion <- function(ruta, linea) {
  linea <- format(linea, scientific = FALSE)
  abortar(c(
    "El archivo {.file {ruta}} no est\u00e1 en UTF-8, la codificaci\u00f3n que exige FHIR.",
    "x" = "Primer problema: l\u00ednea {linea}.",
    "i" = "Convi\u00e9rtelo antes, por ejemplo con {.fn iconv}, desde su codificaci\u00f3n original."
  ), class = c("fhirviews_error_codificacion", "fhirviews_error"), call = NULL)
}

# parse_json() y no fromJSON(), que descarga el texto si es una URL
parsear_json <- function(texto) {
  tryCatch(
    jsonlite::parse_json(texto),
    error = function(e) {
      abortar(c(
        "No se pudo leer el texto como JSON.",
        "x" = "{conditionMessage(e)}"
      ), class = "fhirviews_error", call = NULL)
    }
  )
}

#' @export
print.fhir_recursos <- function(x, ...) {
  tipos <- vapply(x, function(r) {
    t <- r[["resourceType"]]
    if (is.null(t)) NA_character_ else as.character(t)
  }, character(1))
  cat(tr("<fhir_recursos> "), length(x),
      if (length(x) == 1L) tr(" recurso") else tr(" recursos"), "\n", sep = "")
  if (length(x) > 0L) {
    tabla <- table(tipos, useNA = "ifany")
    cat(paste0("  ", names(tabla), ": ", tabla, collapse = "\n"), "\n", sep = "")
  }
  invisible(x)
}

#' @export
`[.fhir_recursos` <- function(x, i) {
  fuente <- fuente_por_recurso(x)[i]
  # Un indice fuera de rango da recursos NULL, sin texto que conservar
  if (anyNA(fuente)) fuente <- NULL
  nuevo_fhir_recursos(unclass(sin_fuente(x))[i], fuente = fuente,
                      alineada = TRUE)
}

#' @export
`[<-.fhir_recursos` <- function(x, i, value) {
  x <- unclass(sin_fuente(x))
  x[i] <- value
  nuevo_fhir_recursos(x)
}

#' @export
`[[<-.fhir_recursos` <- function(x, i, value) {
  x <- unclass(sin_fuente(x))
  x[[i]] <- value
  nuevo_fhir_recursos(x)
}

#' @export
`$<-.fhir_recursos` <- function(x, name, value) {
  abortar("Usa {.code [[ ]]} para modificar un recurso de la lista.",
          class = "fhirviews_error")
}

#' @export
c.fhir_recursos <- function(...) {
  partes <- lapply(list(...), fhir_recursos)
  # Un acumulador vacio no aporta datos y no debe descartar la fuente
  # decimal de las partes que si contienen recursos.
  partes <- Filter(function(p) length(p) > 0L, partes)
  if (!length(partes)) return(fhir_recursos(NULL))
  fuentes <- lapply(partes, attr, "fuente")
  sin_texto <- vapply(fuentes, is.null, logical(1))
  # Una parte creada en R no debe quitar a las demas sus decimales (`91.50`)
  if (any(sin_texto) && !all(sin_texto)) {
    partes[sin_texto] <- lapply(partes[sin_texto], function(p) {
      nuevo_fhir_recursos(unclass(p), fuente = textos_carga(p), alineada = TRUE)
    })
    fuentes <- lapply(partes, attr, "fuente")
  }
  fuente <- if (all(!vapply(fuentes, is.null, logical(1)))) unlist(fuentes)
  alineada <- all(vapply(partes, function(p) isTRUE(attr(p, "fuente_alineada")),
                         logical(1)))
  nuevo_fhir_recursos(unlist(lapply(partes, function(p) unclass(sin_fuente(p))),
                             recursive = FALSE), fuente = fuente,
                      alineada = alineada)
}
