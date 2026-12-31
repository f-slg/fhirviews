# Archivo temporal que se borra al terminar la prueba
withr_tempfile <- function(fileext = "", envir = parent.frame()) {
  archivo <- tempfile(fileext = fileext)
  do.call(on.exit, list(substitute(unlink(archivo), list(archivo = archivo)),
                        add = TRUE), envir = envir)
  archivo
}

# Ejecuta un guion de ejemplo sin mostrar su salida en el registro
ejecutar_callado <- function(guion) {
  utils::capture.output(source(guion))
}

# Una cache configurada de forma explicita debe funcionar en las pruebas.
# Sin ella, json puede no estar disponible (p. ej., con libc++ en Linux).
skip_sin_json_duckdb <- function() {
  skip_on_cran()
  skip_if_not_installed("DBI")
  skip_if_not_installed("duckdb", "1.5.5")
  disponible <- tryCatch({
    con <- conectar_duckdb()
    on.exit(DBI::dbDisconnect(con), add = TRUE)
    cargar_json_duckdb(con)
  }, error = function(e) {
    if (!is.null(extensiones_duckdb())) stop(e)
    FALSE
  })
  skip_if_not(disponible, "the DuckDB json extension is not available")
}
