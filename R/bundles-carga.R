# Bundles y carga de recursos en un servidor
#
# Los recursos se manejan como texto JSON (uno por recurso) y el motor de
# JavaScript arma el Bundle, para conservar los decimales tal como se
# escribieron (91.50).

#' @rdname spanish_names
#' @export
fhir_crear_bundle <- function(recursos, tipo = c("transaction", "batch", "collection"),
                              metodo = c("PUT", "POST")) {
  tipo <- match.arg(tipo)
  metodo <- match.arg(metodo)
  textos <- textos_carga(recursos_carga(recursos))
  if (tipo == "collection") {
    metodo <- NULL
  }
  grafo <- grafo_carga(textos, metodo)
  if (tipo == "batch") comprobar_batch_post(grafo, metodo)
  json <- armar_bundle(textos, tipo, metodo)
  # Alineada: el Bundle es un solo recurso y no se separa en sus entradas
  nuevo_fhir_recursos(list(parsear_json(json)), fuente = json, alineada = TRUE)
}

#' @rdname spanish_names
#' @export
fhir_subir <- function(con, recursos, tamano_lote = 100L,
                       tipo = c("batch", "transaction"),
                       metodo = c("PUT", "POST"), progreso = interactive()) {
  comprobar_conexion(con)
  tipo <- match.arg(tipo)
  metodo <- match.arg(metodo)
  if (!is.numeric(tamano_lote) || length(tamano_lote) != 1L ||
      !is.finite(tamano_lote) || tamano_lote < 1 ||
      tamano_lote != floor(tamano_lote)) {
    abortar("{.arg tamano_lote} debe ser un entero positivo.",
            class = "fhirviews_error")
  }
  textos <- textos_carga(recursos_carga(recursos))
  n <- length(textos)
  grafo <- grafo_carga(textos, metodo)
  tabla <- data.frame(
    tipo = as.character(grafo$tipo), id = as.character(grafo$id),
    estado = rep(NA_integer_, n), ubicacion = rep(NA_character_, n),
    ok = rep(FALSE, n), mensaje = rep(NA_character_, n),
    stringsAsFactors = FALSE
  )
  if (n == 0L) {
    return(tabla)
  }
  lotes <- partir_carga(grafo, tamano_lote, tipo, metodo)
  if (progreso) {
    barra <- cli::cli_progress_bar(tr("Enviando recursos"), total = n)
    on.exit(cli::cli_progress_done(id = barra), add = TRUE)
  }
  for (k in seq_along(lotes)) {
    filas <- lotes[[k]]
    res <- enviar_carga(con, textos[filas], tipo, metodo)
    # Sin ninguna respuesta útil todavía no hay nada que informar por recurso
    if (!is.null(res$detener) && k == 1L) {
      rlang::cnd_signal(res$detener)
    }
    tabla[filas, c("estado", "ubicacion", "ok", "mensaje")] <- res$tabla
    if (progreso) cli::cli_progress_update(inc = length(filas), id = barra)
    if (!is.null(res$detener)) {
      resto <- unlist(lotes[-seq_len(k)])
      tabla$mensaje[resto] <- tr("No se envi\u00f3: la carga se detuvo antes.")
      break
    }
  }
  malos <- sum(!tabla$ok)
  if (malos > 0L) {
    advertir(c(
      "El servidor no confirm\u00f3 {malos} de {n} recursos.",
      "i" = "Revisa las filas con {.field ok} igual a {.code FALSE}."
    ), class = "fhirviews_aviso")
  }
  tabla
}

# --- Internas ----------------------------------------------------------------

# Como fhir_recursos(), y además separa los Bundles de fhir_crear_bundle(), que
# cuentan como un solo recurso. Un Bundle guardado como recurso (con id, o de
# otro tipo, como `document`) queda entero.
recursos_carga <- function(x) {
  x <- fhir_recursos(x)
  separar <- vapply(x, function(r) {
    is.list(r) && identical(r[["resourceType"]], "Bundle") && is.null(r[["id"]]) &&
      isTRUE(r[["type"]] %in% c("transaction", "batch", "collection"))
  }, logical(1))
  if (!any(separar)) {
    return(x)
  }
  textos <- textos_carga(x)
  partes <- lapply(seq_along(x), function(i) {
    if (!separar[[i]]) {
      return(nuevo_fhir_recursos(unclass(sin_fuente(x))[i], fuente = textos[[i]],
                                 alineada = TRUE))
    }
    p <- recursos_desde_texto(textos[[i]])
    p[seq_along(p)]
  })
  do.call(c.fhir_recursos, partes)
}

# Texto JSON de cada recurso, con sus decimales originales si se conocen
textos_carga <- function(x) {
  if (length(x) == 0L) {
    return(character())
  }
  fuente_por_recurso(x) %||%
    motor_actual()$serializar_recursos(unclass(sin_fuente(x)))
}

# Tipo, id y referencias de cada recurso (ver grafoCarga() en fhirviews.js),
# con las comprobaciones que no dependen del servidor. Los mensajes dan la
# posición y no el id, que puede identificar a una persona.
grafo_carga <- function(textos, metodo = NULL) {
  if (length(textos) == 0L) {
    return(list())
  }
  g <- motor_actual()$grafo_carga(textos)
  mal <- which(is.na(g$tipo) | !grepl("^[A-Za-z]+$", g$tipo))
  if (length(mal) > 0L) {
    abortar(c(
      "Hay elementos sin un {.field resourceType} v\u00e1lido.",
      "x" = "Posici\u00f3n: {mal}."
    ), class = "fhirviews_error", call = NULL)
  }
  if (is.null(metodo)) {
    return(g)
  }
  if (metodo == "PUT") {
    mal <- which(is.na(g$id) | !grepl("^[A-Za-z0-9.-]{1,64}$", g$id))
    if (length(mal) > 0L) {
      abortar(c(
        "Con {.code PUT} cada recurso necesita un {.field id} v\u00e1lido.",
        "x" = "Posici\u00f3n: {mal}.",
        "i" = "Agrega el {.field id} o usa {.code metodo = \"POST\"} para que lo
               asigne el servidor."
      ), class = "fhirviews_error", call = NULL)
    }
    claves <- paste0(g$tipo, "/", g$id)
    mal <- which(claves %in% claves[duplicated(claves)])
    if (length(mal) > 0L) {
      abortar(c(
        "Hay recursos con el mismo tipo e {.field id}.",
        "x" = "Posici\u00f3n: {mal}."
      ), class = "fhirviews_error", call = NULL)
    }
  } else if (any(g$ambiguo)) {
    mal <- which(g$ambiguo)
    abortar(c(
      "Hay referencias a un {.field id} que tienen varios recursos.",
      "x" = "Posici\u00f3n de los recursos que las contienen: {mal}."
    ), class = "fhirviews_error", call = NULL)
  }
  mal <- which(g$urn)
  if (length(mal) > 0L) {
    abortar(c(
      "Hay referencias {.code urn:uuid} o {.code urn:oid}, que solo valen dentro
       del Bundle del que salieron los recursos.",
      "x" = "Posici\u00f3n: {mal}.",
      "i" = "Para enviar un Bundle tal como est\u00e1 usa {.fn fhir_crear}."
    ), class = "fhirviews_error", call = NULL)
  }
  g
}

# R4: en un batch, una referencia a otro recurso que se crea en el mismo batch
# no es conforme, y con POST el id nuevo no se conoce
comprobar_batch_post <- function(grafo, metodo) {
  if (!identical(metodo, "POST") || !any(grafo$deps)) {
    return(invisible())
  }
  abortar(c(
    "Con {.code POST}, los recursos de un {.code batch} no pueden referirse unos
     a otros.",
    "i" = "Usa {.code tipo = \"transaction\"}, o {.code metodo = \"PUT\"} con los
           {.field id} propios."
  ), class = "fhirviews_error", call = NULL)
}

# R4 pide un fullUrl por entrada (solo es opcional con POST), absoluto. Como la
# base del servidor no se conoce aquí, es un urn:uuid, que puede acompañar a un
# id propio. El uuid sale del contenido y la posición: el mismo Bundle da
# siempre el mismo texto y no se toca la semilla.
armar_bundle <- function(textos, tipo, metodo) {
  urn <- vapply(seq_along(textos), function(i) {
    h <- rlang::hash(list(i, textos[[i]]))
    # Versión 8 (contenido propio) y variante de RFC 9562
    paste0("urn:uuid:", substr(h, 1, 8), "-", substr(h, 9, 12), "-8",
           substr(h, 14, 16), "-a", substr(h, 18, 20), "-", substr(h, 21, 32))
  }, character(1))
  motor_actual()$armar_bundle(textos, tipo, metodo, urn)
}

# Posiciones de los recursos de cada envío.
#
# PUT: los referenciados van antes. En un batch, además, no comparten envío con
# los que los referencian (salvo en un ciclo), porque el servidor puede
# procesar las entradas en cualquier orden.
# POST: los recursos unidos por referencias van en la misma transacción, la
# única forma de que el servidor las resuelva.
partir_carga <- function(grafo, n, tipo, metodo) {
  posiciones <- seq_along(grafo$tipo)
  if (metodo == "POST") {
    comprobar_batch_post(grafo, if (tipo == "batch") metodo)
    grupo <- match(grafo$grupo, unique(grafo$grupo))
    mayor <- max(tabulate(grupo))
    if (mayor > n) {
      abortar(c(
        "Con {.code POST}, los recursos unidos por referencias deben ir en la
         misma transacci\u00f3n.",
        "x" = "El grupo mayor tiene {mayor} recursos y {.arg tamano_lote} es {n}.",
        "i" = "Aumenta {.arg tamano_lote}, o usa {.code metodo = \"PUT\"} con los
               {.field id} propios."
      ), class = "fhirviews_error", call = NULL)
    }
    nivel <- rep(1L, length(posiciones))
  } else {
    nivel <- grafo$nivel
    primero <- stats::ave(posiciones, grafo$ciclo, FUN = min)
    grupo <- match(primero, unique(primero[order(nivel, primero)]))
  }
  tamanos <- tabulate(grupo)
  corte <- c(FALSE, diff(nivel[match(seq_along(tamanos), grupo)]) != 0) &
    tipo == "batch"
  envio <- integer(length(tamanos))
  actual <- 1L
  usado <- 0
  for (i in seq_along(tamanos)) {
    if (usado > 0 && (corte[[i]] || usado + tamanos[[i]] > n)) {
      actual <- actual + 1L
      usado <- 0
    }
    envio[[i]] <- actual
    usado <- usado + tamanos[[i]]
  }
  orden <- order(grupo, posiciones)
  unlist(lapply(unname(split(orden, envio[grupo[orden]])), function(x) {
    # Solo un ciclo más grande que el lote se reparte
    unname(split(x, ceiling(seq_along(x) / n)))
  }), recursive = FALSE)
}

# Códigos que se repetirían con los demás envíos: sin permiso, operación no
# admitida, o servidor caído o saturado
estados_detener <- c(401L, 403L, 404L, 405L, 429L, 501L, 502L, 503L, 504L)

# Envía un Bundle. Devuelve `tabla` (una fila por recurso) y `detener`: el
# error, si no tiene sentido seguir con los demás.
enviar_carga <- function(con, textos, tipo, metodo) {
  n <- length(textos)
  json <- armar_bundle(textos, tipo, metodo)
  todos <- function(estado, mensaje) {
    data.frame(estado = rep(estado, n), ubicacion = NA_character_, ok = FALSE,
               mensaje = ocultar_secretos(con, mensaje), stringsAsFactors = FALSE)
  }
  res <- tryCatch({
    # Un 429 rechaza la petición sin procesarla. Un 503 puede llegar de un
    # intermediario después de procesarla: repetir un POST duplicaría recursos.
    r <- peticion_json(con, "POST", "", cuerpo = json,
                       reintentar = if (metodo == "PUT") c(429L, 503L) else 429L)
    comprobar_respuesta_carga(r$datos, n)
    r
  }, fhirviews_error = function(e) e)
  if (inherits(res, "fhirviews_error_http")) {
    mensaje <- mensaje_outcome(res$outcome)
    if (is.na(mensaje)) mensaje <- limpiar_mensaje(conditionMessage(res))
    return(list(tabla = todos(as.integer(res$estado), mensaje),
                detener = if (res$estado %in% estados_detener) res))
  }
  if (inherits(res, "condition")) {
    # Sin respuesta, o con una que no se entiende: no se sabe qué se guardó
    return(list(tabla = todos(NA_integer_, limpiar_mensaje(conditionMessage(res))),
                detener = res))
  }
  entradas <- res$datos$entry
  texto <- function(x) if (es_texto(x)) x else NA_character_
  estado <- vapply(entradas, function(e) {
    s <- texto(as.character(campo_lista(e, "response", "status")))
    if (grepl("^[0-9]{3}([^0-9]|$)", s)) as.integer(substr(s, 1, 3)) else NA_integer_
  }, integer(1))
  ok <- !is.na(estado) & estado >= 200L & estado < 300L
  mensaje <- vapply(seq_along(entradas), function(i) {
    m <- mensaje_outcome(campo_lista(entradas[[i]], "response", "outcome"), ok[[i]])
    if (is.na(m)) m <- mensaje_outcome(campo_lista(entradas[[i]], "resource"), ok[[i]])
    if (is.na(m) && !ok[[i]]) {
      m <- if (is.na(estado[[i]])) {
        tr("El servidor no inform\u00f3 el estado de este recurso.")
      } else {
        trf("El servidor respondi\u00f3 %d sin explicar el motivo.", estado[[i]])
      }
    }
    m
  }, character(1))
  list(tabla = data.frame(
    estado = estado,
    ubicacion = vapply(entradas, function(e) {
      x <- texto(campo_lista(e, "response", "location"))
      base <- paste0(con$url, "/")
      if (!is.na(x) && startsWith(x, base)) substring(x, nchar(base) + 1L) else x
    }, character(1)),
    ok = ok, mensaje = ocultar_secretos(con, mensaje), stringsAsFactors = FALSE
  ))
}

# x$a$b, o NULL si algún paso no es una lista
campo_lista <- function(x, ...) {
  for (nombre in c(...)) {
    if (!is.list(x)) return(NULL)
    x <- x[[nombre]]
  }
  x
}

# R4: la respuesta tiene una entrada por cada una enviada, en el mismo orden
comprobar_respuesta_carga <- function(datos, n) {
  es_respuesta <- is.list(datos) && identical(datos$resourceType, "Bundle") &&
    isTRUE(datos$type %in% c("batch-response", "transaction-response"))
  recibidas <- if (es_respuesta) length(datos$entry) else 0L
  if (es_respuesta && recibidas == n) {
    return(invisible())
  }
  abortar(c(
    "La respuesta del servidor no corresponde con lo enviado.",
    "x" = if (es_respuesta) {
      "Se enviaron {n} recursos y respondi\u00f3 por {recibidas}."
    } else {
      "Se esperaba un Bundle con el resultado de cada recurso."
    },
    "i" = "Es posible que algunos recursos se hayan guardado."
  ), class = c("fhirviews_error_respuesta", "fhirviews_error"), call = NULL)
}

# Problemas de un OperationOutcome en un solo texto, o NA. En un recurso que se
# guardó solo interesan las advertencias.
mensaje_outcome <- function(oo, ok = FALSE) {
  if (!is.list(oo) || !identical(oo$resourceType, "OperationOutcome") ||
      length(oo$issue) == 0L) {
    return(NA_character_)
  }
  x <- tryCatch(tabla_outcome(oo), error = function(e) NULL)
  if (is.null(x)) {
    return(NA_character_)
  }
  graves <- x$severidad %in% c("error", "fatal", if (ok) "warning")
  if (ok || any(graves)) x <- x[graves, ]
  textos <- ifelse(is.na(x$mensaje), x$codigo, x$mensaje)
  textos <- unique(textos[!is.na(textos)])
  if (length(textos) == 0L) NA_character_ else paste(textos, collapse = "; ")
}

# Algunos servidores repiten en sus errores las cabeceras que recibieron
ocultar_secretos <- function(con, x) {
  secretos <- c(con$token, as.character(unlist(con$cabeceras)))
  for (s in secretos[nchar(secretos) >= 8L]) {
    x <- gsub(s, "***", x, fixed = TRUE)
  }
  x <- gsub("(?i)\\b(bearer|basic)\\s+[A-Za-z0-9._~+/=-]{8,}", "\\1 ***", x, perl = TRUE)
  gsub("\\beyJ[A-Za-z0-9_-]+\\.[A-Za-z0-9_-]+\\.[A-Za-z0-9_-]*", "***", x, perl = TRUE)
}
