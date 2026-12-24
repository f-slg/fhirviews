#' @rdname spanish_names
#' @export
fhir_tabla <- function(recursos, tipo = NULL, max_caracteres = 200L) {
  recursos <- fhir_recursos(recursos)
  if (!is.numeric(max_caracteres) || length(max_caracteres) != 1L ||
      is.na(max_caracteres) || max_caracteres < 4) {
    abortar("{.arg max_caracteres} debe ser un n\u00famero mayor que 3.",
            class = "fhirviews_error")
  }
  usar <- rep(TRUE, length(recursos))
  if (!is.null(tipo)) {
    tipos <- vapply(recursos, function(r) {
      t <- r[["resourceType"]]
      if (is.character(t) && length(t) == 1L) t else NA_character_
    }, character(1))
    usar <- !is.na(tipos) & tipos == tipo
  }
  if (!any(usar)) {
    return(data.frame(resourceType = character(), id = character(),
                      stringsAsFactors = FALSE))
  }
  # Las celdas se arman en el motor de JavaScript, que ya tiene los recursos
  # como JSON: convertir cada celda con jsonlite::toJSON() es muy lento con
  # decenas de miles de recursos
  m <- motor_actual()
  inicio <- m$tamano()
  on.exit(m$liberar(inicio), add = TRUE)
  ids <- m$cargar(recursos)[usar]
  res <- m$tabla(ids, max_caracteres)
  cols <- stats::setNames(res$columnas, res$campos)
  structure(cols, row.names = .set_row_names(length(ids)),
            class = "data.frame")
}
