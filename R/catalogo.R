#' @rdname spanish_names
#' @export
vista_catalogo <- function() {
  archivos <- archivos_catalogo()
  vistas <- lapply(archivos, vista_leer, validar = FALSE)
  campo <- function(nombre) {
    vapply(vistas, function(v) v[[nombre]] %||% NA_character_, character(1))
  }
  data.frame(
    nombre = sub("\\.json$", "", basename(archivos)),
    recurso = campo("resource"),
    titulo = campo("title"),
    descripcion = campo("description"),
    stringsAsFactors = FALSE
  )
}

#' @rdname spanish_names
#' @export
vista_plantilla <- function(nombre, constantes = NULL) {
  texto_simple(nombre, "nombre")
  archivos <- archivos_catalogo()
  nombres <- sub("\\.json$", "", basename(archivos))
  if (!nombre %in% nombres) {
    abortar(c(
      "No hay una vista llamada {.val {nombre}} en el cat\u00e1logo.",
      "i" = "Vistas disponibles: {.val {nombres}}."
    ), class = "fhirviews_error")
  }
  vista <- vista_leer(archivos[[match(nombre, nombres)]], validar = FALSE)
  if (length(constantes) > 0L) {
    nuevas <- constantes_desde_r(constantes)
    actuales <- vapply(vista$constant, function(k) k$name, character(1))
    desconocidas <- setdiff(names(constantes), actuales)
    if (length(desconocidas) > 0L) {
      abortar(c(
        "La vista {.val {nombre}} no tiene la constante {.val {desconocidas}}.",
        "i" = if (length(actuales) > 0L) {
          "Constantes de la vista: {.val {actuales}}."
        } else {
          "La vista no tiene constantes."
        }
      ), class = "fhirviews_error")
    }
    for (k in nuevas) {
      vista$constant[[match(k$name, actuales)]] <- k
    }
  }
  vista_leer(vista)
}

archivos_catalogo <- function() {
  carpeta <- system.file(if (is_api_en()) "views" else "vistas", package = "fhirviews")
  sort(list.files(carpeta, pattern = "\\.json$", full.names = TRUE))
}
