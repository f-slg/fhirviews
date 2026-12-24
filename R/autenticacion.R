#' @rdname spanish_names
#' @export
fhir_auth_cliente <- function(id, secreto, alcances = "system/*.read",
                              url_token = NULL, envio = NULL) {
  texto_simple(id, "id")
  texto_simple(secreto, "secreto")
  if (!is.null(envio)) {
    envio <- rlang::arg_match(envio, c("cabecera", "cuerpo"))
  }
  nueva_auth("cliente", id, alcances, url_token = url_token,
             secreto = secreto, envio = envio)
}

#' @rdname spanish_names
#' @export
fhir_auth_backend <- function(id, clave_privada, alcances = "system/*.read",
                              kid = NULL, contrasena = NULL,
                              url_token = NULL) {
  texto_simple(id, "id")
  if (!is.null(kid)) texto_simple(kid, "kid")
  rlang::check_installed(c("jose", "openssl"),
                         reason = tr("para firmar el JWT de SMART Backend Services."))
  clave <- leer_clave(clave_privada, contrasena)
  nueva_auth("backend", id, alcances, url_token = url_token, clave = clave,
             kid = kid)
}

#' @rdname spanish_names
#' @export
fhir_auth_interactiva <- function(id,
                                  alcances = c("openid", "fhirUser",
                                               "launch/patient",
                                               "patient/*.read"),
                                  secreto = NULL, url_autorizacion = NULL,
                                  url_token = NULL,
                                  redireccion = "http://localhost:1410/",
                                  cache_disco = FALSE) {
  texto_simple(id, "id")
  if (!is.null(secreto)) texto_simple(secreto, "secreto")
  texto_simple(redireccion, "redireccion")
  if (grepl("^http://(localhost|127\\.0\\.0\\.1)([:/]|$)", redireccion)) {
    rlang::check_installed("httpuv",
                           reason = tr("para recibir la respuesta del navegador."))
  }
  nueva_auth("interactiva", id, alcances, url_token = url_token,
             secreto = secreto, url_autorizacion = url_autorizacion,
             redireccion = redireccion, cache_disco = isTRUE(cache_disco))
}

#' @export
print.fhir_auth <- function(x, ...) {
  cat("<fhir_auth> ", etiqueta_auth(x$tipo), "\n", sep = "")
  cat(tr("  Cliente:  "), x$id, "\n", sep = "")
  cat(tr("  Alcances: "), x$alcances, "\n", sep = "")
  if (!is.null(x$secreto)) cat(tr("  Secreto:  (oculto)\n"))
  if (!is.null(x$clave)) {
    cat(tr("  Clave:    (oculta, firma "), alg_clave(x$clave), ")\n", sep = "")
  }
  if (!is.null(x$url_token)) cat("  Token:    ", x$url_token, "\n", sep = "")
  invisible(x)
}

#' @rdname spanish_names
#' @export
fhir_smart_configuracion <- function(url, tiempo = 30) {
  texto_simple(url, "url")
  url <- sub("/+$", "", url)
  cfg <- obtener_json(paste0(url, "/.well-known/smart-configuration"), tiempo)
  if (is.list(cfg) && es_texto(cfg$token_endpoint)) {
    return(list(token_endpoint = cfg$token_endpoint,
                authorization_endpoint = cfg$authorization_endpoint,
                fuente = "smart-configuration", configuracion = cfg))
  }
  cs <- obtener_json(paste0(url, "/metadata"), tiempo)
  uris <- uris_oauth(cs)
  if (es_texto(uris$token)) {
    return(list(token_endpoint = uris$token,
                authorization_endpoint = uris$authorize,
                fuente = "CapabilityStatement", configuracion = cs))
  }
  abortar(c(
    "No se encontr\u00f3 la configuraci\u00f3n SMART de {.url {url}}.",
    "x" = "No responde {.path .well-known/smart-configuration} ni declara
           {.field oauth-uris} en su {.field CapabilityStatement}.",
    "i" = "Indica las URL con el argumento {.arg url_token} (y
           {.arg url_autorizacion})."
  ), class = c("fhirviews_error_autenticacion", "fhirviews_error"))
}

# --- Internas ----------------------------------------------------------------

nueva_auth <- function(tipo, id, alcances, url_token = NULL, secreto = NULL,
                       clave = NULL, kid = NULL, envio = NULL,
                       url_autorizacion = NULL, redireccion = NULL,
                       cache_disco = FALSE) {
  if (!is.character(alcances) || length(alcances) == 0L ||
      anyNA(alcances) || !all(nzchar(alcances))) {
    abortar("{.arg alcances} debe ser un vector de texto no vac\u00edo.",
            class = "fhirviews_error", call = rlang::caller_env())
  }
  if (!is.null(url_token)) texto_simple(url_token, "url_token")
  if (!is.null(url_autorizacion)) {
    texto_simple(url_autorizacion, "url_autorizacion")
  }
  structure(
    list(tipo = tipo, id = id, alcances = paste(alcances, collapse = " "),
         url_token = url_token, url_autorizacion = url_autorizacion,
         secreto = secreto, clave = clave, kid = kid, envio = envio,
         redireccion = redireccion, cache_disco = cache_disco),
    class = "fhir_auth"
  )
}

etiqueta_auth <- function(tipo) {
  switch(tipo,
         cliente = tr("SMART client credentials (secreto)"),
         backend = "SMART Backend Services (JWT)",
         interactiva = "SMART authorization code + PKCE (standalone)")
}

leer_clave <- function(clave, contrasena = NULL) {
  if (!inherits(clave, "key")) {
    if (is.character(clave) && length(clave) == 1L && !grepl("BEGIN", clave)) {
      clave <- path.expand(clave)
      if (!file.exists(clave)) {
        abortar("No existe el archivo de clave {.file {clave}}.",
                class = "fhirviews_error", call = rlang::caller_env())
      }
    }
    args <- list(clave)
    if (!is.null(contrasena)) args$password <- contrasena
    clave <- tryCatch(do.call(openssl::read_key, args), error = function(e) {
      abortar(c(
        "No se pudo leer la clave privada.",
        "i" = "{limpiar_mensaje(conditionMessage(e))}"
      ), class = "fhirviews_error", call = NULL)
    })
  }
  alg_clave(clave)
  clave
}

# Algoritmo de firma SMART que corresponde a la clave (RS384 o ES384)
alg_clave <- function(clave) {
  if (inherits(clave, "rsa")) {
    modulo <- unclass(as.list(clave)$data$n)
    # OpenSSL puede anteponer un byte cero para indicar signo positivo.
    modulo <- modulo[cumsum(as.integer(modulo) != 0L) > 0L]
    bits <- if (length(modulo)) (length(modulo) - 1L) * 8L +
      floor(log2(as.integer(modulo[1L]))) + 1L else 0L
    if (bits < 2048L) {
      abortar("La clave RSA debe tener al menos 2048 bits.",
              class = "fhirviews_error", call = NULL)
    }
    return("RS384")
  }
  if (inherits(clave, "ecdsa") &&
      identical(as.list(clave)$data$curve, "P-384")) {
    return("ES384")
  }
  abortar(c(
    "La clave privada debe ser RSA o EC de la curva P-384.",
    "i" = "SMART Backend Services firma con RS384 o ES384."
  ), class = "fhirviews_error", call = NULL)
}

obtener_json <- function(url, tiempo) {
  req <- httr2::request(url)
  req <- httr2::req_user_agent(req, agente())
  req <- httr2::req_headers(req, Accept = "application/json, application/fhir+json")
  req <- httr2::req_timeout(req, tiempo)
  req <- httr2::req_error(req, is_error = function(resp) FALSE)
  resp <- tryCatch(httr2::req_perform(req), error = function(e) NULL)
  if (is.null(resp) || httr2::resp_status(resp) >= 400L ||
      !httr2::resp_has_body(resp)) {
    return(NULL)
  }
  tryCatch(jsonlite::parse_json(httr2::resp_body_string(resp, encoding = "UTF-8"),
                              simplifyVector = FALSE),
           error = function(e) NULL)
}

# Extensiones oauth-uris de SMART v1 en CapabilityStatement.rest.security
uris_oauth <- function(cs) {
  if (!is.list(cs)) {
    return(list())
  }
  for (r in cs$rest) {
    for (ext in r$security$extension) {
      if (identical(ext$url, paste0("http://fhir-registry.smarthealthit.org/",
                                    "StructureDefinition/oauth-uris"))) {
        uris <- list()
        for (sub in ext$extension) {
          if (es_texto(sub$url) && es_texto(sub$valueUri)) {
            uris[[sub$url]] <- sub$valueUri
          }
        }
        return(uris)
      }
    }
  }
  list()
}

es_local <- function(url) {
  grepl("^https?://(localhost|127\\.0\\.0\\.1|\\[::1\\])([:/]|$)", url)
}

avisar_http <- function(url, que) {
  if (grepl("^http://", url) && !es_local(url)) {
    advertir(c(
      "{que} se enviar\u00e1 sin cifrar: {.url {url}} usa http, no https.",
      "i" = "Usa la direcci\u00f3n https del servidor si la tiene."
    ), class = "fhirviews_aviso_seguridad", call = NULL)
  }
}

# Completa la configuración (descubrimiento SMART) y crea el cliente OAuth de
# httr2 que usará cada petición de la conexión
preparar_auth <- function(auth, base, tiempo) {
  cfg <- NULL
  if (is.null(auth$url_token) ||
      (auth$tipo == "interactiva" && is.null(auth$url_autorizacion))) {
    cfg <- fhir_smart_configuracion(base, tiempo)
  }
  url_token <- auth$url_token %||% cfg$token_endpoint
  url_autorizacion <- auth$url_autorizacion %||% cfg$authorization_endpoint
  if (auth$tipo == "interactiva" && !es_texto(url_autorizacion)) {
    abortar(c(
      "El servidor no declara un {.field authorization_endpoint}.",
      "i" = "Ind\u00edcalo con {.arg url_autorizacion}."
    ), class = c("fhirviews_error_autenticacion", "fhirviews_error"),
    call = NULL)
  }
  avisar_http(url_token, tr("Las credenciales del cliente"))

  metodo <- "body"
  parametros <- list()
  if (auth$tipo == "backend") {
    metodo <- "jwt_sig"
    # Lista y no jwt_claim(): httr2 crea en cada petición de token un JWT
    # nuevo (exp a 5 minutos y jti aleatorio)
    parametros <- list(
      claim = list(iss = auth$id, sub = auth$id, aud = url_token),
      size = 384L,
      header = if (!is.null(auth$kid)) list(kid = auth$kid) else list()
    )
  } else if (!is.null(auth$secreto)) {
    envio <- auth$envio
    if (is.null(envio)) {
      admitidos <- unlist(cfg$configuracion$token_endpoint_auth_methods_supported)
      envio <- if (!is.null(admitidos) &&
                   "client_secret_post" %in% admitidos &&
                   !"client_secret_basic" %in% admitidos) "cuerpo" else "cabecera"
    }
    metodo <- if (envio == "cuerpo") "body" else "header"
  }
  # El nombre identifica el token guardado: uno por cliente, servidor y
  # alcances
  nombre <- paste0("fhirviews-", rlang::hash(list(
    auth$tipo, auth$id, auth$secreto, url_token, base, auth$alcances)))
  cliente <- httr2::oauth_client(
    id = auth$id, token_url = url_token, secret = auth$secreto,
    key = auth$clave, auth = metodo, auth_params = parametros, name = nombre
  )
  list(tipo = auth$tipo, id = auth$id, alcances = auth$alcances,
       cliente = cliente, url_token = url_token,
       url_autorizacion = url_autorizacion, redireccion = auth$redireccion,
       cache_disco = isTRUE(auth$cache_disco))
}

# Flujo OAuth de httr2 y sus parámetros para la conexión
flujo_auth <- function(con) {
  a <- con$auth
  if (a$tipo == "interactiva") {
    list(flujo = httr2::oauth_flow_auth_code, parametros = list(
      auth_url = a$url_autorizacion, scope = a$alcances, pkce = TRUE,
      # aud: SMART pide la base del servidor FHIR en el lanzamiento standalone
      auth_params = list(aud = con$url), redirect_uri = a$redireccion
    ))
  } else {
    list(flujo = httr2::oauth_flow_client_credentials,
         parametros = list(scope = a$alcances))
  }
}

# Token de acceso vigente: httr2 lo pide la primera vez, lo guarda y lo
# renueva cuando expira (con el refresh token, si lo hay). Con `renovar`, se
# descarta el guardado y se pide otro.
token_acceso <- function(con, renovar = FALSE) {
  f <- flujo_auth(con)
  token <- tryCatch(
    httr2::oauth_token_cached(con$auth$cliente, f$flujo, f$parametros,
                              cache_disk = con$auth$cache_disco,
                              reauth = renovar),
    error = function(e) {
      abortar(c(
        "No se pudo obtener el token de acceso.",
        "x" = "{.url {con$auth$url_token}}",
        "i" = "{limpiar_mensaje(conditionMessage(e))}"
      ), class = c("fhirviews_error_autenticacion", "fhirviews_error"),
      call = NULL)
    }
  )
  token$access_token
}
