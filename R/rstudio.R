#' @rdname spanish_names
#' @export
fhir_conexion_activa <- function() {
  con <- .fhirviews$activa
  if (is.null(con)) {
    abortar(c(
      "No hay una conexi\u00f3n FHIR activa.",
      "i" = "Con\u00e9ctate antes con {.code fhir_conectar(\"https://...\")}."
    ), class = "fhirviews_error")
  }
  con
}

#' @rdname spanish_names
#' @export
fhir_desconectar <- function(con) {
  comprobar_conexion(con)
  observador <- getOption("connectionObserver")
  if (!is.null(observador)) {
    observador$connectionClosed(type = "FHIR", host = con$url)
  }
  if (identical(.fhirviews$activa$url, con$url)) {
    .fhirviews$activa <- NULL
  }
  invisible(TRUE)
}

#' @rdname spanish_names
#' @export
fhir_vista <- function(con, vista, ..., parametros = list(), max_paginas = Inf,
                       progreso = interactive()) {
  comprobar_conexion(con)
  vista <- vista_leer(vista)
  recursos <- fhir_buscar(con, vista$resource, ..., parametros = parametros,
                          max_paginas = max_paginas, progreso = progreso)
  vista_ejecutar(recursos, vista, validar = FALSE)
}

#' @rdname spanish_names
#' @export
fhir_ejecutar_texto <- function(texto, con = fhir_conexion_activa()) {
  comprobar_conexion(con)
  p <- analizar_peticion(texto)
  fhir_peticion(con, p$metodo, p$ruta, cuerpo = p$cuerpo,
                cabeceras = p$cabeceras)
}

metodos_http <- c("GET", "POST", "PUT", "PATCH", "DELETE", "HEAD")

analizar_peticion <- function(texto) {
  lineas <- unlist(strsplit(paste(texto, collapse = "\n"), "\r?\n"))
  lineas <- lineas[!grepl("^\\s*(#|//)", lineas)]
  while (length(lineas) > 0L && !nzchar(trimws(lineas[1]))) {
    lineas <- lineas[-1]
  }
  if (length(lineas) == 0L) {
    abortar(c(
      "No hay ninguna petici\u00f3n en el texto.",
      "i" = "Escribe por ejemplo {.code GET Patient?family=Paredes}."
    ), class = "fhirviews_error", call = NULL)
  }
  partes <- strsplit(trimws(lineas[1]), "\\s+")[[1]]
  if (toupper(partes[1]) %in% metodos_http) {
    metodo <- toupper(partes[1])
    ruta <- partes[2]
  } else {
    metodo <- "GET"
    ruta <- partes[1]
  }
  if (is.na(ruta)) ruta <- ""
  resto <- lineas[-1]
  cabeceras <- list()
  i <- 1L
  while (i <= length(resto) &&
         grepl("^[A-Za-z][A-Za-z0-9-]*:\\s*", resto[i])) {
    nombre <- sub(":.*$", "", resto[i])
    cabeceras[[nombre]] <- trimws(sub("^[^:]*:", "", resto[i]))
    i <- i + 1L
  }
  cuerpo <- if (i <= length(resto)) {
    trimws(paste(resto[i:length(resto)], collapse = "\n"))
  }
  if (!is.null(cuerpo) && !nzchar(cuerpo)) cuerpo <- NULL
  list(metodo = metodo, ruta = ruta, cabeceras = cabeceras, cuerpo = cuerpo)
}

# --- Panel Connections -------------------------------------------------------

icono_fhir <- function() {
  system.file("icons", "fhir.png", package = "fhirviews")
}

codigo_conexion <- function(con) {
  codigo <- codigo_conexion_es(con)
  if (idioma_mensajes() == "es") return(codigo)
  codigo <- gsub("FHIR_CLAVE_PRIVADA", "FHIR_PRIVATE_KEY", codigo, fixed = TRUE)
  codigo <- gsub("FHIR_SECRETO", "FHIR_SECRET", codigo, fixed = TRUE)
  codigo <- gsub(" alcances = ", " scopes = ", codigo, fixed = TRUE)
  use_english_names(gsub(" autenticacion = ", " auth = ", codigo, fixed = TRUE))
}

codigo_conexion_es <- function(con) {
  paste0("library(fhirviews)\ncon <- fhir_conectar(\"", con$url, "\"",
         if (!is.null(con$token)) ", token = Sys.getenv(\"FHIR_TOKEN\")",
         if (!is.null(con$auth)) codigo_auth(con$auth),
         ")")
}

# Código para reconectar sin escribir el secreto ni la clave
codigo_auth <- function(a) {
  id <- encodeString(a$id, quote = "\"")
  paste0(",\n  autenticacion = ", switch(
    a$tipo,
    cliente = paste0("fhir_auth_cliente(", id,
                     ", Sys.getenv(\"FHIR_SECRETO\")"),
    backend = paste0("fhir_auth_backend(", id,
                     ", Sys.getenv(\"FHIR_CLAVE_PRIVADA\")"),
    interactiva = paste0("fhir_auth_interactiva(", id)
  ), ", alcances = ", encodeString(a$alcances, quote = "\""), ")")
}

abrir_panel <- function(con) {
  observador <- getOption("connectionObserver")
  if (is.null(observador)) {
    return(invisible(FALSE))
  }
  observador$connectionOpened(
    type = "FHIR",
    host = con$url,
    displayName = paste("FHIR", sub("^https?://", "", con$url)),
    icon = icono_fhir(),
    connectCode = codigo_conexion(con),
    disconnect = function() fhir_desconectar(con),
    listObjectTypes = function() {
      list(recurso = list(contains = "data", icon = icono_fhir()))
    },
    listObjects = function(...) panel_objetos(con),
    listColumns = function(recurso = NULL, ...) panel_columnas(con, recurso),
    previewObject = function(rowLimit, recurso = NULL, ...) {
      panel_vista_previa(con, recurso, rowLimit)
    },
    actions = stats::setNames(list(
      list(icon = icono_fhir(), callback = function() {
        utils::View(fhir_capacidades(con), tr("Capacidades FHIR"))
      }),
      list(icon = icono_fhir(), callback = function() {
        utils::browseURL(paste0(con$url, "/metadata"))
      })
    ), tr(c("Capacidades", "Abrir metadata"))),
    connectionObject = con
  )
  invisible(TRUE)
}

panel_objetos <- function(con) {
  tipos <- tryCatch({
    cap <- fhir_capacidades(con)
    sort(cap$recurso[grepl("search-type", cap$interacciones, fixed = TRUE)])
  }, error = function(e) character())
  data.frame(name = tipos, type = rep("recurso", length(tipos)),
             stringsAsFactors = FALSE)
}

panel_columnas <- function(con, recurso) {
  tabla <- tryCatch(
    panel_vista_previa(con, recurso, 20L),
    error = function(e) data.frame()
  )
  if (ncol(tabla) == 0L) {
    return(data.frame(name = tr("(sin datos)"), type = "", stringsAsFactors = FALSE))
  }
  data.frame(
    name = names(tabla),
    type = vapply(tabla, function(x) class(x)[1], character(1)),
    stringsAsFactors = FALSE
  )
}

panel_vista_previa <- function(con, recurso, filas) {
  filas <- max(1L, min(as.integer(filas), 100L))
  r <- fhir_buscar(con, recurso, `_count` = filas, max_paginas = 1,
                   progreso = FALSE)
  tabla <- fhir_tabla(r, tipo = recurso)
  utils::head(tabla, filas)
}

# --- Addins ------------------------------------------------------------------

#' @rdname spanish_names
#' @export
addin_peticion <- function() {
  ctx <- contexto_rstudio()
  texto <- ctx$seleccion
  if (!nzchar(trimws(texto))) {
    texto <- ctx$contenido[ctx$linea]
  }
  enviar_a_consola(c(prefijo_conexion(), codigo_addin_peticion(texto)))
}

#' @rdname spanish_names
#' @export
addin_vista <- function() {
  ctx <- contexto_rstudio()
  vista <- ctx$seleccion
  if (!nzchar(trimws(vista))) {
    guardado <- nzchar(ctx$ruta) && file.exists(ctx$ruta) &&
      identical(readLines(ctx$ruta, warn = FALSE), ctx$contenido)
    vista <- if (guardado) ctx$ruta else paste(ctx$contenido, collapse = "\n")
  }
  enviar_a_consola(c(prefijo_conexion(), codigo_addin_vista(vista)))
}

codigo_addin_peticion <- function(texto) {
  if (idioma_mensajes() == "en") {
    return(c(paste0("fhir_response <- fhir_run_text(", deparse1(texto), ")"),
             "fhir_response"))
  }
  c(paste0("fhir_respuesta <- fhir_ejecutar_texto(", deparse1(texto), ")"),
    "fhir_respuesta")
}

codigo_addin_vista <- function(vista) {
  paginas <- package_option("addin_pages", "addin_paginas", 5L)
  if (idioma_mensajes() == "en") {
    return(c(paste0("fhir_view_table <- fhir_view(fhir_active_connection(), ",
                    deparse1(vista), ", max_pages = ", paginas, ")"),
             "View(fhir_view_table)"))
  }
  c(paste0("fhir_tabla_vista <- fhir_vista(fhir_conexion_activa(), ",
           deparse1(vista), ", max_paginas = ", paginas, ")"),
    "View(fhir_tabla_vista)")
}

# Si no hay conexión activa, pide la URL y agrega el código para conectarse
prefijo_conexion <- function() {
  if (!is.null(.fhirviews$activa)) {
    return(character())
  }
  url <- rstudioapi::showPrompt(
    tr("Servidor FHIR"),
    tr("No hay una conexi\u00f3n activa. URL del servidor FHIR:"),
    "https://hapi.fhir.org/baseR4"
  )
  if (is.null(url) || !nzchar(url)) {
    abortar("Se cancel\u00f3 la conexi\u00f3n.", class = "fhirviews_error")
  }
  funcion <- if (idioma_mensajes() == "en") "fhir_connect" else "fhir_conectar"
  paste0("con <- ", funcion, "(", deparse1(url), ")")
}

contexto_rstudio <- function() {
  rlang::check_installed("rstudioapi", reason = tr("para usar los addins."))
  if (!rstudioapi::isAvailable()) {
    abortar("Los addins de fhirviews solo funcionan dentro de RStudio.",
            class = "fhirviews_error")
  }
  ctx <- rstudioapi::getActiveDocumentContext()
  list(
    seleccion = paste(ctx$selection[[1]]$text, collapse = "\n"),
    linea = ctx$selection[[1]]$range$start[[1]],
    contenido = ctx$contents,
    ruta = ctx$path %||% ""
  )
}

enviar_a_consola <- function(codigo) {
  rstudioapi::sendToConsole(paste(codigo, collapse = "\n"), execute = TRUE)
  invisible(NULL)
}
