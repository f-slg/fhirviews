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
  # [] quita los valores vacios y cambiaria la posicion de sus extensiones
  for (i in which(vapply(rutas, function(r) isTRUE(r$coleccion), logical(1)))) {
    hermano <- sub("([^/]+)$", "_\\1", normalizadas[i])
    if (any(startsWith(normalizadas, paste0(hermano, "/")))) {
      error_mapeo("Con extensiones de sus valores, una lista necesita indices en lugar de [].",
                  campo = destinos[i])
    }
  }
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
        !es_recurso_mapeo(referencias[[destino]])) {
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
  comprobar_datos_mapeo(datos, mapa)
  if (!is.null(componente)) comprobar_componente_rust(componente)
  if (!nrow(datos)) return(fhir_recursos(NULL))
  # El componente Rust no revisa recursos contained ni el campo resourceType de
  # ExampleScenario.instance: esos mapas se validan en R.
  # Tampoco conoce las extensiones de campos primitivos ("_birthDate") ni omite
  # las extensiones que se quedan sin dato en una fila.
  if (length(mapa$contenidos) || mapa$recurso == "ExampleScenario" ||
      any(grepl("(^|/)(_|extension/|modifierExtension/)", vapply(mapa$rutas, `[[`, character(1), "normalizada")))) {
    componente <- NULL
  }
  if (!is.null(componente)) return(construir_con_componente(datos, mapa, componente))
  prep <- preparar_construccion_mapeo(datos, mapa)
  n <- nrow(datos)
  recursos <- vector("list", n)
  for (i in seq_len(n)) {
    r <- construir_fila_preparada(prep, i)
    validar_recurso_mapeado(r, mapa$recurso, i)
    recursos[[i]] <- r
  }
  finalizar_recursos_mapeados(recursos, mapa = mapa)
}

comprobar_datos_mapeo <- function(datos, mapa) {
  comprobar_mapa(mapa)
  if (!is.data.frame(datos) || anyDuplicated(names(datos))) {
    error_mapeo("{.arg datos} debe ser un data.frame con columnas unicas.")
  }
  faltan <- setdiff(unname(mapa$campos), names(datos))
  if (length(faltan)) {
    error_mapeo("Faltan columnas requeridas por el mapeo: {.val {faltan}}.")
  }
}

preparar_construccion_mapeo <- function(datos, mapa) {
  destinos <- names(mapa$rutas)
  n_dest <- length(destinos)
  es_campo <- destinos %in% names(mapa$campos)
  rutas <- mapa$rutas
  tipos <- vapply(rutas, `[[`, character(1), "tipo")
  colecciones <- vapply(rutas, function(r) isTRUE(r$coleccion), logical(1))
  pasos <- lapply(rutas, `[[`, "pasos")
  es_simple <- lengths(pasos) == 1L
  clave_simple <- vapply(pasos, function(p) if (length(p) == 1L) p[[1L]] else "",
                         character(1))
  refs <- lapply(destinos, function(d) {
    r <- mapa$referencias[d]
    if (!length(r) || is.na(r)) NULL else unname(r)
  })
  cols <- vector("list", n_dest)
  const_vals <- vector("list", n_dest)
  for (k in seq_len(n_dest)) {
    if (es_campo[k]) {
      col <- datos[[mapa$campos[[destinos[k]]]]]
      if (!colecciones[k]) {
        if (inherits(col, "AsIs")) class(col) <- setdiff(class(col), "AsIs")
        if (inherits(col, "POSIXlt")) col <- as.POSIXct(col)
        if (is.factor(col)) col <- as.character(col)
        if (inherits(col, "Date") && tipos[k] %in% c("date", "dateTime")) {
          ok <- !is.na(col)
          out <- rep(NA_character_, length(col))
          if (any(ok)) out[ok] <- format(col[ok], "%Y-%m-%d")
          col <- out
        } else if (inherits(col, "POSIXct") && tipos[k] %in% c("dateTime", "instant")) {
          ok <- !is.na(col)
          out <- rep(NA_character_, length(col))
          if (any(ok)) out[ok] <- texto_instante(col[ok])
          col <- out
        }
      }
      cols[[k]] <- col
    } else {
      const_vals[[k]] <- mapa$constantes[[destinos[k]]]
    }
  }
  necesita_compactar <- any(vapply(pasos, function(p) {
    any(vapply(p, function(s) is.integer(s) && s > 0L, logical(1)))
  }, logical(1)))
  grupos_ext <- grupos_extension(rutas, es_campo)
  const_cache <- new.env(parent = emptyenv())
  const_cache$ok <- logical(n_dest)
  const_cache$valores <- vector("list", n_dest)
  list(
    recurso = mapa$recurso, destinos = destinos, n_dest = n_dest,
    es_campo = es_campo, cols = cols, const_vals = const_vals,
    const_cache = const_cache, tipos = tipos, colecciones = colecciones,
    pasos = pasos, es_simple = es_simple, clave_simple = clave_simple,
    refs = refs, necesita_compactar = necesita_compactar, grupos_ext = grupos_ext
  )
}

# Una extension ("extension[0]", "_gender.extension[0]") cuyos datos vienen de
# columnas solo se escribe en las filas que los tienen: sus constantes (url,
# system) no bastan y FHIR no admite una extension sin valor. Las anidadas forman
# su propio grupo. Devuelve los destinos de cada una: `campos` y `constantes`.
grupos_extension <- function(rutas, es_campo) {
  normal <- vapply(rutas, `[[`, character(1), "normalizada")
  prefijos <- unlist(lapply(normal[es_campo], function(r) {
    m <- gregexpr("(^|/)(extension|modifierExtension)/[0-9]+(?=/)", r, perl = TRUE)[[1L]]
    if (m[1L] < 0L) return(NULL)
    substring(r, 1L, m + attr(m, "match.length") - 1L)
  }))
  lapply(unique(prefijos), function(p) {
    propios <- which(startsWith(normal, paste0(p, "/")))
    list(campos = propios[es_campo[propios]], constantes = propios[!es_campo[propios]])
  })
}

sin_dato_mapeo <- function(x) {
  !length(x) || (is.atomic(x) && length(x) == 1L &&
                   (is.na(x) || (is.character(x) && !nzchar(x, keepNA = FALSE))))
}

construir_fila_preparada <- function(prep, i) {
  r <- list(resourceType = prep$recurso)
  omitir <- unlist(lapply(prep$grupos_ext, function(g) {
    vacios <- vapply(g$campos, function(k) sin_dato_mapeo(prep$cols[[k]][[i]]), logical(1))
    if (all(vacios)) g$constantes
  }))
  for (k in seq_len(prep$n_dest)) {
    if (k %in% omitir) next
    if (prep$es_campo[k]) {
      valor <- prep$cols[[k]][[i]]
      if (prep$colecciones[k]) {
        if (length(valor)) {
          tipo <- prep$tipos[k]
          destino <- prep$destinos[k]
          ref <- prep$refs[[k]]
          out <- vector("list", length(valor))
          m <- 0L
          for (j in seq_along(valor)) {
            v <- valor_mapeo(valor[[j]], tipo, i, destino, ref)
            if (!is.null(v)) {
              m <- m + 1L
              out[[m]] <- v
            }
          }
          valor <- if (m) out[seq_len(m)] else NULL
        } else {
          valor <- NULL
        }
      } else {
        valor <- valor_mapeo(valor, prep$tipos[k], i, prep$destinos[k],
                             prep$refs[[k]])
      }
    } else if (prep$const_cache$ok[k]) {
      valor <- prep$const_cache$valores[[k]]
    } else {
      valor <- prep$const_vals[[k]]
      if (prep$colecciones[k]) {
        if (length(valor)) {
          tipo <- prep$tipos[k]
          destino <- prep$destinos[k]
          ref <- prep$refs[[k]]
          out <- vector("list", length(valor))
          m <- 0L
          for (j in seq_along(valor)) {
            v <- valor_mapeo(valor[[j]], tipo, i, destino, ref)
            if (!is.null(v)) {
              m <- m + 1L
              out[[m]] <- v
            }
          }
          valor <- if (m) out[seq_len(m)] else NULL
        } else {
          valor <- NULL
        }
      } else {
        valor <- valor_mapeo(valor, prep$tipos[k], i, prep$destinos[k],
                             prep$refs[[k]])
      }
      prep$const_cache$valores[k] <- list(valor)
      prep$const_cache$ok[k] <- TRUE
    }
    if (!is.null(valor)) {
      if (prep$es_simple[k]) {
        r[[prep$clave_simple[k]]] <- valor
      } else {
        r <- asignar_mapeo(r, prep$pasos[[k]], valor)
      }
    }
  }
  if (prep$necesita_compactar) r <- compactar_mapeo(r)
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

construir_fila_mapeada <- function(datos, mapa, i) {
  construir_fila_preparada(preparar_construccion_mapeo(datos, mapa), i)
}

desenvolver_decimal_recurso <- function(x) {
  if (!is.list(x)) return(x)
  if (length(x) == 1L && identical(names(x), "__fhirviews_decimal")) {
    s <- x[[1L]]
    v <- as.numeric(s)
    if (!grepl("[.eE]", s) && is.finite(v) && abs(v) <= 2147483647) {
      return(as.integer(v))
    }
    return(v)
  }
  lapply(x, desenvolver_decimal_recurso)
}

finalizar_recursos_mapeados <- function(recursos, textos = NULL, mapa = NULL) {
  ids <- vapply(recursos, function(r) r[["id"]] %||% "", character(1))
  malos <- which(!nzchar(ids) | duplicated(ids))
  if (length(malos)) {
    error_mapeo("Cada fila debe producir un id no vacio y unico.", malos[1], "id")
  }
  textos <- textos %||% motor_actual()$serializar_recursos(recursos)
  tiene_decimal <- is.null(mapa) ||
    any(vapply(mapa$rutas, function(r) identical(r$tipo, "decimal"), logical(1)))
  if (tiene_decimal) {
    recursos <- lapply(recursos, desenvolver_decimal_recurso)
  }
  nuevo_fhir_recursos(recursos, fuente = textos, alineada = TRUE)
}

#' @rdname spanish_names
#' @export
fhir_desde_sql <- function(con_db, sql, mapa, parametros = NULL, componente = NULL) {
  comprobar_mapa(mapa)
  if (!es_texto(sql)) error_mapeo("{.arg sql} debe ser una consulta de texto.")
  rlang::check_installed("DBI", reason = tr("para leer la consulta SQL."))
  datos <- if (!length(parametros)) DBI::dbGetQuery(con_db, sql) else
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
    # Con la fuente alineada cada texto es un recurso, aunque sea un Bundle
    motor_actual()$recursos_json(
      fuente, enteros = !is.null(fuente_alineada(recursos)))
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
    # Un campo primitivo con guion bajo ("_gender") es un Element: id y extension
    esquema$esquemas$Element <- esquema$esquemas$Extension[c("id", "extension")]
    .fhirviews$esquema_mapeo <- esquema
  }
  .fhirviews$esquema_mapeo
}

# "_birthDate", pero no la marca interna "__fhirviews_decimal"
es_extension_primitiva <- function(nombres) grepl("^_[A-Za-z]", nombres)

# Hermano de un campo primitivo que lleva sus extensiones: "_birthDate" de
# "birthDate". No existe para los objetos ni para id, url de Extension y xhtml.
elemento_primitivo_mapeo <- function(ctx, nombre) {
  base <- substring(nombre, 2L)
  e <- elemento_mapeo(ctx, base)
  if (is.null(e$tipo) || !grepl("^[a-z]", e$tipo) || e$tipo == "xhtml" || base == "id" ||
      (identical(ctx$tipo, "Extension") && base == "url")) return(NULL)
  list(min = 0L, max = e$max, tipo = "Element", ruta = paste0("_", e$ruta),
       siguiente = list(tipo = "Element", prefijo = ""))
}

elemento_mapeo <- function(ctx, nombre) {
  if (startsWith(nombre, "_")) return(elemento_primitivo_mapeo(ctx, nombre))
  esquema <- esquema_mapeo()$esquemas[[ctx$tipo]]
  if (is.null(esquema)) return(NULL)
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
      "^(_?[A-Za-z][A-Za-z0-9]*)(\\[([0-9]*)\\])?$", partes[i]))[[1]]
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
  # "given" y "_given" se leen por posicion: se compactan juntos
  parejas <- names(x)[es_extension_primitiva(names(x))]
  parejas <- parejas[vapply(parejas, function(p) is.null(names(x[[p]])), logical(1))]
  if (length(parejas)) {
    parejas <- c(parejas, substring(parejas, 2L))
    alineadas <- alinear_primitivos(x[intersect(names(x), parejas)])
    x <- x[setdiff(names(x), parejas)]
    return(c(compactar_mapeo(x), alineadas))
  }
  x <- lapply(x, compactar_mapeo)
  x <- x[!vapply(x, function(v) is.null(v) || (is.list(v) && !length(v)), logical(1))]
  x
}

# FHIR exige null en el hueco de una lista cuando su pareja si tiene contenido
alinear_primitivos <- function(x) {
  vacio <- function(v) is.null(v) || (is.list(v) && !length(v))
  salida <- list()
  for (nombre in names(x)[es_extension_primitiva(names(x))]) {
    base <- substring(nombre, 2L)
    ext <- lapply(x[[nombre]], compactar_mapeo)
    val <- as.list(x[[base]])
    n <- max(length(ext), length(val))
    length(ext) <- n
    length(val) <- n
    con_ext <- !vapply(ext, vacio, logical(1))
    con_val <- !vapply(val, vacio, logical(1))
    usar <- con_ext | con_val
    ext[!con_ext] <- list(NULL)
    if (any(con_val)) salida[[base]] <- val[usar]
    if (any(con_ext)) salida[[nombre]] <- ext[usar]
  }
  salida
}

valor_mapeo <- function(x, tipo, fila, campo, referencia = NULL) {
  if (is.null(x) || !length(x)) return(NULL)
  if (is.object(x)) {
    if (inherits(x, "AsIs")) class(x) <- setdiff(class(x), "AsIs")
    if (inherits(x, "POSIXlt")) x <- as.POSIXct(x)
    if (length(x) != 1L || is.list(x) || inherits(x, "integer64")) {
      error_mapeo("Se esperaba un valor primitivo; para BIGINT usa texto SQL.", fila, campo)
    }
    if (is.factor(x)) x <- as.character(x)
    if (inherits(x, "Date") && tipo %in% c("date", "dateTime")) {
      if (is.na(x)) return(NULL)
      x <- format(x, "%Y-%m-%d")
    } else if (inherits(x, "POSIXt") && tipo %in% c("dateTime", "instant")) {
      if (is.na(x)) return(NULL)
      x <- texto_instante(x)
    }
    if (is.object(x)) {
      if (is.atomic(x) && is.na(x)) return(NULL)
      error_mapeo("Clase no admitida; convierte la columna a un tipo primitivo.", fila, campo)
    }
  } else if (length(x) != 1L || is.list(x)) {
    error_mapeo("Se esperaba un valor primitivo; para BIGINT usa texto SQL.", fila, campo)
  }
  if (is.numeric(x) && is.nan(x)) error_mapeo("Un valor NaN no es un primitivo FHIR.", fila, campo)
  if (is.na(x)) return(NULL)
  # Una base de datos puede entregar Latin-1 sin declararlo: se perderian las tildes
  if (is.character(x) && !validEnc(x)) {
    error_mapeo(c("El texto no est\u00e1 en UTF-8.",
                  "i" = "Convierte la columna con {.fn iconv} o indica la codificaci\u00f3n al conectar con la base de datos."),
                fila, campo)
  }
  if (is.character(x) && !nzchar(x)) return(NULL)
  if (!is.null(names(x))) x <- unname(x)
  if ((tipo == "id" || !is.null(referencia)) && is.numeric(x) &&
      is.finite(x) && x == trunc(x) && abs(x) <= 9007199254740991) {
    x <- format(x, scientific = FALSE, trim = TRUE, digits = 16)
  }
  if (!is.null(referencia)) {
    if (!is.character(x) || !grepl("\\A[A-Za-z0-9.-]{1,64}\\z", x, perl = TRUE)) {
      error_mapeo("La referencia necesita una clave FHIR valida.", fila, campo)
    }
    return(paste0(referencia, "/", x))
  }
  if (tipo == "boolean") {
    if (!is.logical(x)) error_mapeo("Se esperaba un booleano.", fila, campo)
    return(x)
  }
  if (tipo %in% tipos_enteros) {
    if (!is.numeric(x) || !is.finite(x) || x != trunc(x) ||
        x < -2147483648 || x > 2147483647 ||
        (tipo == "positiveInt" && x <= 0) || (tipo == "unsignedInt" && x < 0)) {
      error_mapeo("Entero fuera del tipo o rango FHIR.", fila, campo)
    }
    return(if (x >= -2147483647 && x <= 2147483647) as.integer(x) else x)
  }
  if (tipo == "decimal") {
    if (is.numeric(x) && is.finite(x)) {
      x <- texto_decimal(x, fila, campo)
    }
    if (!is.character(x) || !grepl(
        "\\A-?(0|[1-9][0-9]*)(\\.[0-9]+)?([eE][+-]?[0-9]+)?\\z", x, perl = TRUE)) {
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
  if (tipo == "id" && !grepl("\\A[A-Za-z0-9.-]{1,64}\\z", x, perl = TRUE)) {
    error_mapeo("Identificador FHIR no valido.", fila, campo)
  }
  if (tipo %in% c("date", "dateTime", "instant", "time") && !fecha_mapeo(x, tipo)) {
    error_mapeo("Fecha u hora FHIR no valida.", fila, campo)
  }
  x
}

# toJSON() escribe 15 cifras, que evitan ruido como 0.30000000000000004. Un entero
# grande las necesita todas; por encima de 2^53 R ya no lo guarda exacto.
texto_decimal <- function(x, fila, campo) {
  texto <- as.character(jsonlite::toJSON(x, auto_unbox = TRUE, digits = NA))
  if (x != trunc(x) || as.numeric(texto) == x) return(texto)
  if (abs(x) > 9007199254740991) {
    error_mapeo("Un numero tan grande no es exacto en R; pasalo como texto.", fila, campo)
  }
  format(x, scientific = FALSE, trim = TRUE, digits = 16)
}

# format() corta los microsegundos en lugar de redondear: 0,29 daría 0,289999
texto_instante <- function(x) {
  format(as.POSIXct(x) + 5e-7, "%Y-%m-%dT%H:%M:%OS6Z", tz = "UTC")
}

fecha_mapeo <- function(x, tipo) {
  fecha <- "[0-9]{4}(-[0-9]{2}(-[0-9]{2})?)?"
  hora <- "[0-9]{2}:[0-9]{2}:[0-9]{2}(\\.[0-9]+)?"
  zona <- "(Z|[+-][0-9]{2}:[0-9]{2})"
  patron <- switch(tipo, date = fecha, time = hora,
    dateTime = paste0(fecha, "(T", hora, zona, ")?"),
    instant = paste0("[0-9]{4}-[0-9]{2}-[0-9]{2}T", hora, zona))
  if (!grepl(paste0("\\A", patron, "\\z"), x, perl = TRUE)) return(FALSE)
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

recursos_r4_mapeo <- function() {
  if (is.null(.fhirviews$recursos_r4_mapeo)) {
    tipos <- unlist(esquema_mapeo()$recursos_r4, use.names = FALSE)
    e <- new.env(hash = TRUE, parent = emptyenv(), size = length(tipos))
    for (t in tipos) assign(t, TRUE, envir = e)
    .fhirviews$recursos_r4_mapeo <- e
  }
  .fhirviews$recursos_r4_mapeo
}

es_recurso_mapeo <- function(tipo) {
  es_texto(tipo) && exists(tipo, envir = recursos_r4_mapeo(), inherits = FALSE)
}

compilar_vinculo_mapeo <- function(vinculo, tipo) {
  if (is.null(vinculo) || !identical(vinculo$fuerza, "required")) return(NULL)
  es_cc <- identical(tipo, "CodeableConcept")
  es_coding <- identical(tipo, "Coding")
  if (is.null(vinculo$codigos)) {
    return(list(tipo = tipo, es_cc = es_cc, es_coding = es_coding,
                valueSet = vinculo$valueSet, sin_codigos = TRUE))
  }
  cs <- vapply(vinculo$codigos, function(c) isTRUE(c$caseSensitive), logical(1))
  cods <- vapply(vinculo$codigos, function(c) as.character(c$code %||% ""), character(1))
  syss <- vapply(vinculo$codigos, function(c) as.character(c$system %||% ""), character(1))
  list(
    tipo = tipo, es_cc = es_cc, es_coding = es_coding,
    valueSet = vinculo$valueSet, sin_codigos = FALSE,
    cs_code = cods[cs], cs_sys = syss[cs],
    ci_code = tolower(cods[!cs]), ci_sys = syss[!cs]
  )
}

# Reglas de cada nodo, con clave "Tipo|prefijo". Se preparan por recurso, la
# primera vez que se usa, porque el esquema tiene 143.
plan_validacion_mapeo <- function(recurso) {
  esquema <- esquema_mapeo()
  if (is.null(.fhirviews$plan_validacion_r)) {
    .fhirviews$plan_validacion_r <- new.env(hash = TRUE, parent = emptyenv())
  }
  registros <- .fhirviews$plan_validacion_r
  compilar <- function(ctx) {
    clave <- paste(ctx$tipo, ctx$prefijo, sep = "|")
    if (exists(clave, registros, inherits = FALSE)) return(clave)
    assign(clave, NULL, registros)
    inicio <- if (nzchar(ctx$prefijo)) paste0(ctx$prefijo, ".") else ""
    hijos <- names(esquema$esquemas[[ctx$tipo]]) %||% character()
    hijos <- hijos[startsWith(hijos, inicio)]
    hijos <- hijos[!grepl(".", substring(hijos, nchar(inicio) + 1L), fixed = TRUE)]
    grupos <- list()
    campos <- new.env(hash = TRUE, parent = emptyenv())
    for (h in hijos) {
      nombre <- substring(h, nchar(inicio) + 1L)
      e <- esquema$esquemas[[ctx$tipo]][[h]]
      es_eleccion <- endsWith(nombre, "[x]")
      variantes <- if (es_eleccion) {
        con_sufijo(sub("\\[x\\]$", "", nombre), unlist(e$tipos))
      } else nombre
      if (e$min > 0L || length(variantes) > 1L) {
        grupos[[length(grupos) + 1L]] <- list(
          nombre = nombre, variantes = variantes,
          min = as.integer(e$min), es_eleccion = length(variantes) > 1L
        )
      }
      for (variante in variantes) {
        def <- elemento_mapeo(ctx, variante)
        contenido <- identical(def$tipo, "Resource")
        complejo <- (!is.null(def$tipo) && grepl("^[A-Z]", def$tipo)) || !is.null(def$ref)
        siguiente <- if (complejo && !contenido) compilar(def$siguiente) else NULL
        max_num <- if (identical(def$max, "*")) Inf else as.numeric(def$max)
        destinos <- unlist(def$destinos, use.names = FALSE) %||% character()
        assign(variante, list(
          tipo = def$tipo,
          min = as.integer(def$min),
          max = max_num,
          repetido = is.infinite(max_num) || max_num > 1,
          es_referencia = identical(def$tipo, "Reference"),
          contenido = contenido,
          destinos = destinos,
          vinculo = compilar_vinculo_mapeo(def$vinculo, def$tipo),
          siguiente = siguiente
        ), envir = campos)
      }
    }
    # ExampleScenario.instance tiene un campo propio llamado resourceType
    assign(clave, list(tipo = ctx$tipo, grupos = grupos, campos = campos,
                       tipo_propio = exists("resourceType", campos, inherits = FALSE)),
           envir = registros)
    clave
  }
  compilar(list(tipo = recurso, prefijo = ""))
  registros
}

# `locales`: tipos de los recursos contained, con su id como nombre. Dentro de un
# contained incluye "", el recurso que lo contiene (referencia "#").
validar_nodo_mapeado <- function(r, nodo, plan, fila, prefijo = "", locales = NULL) {
  nombres_r <- names(r)
  for (g in nodo$grupos) {
    # Una extension puede explicar por que falta el valor (data-absent-reason)
    presentes <- g$variantes %in% nombres_r | paste0("_", g$variantes) %in% nombres_r
    if (!g$es_eleccion) {
      if (!presentes) {
        error_mapeo("Falta un campo obligatorio o hay tipos de eleccion incompatibles.",
                    fila, paste0(prefijo, g$nombre))
      }
    } else {
      n_eleg <- sum(presentes)
      if ((g$min > 0L && n_eleg == 0L) || n_eleg > 1L) {
        error_mapeo("Falta un campo obligatorio o hay tipos de eleccion incompatibles.",
                    fila, paste0(prefijo, g$nombre))
      }
    }
  }
  for (nombre in nombres_r) {
    if (nombre == "resourceType" && !nodo$tipo_propio) next
    if (es_extension_primitiva(nombre)) {
      validar_extensiones_primitivo(r[[nombre]], plan, fila, paste0(prefijo, nombre, "."), locales)
      next
    }
    def <- get0(nombre, envir = nodo$campos, inherits = FALSE)
    if (is.null(def)) error_mapeo("Campo FHIR desconocido.", fila, paste0(prefijo, nombre))
    val_campo <- r[[nombre]]
    valores <- if (def$repetido) val_campo else list(val_campo)
    n_val <- length(valores)
    if (n_val < def$min || n_val > def$max) {
      error_mapeo("Cardinalidad FHIR incompatible.", fila, paste0(prefijo, nombre))
    }
    if (!is.null(def$vinculo) || def$es_referencia) {
      campo <- paste0(prefijo, nombre)
      for (v in valores) {
        # Hueco de una lista cuya extension esta en el campo con guion bajo
        if (is.null(v)) next
        if (!is.null(def$vinculo)) validar_vinculo_plan(v, def$vinculo, fila, campo)
        if (def$es_referencia) validar_referencia_mapeo(v, def$destinos, fila, campo, locales)
      }
    }
    if (!is.null(def$siguiente)) {
      sub_nodo <- plan[[def$siguiente]]
      sub_prefijo <- paste0(prefijo, nombre, ".")
      for (v in valores) validar_nodo_mapeado(v, sub_nodo, plan, fila, sub_prefijo, locales)
    } else if (def$contenido) {
      for (j in seq_along(valores)) {
        validar_recurso_mapeado(valores[[j]], valores[[j]]$resourceType, fila,
                                paste0(prefijo, nombre, "[", j - 1L, "]."),
                                c(locales, stats::setNames(nodo$tipo, "")))
      }
    }
  }
}

validar_extensiones_primitivo <- function(x, plan, fila, prefijo, locales) {
  elementos <- if (is.null(names(x))) x else list(x)
  nodo <- plan_validacion_mapeo("Element")[["Element|"]]
  for (e in elementos) if (!is.null(e)) {
    validar_nodo_mapeado(e, nodo, plan, fila, prefijo, locales)
  }
}

validar_recurso_mapeado <- function(r, tipo, fila, prefijo = "", locales = NULL) {
  plan <- plan_validacion_mapeo(tipo)
  if (length(r$contained)) {
    locales <- validar_contenidos_mapeo(r, fila)
  }
  validar_nodo_mapeado(r, plan[[paste0(tipo, "|")]], plan, fila, prefijo, locales)
}

# Reglas de FHIR para contained: id propio, sin repetir, y al menos una referencia
# que lo una al recurso (invariante dom-3). Devuelve los tipos por id.
validar_contenidos_mapeo <- function(r, fila) {
  ids <- vapply(r$contained, function(x) x[["id"]] %||% "", character(1))
  if (any(!nzchar(ids)) || anyDuplicated(ids)) {
    error_mapeo("Cada recurso contained necesita un id unico dentro de la fila.", fila, "contained")
  }
  for (id in contenidos_sin_uso(r, ids)) {
    error_mapeo("El recurso contained {.val {id}} no tiene ninguna referencia que lo use.",
                fila, "contained")
  }
  stats::setNames(vapply(r$contained, function(x) x$resourceType, character(1)), ids)
}

# Solo enlazan Reference.reference y los valores canonical, uri o url: un texto
# libre que empieza por "#" no es un enlace.
contenidos_sin_uso <- function(r, ids) {
  usadas <- enlaces_recurso(r)
  propio <- vapply(r$contained, function(x) "#" %in% enlaces_recurso(x), logical(1))
  ids[!paste0("#", ids) %in% usadas & !propio]
}

enlaces_recurso <- function(r) {
  plan <- plan_validacion_mapeo(r$resourceType)
  enlaces_nodo(r, plan[[paste0(r$resourceType, "|")]], plan)
}

enlaces_nodo <- function(r, nodo, plan) {
  unlist(lapply(names(r), function(nombre) {
    if (es_extension_primitiva(nombre)) {
      elementos <- if (is.null(names(r[[nombre]]))) r[[nombre]] else list(r[[nombre]])
      return(lapply(elementos[lengths(elementos) > 0L], enlaces_nodo,
                    plan_validacion_mapeo("Element")[["Element|"]], plan))
    }
    def <- get0(nombre, envir = nodo$campos, inherits = FALSE)
    if (is.null(def)) return(NULL)
    valores <- if (def$repetido) r[[nombre]] else list(r[[nombre]])
    if (def$contenido) return(lapply(valores, enlaces_recurso))
    if (isTRUE(def$tipo %in% c("canonical", "uri", "url"))) return(valores)
    if (is.null(def$siguiente)) return(NULL)
    c(if (def$es_referencia) lapply(valores, `[[`, "reference"),
      lapply(valores, enlaces_nodo, plan[[def$siguiente]], plan))
  }), use.names = FALSE)
}

validar_vinculo_plan <- function(valor, vinculo, fila, campo) {
  if (vinculo$es_cc) {
    valores <- valor$coding %||% list()
    if (!length(valores) || !any(vapply(valores, function(x) !is.null(x$code), logical(1)))) {
      error_mapeo("El binding requerido necesita al menos un Coding con code; text no lo sustituye.", fila, campo)
    }
    if (vinculo$sin_codigos) return(invisible(NULL))
    for (coding in valores) {
      cod <- coding$code
      sys <- coding$system
      if (is.character(cod) && length(cod) == 1L && is.character(sys) && length(sys) == 1L) {
        if ((length(vinculo$cs_code) && any(vinculo$cs_code == cod & vinculo$cs_sys == sys)) ||
            (length(vinculo$ci_code) && any(vinculo$ci_code == tolower(cod) & vinculo$ci_sys == sys))) {
          return(invisible(NULL))
        }
      }
    }
  } else if (vinculo$es_coding) {
    if (vinculo$sin_codigos) return(invisible(NULL))
    cod <- valor$code
    sys <- valor$system
    if (is.character(cod) && length(cod) == 1L && is.character(sys) && length(sys) == 1L) {
      if ((length(vinculo$cs_code) && any(vinculo$cs_code == cod & vinculo$cs_sys == sys)) ||
          (length(vinculo$ci_code) && any(vinculo$ci_code == tolower(cod) & vinculo$ci_sys == sys))) {
        return(invisible(NULL))
      }
    }
  } else {
    if (vinculo$sin_codigos) return(invisible(NULL))
    if (is.character(valor) && length(valor) == 1L) {
      if ((length(vinculo$cs_code) && valor %in% vinculo$cs_code) ||
          (length(vinculo$ci_code) && tolower(valor) %in% vinculo$ci_code)) {
        return(invisible(NULL))
      }
    }
  }
  error_mapeo("El codigo o par system/code no pertenece al ValueSet requerido {.val {vinculo$valueSet}}.",
              fila, campo)
}

validar_vinculo_mapeo <- function(valor, elemento, fila, campo) {
  v <- compilar_vinculo_mapeo(elemento$vinculo, elemento$tipo)
  if (is.null(v)) return(invisible(NULL))
  validar_vinculo_plan(valor, v, fila, campo)
}

validar_destino_referencia <- function(tipo, destinos, fila = NULL, campo) {
  if (is.list(destinos)) destinos <- unlist(destinos, use.names = FALSE)
  if (!es_recurso_mapeo(tipo) ||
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
    if (!grepl("\\A[A-Z][A-Za-z0-9]+\\z", declarada, perl = TRUE)) declarada <- NULL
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
    } else if (!grepl(":", literal, fixed = TRUE)) {
      if (grepl("\\A[A-Z][A-Za-z0-9]+/[A-Za-z0-9.-]{1,64}(/_history/[A-Za-z0-9.-]{1,64})?\\z",
                literal, perl = TRUE)) {
        tipo <- sub("/.*$", "", literal, perl = TRUE)
      } else {
        error_mapeo("Una referencia relativa debe tener la forma Tipo/id.", fila, paste0(campo, ".reference"))
      }
    } else if (startsWith(literal, "https://") || startsWith(literal, "http://")) {
      m <- regmatches(literal, regexec(
        "(?s)\\Ahttps?://.+/([A-Z][A-Za-z0-9]+)/[A-Za-z0-9.-]{1,64}(/_history/[A-Za-z0-9.-]{1,64})?\\z",
        literal, perl = TRUE))[[1]]
      if (length(m)) tipo <- m[2]
    } else if (!grepl("\\A[A-Za-z][A-Za-z0-9+.-]*:", literal, perl = TRUE)) {
      error_mapeo("Una referencia relativa debe tener la forma Tipo/id.", fila, paste0(campo, ".reference"))
    }
  }
  if (!is.null(tipo)) validar_destino_referencia(tipo, destinos, fila, campo)
  if (!is.null(declarada) && !identical(declarada, tipo)) {
    validar_destino_referencia(declarada, destinos, fila, campo)
  }
  if (!is.null(tipo) && !is.null(declarada) && tipo != declarada) {
    error_mapeo("Reference.type no coincide con el tipo de la referencia literal.", fila, campo)
  }
  invisible(NULL)
}
