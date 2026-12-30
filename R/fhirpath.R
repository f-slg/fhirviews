#' @rdname spanish_names
#' @export
vista_fhirpath <- function(recursos, expresion, variables = list(),
                           simplificar = TRUE, servidor = NULL) {
  if (!is.character(expresion) || length(expresion) != 1L || is.na(expresion)) {
    abortar("{.arg expresion} debe ser un texto.",
            class = "fhirviews_error")
  }
  servidor <- leer_servidor(servidor)
  recursos <- fhir_recursos(recursos)
  m <- motor_actual()
  inicio <- m$tamano()
  on.exit(m$liberar(inicio), add = TRUE)
  ids <- m$cargar(recursos)
  registro <- nuevo_registro()
  res <- con_servidor(m, servidor, registro,
                      m$evaluar(ids, expresion, variables))
  avisar_servidores(servidor, registro$externas)
  if (simplificar) simplificar_valores(res) else res
}

simplificar_valores <- function(res) {
  if (length(res) == 0L) {
    return(logical())
  }
  escalares <- vapply(res, function(v) {
    all(vapply(v, function(e) is.atomic(e) && length(e) == 1L, logical(1)))
  }, logical(1))
  if (!all(escalares)) {
    return(res)
  }
  if (all(lengths(res) <= 1L)) {
    valores <- lapply(res, function(v) if (length(v) == 0L) NA else v[[1]])
    return(unlist(valores, use.names = FALSE))
  }
  lapply(res, function(v) unlist(v, use.names = FALSE))
}

#' @rdname spanish_names
#' @export
fhirviews_motor <- function() {
  m <- motor_actual()
  structure(list(
    motor = m$nombre,
    fhirpath_js = m$version(),
    v8 = V8::engine_info()$version
  ), class = "fhirviews_motor")
}

#' @export
print.fhirviews_motor <- function(x, ...) {
  cat(tr("Motor de FHIRPath: "), x$motor, "\n",
      "fhirpath.js:       ", x$fhirpath_js, "\n",
      "V8:                ", x$v8, "\n", sep = "")
  invisible(x)
}

#' @rdname spanish_names
#' @export
fhirviews_version_fhirpath <- function() {
  readLines(ruta_js("fhirpath", "VERSION"), warn = FALSE)[1]
}
