# Idioma de los mensajes
#
# Los mensajes se escriben en español en el código y se traducen al inglés con
# el catálogo de mensajes-en.R, salvo que R esté en español. Cada texto que ve
# el usuario pasa por tr(), trf(), abortar() o advertir().

# "es" o "en". La opción `fhirviews.idioma` tiene prioridad sobre el idioma
# de R; cualquier idioma distinto del español usa los mensajes en inglés.
idioma_mensajes <- function() {
  opcion <- package_option("language", "idioma")
  if (es_texto(opcion)) {
    return(elegir_idioma(opcion))
  }
  if (.Platform$OS.type == "windows") {
    # En Windows LC_MESSAGES siempre es "C"
    variables <- Sys.getenv(c("LANGUAGE", "LC_ALL", "LC_MESSAGES", "LANG"))
    variables <- variables[nzchar(variables)]
    return(elegir_idioma(
      if (length(variables) > 0L) variables[[1]] else Sys.getlocale("LC_CTYPE")))
  }
  regional <- Sys.getlocale("LC_MESSAGES")
  # Como en gettext, LANGUAGE no se aplica en la configuración "C"
  if (!nzchar(regional) || grepl("^(C|POSIX)([.]|$)", regional)) {
    return("en")
  }
  lenguas <- Sys.getenv("LANGUAGE")
  elegir_idioma(if (nzchar(lenguas)) lenguas else regional)
}

# Primer idioma admitido de una lista como "fr:es_EC:en"
elegir_idioma <- function(x) {
  for (lengua in tolower(strsplit(x, ":", fixed = TRUE)[[1]])) {
    if (grepl("^(es([^a-z]|$)|spanish)", lengua)) return("es")
    if (grepl("^(en([^a-z]|$)|english)", lengua)) return("en")
  }
  "en"
}

# Traduce los textos que están en el catálogo y deja igual los demás (valores,
# o partes ya traducidas). Conserva los nombres.
tr <- function(x) {
  if (!is.character(x)) {
    return(x)
  }
  x <- traducir(x)
  if (is_api_en()) use_english_names(x) else x
}

traducir <- function(x) {
  # Los textos largos se parten en varias líneas en el código
  junto <- gsub("(?<=\\S)[ ]*\n[ ]+(?=\\S)", " ", x, perl = TRUE)
  i <- match(junto, mensajes_en[, 1L])
  if (idioma_mensajes() == "es") {
    x[!is.na(i)] <- junto[!is.na(i)]
    return(x)
  }
  x[!is.na(i)] <- mensajes_en[i[!is.na(i)], 2L]
  x
}

# Plantilla de sprintf() traducida
trf <- function(plantilla, ...) sprintf(tr(plantilla), ...)

abortar <- function(message, ..., call = .envir, .envir = parent.frame()) {
  if (is_api_en() && !is.null(call)) call <- .fhirviews$api
  cli::cli_abort(tr(message), ..., call = call, .envir = .envir)
}

# Como cli_warn(), sin mostrar la llamada
advertir <- function(message, ..., call = NULL, .envir = parent.frame()) {
  cli::cli_warn(tr(message), ..., call = call, .envir = .envir)
}
