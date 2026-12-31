#' @rdname spanish_names
#' @export
vista_ejecutar_lotes <- function(archivos, vista, procesar, tamano_lote = 10000L,
                                 estricto = FALSE, servidor = NULL) {
  if (!is.character(archivos) || !length(archivos) || anyNA(archivos) ||
      any(!file.exists(archivos)) || any(dir.exists(archivos))) {
    abortar("{.arg archivos} debe contener rutas a archivos existentes.",
            class = "fhirviews_error")
  }
  if (!is.function(procesar)) {
    abortar("{.arg procesar} debe ser una funci\u00f3n.", class = "fhirviews_error")
  }
  if (!is.logical(estricto) || length(estricto) != 1L || is.na(estricto)) {
    abortar("{.arg estricto} debe ser TRUE o FALSE.", class = "fhirviews_error")
  }
  if (!is.numeric(tamano_lote) || length(tamano_lote) != 1L ||
      is.na(tamano_lote) || !is.finite(tamano_lote) || tamano_lote < 1 ||
      tamano_lote != floor(tamano_lote) || tamano_lote > .Machine$integer.max) {
    abortar("{.arg tamano_lote} debe ser un entero positivo.",
            class = "fhirviews_error")
  }
  servidor <- leer_servidor(servidor)
  registro <- nuevo_registro()
  totales <- list(bloques = 0, recursos = 0, filas = 0)
  indice_archivo <- 0L
  bloque <- 0L
  fallando <- FALSE
  fallar <- function(fase, columna = NULL, motivo = NULL, tipo = NULL) {
    fallando <<- TRUE
    mensaje <- tr("No se pudo completar el bloque {bloque} en la fase {.val {tr(fase)}}.")
    if (!is.null(columna)) mensaje <- paste0(mensaje, tr(" Columna {.field {columna}}."))
    if (!is.null(tipo)) mensaje <- paste0(mensaje, tr(" Tipo esperado: {.code {tipo}}."))
    detalle <- switch(motivo %||% "",
      falta_type = tr("Declare type para esta columna."),
      tipo_no_admitido = tr("Use un tipo primitivo de FHIR R4."),
      ramas_incompatibles = tr("Las ramas deben declarar el mismo tipo y collection."),
      tipo_incompatible = tr("Los valores deben respetar el tipo declarado."),
      numero_no_finito = tr("La entrada contiene numeros no finitos."), "")
    if (nzchar(detalle)) mensaje <- paste(mensaje, detalle)
    abortar(mensaje,
      class = c(if (fase == "esquema") "fhirviews_error_esquema",
                "fhirviews_error_lotes", "fhirviews_error"),
      bloque = bloque, fase = fase, columna = columna, motivo = motivo,
      tipo_esperado = tipo,
      indice_archivo = indice_archivo, completados = totales,
      call = NULL, parent = NULL)
  }
  paso <- function(expr, fase) {
    if (!estricto) return(force(expr))
    tryCatch(withCallingHandlers(force(expr), warning = function(w) {
      # Los avisos del motor o de lectura no pueden permitir un bloque parcial.
      if (fase != "procesar") fallar(fase)
    }), error = function(e) {
      # Solo reenviar errores creados por esta invocacion, no los del destino
      # ni los de una llamada anidada que use la misma clase de condicion.
      if (fallando) {
        fallando <<- FALSE
        stop(e)
      }
      columna <- if (fase == "evaluacion" && is.list(e) &&
                     es_texto(e$columna) && e$columna %in% names(contrato)) e$columna
      motivo <- if (fase == "lectura" && inherits(e, "fhirviews_error_json_strict")) e$reason
      fallar(fase, columna, motivo)
    })
  }
  vista <- paso(vista_leer(vista), "esquema")
  contrato <- if (estricto) contrato_lotes(vista, function(nm, motivo) {
    fallar("esquema", nm, motivo)
  })
  convertir <- if (estricto) function(valores, def, nombre) {
    convertir_lote_estricto(valores, contrato[[nombre]],
                            function() fallar("esquema", nombre, "tipo_incompatible",
                                               contrato[[nombre]]$type))
  }
  m <- motor_actual()
  inicio <- m$tamano()
  on.exit(m$liberar(inicio), add = TRUE)
  leer_archivo <- function(archivo) {
    modo <- if (estricto) "rb" else "rt"
    con <- paso(if (grepl("\\.gz$", archivo, ignore.case = TRUE)) {
      gzfile(archivo, open = modo)
    } else file(archivo, open = modo), "lectura")
    on.exit(paso(close(con), "lectura"))
    leer <- if (estricto) lector_ndjson_estricto(con, tamano_lote) else function() {
      readLines(con, n = tamano_lote, warn = FALSE, encoding = "UTF-8")
    }
    leidas <- 0
    repeat {
      bloque <<- totales$bloques + 1
      # Marcar como UTF-8 en lugar de convertir en la conexión: la conversión
      # pierde las tildes si R no usa UTF-8
      lineas <- paso(leer(), "lectura")
      if (!length(lineas)) break
      paso(comprobar_utf8(lineas, archivo, leidas), "lectura")
      if (leidas == 0) lineas[1L] <- quitar_bom(lineas[1L])
      leidas <- leidas + length(lineas)
      lineas <- lineas[nzchar(trimws(lineas))]
      if (!length(lineas)) next
      # Lectura directa en el motor; si no es posible (errores, numeros no
      # finitos), la lectura en R da el mismo error de siempre
      cargados <- paso(cargar_textos_vista(lineas, vista$resource, m), "lectura")
      recursos <- NULL
      if (is.null(cargados)) {
        # No usar el lector permisivo con arreglos de cadenas: una cadena
        # se podría interpretar como un nombre de archivo.
        recursos <- paso(if (estricto) {
          strict_json_resources(lapply(seq_along(lineas), function(i) {
            strict_json_parts(lineas[[i]], i, 128L)
          }))
        } else recursos_ndjson(lineas), "lectura")
        if (estricto && !numeros_finitos_lote(recursos)) {
          fallar("lectura", motivo = "numero_no_finito")
        }
      } else if (estricto) {
        paso(strict_json_batch(lineas), "lectura")
      }
      n_recursos <- if (is.null(cargados)) length(recursos) else cargados$n
      tabla <- paso(con_servidor(m, servidor, registro, ejecutar_vista(
        recursos, vista, validar = FALSE, convertir = convertir,
        cargados = cargados)), "evaluacion")
      m$liberar(inicio)
      if (estricto && !identical(names(tabla), unname(columnas_vista(vista)))) fallar("esquema")
      paso(procesar(tabla, bloque), "procesar")
      totales$bloques <<- bloque
      totales$recursos <<- totales$recursos + n_recursos
      totales$filas <<- totales$filas + nrow(tabla)
      rm(recursos, cargados, tabla, lineas)
    }
  }
  for (i in seq_along(archivos)) {
    indice_archivo <- i
    leer_archivo(archivos[[i]])
  }
  # Al final y una sola vez: no detiene el modo estricto
  avisar_servidores(servidor, registro$externas)
  invisible(totales)
}

# readLines(warn = FALSE) trunca en el primer NUL, y skipNul = TRUE lo
# eliminaría. Revisar los bytes antes de convertir a texto. Se guardan los
# saltos del trozo actual para respetar el límite incluso con lotes de una
# línea. No se rechaza una última línea sin salto ni se parte un carácter.
lector_ndjson_estricto <- function(con, n) {
  trozo <- raw()
  inicio <- 1L
  saltos <- integer()
  usados <- 0L
  function() {
    faltan <- n
    partes <- list()
    while (faltan > 0L) {
      if (inicio > length(trozo)) {
        trozo <<- readBin(con, "raw", n = 65536L)
        if (!length(trozo)) break
        saltos <<- which(trozo == as.raw(10L))
        usados <<- 0L
        inicio <<- 1L
      }
      tomar <- min(faltan, length(saltos) - usados)
      usados <<- usados + tomar
      faltan <- faltan - tomar
      fin <- if (faltan == 0L) saltos[[usados]] else length(trozo)
      parte <- trozo[seq.int(inicio, fin)]
      if (any(parte == as.raw(0L))) strict_json_stop("raw_nul")
      partes[[length(partes) + 1L]] <- parte
      inicio <<- fin + 1L
    }
    if (!length(partes)) return(character())
    texto <- rawToChar(do.call(c, partes))
    lineas <- strsplit(texto, "\n", fixed = TRUE, useBytes = TRUE)[[1L]]
    Encoding(lineas) <- "UTF-8"
    lineas
  }
}

# Contrato independiente de los datos y consistente entre ramas de unionAll.
contrato_lotes <- function(vista, fallar) {
  tipos <- c("base64Binary", "boolean", "canonical", "code", "date", "dateTime",
             "decimal", "id", "instant", "integer", "markdown", "oid",
             "positiveInt", "string", "time", "unsignedInt", "uri", "url", "uuid", "xhtml")
  contrato <- list()
  visitar <- function(s) {
    for (cl in s$column) {
      if (is.null(cl$type)) fallar(cl$name, "falta_type")
      if (!cl$type %in% tipos) fallar(cl$name, "tipo_no_admitido")
      firma <- list(type = cl$type, collection = isTRUE(cl$collection))
      if (!is.null(contrato[[cl$name]]) && !identical(contrato[[cl$name]], firma)) {
        fallar(cl$name, "ramas_incompatibles")
      }
      contrato[[cl$name]] <<- firma
    }
    for (sub in c(s$select, s$unionAll)) visitar(sub)
  }
  for (s in vista$select) visitar(s)
  contrato
}

# Validar cada valor antes de unlist(): evita coerciones de mezclas a texto.
convertir_lote_estricto <- function(valores, def, fallar) {
  tipo <- def$type
  prototipo <- vector_tipo(tipo)
  escalar <- function(x) {
    if (is.null(x)) return(prototipo[NA_integer_])
    if (!is.atomic(x) || length(x) != 1L) fallar()
    if (is.na(x) && !is.nan(x)) return(prototipo[NA_integer_])
    if (tipo == "boolean") {
      if (!is.logical(x)) fallar()
      return(x)
    }
    if (tipo %in% c(tipos_enteros, tipos_decimales)) {
      if (!is.numeric(x) || !is.finite(x)) fallar()
      if (tipo == "decimal") return(as.double(x))
      if (x != round(x) || abs(x) > .Machine$integer.max ||
          (tipo == "positiveInt" && x <= 0) ||
          (tipo == "unsignedInt" && x < 0)) fallar()
      return(as.integer(x))
    }
    if (!is.character(x)) fallar()
    x
  }
  if (def$collection) {
    return(lapply(valores, function(x) {
      if (!length(x)) return(prototipo)
      vapply(x, escalar, prototipo[NA_integer_], USE.NAMES = FALSE)
    }))
  }
  vapply(valores, escalar, prototipo[NA_integer_], USE.NAMES = FALSE)
}

# Comprobar la entrada antes de que V8 serialice no finitos como null.
numeros_finitos_lote <- function(x) {
  if (is.numeric(x)) return(all(is.finite(x)))
  if (is.list(x)) return(all(vapply(x, numeros_finitos_lote, logical(1))))
  TRUE
}
