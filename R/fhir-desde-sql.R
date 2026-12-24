#' @rdname spanish_names
#' @export
fhir_mapa <- function(recurso, campos = character(), constantes = list(),
                       referencias = character()) {
  esquema <- esquema_mapeo()
  if (!es_texto(recurso) || !recurso %in% esquema$recursos) {
    error_mapeo("{.arg recurso} debe ser un recurso R4 admitido; consulta fhir_mapa_recursos().")
  }
  comprobar_vector_mapeo(campos, "campos")
  comprobar_vector_mapeo(referencias, "referencias")
  if (!is.list(constantes) || (length(constantes) &&
      (is.null(names(constantes)) || anyNA(names(constantes)) ||
       any(!nzchar(names(constantes))) || anyDuplicated(names(constantes))))) {
    error_mapeo("{.arg constantes} debe ser una lista con nombres unicos.")
  }
  destinos <- c(names(campos), names(constantes))
  if (anyDuplicated(destinos) || !"id" %in% destinos) {
    error_mapeo("El mapeo debe incluir id y no repetir destinos.")
  }
  contenidos <- contenidos_mapeo(constantes, esquema$recursos)
  rutas <- stats::setNames(lapply(destinos, ruta_mapeo, recurso = recurso,
                                  contenidos = contenidos), destinos)
  for (i in seq_along(rutas)) {
    prefijo <- rutas[[i]]$coleccion_referencia
    if (is.null(prefijo)) next
    otros <- vapply(rutas[-i], function(r) r$normalizada, character(1))
    if (any(otros == prefijo | startsWith(otros, paste0(prefijo, "/")))) {
      error_mapeo("Una coleccion [].reference no puede compartir campos o indices del mismo arreglo.",
                  campo = destinos[i])
    }
  }
  # Ningun destino puede ser padre de otro, ni [] coexistir con indices.
  normalizadas <- vapply(rutas, function(r) r$normalizada, character(1))
  for (i in seq_along(normalizadas)) {
    for (j in seq_len(i - 1L)) {
      a <- normalizadas[i]
      b <- normalizadas[j]
      if (a == b || startsWith(a, paste0(b, "/")) ||
          startsWith(b, paste0(a, "/"))) {
        error_mapeo("Hay destinos superpuestos en el mapeo.")
      }
    }
  }
  for (destino in names(referencias)) {
    if (!destino %in% destinos || !endsWith(destino, ".reference") ||
        !isTRUE(motor_actual()$es_recurso(referencias[[destino]]))) {
      error_mapeo("Cada referencia debe indicar un destino .reference y un tipo FHIR R4.",
                  campo = destino)
    }
    validar_destino_referencia(referencias[[destino]], rutas[[destino]]$destinos,
                               campo = destino)
  }
  structure(list(recurso = recurso, campos = campos, constantes = constantes,
                 referencias = referencias, rutas = rutas,
                 contenidos = contenidos), class = "fhir_mapa")
}

#' @rdname spanish_names
#' @export
fhir_mapa_recursos <- function() {
  esquema <- esquema_mapeo()
  recursos <- unlist(esquema$recursos)
  verificado <- recursos %in% unlist(esquema$verificados)
  data.frame(recurso = recursos,
             nivel = ifelse(verificado, "verificado", "general"))
}

# Tipo de cada recurso contained, declarado en las constantes del mapa:
# "contained[0].resourceType" = "Medication"
contenidos_mapeo <- function(constantes, admitidos) {
  patron <- "^contained\\[([0-9]+)\\]\\.resourceType$"
  destinos <- grep(patron, names(constantes), value = TRUE)
  tipos <- vapply(destinos, function(d) {
    tipo <- constantes[[d]]
    if (!es_texto(tipo) || !tipo %in% admitidos) {
      error_mapeo("Un recurso contained necesita un tipo R4 admitido; consulta fhir_mapa_recursos().",
                  campo = d)
    }
    tipo
  }, character(1))
  stats::setNames(tipos, as.character(as.numeric(sub(patron, "\\1", destinos))))
}

#' @rdname spanish_names
#' @export
fhir_desde_tabla <- function(datos, mapa, componente = NULL) {
  comprobar_mapa(mapa)
  if (!is.data.frame(datos) || anyDuplicated(names(datos))) {
    error_mapeo("{.arg datos} debe ser un data.frame con columnas unicas.")
  }
  faltan <- setdiff(unname(mapa$campos), names(datos))
  if (length(faltan)) {
    error_mapeo("Faltan columnas requeridas por el mapeo: {.val {faltan}}.")
  }
  if (!is.null(componente)) comprobar_componente_rust(componente)
  if (!nrow(datos)) return(fhir_recursos(NULL))
  # El componente Rust no revisa recursos contained ni el campo resourceType de
  # ExampleScenario.instance: esos mapas se validan en R.
  if (length(mapa$contenidos) || mapa$recurso == "ExampleScenario") componente <- NULL
  if (!is.null(componente)) return(construir_con_componente(datos, mapa, componente))
  recursos <- lapply(seq_len(nrow(datos)), function(i) {
    r <- construir_fila_mapeada(datos, mapa, i)
    validar_recurso_mapeado(r, list(tipo = mapa$recurso, prefijo = ""), i)
    r
  })
  finalizar_recursos_mapeados(recursos)
}

construir_fila_mapeada <- function(datos, mapa, i) {
  r <- list(resourceType = mapa$recurso)
  for (destino in names(mapa$rutas)) {
    valor <- if (destino %in% names(mapa$campos)) {
      datos[[mapa$campos[[destino]]]][[i]]
    } else mapa$constantes[[destino]]
    ruta <- mapa$rutas[[destino]]
    referencia <- mapa$referencias[destino]
    if (!length(referencia) || is.na(referencia)) referencia <- NULL
    convertir <- function(v) valor_mapeo(v, ruta$tipo, i, destino, referencia)
    if (isTRUE(ruta$coleccion)) {
      valor <- lapply(seq_along(valor), function(j) convertir(valor[[j]]))
      valor <- Filter(Negate(is.null), valor)
      if (!length(valor)) valor <- NULL
    } else valor <- convertir(valor)
    if (!is.null(valor)) r <- asignar_mapeo(r, ruta$pasos, valor)
  }
  r <- compactar_mapeo(r)
  if (length(r$contained)) {
    # Un contained que solo tiene su tipo equivale a un dato ausente
    vacio <- vapply(r$contained, function(x) identical(names(x), "resourceType"), logical(1))
    r$contained <- lapply(r$contained[!vacio], function(x) {
      x[c("resourceType", setdiff(names(x), "resourceType"))]
    })
    if (!length(r$contained)) r$contained <- NULL
  }
  r
}

finalizar_recursos_mapeados <- function(recursos, textos = NULL) {
  ids <- vapply(recursos, function(r) r$id %||% "", character(1))
  if (any(!nzchar(ids)) || anyDuplicated(ids)) {
    error_mapeo("Cada fila debe producir un id no vacio y unico.", campo = "id")
  }
  fhir_recursos(textos %||% motor_actual()$serializar_recursos(recursos))
}

#' @rdname spanish_names
#' @export
fhir_desde_sql <- function(con_db, sql, mapa, parametros = NULL, componente = NULL) {
  comprobar_mapa(mapa)
  if (!es_texto(sql)) error_mapeo("{.arg sql} debe ser una consulta de texto.")
  rlang::check_installed("DBI", reason = tr("para leer la consulta SQL."))
  datos <- if (is.null(parametros)) DBI::dbGetQuery(con_db, sql) else
    DBI::dbGetQuery(con_db, sql, params = parametros)
  fhir_desde_tabla(datos, mapa, componente = componente)
}

#' @rdname spanish_names
#' @export
fhir_escribir <- function(recursos, archivo, formato = c("ndjson", "json")) {
  formato <- match.arg(formato)
  if (!es_texto(archivo)) error_mapeo("{.arg archivo} debe ser una ruta de texto.")
  recursos <- fhir_recursos(recursos)
  fuente <- attr(recursos, "fuente")
  textos <- if (!length(recursos)) character() else if (!is.null(fuente)) {
    motor_actual()$recursos_json(fuente)
  } else motor_actual()$serializar_recursos(unclass(sin_fuente(recursos)))
  if (formato == "json") textos <- paste0("[", paste(textos, collapse = ","), "]")
  con <- file(archivo, open = "wb")
  on.exit(close(con))
  writeLines(enc2utf8(textos), con, useBytes = TRUE)
  invisible(archivo)
}

error_mapeo <- function(mensaje, fila = NULL, campo = NULL) {
  entorno <- rlang::env(parent.frame(), fila = fila, campo = campo)
  abortar(c(mensaje, if (!is.null(fila)) "i" = "Fila {fila}.",
            if (!is.null(campo)) "i" = "Destino {.val {campo}}."),
    class = c("fhirviews_error_mapeo", "fhirviews_error"), fila = fila,
    campo = campo, call = NULL, .envir = entorno)
}

comprobar_vector_mapeo <- function(x, argumento) {
  argumento <- argument_name(argumento)
  if (!is.character(x) || anyNA(x) || any(!nzchar(x)) ||
      (length(x) && (is.null(names(x)) || anyNA(names(x)) ||
                     any(!nzchar(names(x))) || anyDuplicated(names(x))))) {
    error_mapeo("{.arg {argumento}} debe ser un vector de texto con nombres unicos.")
  }
}

comprobar_mapa <- function(mapa) {
  if (!inherits(mapa, "fhir_mapa")) {
    error_mapeo("{.arg mapa} debe crearse con fhir_mapa().")
  }
}

esquema_mapeo <- function() {
  if (is.null(.fhirviews$esquema_mapeo)) {
    .fhirviews$esquema_mapeo <- jsonlite::fromJSON(system.file(
      "schema", "mapeo-r4.json", package = "fhirviews", mustWork = TRUE),
      simplifyVector = FALSE)
    # El archivo guarda una sola copia de los codigos de cada ValueSet
    esquema <- .fhirviews$esquema_mapeo
    esquema$esquemas <- lapply(esquema$esquemas, lapply, function(e) {
      vs <- e$vinculo$valueSet
      if (!is.null(vs) && identical(e$vinculo$fuerza, "required")) {
        e$vinculo$codigos <- esquema$conjuntos[[vs]]
      }
      e
    })
    .fhirviews$esquema_mapeo <- esquema
  }
  .fhirviews$esquema_mapeo
}

elemento_mapeo <- function(ctx, nombre) {
  esquema <- esquema_mapeo()$esquemas[[ctx$tipo]]
  ruta <- paste0(if (nzchar(ctx$prefijo)) paste0(ctx$prefijo, "."), nombre)
  e <- esquema[[ruta]]
  elegida <- NULL
  if (is.null(e)) {
    elecciones <- names(esquema)[endsWith(names(esquema), "[x]")]
    for (eleccion in elecciones) {
      base <- sub("\\[x\\]$", "", eleccion)
      tipos <- unlist(esquema[[eleccion]]$tipos)
      if (ruta %in% con_sufijo(base, tipos)) {
        elegida <- tipos[match(ruta, con_sufijo(base, tipos))]
        e <- esquema[[eleccion]]
        ruta <- eleccion
        break
      }
    }
  }
  if (is.null(e)) return(NULL)
  tipos <- unlist(e$tipos)
  tipo <- elegida %||% if (length(tipos) == 1L) tipos else NULL
  siguiente <- if (!is.null(e$ref)) {
    partes <- strsplit(e$ref, ".", fixed = TRUE)[[1]]
    list(tipo = partes[1], prefijo = paste(partes[-1], collapse = "."))
  } else if (!is.null(tipo) && tipo %in% c("BackboneElement", "Element")) {
    list(tipo = ctx$tipo, prefijo = ruta)
  } else list(tipo = if (is.null(tipo)) NULL else e$contextos[[tipo]] %||% tipo, prefijo = "")
  if (identical(tipo, "Reference")) siguiente$destinos <- e$destinos
  c(e, list(tipo = tipo, ruta = ruta, siguiente = siguiente))
}

ruta_mapeo <- function(campo, recurso, contenidos = character()) {
  if (!es_texto(campo) || endsWith(campo, ".")) {
    error_mapeo("Destino mal escrito.", campo = campo)
  }
  partes <- strsplit(campo, ".", fixed = TRUE)[[1]]
  ctx <- list(tipo = recurso, prefijo = "")
  pasos <- list()
  normal <- character()
  destinos <- NULL
  coleccion <- FALSE
  coleccion_referencia <- NULL
  contenido <- startsWith(campo, "contained[")
  for (i in seq_along(partes)) {
    m <- regmatches(partes[i], regexec(
      "^([A-Za-z][A-Za-z0-9]*)(\\[([0-9]*)\\])?$", partes[i]))[[1]]
    if (!length(m)) error_mapeo("Destino mal escrito.", campo = campo)
    e <- if (contenido && i == 2L && partes[i] == "resourceType") {
      list(max = "1", tipo = "code")
    } else elemento_mapeo(ctx, m[2])
    if (is.null(e)) error_mapeo("El destino no existe en FHIR R4.", campo = campo)
    if (identical(e$max, "0")) {
      error_mapeo("El destino esta prohibido por el perfil de tipo FHIR.", campo = campo)
    }
    if (identical(e$tipo, "Resource")) {
      tipo <- if (i == 1L && nzchar(m[4])) contenidos[as.character(as.numeric(m[4]))] else NA
      if (is.na(tipo)) {
        error_mapeo(c("Un recurso contained necesita indice y su tipo en las constantes.",
          "i" = "Por ejemplo: \"contained[0].resourceType\" = \"Medication\"."), campo = campo)
      }
      e$siguiente <- list(tipo = unname(tipo), prefijo = "")
    }
    arreglo <- nzchar(m[3])
    repetido <- e$max == "*" || as.numeric(e$max) > 1
    if (!identical(arreglo, repetido)) {
      error_mapeo("Los campos repetidos requieren [indice] o [] y los simples no los admiten.",
                  campo = campo)
    }
    dinamico <- arreglo && !nzchar(m[4])
    if (dinamico) {
      if (coleccion) error_mapeo("Solo se admite una coleccion [] por destino.", campo = campo)
      coleccion <- TRUE
      if (i != length(partes) &&
          !(i == length(partes) - 1L && identical(e$tipo, "Reference") &&
            identical(partes[i + 1L], "reference"))) {
        error_mapeo("[] solo se admite al final o en una coleccion [].reference.", campo = campo)
      }
    }
    pasos <- c(pasos, list(m[2]))
    normal <- c(normal, m[2])
    if (dinamico && i != length(partes)) {
      coleccion_referencia <- paste(normal, collapse = "/")
      pasos <- c(pasos, list(0L))
      normal <- c(normal, "*")
    }
    if (arreglo && !coleccion) {
      indice <- as.numeric(m[4])
      if (!is.finite(indice) || indice > 10000 ||
          (e$max != "*" && indice >= as.numeric(e$max))) {
        error_mapeo("Indice fuera del rango admitido.", campo = campo)
      }
      pasos <- c(pasos, list(as.integer(indice) + 1L))
      normal <- c(normal, as.character(indice))
    }
    if (identical(ctx$tipo, "Reference") && m[2] == "reference") destinos <- ctx$destinos
    ctx <- e$siguiente
  }
  if (is.null(e$tipo) || !grepl("^[a-z]", e$tipo)) {
    error_mapeo("El destino debe ser un campo primitivo, no un objeto completo.", campo = campo)
  }
  list(pasos = pasos, tipo = e$tipo, coleccion = coleccion,
       coleccion_referencia = coleccion_referencia,
       destinos = destinos,
       normalizada = paste(normal, collapse = "/"))
}

asignar_mapeo <- function(x, pasos, valor) {
  clave <- pasos[[1]]
  if (identical(clave, 0L)) {
    return(lapply(valor, function(v) asignar_mapeo(NULL, pasos[-1], v)))
  }
  if (is.null(x)) x <- list()
  if (is.integer(clave) && length(x) < clave) length(x) <- clave
  if (length(pasos) == 1L) x[clave] <- list(valor) else {
    x[clave] <- list(asignar_mapeo(x[[clave]], pasos[-1], valor))
  }
  x
}

compactar_mapeo <- function(x) {
  if (!is.list(x)) return(x)
  x <- lapply(x, compactar_mapeo)
  x <- x[!vapply(x, function(v) is.null(v) || (is.list(v) && !length(v)), logical(1))]
  x
}

valor_mapeo <- function(x, tipo, fila, campo, referencia = NULL) {
  if (is.null(x) || !length(x)) return(NULL)
  if (inherits(x, "AsIs")) class(x) <- setdiff(class(x), "AsIs")
  if (inherits(x, "POSIXlt")) x <- as.POSIXct(x)
  if (length(x) != 1L || is.list(x) || inherits(x, "integer64")) {
    error_mapeo("Se esperaba un valor primitivo; para BIGINT usa texto SQL.", fila, campo)
  }
  if (is.numeric(x) && is.nan(x)) error_mapeo("Un valor NaN no es un primitivo FHIR.", fila, campo)
  if (is.na(x)) return(NULL)
  if (is.factor(x)) x <- as.character(x)
  if (is.character(x) && !nzchar(x)) return(NULL)
  if (inherits(x, "Date") && tipo %in% c("date", "dateTime")) x <- format(x, "%Y-%m-%d")
  if (inherits(x, "POSIXt") && tipo %in% c("dateTime", "instant")) {
    x <- format(x, "%Y-%m-%dT%H:%M:%OS6Z", tz = "UTC")
  }
  if (is.object(x)) error_mapeo("Clase no admitida; convierte la columna a un tipo primitivo.", fila, campo)
  x <- unname(x)
  if ((tipo == "id" || !is.null(referencia)) && is.numeric(x) &&
      !is.object(x) && is.finite(x) && x == trunc(x) && abs(x) <= 9007199254740991) {
    x <- format(x, scientific = FALSE, trim = TRUE, digits = 16)
  }
  if (!is.null(referencia)) {
    if (!is.character(x) || !grepl("^[A-Za-z0-9.-]{1,64}$", x)) {
      error_mapeo("La referencia necesita una clave FHIR valida.", fila, campo)
    }
    return(paste0(referencia, "/", x))
  }
  if (tipo == "boolean") {
    if (!is.logical(x)) error_mapeo("Se esperaba un booleano.", fila, campo)
    return(x)
  }
  if (tipo %in% tipos_enteros) {
    if (!is.numeric(x) || is.object(x) || !is.finite(x) || x != trunc(x) ||
        x < -2147483648 || x > 2147483647 ||
        (tipo == "positiveInt" && x <= 0) || (tipo == "unsignedInt" && x < 0)) {
      error_mapeo("Entero fuera del tipo o rango FHIR.", fila, campo)
    }
    return(x)
  }
  if (tipo == "decimal") {
    if (is.numeric(x) && !is.object(x) && is.finite(x)) {
      x <- as.character(jsonlite::toJSON(x, auto_unbox = TRUE, digits = NA))
    }
    if (!is.character(x) || !grepl(
        "^-?(0|[1-9][0-9]*)(\\.[0-9]+)?([eE][+-]?[0-9]+)?$", x)) {
      error_mapeo("Se esperaba un decimal finito o su literal JSON.", fila, campo)
    }
    return(list(`__fhirviews_decimal` = x))
  }
  if (!is.character(x)) error_mapeo("Se esperaba texto.", fila, campo)
  if (tipo == "code" && !grepl("(*UCP)\\A\\S+( \\S+)*\\z", x, perl = TRUE)) {
    error_mapeo("Un code FHIR solo admite espacios simples internos.", fila, campo)
  }
  if (tipo %in% c("uri", "url", "canonical") && grepl("(*UCP)\\s", x, perl = TRUE)) {
    error_mapeo("Una URI FHIR no admite espacios ni caracteres de separacion.", fila, campo)
  }
  if (tipo == "id" && !grepl("^[A-Za-z0-9.-]{1,64}$", x)) {
    error_mapeo("Identificador FHIR no valido.", fila, campo)
  }
  if (tipo %in% c("date", "dateTime", "instant", "time") && !fecha_mapeo(x, tipo)) {
    error_mapeo("Fecha u hora FHIR no valida.", fila, campo)
  }
  x
}

fecha_mapeo <- function(x, tipo) {
  fecha <- "[0-9]{4}(-[0-9]{2}(-[0-9]{2})?)?"
  hora <- "[0-9]{2}:[0-9]{2}:[0-9]{2}(\\.[0-9]+)?"
  zona <- "(Z|[+-][0-9]{2}:[0-9]{2})"
  patron <- switch(tipo, date = fecha, time = hora,
    dateTime = paste0(fecha, "(T", hora, zona, ")?"),
    instant = paste0("[0-9]{4}-[0-9]{2}-[0-9]{2}T", hora, zona))
  if (!grepl(paste0("^", patron, "$"), x)) return(FALSE)
  if (tipo != "time") {
    d <- strsplit(x, "T", fixed = TRUE)[[1]][1]
    if (nchar(d) == 4L) d <- paste0(d, "-01-01")
    if (nchar(d) == 7L) d <- paste0(d, "-01")
    fecha_valida <- tryCatch(as.Date(d), error = function(e) NA)
    if (is.na(fecha_valida) || substr(d, 1, 4) == "0000") return(FALSE)
    if (grepl("T", x, fixed = TRUE) && nchar(strsplit(x, "T", fixed = TRUE)[[1]][1]) != 10L) return(FALSE)
  }
  h <- if (tipo == "time") x else if (grepl("T", x, fixed = TRUE)) {
    strsplit(x, "T", fixed = TRUE)[[1]][2]
  } else NULL
  if (!is.null(h)) {
    if (as.integer(substr(h, 1, 2)) > 23 || as.integer(substr(h, 4, 5)) > 59 ||
        as.integer(substr(h, 7, 8)) > 60) return(FALSE)
    z <- regmatches(h, regexpr("[+-][0-9]{2}:[0-9]{2}$", h))
    if (length(z) && (as.integer(substr(z, 2, 3)) > 14 ||
        as.integer(substr(z, 5, 6)) > 59 ||
        (substr(z, 2, 3) == "14" && substr(z, 5, 6) != "00"))) return(FALSE)
  }
  TRUE
}

# `locales`: tipos de los recursos contained, con su id como nombre. Dentro de un
# contained incluye "", el recurso que lo contiene (referencia "#").
validar_recurso_mapeado <- function(r, ctx, fila, prefijo = "", locales = NULL) {
  if (!nzchar(prefijo) && length(r$contained)) {
    locales <- validar_contenidos_mapeo(r, ctx$tipo, fila)
  }
  esquema <- esquema_mapeo()$esquemas[[ctx$tipo]]
  inicio <- if (nzchar(ctx$prefijo)) paste0(ctx$prefijo, ".") else ""
  hijos <- names(esquema)[startsWith(names(esquema), inicio)]
  hijos <- hijos[!grepl(".", substring(hijos, nchar(inicio) + 1L), fixed = TRUE)]
  hijos_directos <- substring(hijos, nchar(inicio) + 1L)
  for (h in hijos) {
    nombre <- substring(h, nchar(inicio) + 1L)
    e <- esquema[[h]]
    elegidos <- if (endsWith(nombre, "[x]")) {
      intersect(names(r), con_sufijo(sub("\\[x\\]$", "", nombre), unlist(e$tipos)))
    } else intersect(names(r), nombre)
    if ((e$min > 0 && !length(elegidos)) || length(elegidos) > 1L) {
      error_mapeo("Falta un campo obligatorio o hay tipos de eleccion incompatibles.",
                  fila, paste0(prefijo, nombre))
    }
  }
  # ExampleScenario.instance tiene un campo propio llamado resourceType
  propios <- if ("resourceType" %in% hijos_directos) names(r) else setdiff(names(r), "resourceType")
  for (nombre in propios) {
    e <- elemento_mapeo(ctx, nombre)
    if (is.null(e)) error_mapeo("Campo FHIR desconocido.", fila, paste0(prefijo, nombre))
    valores <- if (e$max == "*" || as.numeric(e$max) > 1) r[[nombre]] else list(r[[nombre]])
    if (length(valores) < e$min || (e$max != "*" && length(valores) > as.numeric(e$max))) {
      error_mapeo("Cardinalidad FHIR incompatible.", fila, paste0(prefijo, nombre))
    }
    for (v in valores) {
      validar_vinculo_mapeo(v, e, fila, paste0(prefijo, nombre))
      if (identical(e$tipo, "Reference")) {
        validar_referencia_mapeo(v, e$destinos, fila, paste0(prefijo, nombre), locales)
      }
    }
    if (!is.null(e$tipo) && grepl("^[A-Z]", e$tipo) || !is.null(e$ref)) {
      for (j in seq_along(valores)) {
        v <- valores[[j]]
        contenido <- identical(e$tipo, "Resource")
        siguiente <- if (contenido) list(tipo = v$resourceType, prefijo = "") else e$siguiente
        validar_recurso_mapeado(v, siguiente, fila,
          paste0(prefijo, nombre, if (contenido) paste0("[", j - 1L, "]"), "."),
          if (contenido) c(locales, stats::setNames(ctx$tipo, "")) else locales)
      }
    }
  }
}

# Reglas de FHIR para contained: id propio, sin repetir, y al menos una referencia
# que lo una al recurso (invariante dom-3). Devuelve los tipos por id.
validar_contenidos_mapeo <- function(r, tipo, fila) {
  ids <- vapply(r$contained, function(x) x$id %||% "", character(1))
  if (any(!nzchar(ids)) || anyDuplicated(ids)) {
    error_mapeo("Cada recurso contained necesita un id unico dentro de la fila.", fila, "contained")
  }
  # El enlace puede ser una Reference o un canonical, uri o url
  referencias <- function(x) {
    textos <- unlist(x, use.names = FALSE)
    textos[startsWith(as.character(textos), "#")]
  }
  usadas <- referencias(r)
  for (x in r$contained) {
    if (!paste0("#", x$id) %in% usadas && !"#" %in% referencias(x)) {
      error_mapeo("El recurso contained {.val {x$id}} no tiene ninguna referencia que lo use.",
                  fila, "contained")
    }
  }
  stats::setNames(vapply(r$contained, function(x) x$resourceType, character(1)), ids)
}

validar_vinculo_mapeo <- function(valor, elemento, fila, campo) {
  vinculo <- elemento$vinculo
  if (is.null(vinculo) || !identical(vinculo$fuerza, "required")) return(invisible(NULL))
  tipo <- elemento$tipo
  if (identical(tipo, "CodeableConcept")) {
    valores <- valor$coding %||% list()
    if (!length(valores) || !any(vapply(valores, function(x) !is.null(x$code), logical(1)))) {
      error_mapeo("El binding requerido necesita al menos un Coding con code; text no lo sustituye.", fila, campo)
    }
  } else if (identical(tipo, "Coding")) valores <- list(valor) else valores <- list(list(code = valor))
  # Un ValueSet externo o con filtros no se sustituye por una lista parcial.
  if (is.null(vinculo$codigos)) return(invisible(NULL))
  coincide <- function(coding) {
    if (is.null(coding$code)) return(FALSE)
    any(vapply(vinculo$codigos, function(codigo) {
      mismo_codigo <- if (isTRUE(codigo$caseSensitive)) identical(coding$code, codigo$code) else
        identical(tolower(coding$code), tolower(codigo$code))
      mismo_sistema <- !tipo %in% c("Coding", "CodeableConcept") ||
        identical(coding$system, codigo$system)
      mismo_codigo && mismo_sistema
    }, logical(1)))
  }
  if (!any(vapply(valores, coincide, logical(1)))) {
    error_mapeo("El codigo o par system/code no pertenece al ValueSet requerido {.val {vinculo$valueSet}}.",
                fila, campo)
  }
  invisible(NULL)
}

validar_destino_referencia <- function(tipo, destinos, fila = NULL, campo) {
  destinos <- unlist(destinos, use.names = FALSE)
  if (!isTRUE(motor_actual()$es_recurso(tipo)) ||
      (length(destinos) && !"Resource" %in% destinos && !tipo %in% destinos)) {
    error_mapeo("El tipo {.val {tipo}} no es un destino FHIR permitido para esta referencia.", fila, campo)
  }
  invisible(NULL)
}

validar_referencia_mapeo <- function(referencia, destinos, fila, campo,
                                     locales = NULL) {
  if (is.null(referencia$reference) && is.null(referencia$identifier) && is.null(referencia$display)) {
    error_mapeo("Una referencia requiere reference, identifier o display; type solo no identifica un destino.", fila, campo)
  }
  declarada <- referencia$type
  if (!is.null(declarada)) {
    declarada <- sub("^http://hl7.org/fhir/StructureDefinition/", "", declarada)
    if (!grepl("^[A-Z][A-Za-z0-9]+$", declarada)) declarada <- NULL
  }
  literal <- referencia$reference
  tipo <- NULL
  if (!is.null(literal)) {
    if (startsWith(literal, "#")) {
      tipo <- unname(locales[match(substring(literal, 2L), names(locales))])
      if (!length(tipo) || is.na(tipo)) {
        error_mapeo("La referencia {.val {literal}} no corresponde a un recurso contained de la fila.",
                    fila, paste0(campo, ".reference"))
      }
    }
    patron <- "([A-Z][A-Za-z0-9]+)/[A-Za-z0-9.-]{1,64}(/_history/[A-Za-z0-9.-]{1,64})?$"
    absoluto <- grepl("^https?://", literal)
    relativo <- !startsWith(literal, "#") && !grepl("^[A-Za-z][A-Za-z0-9+.-]*:", literal)
    if (absoluto || relativo) {
      m <- regmatches(literal, regexec(paste0(if (absoluto) "^https?://.+/" else "^", patron), literal))[[1]]
      if (length(m)) tipo <- m[2] else if (relativo) {
        error_mapeo("Una referencia relativa debe tener la forma Tipo/id.", fila, paste0(campo, ".reference"))
      }
    }
  }
  for (t in unique(c(tipo, declarada))) validar_destino_referencia(t, destinos, fila, campo)
  if (!is.null(tipo) && !is.null(declarada) && tipo != declarada) {
    error_mapeo("Reference.type no coincide con el tipo de la referencia literal.", fila, campo)
  }
  invisible(NULL)
}
