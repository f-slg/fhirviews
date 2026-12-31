#' @rdname spanish_names
#' @export
vista_duckdb <- function(recursos, vistas, con_db = NULL, sobrescribir = TRUE,
                         servidor = NULL) {
  rlang::check_installed("DBI", reason = tr("para guardar vistas en una base SQL."))
  servidor <- leer_servidor(servidor)
  registro <- nuevo_registro()
  vistas <- lista_vistas(vistas)
  propia <- is.null(con_db)
  completa <- FALSE
  if (propia) {
    con_db <- conectar_duckdb()
    on.exit(if (!completa) DBI::dbDisconnect(con_db), add = TRUE)
  }
  recursos <- fhir_recursos(recursos)
  # Una sola carga en el motor para todas las vistas
  m <- motor_actual()
  inicio <- m$tamano()
  on.exit(m$liberar(inicio), add = TRUE)
  cargados <- cargar_recursos_vista(
    recursos, vapply(vistas, function(v) v$resource, character(1)), m)
  DBI::dbWithTransaction(con_db, {
    for (nombre in names(vistas)) {
      df <- con_servidor(m, servidor, registro, ejecutar_vista(
        NULL, vistas[[nombre]], cargados = cargados))
      df <- preparar_tabla_sql(df)
      DBI::dbWriteTable(con_db, nombre, df, overwrite = sobrescribir,
                        append = !sobrescribir)
    }
  })
  avisar_servidores(servidor, registro$externas)
  completa <- TRUE
  invisible(con_db)
}

conectar_duckdb <- function() {
  rlang::check_installed("duckdb", reason = tr("para guardar vistas en DuckDB."))
  # Mantener los secretos en la sesión incluso con extensiones locales.
  argumentos <- list()
  if ("shared_home" %in% names(formals(duckdb::duckdb))) {
    argumentos$shared_home <- FALSE
  }
  directorio <- extensiones_duckdb()
  if (!is.null(directorio)) {
    if (!es_texto(directorio) || !dir.exists(directorio)) {
      abortar("{.code fhirviews.duckdb_extensions} debe indicar un directorio existente.",
              class = "fhirviews_error")
    }
    argumentos$config <- list(
      extension_directory = normalizePath(directorio, winslash = "/", mustWork = TRUE),
      autoinstall_known_extensions = "false"
    )
  }
  DBI::dbConnect(do.call(duckdb::duckdb, argumentos))
}

extensiones_duckdb <- function() {
  package_option("duckdb_extensions", "extensiones_duckdb")
}

# Lista con nombre de vistas leídas y validadas
lista_vistas <- function(vistas) {
  es_una <- inherits(vistas, "fhir_vista") || is.character(vistas) ||
    (is.list(vistas) && !is.null(vistas$resource))
  if (es_una) {
    vistas <- list(vistas)
  }
  vistas <- lapply(vistas, vista_leer)
  nombres <- names(vistas) %||% rep("", length(vistas))
  for (i in seq_along(vistas)) {
    if (!nzchar(nombres[i])) {
      nombres[i] <- vistas[[i]]$name %||% ""
    }
  }
  if (any(!nzchar(nombres))) {
    abortar(c(
      "Cada vista necesita un nombre para su tabla.",
      "i" = "Usa una lista con nombre ({.code list(pacientes = vista)}) o el
             elemento {.field name} del ViewDefinition."
    ), class = "fhirviews_error")
  }
  malos <- nombres[!grepl(patron_nombre, nombres)]
  if (length(malos) > 0L) {
    abortar(c(
      "Nombre de tabla no v\u00e1lido: {.val {malos}}.",
      "i" = "Usa solo letras, n\u00fameros y _, empezando con una letra."
    ), class = "fhirviews_error")
  }
  if (anyDuplicated(nombres)) {
    abortar("Hay vistas con el mismo nombre de tabla: {.val {unique(nombres[duplicated(nombres)])}}.",
            class = "fhirviews_error")
  }
  stats::setNames(vistas, nombres)
}

# Columnas de lista: se dejan las de valores simples (listas de DuckDB) y se
# convierten a JSON las que tienen objetos.
preparar_tabla_sql <- function(df) {
  for (nm in names(df)) {
    col <- df[[nm]]
    if (!is.list(col)) next
    simples <- vapply(col, function(x) is.null(x) || is.atomic(x), logical(1))
    if (all(simples)) {
      df[[nm]] <- lapply(col, function(x) if (is.null(x)) character() else x)
    } else {
      df[[nm]] <- vapply(col, function(x) {
        if (is.null(x)) NA_character_ else
          as.character(jsonlite::toJSON(x, auto_unbox = TRUE, digits = NA,
                                        null = "null"))
      }, character(1))
    }
  }
  df
}
