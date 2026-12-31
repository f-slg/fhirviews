#' @rdname spanish_names
#' @export
fhir_conectar <- function(url, token = NULL, cabeceras = list(), tiempo = 60,
                          verificar = TRUE, panel = TRUE,
                          autenticacion = NULL) {
  texto_simple(url, "url")
  if (!grepl("^https?://", url)) {
    abortar("{.arg url} debe empezar con {.val http://} o {.val https://}.",
            class = "fhirviews_error")
  }
  if (!is.null(token)) texto_simple(token, "token")
  if (!is.null(autenticacion)) {
    if (!inherits(autenticacion, "fhir_auth")) {
      abortar(c(
        "{.arg autenticacion} debe crearse con {.fn fhir_auth_cliente},
         {.fn fhir_auth_backend} o {.fn fhir_auth_interactiva}.",
        "x" = "Se recibi\u00f3 un objeto de clase {.cls {class(autenticacion)}}."
      ), class = "fhirviews_error")
    }
    if (!is.null(token)) {
      abortar("Usa {.arg token} o {.arg autenticacion}, no ambos.",
              class = "fhirviews_error")
    }
  }
  if (!is.null(token) || !is.null(autenticacion)) {
    avisar_http(url, tr("El token"))
  }
  if (length(cabeceras) > 0L &&
      (is.null(names(cabeceras)) || any(!nzchar(names(cabeceras))))) {
    abortar("{.arg cabeceras} debe ser una lista con nombre.",
            class = "fhirviews_error")
  }
  con <- structure(
    list(url = sub("/+$", "", url), token = token,
         cabeceras = as.list(cabeceras), tiempo = tiempo,
         servidor = NA_character_, version_fhir = NA_character_,
         auth = NULL),
    class = "fhir_conexion"
  )
  if (!is.null(autenticacion)) {
    con$auth <- preparar_auth(autenticacion, con$url, tiempo)
  }
  if (verificar) {
    cs <- peticion_json(con, "GET", "metadata")$datos
    software <- cs$software
    con$servidor <- trimws(paste(software$name %||% "", software$version %||% ""))
    con$version_fhir <- cs$fhirVersion %||% NA_character_
  }
  .fhirviews$activa <- con
  if (panel) {
    abrir_panel(con)
  }
  con
}

#' @export
print.fhir_conexion <- function(x, ...) {
  cat(tr("<fhir_conexion> "), x$url, "\n", sep = "")
  if (!is.na(x$servidor) && nzchar(x$servidor)) {
    cat(tr("  Servidor:     "), x$servidor, "\n", sep = "")
  }
  if (!is.na(x$version_fhir)) {
    cat(tr("  Versi\u00f3n FHIR: "), x$version_fhir, "\n", sep = "")
  }
  if (!is.null(x$token)) cat(tr("  Token:        (oculto)\n"))
  if (!is.null(x$auth)) {
    cat(tr("  Autenticaci\u00f3n: "), etiqueta_auth(x$auth$tipo), "\n", sep = "")
    cat(tr("  Cliente:      "), x$auth$id, "\n", sep = "")
  }
  invisible(x)
}

#' @rdname spanish_names
#' @export
fhir_disponible <- function(url, tiempo = 5) {
  req <- httr2::request(paste0(sub("/+$", "", url), "/metadata"))
  req <- httr2::req_headers(req, Accept = "application/fhir+json")
  req <- httr2::req_timeout(req, tiempo)
  req <- httr2::req_error(req, is_error = function(resp) FALSE)
  resp <- tryCatch(httr2::req_perform(req), error = function(e) NULL)
  !is.null(resp) && httr2::resp_status(resp) < 400L
}

#' @rdname spanish_names
#' @export
fhir_peticion <- function(con, metodo = "GET", ruta = "", cuerpo = NULL,
                          parametros = list(), cabeceras = list()) {
  comprobar_conexion(con)
  metodo <- toupper(metodo)
  res <- peticion_json(con, metodo, ruta, cuerpo = cuerpo_json(cuerpo),
                       parametros = parametros, cabeceras = cabeceras)
  nueva_respuesta(res)
}

nueva_respuesta <- function(res) {
  datos <- res$datos
  if (is.null(datos)) datos <- list()
  structure(datos, class = c("fhir_respuesta", "list"), estado = res$estado,
            cabeceras = res$cabeceras, texto = res$texto,
            texto_original = datos)
}

#' @export
print.fhir_respuesta <- function(x, ..., lineas = 40L) {
  estado <- attr(x, "estado")
  tipo <- x$resourceType
  resumen <- if (is.null(tipo)) tr("sin cuerpo") else tipo
  if (identical(tipo, "Bundle")) {
    resumen <- paste0("Bundle (", x$type %||% "?",
                      if (!is.null(x$total)) paste0(", total ", x$total),
                      ", ", length(x$entry), tr(" entradas)"))
  } else if (!is.null(x[["id"]])) {
    resumen <- paste0(tipo, "/", x[["id"]])
  }
  cat(tr("<fhir_respuesta> "), estado %||% "", " \u00b7 ", resumen, "\n", sep = "")
  if (length(x) > 0L) {
    json <- strsplit(as.character(jsonlite::toJSON(
      unclass(x), auto_unbox = TRUE, pretty = TRUE, null = "null",
      digits = NA)), "\n")[[1]]
    cat(utils::head(json, lineas), sep = "\n")
    if (length(json) > lineas) {
      cat("... (", length(json) - lineas, tr(" l\u00edneas m\u00e1s)\n"), sep = "")
    }
  }
  invisible(x)
}

#' @rdname spanish_names
#' @export
fhir_buscar <- function(con, recurso, ..., parametros = list(),
                        max_paginas = Inf, progreso = interactive()) {
  comprobar_conexion(con)
  texto_simple(recurso, "recurso")
  paginar(con, recurso, c(parametros_busqueda(list(...)),
                          parametros_busqueda(parametros)),
          max_paginas, progreso)
}

#' @rdname spanish_names
#' @export
fhir_leer <- function(con, recurso, id = NULL, version = NULL,
                      como_recursos = FALSE) {
  comprobar_conexion(con)
  if (!is.logical(como_recursos) || length(como_recursos) != 1L || is.na(como_recursos)) {
    abortar("{.arg como_recursos} debe ser TRUE o FALSE.", class = "fhirviews_error")
  }
  ruta <- ruta_recurso(ruta_propia(con, recurso), id)
  if (!is.null(version)) ruta <- paste0(ruta, "/_history/", texto_id(version))
  res <- peticion_json(con, "GET", ruta)
  if (como_recursos) return(fhir_recursos(nueva_respuesta(res)))
  res$datos
}

#' @rdname spanish_names
#' @export
fhir_everything <- function(con, recurso = "Patient", id, parametros = list(),
                            max_paginas = Inf, progreso = interactive()) {
  comprobar_conexion(con)
  ruta <- paste0(ruta_recurso(ruta_propia(con, recurso), id), "/$everything")
  paginar(con, ruta, parametros_busqueda(parametros), max_paginas, progreso)
}

#' @rdname spanish_names
#' @export
fhir_crear <- function(con, recurso, si_no_existe = NULL) {
  comprobar_conexion(con)
  condicion <- consulta_condicional(si_no_existe)
  datos <- leer_recurso(recurso)
  if (identical(datos$tipo, "Bundle") &&
      isTRUE(datos$tipo_bundle %in% c("transaction", "batch"))) {
    # Las transacciones se procesan en la base, no en [base]/Bundle (que
    # guardaría el Bundle como un recurso más)
    if (!is.null(condicion)) {
      abortar(c(
        "{.arg si_no_existe} no se admite con un Bundle {.val {datos$tipo_bundle}}.",
        "i" = "Pon la condici\u00f3n de cada entrada en
               {.field entry[].request.ifNoneExist}."
      ), class = "fhirviews_error")
    }
    return(peticion_json(con, "POST", "", cuerpo = datos$json)$datos)
  }
  cabeceras <- list(Prefer = "return=representation")
  if (is.null(condicion)) {
    res <- peticion_json(con, "POST", datos$tipo, cuerpo = datos$json,
                         cabeceras = cabeceras)
    return(representacion(con, res))
  }
  cabeceras[["If-None-Exist"]] <- condicion
  res <- tryCatch(
    peticion_json(con, "POST", datos$tipo, cuerpo = datos$json,
                  cabeceras = cabeceras),
    fhirviews_error_http_412 = function(e) {
      error_escritura(e, "fhirviews_error_condicion", tr(c(
        "No se cre\u00f3 el recurso: la condici\u00f3n de {.arg si_no_existe} no
         identifica uno solo.",
        "i" = "Varios recursos del servidor coinciden con la b\u00fasqueda. Usa una
               m\u00e1s precisa, por ejemplo por {.field identifier}."
      )))
    }
  )
  creado <- representacion(con, res)
  # 201: creado; 200: ya había uno que coincide y el servidor no hizo nada
  if (is.list(creado)) attr(creado, "creado") <- res$estado == 201L
  creado
}

#' @rdname spanish_names
#' @export
fhir_actualizar <- function(con, recurso, version = NULL) {
  comprobar_conexion(con)
  datos <- leer_recurso(recurso)
  if (is.null(datos$id)) {
    abortar(c(
      "El recurso no tiene {.field id}: no se sabe cu\u00e1l actualizar.",
      "i" = "Para un recurso nuevo usa {.fn fhir_crear}."
    ), class = "fhirviews_error")
  }
  ruta <- ruta_recurso(datos$tipo, datos$id)
  version <- version_esperada(version, datos$version)
  res <- con_if_match(version, function(cabeceras) {
    peticion_json(con, "PUT", ruta,
                  cuerpo = datos$json, cabeceras = cabeceras)
  })
  representacion(con, res)
}

#' @rdname spanish_names
#' @export
fhir_borrar <- function(con, recurso, id = NULL) {
  comprobar_conexion(con)
  if (is.list(recurso)) {
    if (is.null(recurso[["id"]])) {
      abortar("El recurso no tiene {.field id}: no se sabe cu\u00e1l borrar.",
              class = "fhirviews_error")
    }
    ruta <- ruta_recurso(recurso$resourceType, recurso[["id"]])
  } else {
    ruta <- ruta_recurso(ruta_propia(con, recurso), id)
  }
  peticion_json(con, "DELETE", ruta)
  invisible(TRUE)
}

#' @rdname spanish_names
#' @export
fhir_validar <- function(con, recurso, perfil = NULL) {
  comprobar_conexion(con)
  datos <- leer_recurso(recurso)
  parametros <- if (!is.null(perfil)) list(profile = perfil) else list()
  res <- peticion_json(con, "POST", paste0(datos$tipo, "/$validate"),
                       reintentar = c(429L, 503L),
                       cuerpo = datos$json, parametros = parametros,
                       permitir = c(400L, 412L, 422L))
  oo <- res$datos
  completo <- is.list(oo) && identical(oo$resourceType, "OperationOutcome") &&
    is.list(oo$issue) && length(oo$issue) > 0L &&
    all(vapply(oo$issue, function(i) {
      is.list(i) && es_texto(i$severity) &&
        i$severity %in% c("fatal", "error", "warning", "information") &&
        es_texto(i$code) && nzchar(i$code)
    }, logical(1)))
  tabla <- tabla_outcome(if (completo) oo else NULL)
  attr(tabla, "estado") <- res$estado
  attr(tabla, "valido") <- if (res$estado >= 400L || !completo) NA else
    !any(tabla$severidad %in% c("error", "fatal"))
  class(tabla) <- c("fhir_validacion", "data.frame")
  tabla
}

#' @export
print.fhir_validacion <- function(x, ...) {
  imprimir_validacion(x, attr(x, "valido"), x$severidad,
                      c("severidad", "codigo", "ubicacion", "mensaje"))
}

imprimir_validacion <- function(x, valido, severidad, columnas) {
  errores <- sum(severidad %in% c("error", "fatal"))
  avisos <- sum(severidad %in% "warning")
  plural <- function(n, s, p) paste(n, tr(if (n == 1L) s else p))
  if (is.na(valido)) {
    cat(tr("No se pudo determinar la validez del recurso.\n"))
  } else if (isTRUE(valido)) {
    cat(tr("V\u00e1lido ("), plural(avisos, "advertencia", "advertencias"),
        ").\n", sep = "")
  } else {
    cat(tr("No v\u00e1lido: "), plural(errores, "error", "errores"), tr(" y "),
        plural(avisos, "advertencia", "advertencias"), ".\n", sep = "")
  }
  if (nrow(x) > 0L) {
    print(as.data.frame(unclass(x), stringsAsFactors = FALSE)[, columnas],
          right = FALSE)
  }
  invisible(x)
}

#' @rdname spanish_names
#' @export
fhir_capacidades <- function(con) {
  comprobar_conexion(con)
  cs <- peticion_json(con, "GET", "metadata")$datos
  recursos <- unlist(lapply(cs$rest, function(r) r$resource), recursive = FALSE)
  tabla <- data.frame(
    recurso = vapply(recursos, function(r) as.character(r$type %||% NA),
                     character(1)),
    interacciones = vapply(recursos, function(r) {
      paste(vapply(r$interaction, function(i) as.character(i$code),
                   character(1)), collapse = ", ")
    }, character(1)),
    parametros_busqueda = vapply(recursos, function(r) {
      paste(vapply(r$searchParam, function(p) as.character(p$name),
                   character(1)), collapse = ", ")
    }, character(1)),
    stringsAsFactors = FALSE
  )
  attr(tabla, "capability") <- cs
  tabla
}

# --- Internas ----------------------------------------------------------------

# Vuelve a lanzar un error HTTP con una explicación y una clase propias, sin
# perder las clases, el estado ni el OperationOutcome originales
error_escritura <- function(e, clase, mensaje) {
  abortar(
    mensaje, parent = e, estado = e$estado, outcome = e$outcome, call = NULL,
    class = c(clase, setdiff(class(e), c("rlang_error", "error", "condition"))),
    .envir = parent.frame()
  )
}

# Envía una escritura pidiendo la representación y, si hay `version`, con
# If-Match; un conflicto se convierte en fhirviews_error_version
con_if_match <- function(version, enviar) {
  cabeceras <- list(Prefer = "return=representation")
  if (is.null(version)) {
    return(enviar(cabeceras))
  }
  cabeceras[["If-Match"]] <- paste0("W/\"", version, "\"")
  conflicto <- function(e) {
    error_escritura(e, "fhirviews_error_version", tr(c(
      "No se actualiz\u00f3 el recurso: el servidor inform\u00f3 un conflicto al
       esperar la versi\u00f3n {.val {version}}.",
      "i" = "Lo m\u00e1s probable es que otra persona o sistema lo cambiara desde que
             lo le\u00edste. Vuelve a leerlo con {.fn fhir_leer}, aplica tus cambios y env\u00edalo de nuevo."
    )))
  }
  tryCatch(enviar(cabeceras), fhirviews_error_http_409 = conflicto,
           fhirviews_error_http_412 = conflicto)
}

# Versión para If-Match: NULL (no comprobar), TRUE (la del recurso) o un valor
version_esperada <- function(version, del_recurso) {
  if (is.null(version)) {
    return(NULL)
  }
  if (isTRUE(version)) {
    if (is.null(del_recurso)) {
      abortar(c(
        "El recurso no tiene {.field meta.versionId}.",
        "i" = "L\u00e9elo con {.fn fhir_leer} o indica la versi\u00f3n en
               {.arg version}."
      ), class = "fhirviews_error", call = rlang::caller_env())
    }
    version <- del_recurso
  }
  valida <- (is.character(version) || is.numeric(version)) &&
    length(version) == 1L && !is.na(version)
  numero <- version
  if (valida) version <- texto_parametro(version)
  if (valida && is.numeric(numero)) {
    valida <- is.finite(numero) && numero >= 0 && numero == floor(numero)
  }
  if (!valida || !grepl("\\A[A-Za-z0-9.-]{1,64}\\z", version, perl = TRUE)) {
    abortar(c(
      "{.arg version} debe ser {.code TRUE} o un {.field versionId}.",
      "i" = "Por ejemplo {.code \"3\"}, sin {.code W/} ni comillas."
    ), class = "fhirviews_error", call = rlang::caller_env())
  }
  version
}

# Consulta de If-None-Exist. Una condición vacía o mal formada crearía el
# recurso sin comprobar nada, así que se rechaza; el mensaje no repite el
# valor, que suele ser un documento de identidad.
parametros_presentacion <- c(
  "_count", "_sort", "_include", "_revinclude", "_elements", "_summary",
  "_total", "_format", "_pretty", "_offset", "_contained", "_containedType"
)
sin_criterio <- "Ning\u00fan par\u00e1metro identifica al recurso, por ejemplo {.field identifier}."


consulta_condicional <- function(x) {
  if (is.null(x)) {
    return(NULL)
  }
  fallo <- function(detalle) {
    abortar(c(
      "{.arg si_no_existe} no es una b\u00fasqueda v\u00e1lida.",
      "x" = detalle,
      "i" = "Por ejemplo:
             {.code list(identifier = \"http://ejemplo.org/cedula|123\")}."
    ), class = "fhirviews_error", call = NULL)
  }
  if (is.list(x)) {
    if (length(x) == 0L) fallo(tr("La lista est\u00e1 vac\u00eda."))
    if (anyNA(names(x))) fallo(tr("Hay par\u00e1metros sin nombre."))
    p <- parametros_busqueda(x)
    if (!all(vapply(p, function(v) {
      length(v) > 0L && !anyNA(v) && all(nzchar(trimws(v)))
    }, logical(1)))) {
      fallo(tr("Hay par\u00e1metros sin valor."))
    }
    if (all(names(p) %in% parametros_presentacion)) fallo(tr(sin_criterio))
    return(sub("^\\?", "", agregar_consulta("", p)))
  }
  if (!is.character(x) || length(x) != 1L || is.na(x)) {
    fallo(tr("Debe ser una lista con nombre o un texto."))
  }
  x <- sub("^\\?", "", x)
  if (!grepl("\\A(?:[!$&-~]|%[0-9A-Fa-f]{2})+\\z", x, perl = TRUE)) {
    fallo(tr("El texto debe estar codificado para URL; usa una lista para que se
           codifique solo."))
  }
  if (!all(grepl("^[^=?]+=[^?]+$", strsplit(x, "&", fixed = TRUE)[[1]]))) {
    fallo(tr("Se espera {.code par\u00e1metro=valor}, sin el tipo de recurso."))
  }
  if (all(sub("=.*$", "", strsplit(x, "&", fixed = TRUE)[[1]]) %in%
            parametros_presentacion)) {
    fallo(tr(sin_criterio))
  }
  x
}

comprobar_conexion <- function(con) {
  if (!inherits(con, "fhir_conexion")) {
    abortar(c(
      "{.arg con} debe ser una conexi\u00f3n creada con {.fn fhir_conectar}.",
      "x" = "Se recibi\u00f3 un objeto de clase {.cls {class(con)}}."
    ), class = "fhirviews_error", call = rlang::caller_env())
  }
}

url_completa <- function(con, ruta) {
  if (grepl("^https?://", ruta)) {
    return(ruta)
  }
  if (startsWith(ruta, "//")) {
    return(paste0(sub(":.*$", "", con$url), ":", ruta))
  }
  if (startsWith(ruta, "/")) {
    return(paste0(sub("^(https?://[^/?#]+).*$", "\\1", con$url), ruta))
  }
  if (startsWith(ruta, "?") || startsWith(ruta, "#")) {
    return(paste0(con$url, ruta))
  }
  if (!nzchar(ruta)) con$url else paste0(con$url, "/", ruta)
}

# El token solo se envía a la base del servidor o a rutas bajo ella
# (o, con `por_origen`, a cualquier ruta del mismo esquema, host y puerto: la
# dirección de estado de $export puede estar fuera de la base)
mismo_servidor <- function(con, url, por_origen = FALSE) {
  if (por_origen && identical(origen_url(url), origen_url(con$url))) {
    return(TRUE)
  }
  identical(url, con$url) || startsWith(url, paste0(con$url, "/")) ||
    startsWith(url, paste0(con$url, "?"))
}

agente <- function() {
  paste0("fhirviews/", utils::packageVersion("fhirviews"),
         " (https://github.com/f-slg/fhirviews)")
}

# Envía la petición y devuelve estado, cabeceras, datos (lista) y texto. Si
# el servidor responde con error (y el código no está en `permitir`), lanza
# un error con el OperationOutcome.
# Un 429 rechaza la petición sin procesarla. Un 503 puede llegar de un
# intermediario cuando el servidor ya la procesó: repetir un POST crearía el
# recurso dos veces, y repetir un parche lo aplicaría otra vez.
estados_reintento <- function(metodo) {
  if (metodo %in% c("GET", "HEAD", "PUT", "DELETE")) c(429L, 503L) else 429L
}

peticion_json <- function(con, metodo, ruta, cuerpo = NULL,
                          parametros = list(), cabeceras = list(),
                          permitir = integer(), por_origen = FALSE,
                          tipo_cuerpo = "application/fhir+json; charset=utf-8",
                          reintentar = estados_reintento(metodo)) {
  url <- url_completa(con, ruta)
  # El token solo se envía al servidor de la conexión, no a otras URL
  oauth <- !is.null(con$auth) && is.null(con$token) &&
    mismo_servidor(con, url, por_origen)
  resp <- enviar_peticion(con, metodo, url, cuerpo, parametros, cabeceras,
                          oauth = oauth, por_origen = por_origen,
                          tipo_cuerpo = tipo_cuerpo,
                          reintentar = reintentar)
  # Token rechazado (revocado o caducado antes de tiempo): se pide otro y se
  # reintenta una vez
  if (oauth && httr2::resp_status(resp) == 401L) {
    resp <- enviar_peticion(con, metodo, url, cuerpo, parametros, cabeceras,
                            oauth = oauth, renovar = TRUE,
                            por_origen = por_origen,
                            tipo_cuerpo = tipo_cuerpo,
                            reintentar = reintentar)
  }

  estado <- httr2::resp_status(resp)
  texto <- if (httr2::resp_has_body(resp)) {
    httr2::resp_body_string(resp, encoding = "UTF-8")
  } else {
    ""
  }
  datos <- NULL
  if (nzchar(trimws(texto))) {
    datos <- tryCatch(jsonlite::parse_json(texto, simplifyVector = FALSE),
                      error = function(e) NULL)
  }
  if (estado >= 400L && !estado %in% permitir) {
    error_http(metodo, url, estado, httr2::resp_status_desc(resp), datos,
               texto)
  }
  if (estado < 400L && nzchar(trimws(texto)) && is.null(datos)) {
    abortar(c(
      "La respuesta del servidor no es JSON.",
      "x" = "{metodo} {url_mensaje(url)}",
      "i" = if (isTRUE(package_option("show_details", "mostrar_detalles")))
        "Comienza con: {.val {substr(texto, 1, 80)}}" else
        "El contenido del servidor se omite para proteger datos sensibles."
    ), class = "fhirviews_error", call = NULL)
  }
  list(estado = estado, cabeceras = httr2::resp_headers(resp), datos = datos,
       texto = texto)
}

# Agrega los parametros de busqueda a la URL sin reconstruirla. Con
# httr2::req_url_query() la URL pasa por curl::curl_modify_url(), que con
# algunas versiones de libcurl codifica el `$` de las operaciones como `%24`
# (por ejemplo `ValueSet/%24expand`), y muchos servidores responden 404.
# Cada elemento de un vector se envia como un parametro repetido.
agregar_consulta <- function(url, parametros) {
  parametros <- parametros[!vapply(parametros, is.null, logical(1))]
  if (length(parametros) == 0L) {
    return(url)
  }
  pares <- unlist(Map(function(nombre, valor) {
    paste0(codificar(nombre), "=", codificar(texto_parametro(valor)))
  }, names(parametros), parametros), use.names = FALSE)
  paste0(url, if (grepl("?", url, fixed = TRUE)) "&" else "?",
         paste(pares, collapse = "&"))
}

codificar <- function(x) {
  vapply(enc2utf8(x), utils::URLencode, "", reserved = TRUE, USE.NAMES = FALSE)
}

enviar_peticion <- function(con, metodo, url, cuerpo, parametros, cabeceras,
                            oauth = FALSE, renovar = FALSE,
                            por_origen = FALSE,
                            tipo_cuerpo = "application/fhir+json; charset=utf-8",
                            reintentar = estados_reintento(metodo)) {
  if (length(parametros) > 0L) {
    url <- agregar_consulta(url, parametros)
  }
  req <- httr2::request(url)
  req <- httr2::req_method(req, metodo)
  req <- httr2::req_user_agent(req, agente())
  cabeceras_con <- if (mismo_servidor(con, url, por_origen)) con$cabeceras else
    list()
  req <- httr2::req_headers(req, Accept = "application/fhir+json",
                            !!!cabeceras_con, !!!cabeceras)
  if (oauth) {
    req <- httr2::req_auth_bearer_token(req, token_acceso(con, renovar))
  } else if (!is.null(con$token) &&
             mismo_servidor(con, url, por_origen)) {
    req <- httr2::req_auth_bearer_token(req, con$token)
  }
  if (!is.null(cuerpo)) {
    req <- httr2::req_body_raw(req, enc2utf8(cuerpo),
                               type = tipo_cuerpo)
  }
  req <- httr2::req_timeout(req, con$tiempo)
  req <- httr2::req_retry(req, max_tries = 3L, is_transient = function(resp) {
    httr2::resp_status(resp) %in% reintentar
  })
  req <- httr2::req_error(req, is_error = function(resp) FALSE)

  tryCatch(httr2::req_perform(req), error = function(e) {
    abortar(c(
      "No se pudo conectar con el servidor FHIR.",
      "x" = "{metodo} {url_mensaje(url)}",
      "i" = "{limpiar_mensaje(conditionMessage(e))}"
    ), class = c("fhirviews_error_conexion", "fhirviews_error"), call = NULL)
  })
}

error_http <- function(metodo, url, estado, descripcion, datos, texto) {
  problemas <- character()
  if (is.list(datos) && identical(datos$resourceType, "OperationOutcome")) {
    tabla <- tabla_outcome(datos)
    problemas <- sprintf("[%s] %s%s", tabla$severidad, tabla$mensaje,
                         ifelse(is.na(tabla$ubicacion), "",
                                paste0(" (", tabla$ubicacion, ")")))
  } else if (nzchar(trimws(texto))) {
    problemas <- substr(gsub("\\s+", " ", texto), 1, 200)
  }
  if (!isTRUE(package_option("show_details", "mostrar_detalles"))) problemas <- character()
  problemas <- escapar_cli(utils::head(problemas, 10L))
  abortar(c(
    "El servidor respondi\u00f3 {estado} {descripcion %||% ''}.",
    "x" = "{metodo} {url_mensaje(url)}",
    stats::setNames(problemas, rep("*", length(problemas))),
    if (estado %in% c(405L, 501L)) c("i" = tr(
      "Es posible que el servidor no admita esta operaci\u00f3n; consulta {.fn fhir_capacidades}."))
  ), class = c(paste0("fhirviews_error_http_", estado),
               "fhirviews_error_http", "fhirviews_error"),
  estado = estado, outcome = datos, call = NULL)
}

# URL para los mensajes de error, sin los valores de la consulta que pueden
# ser datos de pacientes (nombres, documentos de identidad) o credenciales
# (firmas de URL de descarga). Se conservan los parámetros de control, como
# `_count`. Con options(fhirviews.mostrar_consulta = TRUE) se muestra entera.
url_mensaje <- function(url) {
  if (isTRUE(package_option("show_query", "mostrar_consulta")) ||
      !grepl("?", url, fixed = TRUE)) {
    return(url)
  }
  base <- sub("\\?.*$", "", url)
  consulta <- sub("^[^?]*\\?", "", url)
  pares <- strsplit(consulta, "&", fixed = TRUE)[[1]]
  pares <- vapply(pares, function(par) {
    nombre <- sub("=.*$", "", par)
    if (!grepl("=", par, fixed = TRUE) ||
        utils::URLdecode(nombre) %in% parametros_visibles) {
      par
    } else {
      paste0(nombre, "=***")
    }
  }, character(1), USE.NAMES = FALSE)
  paste0(base, "?", paste(pares, collapse = "&"))
}

parametros_visibles <- c(
  "_count", "_sort", "_include", "_revinclude", "_summary", "_elements",
  "_total", "_format", "_type", "_since", "_outputFormat", "_pretty",
  "_getpages", "_getpagesoffset", "_bundletype", "_offset", "url", "system",
  "version", "offset", "count", "property", "profile"
)

escapar_cli <- function(x) {
  gsub("\\}", "}}", gsub("\\{", "{{", x))
}

tabla_outcome <- function(oo) {
  problemas <- oo$issue
  texto <- function(x) if (is.null(x)) NA_character_ else
    paste(unlist(x), collapse = "; ")
  data.frame(
    severidad = vapply(problemas, function(i) texto(i$severity), character(1)),
    codigo = vapply(problemas, function(i) texto(i$code), character(1)),
    mensaje = vapply(problemas, function(i) {
      texto(i$diagnostics %||% i$details$text %||% i$details$coding[[1]]$display)
    }, character(1)),
    ubicacion = vapply(problemas, function(i) {
      texto(i$expression %||% i$location)
    }, character(1)),
    stringsAsFactors = FALSE
  )
}

# Convierte los parámetros de búsqueda en texto
parametros_busqueda <- function(x) {
  if (length(x) == 0L) {
    return(list())
  }
  if (is.null(names(x)) || any(!nzchar(names(x)))) {
    abortar(c(
      "Los par\u00e1metros de b\u00fasqueda deben tener nombre.",
      "i" = "Por ejemplo: {.code family = \"Paredes\"}."
    ), class = "fhirviews_error", call = NULL)
  }
  lapply(x, texto_parametro)
}

# Valor de un parámetro de la URL como texto: fechas en ISO 8601, lógicos en
# minúsculas y números sin notación científica (as.character(1e5) da
# "1e+05"). Cada elemento se convierte por separado para que format() no
# iguale el ancho ni los decimales de todo el vector.
texto_parametro <- function(v) {
  if (inherits(v, "Date")) {
    return(format(v, "%Y-%m-%d"))
  }
  if (inherits(v, "POSIXt")) {
    return(format(as.POSIXct(v), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"))
  }
  if (is.logical(v)) {
    return(tolower(as.character(v)))
  }
  if (is.numeric(v)) {
    return(vapply(v, function(n) {
      format(n, scientific = FALSE, trim = TRUE, digits = 15)
    }, character(1)))
  }
  as.character(v)
}

# Con `con_entradas`, el atributo `entradas` guarda las entradas completas de
# los Bundles, incluidas las que no traen recurso (borrados del historial)
paginar <- function(con, ruta, parametros, max_paginas, progreso,
                    con_entradas = FALSE) {
  # Páginas en listas que se unen al final: con c() en cada vuelta el costo
  # crece con el cuadrado del número de páginas
  textos <- list()
  paginas <- list()
  entradas <- list()
  sobran <- list()
  n_recursos <- 0L
  total <- NULL
  siguiente <- NULL
  visitadas <- new.env(hash = TRUE, parent = emptyenv())
  pagina <- 0L
  if (progreso) {
    cli::cli_progress_bar(format = paste(
      tr("{cli::pb_spin} Descargando p\u00e1gina {pagina}"),
      tr("({n_recursos} recursos)")
    ), clear = TRUE)
  }
  repeat {
    pagina <- pagina + 1L
    res <- if (is.null(siguiente)) {
      peticion_json(con, "GET", ruta, parametros = parametros)
    } else {
      peticion_json(con, "GET", siguiente)
    }
    bundle <- res$datos
    if (!identical(bundle$resourceType, "Bundle")) {
      abortar(c(
        "El servidor no devolvi\u00f3 un Bundle.",
        "x" = "Devolvi\u00f3 {.val {bundle$resourceType %||% 'nada'}}."
      ), class = "fhirviews_error", call = NULL)
    }
    if (pagina == 1L) total <- bundle$total
    textos[[pagina]] <- res$texto
    paginas[[pagina]] <- recursos_desde_lista(bundle)
    sobran[[pagina]] <- entradas_ajenas(bundle$entry, con_entradas)
    if (con_entradas) entradas[[pagina]] <- bundle$entry %||% list()
    n_recursos <- n_recursos + length(paginas[[pagina]])
    if (progreso) cli::cli_progress_update()
    if (!is.null(siguiente)) assign(siguiente, TRUE, envir = visitadas)
    siguiente <- enlace_siguiente(bundle, con)
    if (!is.null(siguiente) &&
        exists(siguiente, envir = visitadas, inherits = FALSE)) {
      advertir(c(
        "El servidor repiti\u00f3 un enlace {.field next} ya visitado; se
         detiene la paginaci\u00f3n para no entrar en un bucle.",
        "i" = "Se reunieron {n_recursos} recurso{?s} en {pagina}
               p\u00e1gina{?s}."
      ), class = "fhirviews_aviso")
      break
    }
    if (is.null(siguiente) || pagina >= max_paginas) break
  }
  if (progreso) cli::cli_progress_done()
  r <- nuevo_fhir_recursos(unlist(paginas, recursive = FALSE),
                           fuente = unlist(textos))
  sobran <- unlist(sobran)
  if (any(sobran)) {
    avisar_busqueda(unclass(r)[sobran])
    r <- r[!sobran]
  }
  attr(r, "total") <- total
  if (con_entradas) {
    attr(r, "entradas") <- unlist(entradas, recursive = FALSE)
  }
  r
}

# Recursos de un Bundle que no son resultados: los avisos del servidor
# (search.mode "outcome") y, en un historial, lo que acompana a un borrado
entradas_ajenas <- function(entradas, historial) {
  entradas <- Filter(function(e) !is.null(campo_lista(e, "resource")), entradas)
  vapply(entradas, function(e) {
    identical(campo_lista(e, "search", "mode"), "outcome") ||
      (historial && identical(campo_lista(e, "request", "method"), "DELETE"))
  }, logical(1))
}

# Un aviso puede decir, por ejemplo, que se ignoro un parametro de la busqueda.
# Los que son solo informativos no cambian el resultado.
avisar_busqueda <- function(recursos) {
  mensajes <- unlist(lapply(recursos, function(x) {
    if (!identical(x[["resourceType"]], "OperationOutcome")) return(NULL)
    tabla <- tabla_outcome(x)
    tabla$mensaje[!tabla$severidad %in% "information" & !is.na(tabla$mensaje)]
  }))
  if (!length(mensajes)) return(invisible())
  if (!isTRUE(package_option("show_details", "mostrar_detalles"))) mensajes <- character()
  mensajes <- escapar_cli(utils::head(unique(mensajes), 5L))
  advertir(c("El servidor respondi\u00f3 a la b\u00fasqueda con avisos: puede haber ignorado alg\u00fan par\u00e1metro.",
             stats::setNames(mensajes, rep("*", length(mensajes)))),
           class = "fhirviews_aviso")
}

enlace_siguiente <- function(bundle, con) {
  for (l in bundle$link) {
    if (identical(l$relation, "next") && es_texto(l$url)) {
      return(url_completa(con, l$url))
    }
  }
  NULL
}

# Muchos servidores dan direcciones completas, por ejemplo en `Location`. Sin la
# base quedan como "Patient/123"; las de otro servidor se rechazan.
ruta_propia <- function(con, x) {
  if (!es_texto(x) || !grepl("^https?://", x)) {
    return(x)
  }
  if (!startsWith(x, paste0(con$url, "/"))) {
    abortar(c(
      "La direcci\u00f3n no pertenece al servidor de la conexi\u00f3n.",
      "i" = "Usa una direcci\u00f3n que empiece por {.url {con$url}}, o {.val Patient/123}."
    ), class = "fhirviews_error", call = NULL)
  }
  substring(x, nchar(con$url) + 2L)
}

ruta_recurso <- function(recurso, id = NULL) {
  texto_simple(recurso, "recurso")
  if (is.null(id)) {
    if (!grepl("^[A-Za-z]+/[^/]+", recurso)) {
      abortar(c(
        "Falta el id del recurso.",
        "i" = "Usa {.code fhir_leer(con, \"Patient\", \"123\")} o
               {.code fhir_leer(con, \"Patient/123\")}."
      ), class = "fhirviews_error", call = NULL)
    }
    partes <- strsplit(recurso, "/", fixed = TRUE)[[1]]
    return(paste(c(partes[1], vapply(partes[-1], texto_id, character(1))),
                 collapse = "/"))
  }
  paste0(texto_tipo(recurso), "/", texto_id(id))
}

# Un id forma parte de la dirección: con otros caracteres, como "/" o "?", la
# petición podría llegar a otro recurso. El mensaje no repite el valor.
texto_id <- function(id) {
  # Por encima de 2^53 un número ya no distingue un id del siguiente
  if (is.numeric(id) && length(id) == 1L && !is.na(id) && id == floor(id) &&
      abs(id) < 2^53) {
    id <- texto_parametro(id)
  }
  if (!es_texto(id) || !grepl("\\A[A-Za-z0-9._-]+\\z", id, perl = TRUE) ||
      grepl("^[.]+$", id)) {
    abortar(c(
      "El {.field id} del recurso no es v\u00e1lido.",
      "i" = "Solo puede tener letras sin tilde, n\u00fameros, guiones y puntos."
    ), class = "fhirviews_error", call = NULL)
  }
  id
}

texto_tipo <- function(tipo) {
  if (!es_texto(tipo) || !grepl("\\A[A-Za-z]+\\z", tipo, perl = TRUE)) {
    abortar("{.field resourceType} debe ser un tipo de recurso, como {.val Patient}.",
            class = "fhirviews_error", call = NULL)
  }
  tipo
}

# Recurso a enviar: lista, texto JSON o archivo -> tipo, id y JSON
leer_recurso <- function(recurso) {
  if (inherits(recurso, "fhir_recursos")) {
    # Una coleccion de un solo recurso, como el Bundle de fhir_crear_bundle(),
    # se envia con su texto original
    if (length(recurso) != 1L) {
      abortar(c(
        "Solo se puede enviar un recurso a la vez y {.arg recurso} tiene
         {length(recurso)}.",
        "i" = "Para enviar varios usa {.fn fhir_subir}."
      ), class = "fhirviews_error", call = NULL)
    }
    json <- textos_carga(recurso)
    datos <- recurso[[1L]]
  } else if (is.character(recurso) && length(recurso) == 1L) {
    if (!grepl("^\\s*[[{]", recurso) && file.exists(recurso)) {
      recurso <- paste(leer_lineas(recurso),
                       collapse = "\n")
    }
    json <- recurso
    datos <- parsear_json(json)
  } else if (is.list(recurso)) {
    datos <- unclass(recurso)
    json <- as.character(a_json(datos))
  } else {
    abortar(
      "{.arg recurso} debe ser una lista de R, texto JSON o la ruta a un archivo.",
      class = "fhirviews_error", call = NULL
    )
  }
  if (!es_texto(datos$resourceType)) {
    abortar("El recurso no tiene {.field resourceType}.",
            class = "fhirviews_error", call = NULL)
  }
  tipo_bundle <- datos$type
  list(tipo = datos$resourceType, id = datos[["id"]],
       tipo_bundle = if (is.character(tipo_bundle)) tipo_bundle,
       version = if (is.list(datos$meta)) datos$meta$versionId,
       json = json)
}

cuerpo_json <- function(cuerpo) {
  if (is.null(cuerpo)) {
    return(NULL)
  }
  if (is.character(cuerpo) && length(cuerpo) == 1L) {
    if (!grepl("^\\s*[[{]", cuerpo) && file.exists(cuerpo)) {
      return(paste(leer_lineas(cuerpo),
                   collapse = "\n"))
    }
    return(cuerpo)
  }
  as.character(a_json(unclass(cuerpo)))
}

# Recurso devuelto por el servidor tras crear o actualizar; si no vino en el
# cuerpo, se lee desde la cabecera Location.
representacion <- function(con, res) {
  if (!is.null(res$datos) && !identical(res$datos$resourceType,
                                         "OperationOutcome")) {
    return(res$datos)
  }
  ubicacion <- res$cabeceras[["location"]] %||% res$cabeceras[["content-location"]]
  if (is.null(ubicacion)) {
    return(res$datos)
  }
  ruta <- sub("/_history/.*$", "", ubicacion)
  peticion_json(con, "GET", ruta)$datos
}
