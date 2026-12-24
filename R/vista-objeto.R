#' @rdname spanish_names
#' @export
vista_leer <- function(x, validar = TRUE) {
  if (inherits(x, "fhir_vista")) {
    v <- x
  } else if (is.character(x) && length(x) == 1L) {
    if (!grepl("^\\s*[[{]", x) && file.exists(x)) {
      x <- paste(readLines(x, encoding = "UTF-8", warn = FALSE),
                 collapse = "\n")
    }
    v <- parsear_json(x)
  } else if (is.list(x)) {
    v <- x
  } else {
    abortar(
      "{.arg x} debe ser texto JSON, la ruta a un archivo o una lista.",
      class = "fhirviews_error"
    )
  }
  v <- structure(unclass(v), class = "fhir_vista")
  if (validar) {
    vista_validar(v)
  }
  v
}

#' @rdname spanish_names
#' @export
vista_crear <- function(recurso, columnas, por_cada = NULL,
                        incluir_vacios = FALSE,
                        columnas_recurso = c(id = "getResourceKey()"),
                        where = NULL, constantes = NULL, nombre = NULL) {
  texto_simple(recurso, "recurso")
  columnas <- columnas_nombradas(columnas, "columnas")
  v <- list(resourceType = "ViewDefinition")
  if (!is.null(nombre)) v$name <- texto_simple(nombre, "nombre")
  v$status <- "active"
  v$resource <- recurso
  if (length(constantes) > 0L) {
    v$constant <- constantes_desde_r(constantes)
  }
  seleccion <- list()
  if (is.null(por_cada)) {
    if (length(columnas_recurso) > 0L) {
      columnas <- c(columnas_nombradas(columnas_recurso, "columnas_recurso"),
                    columnas)
    }
    seleccion <- list(list(column = columnas_a_lista(columnas)))
  } else {
    texto_simple(por_cada, "por_cada")
    if (length(columnas_recurso) > 0L) {
      seleccion <- list(list(column = columnas_a_lista(
        columnas_nombradas(columnas_recurso, "columnas_recurso"))))
    }
    iteracion <- list(column = columnas_a_lista(columnas))
    iteracion <- c(stats::setNames(
      list(por_cada), if (incluir_vacios) "forEachOrNull" else "forEach"
    ), iteracion)
    seleccion <- c(seleccion, list(iteracion))
  }
  v$select <- seleccion
  if (length(where) > 0L) {
    if (!is.character(where)) {
      abortar("{.arg where} debe ser un vector de caracteres.",
              class = "fhirviews_error")
    }
    v$where <- lapply(unname(where), function(w) list(path = w))
  }
  vista_leer(v)
}

#' @rdname spanish_names
#' @export
vista_json <- function(vista, bonito = TRUE) {
  vista <- vista_leer(vista, validar = FALSE)
  jsonlite::toJSON(unclass(vista), auto_unbox = TRUE, pretty = bonito,
                   null = "null", digits = NA)
}

#' @export
print.fhir_vista <- function(x, ...) {
  nombre <- x$name %||% x$title %||% x$id
  cat("<ViewDefinition>", if (!is.null(nombre)) nombre, "\n")
  cat(tr("  Recurso: "), x$resource %||% tr("(sin definir)"), "\n", sep = "")
  cols <- tryCatch(columnas_vista(x), error = function(e) character())
  cat(tr("  Columnas ("), length(cols), "): ",
      paste(cols, collapse = ", "), "\n", sep = "")
  if (length(x$where) > 0L) {
    cat(tr("  Condiciones: "),
        paste(vapply(x$where, function(w) as.character(w$path %||% ""),
                     character(1)), collapse = "; "), "\n", sep = "")
  }
  invisible(x)
}

# --- Ayudas ------------------------------------------------------------------

`%||%` <- function(a, b) if (is.null(a)) b else a

texto_simple <- function(x, arg) {
  arg <- argument_name(arg)
  if (!is.character(x) || length(x) != 1L || is.na(x) || !nzchar(x)) {
    abortar("{.arg {arg}} debe ser un texto no vac\u00edo.",
            class = "fhirviews_error", call = NULL)
  }
  x
}

columnas_nombradas <- function(x, arg) {
  arg <- argument_name(arg)
  if (is.list(x)) x <- unlist(x)
  if (!is.character(x) || length(x) == 0L || is.null(names(x)) ||
      any(!nzchar(names(x)))) {
    abortar(c(
      "{.arg {arg}} debe ser un vector de caracteres con nombre.",
      "i" = "Por ejemplo: {.code c(sexo = \"gender\")}."
    ), class = "fhirviews_error", call = NULL)
  }
  x
}

columnas_a_lista <- function(x) {
  unname(Map(function(nombre, ruta) list(name = nombre, path = ruta),
             names(x), unname(x)))
}

constantes_desde_r <- function(constantes) {
  if (is.null(names(constantes)) || any(!nzchar(names(constantes)))) {
    abortar("{.arg constantes} debe ser una lista con nombre.",
            class = "fhirviews_error", call = NULL)
  }
  unname(Map(function(nombre, valor) {
    if (length(valor) != 1L || is.na(valor)) {
      abortar("La constante {.val {nombre}} debe tener un solo valor.",
              class = "fhirviews_error", call = NULL)
    }
    campo <- if (inherits(valor, "Date")) {
      valor <- format(valor, "%Y-%m-%d")
      "valueDate"
    } else if (inherits(valor, "POSIXt")) {
      valor <- format(valor, "%Y-%m-%dT%H:%M:%SZ", tz = "UTC")
      "valueDateTime"
    } else if (is.logical(valor)) {
      "valueBoolean"
    } else if (is.integer(valor)) {
      "valueInteger"
    } else if (is.numeric(valor)) {
      "valueDecimal"
    } else {
      valor <- as.character(valor)
      "valueString"
    }
    stats::setNames(list(nombre, valor), c("name", campo))
  }, names(constantes), constantes))
}
