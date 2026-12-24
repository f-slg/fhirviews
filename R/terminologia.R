#' @rdname spanish_names
#' @export
tx_expandir <- function(con, valueset, filtro = NULL, max = Inf,
                        tamano_pagina = 1000L, parametros = list()) {
  comprobar_conexion(con)
  vs <- leer_valueset(valueset)
  if (!is.null(filtro)) texto_simple(filtro, "filtro")
  if (!is.numeric(max) || length(max) != 1L || is.na(max) || max < 1) {
    abortar("{.arg max} debe ser un n\u00famero mayor que 0.",
            class = "fhirviews_error")
  }
  if (!is.numeric(tamano_pagina) || length(tamano_pagina) != 1L ||
      is.na(tamano_pagina) || tamano_pagina < 1) {
    abortar("{.arg tamano_pagina} debe ser un n\u00famero mayor que 0.",
            class = "fhirviews_error")
  }
  extra <- parametros_busqueda(parametros)
  if (!is.null(filtro)) extra$filter <- filtro

  codigos <- list()
  total <- NULL
  expansion <- NULL
  desde <- 0
  anterior <- NULL
  repeat {
    cuantos <- min(tamano_pagina, max - length(codigos))
    pagina <- c(extra, list(offset = format(desde, scientific = FALSE),
                            count = format(cuantos, scientific = FALSE)))
    res <- operacion_tx(con, "ValueSet/$expand", vs, pagina)
    datos <- res$datos
    if (!identical(datos$resourceType, "ValueSet") || is.null(datos$expansion)) {
      abortar(c(
        "El servidor no devolvi\u00f3 un ValueSet expandido.",
        "x" = "Devolvi\u00f3 {.val {datos$resourceType %||% 'nada'}}."
      ), class = "fhirviews_error")
    }
    exp <- datos$expansion
    if (is.null(expansion)) {
      expansion <- exp[setdiff(names(exp), "contains")]
      expansion$url <- datos$url
      total <- exp$total
    }
    recibidos <- aplanar_contains(exp$contains)
    n_recibidos <- length(exp$contains)
    # Un servidor que ignora offset repite la primera pagina
    if (n_recibidos > 0L && identical(exp$contains[[1]], anterior)) {
      advertir(c(
        "El servidor repiti\u00f3 la misma p\u00e1gina de la expansi\u00f3n; se
         detiene la paginaci\u00f3n.",
        "i" = "Puede que no admita {.field offset}: prueba con un
               {.arg tamano_pagina} mayor."
      ), class = "fhirviews_aviso")
      break
    }
    anterior <- if (n_recibidos > 0L) exp$contains[[1]]
    codigos <- c(codigos, recibidos)
    desde <- desde + n_recibidos
    if (n_recibidos == 0L || length(codigos) >= max ||
        (!is.null(total) && desde >= total) ||
        (is.null(total) && n_recibidos < cuantos) ||
        n_recibidos > cuantos) {
      break
    }
  }
  if (length(codigos) > max) codigos <- codigos[seq_len(max)]
  tabla <- tabla_codigos(codigos)
  attr(tabla, "valueset") <- datos$url %||% vs$url
  attr(tabla, "total") <- total
  attr(tabla, "expansion") <- expansion
  tabla
}

#' @rdname spanish_names
#' @export
tx_buscar_codigo <- function(con, sistema, codigo, version = NULL,
                             propiedades = NULL) {
  comprobar_conexion(con)
  texto_simple(sistema, "sistema")
  texto_simple(codigo, "codigo")
  parametros <- list(system = sistema, code = codigo)
  if (!is.null(version)) parametros$version <- texto_simple(version, "version")
  if (!is.null(propiedades)) {
    if (!is.character(propiedades)) {
      abortar("{.arg propiedades} debe ser un vector de caracteres.",
              class = "fhirviews_error")
    }
    parametros$property <- propiedades
  }
  res <- peticion_json(con, "GET", "CodeSystem/$lookup",
                       parametros = parametros)
  p <- res$datos$parameter
  designaciones <- Filter(function(x) identical(x$name, "designation"), p)
  props <- Filter(function(x) identical(x$name, "property"), p)
  resultado <- list(
    sistema = sistema,
    codigo = codigo,
    nombre = valor_parametro(p, "name"),
    version = valor_parametro(p, "version"),
    display = valor_parametro(p, "display"),
    designaciones = data.frame(
      idioma = vapply(designaciones, function(d) valor_parametro(d$part, "language"),
                      character(1)),
      uso = vapply(designaciones, function(d) valor_parametro(d$part, "use"),
                   character(1)),
      valor = vapply(designaciones, function(d) valor_parametro(d$part, "value"),
                     character(1)),
      stringsAsFactors = FALSE
    ),
    propiedades = data.frame(
      propiedad = vapply(props, function(d) valor_parametro(d$part, "code"),
                         character(1)),
      valor = vapply(props, function(d) valor_parametro(d$part, "value"),
                     character(1)),
      descripcion = vapply(props, function(d) {
        valor_parametro(d$part, "description")
      }, character(1)),
      stringsAsFactors = FALSE
    )
  )
  attr(resultado, "respuesta") <- res$datos
  resultado
}

#' @rdname spanish_names
#' @export
tx_validar_codigo <- function(con, valueset, sistema, codigo, display = NULL,
                              lote = TRUE) {
  comprobar_conexion(con)
  vs <- leer_valueset(valueset)
  if (!is.character(codigo) || length(codigo) == 0L || anyNA(codigo)) {
    abortar("{.arg codigo} debe ser un vector de caracteres sin {.code NA}.",
            class = "fhirviews_error")
  }
  n <- length(codigo)
  if (!is.character(sistema) || !length(sistema) %in% c(1L, n) ||
      anyNA(sistema)) {
    abortar(
      "{.arg sistema} debe ser un texto o un vector del largo de {.arg codigo}.",
      class = "fhirviews_error")
  }
  if (!is.null(display) && (!is.character(display) || length(display) != n)) {
    abortar(
      "{.arg display} debe ser un vector de caracteres del largo de {.arg codigo}.",
      class = "fhirviews_error")
  }
  if (!rlang::is_bool(lote)) {
    abortar("{.arg lote} debe ser {.code TRUE} o {.code FALSE}.",
            class = "fhirviews_error")
  }
  sistema <- rep_len(sistema, n)
  parametros <- lapply(seq_len(n), function(i) {
    p <- list(system = sistema[[i]], code = codigo[[i]])
    if (!is.null(display) && !is.na(display[[i]])) p$display <- display[[i]]
    p
  })
  ruta <- "ValueSet/$validate-code"
  filas <- NULL
  # Solo con el ValueSet por URL: las entradas son GET. Un POST a
  # ValueSet/$validate-code dentro de un batch lo toman algunos servidores
  # (HAPI) como la creación de un recurso Parameters.
  if (lote && n > 1L && is.null(vs$recurso)) {
    grupos <- split(seq_len(n), ceiling(seq_len(n) / 100L))
    filas <- tryCatch(
      unlist(lapply(grupos, function(g) {
        validar_en_lote(con, ruta, vs, parametros[g])
      }), recursive = FALSE, use.names = FALSE),
      fhirviews_error_lote = function(e) NULL
    )
  }
  if (is.null(filas)) {
    filas <- lapply(parametros, function(p) {
      fila_validacion(operacion_tx(con, ruta, vs, p)$datos)
    })
  }
  data.frame(
    sistema = sistema,
    codigo = codigo,
    valido = vapply(filas, function(f) f$valido, logical(1)),
    display = vapply(filas, function(f) f$display, character(1)),
    mensaje = vapply(filas, function(f) f$mensaje, character(1)),
    stringsAsFactors = FALSE
  )
}

#' @rdname spanish_names
#' @export
vista_con_valueset <- function(vista, expansion, ruta = "code.coding",
                               nombre = "vs", columna = NULL) {
  vista <- vista_leer(vista)
  texto_simple(ruta, "ruta")
  texto_simple(nombre, "nombre")
  if (!grepl("^[A-Za-z_][A-Za-z0-9_]*$", nombre)) {
    abortar(c(
      "{.arg nombre} debe ser un nombre v\u00e1lido de FHIRPath.",
      "i" = "Usa letras, n\u00fameros y {.code _}, sin empezar con un n\u00famero."
    ), class = "fhirviews_error")
  }
  if (!is.data.frame(expansion) || !all(c("system", "code") %in% names(expansion))) {
    abortar(
      "{.arg expansion} debe ser un {.cls data.frame} con las columnas
       {.field system} y {.field code}, como el de {.fn tx_expandir}.",
      class = "fhirviews_error")
  }
  sistemas <- as.character(expansion$system)
  codigos <- as.character(expansion$code)
  vacios <- is.na(sistemas) | !nzchar(sistemas) | is.na(codigos) | !nzchar(codigos)
  if (any(vacios)) {
    abortar(
      "{sum(vacios)} c\u00f3digo{?s} de {.arg expansion} no tiene{?n} {.field system} o {.field code}.",
      class = "fhirviews_error")
  }
  if (length(codigos) == 0L) {
    abortar("{.arg expansion} no tiene c\u00f3digos.",
            class = "fhirviews_error")
  }

  if (any(grepl("|", codigos, fixed = TRUE))) {
    abortar("Los c\u00f3digos no pueden contener {.code |}.",
            class = "fhirviews_error")
  }

  unicos <- unique(sistemas)
  sufijo <- if (length(unicos) == 1L) "" else paste0("_", seq_along(unicos))
  partes_nombre <- if (is_api_en()) c("_system", "_codes") else
    c("_sistema", "_codigos")
  nombres_sis <- paste0(nombre, partes_nombre[1], sufijo)
  nombres_cod <- paste0(nombre, partes_nombre[2], sufijo)
  existentes <- vapply(vista$constant, function(k) as.character(k$name %||% NA),
                       character(1))
  repetidas <- intersect(c(nombres_sis, nombres_cod), existentes)
  if (length(repetidas) > 0L) {
    abortar(c(
      "La vista ya tiene la constante {.code %{repetidas[1]}}.",
      "i" = "Usa otro {.arg nombre}."
    ), class = "fhirviews_error")
  }
  listas <- vapply(unicos, function(u) {
    paste0("|", paste(unique(codigos[sistemas == u]), collapse = "|"), "|")
  }, character(1), USE.NAMES = FALSE)
  partes <- sprintf("(system = %%%s and %%%s.contains('|' & code & '|'))",
                    nombres_sis, nombres_cod)
  if (length(partes) == 1L) partes <- substr(partes, 2L, nchar(partes) - 1L)
  condicion <- sprintf("%s.where(%s).exists()", ruta,
                       paste(partes, collapse = " or "))

  nuevas <- Map(function(ns, s, nc, l) {
    list(list(name = ns, valueUri = s), list(name = nc, valueString = l))
  }, nombres_sis, unicos, nombres_cod, listas)
  vista$constant <- c(vista$constant, unlist(unname(nuevas), recursive = FALSE))
  if (is.null(columna)) {
    vista$where <- c(vista$where, list(list(path = condicion)))
  } else {
    texto_simple(columna, "columna")
    if (columna %in% columnas_vista(vista)) {
      abortar("La vista ya tiene la columna {.field {columna}}.",
              class = "fhirviews_error")
    }
    vista$select <- c(vista$select, list(list(column = list(list(
      name = columna, path = condicion, type = "boolean")))))
  }
  vista_leer(vista)
}

# --- Internas ----------------------------------------------------------------

# ValueSet: URL canónica (se envía como `url`) o recurso (se envía en un
# Parameters con POST)
leer_valueset <- function(valueset) {
  if (is.character(valueset) && length(valueset) == 1L && !is.na(valueset) &&
      !grepl("^\\s*[[{]", valueset) && !file.exists(valueset)) {
    return(list(url = texto_simple(valueset, "valueset")))
  }
  if (is.character(valueset) && length(valueset) == 1L && !is.na(valueset)) {
    datos <- parsear_json(cuerpo_json(valueset))
  } else if (is.list(valueset)) {
    datos <- unclass(valueset)
  } else {
    abortar(
      "{.arg valueset} debe ser una URL can\u00f3nica, un ValueSet como lista,
       texto JSON o la ruta a un archivo.",
      class = "fhirviews_error", call = NULL)
  }
  if (!identical(datos$resourceType, "ValueSet")) {
    abortar(c(
      "{.arg valueset} no es un recurso ValueSet.",
      "x" = "Su {.field resourceType} es {.val {datos$resourceType %||% 'ninguno'}}."
    ), class = "fhirviews_error", call = NULL)
  }
  list(url = if (es_texto(datos$url)) datos$url, recurso = datos)
}

# Resultado de $validate-code (Parameters, u OperationOutcome si el servidor
# no pudo validar el código)
fila_validacion <- function(datos) {
  if (identical(datos$resourceType, "OperationOutcome")) {
    mensajes <- tabla_outcome(datos)$mensaje
    mensajes <- mensajes[!is.na(mensajes)]
    return(list(valido = NA, display = NA_character_,
                mensaje = if (length(mensajes)) paste(mensajes, collapse = "; ")
                  else NA_character_))
  }
  p <- datos$parameter
  resultado <- Filter(function(x) identical(x$name, "result"), p)
  list(valido = if (length(resultado)) isTRUE(resultado[[1]]$valueBoolean) else NA,
       display = valor_parametro(p, "display"),
       mensaje = valor_parametro(p, "message"))
}

# Valida varios códigos en un Bundle batch. Si el servidor no responde con
# un batch-response de la misma cantidad de entradas, lanza un error de clase
# fhirviews_error_lote para volver a la validación de a uno.
validar_en_lote <- function(con, ruta, vs, parametros) {
  entradas <- lapply(parametros, function(p) {
    list(request = list(method = "GET", url = agregar_consulta(
      ruta, c(list(url = vs$url), p))))
  })
  bundle <- list(resourceType = "Bundle", type = "batch", entry = entradas)
  no_admite <- function(...) {
    rlang::abort(tr("El servidor no admite batch."), class = "fhirviews_error_lote")
  }
  res <- tryCatch(peticion_json(con, "POST", "", cuerpo = cuerpo_json(bundle),
                                 reintentar = c(429L, 503L)),
                  fhirviews_error_http = no_admite)
  respuesta <- res$datos
  if (!identical(respuesta$resourceType, "Bundle") ||
      !identical(respuesta$type, "batch-response") ||
      length(respuesta$entry) != length(parametros)) {
    no_admite()
  }
  lapply(respuesta$entry, function(e) {
    if (is.null(e$resource)) {
      return(list(valido = NA, display = NA_character_,
                  mensaje = paste(tr("El servidor respondi\u00f3"),
                                  e$response$status %||% tr("sin estado"))))
    }
    fila_validacion(e$resource)
  })
}

# Operación sobre un ValueSet: GET con `url` o POST con el recurso en un
# Parameters
operacion_tx <- function(con, ruta, vs, parametros) {
  if (is.null(vs$recurso)) {
    return(peticion_json(con, "GET", ruta,
                         parametros = c(list(url = vs$url), parametros)))
  }
  peticion_json(con, "POST", ruta, reintentar = c(429L, 503L),
                cuerpo = cuerpo_json(parameters_tx(vs, parametros)))
}

# Tipo FHIR de los parámetros de $expand y $validate-code. Los servidores
# estrictos (HAPI) rechazan, por ejemplo, un `system` enviado como
# valueString: "expects type UriType".
tipos_parametros_tx <- c(
  url = "valueUri", system = "valueUri", valueSetVersion = "valueString",
  code = "valueCode", display = "valueString", version = "valueString",
  filter = "valueString", displayLanguage = "valueCode",
  offset = "valueInteger", count = "valueInteger",
  activeOnly = "valueBoolean", includeDesignations = "valueBoolean",
  includeDefinition = "valueBoolean", excludeNested = "valueBoolean",
  excludeNotForUI = "valueBoolean", excludePostCoordinated = "valueBoolean",
  abstract = "valueBoolean"
)

# Parameters de una operación con el ValueSet como recurso
parameters_tx <- function(vs, parametros) {
  param <- function(nombre, valor) {
    tipo <- tipos_parametros_tx[nombre]
    if (is.na(tipo)) tipo <- "valueString"
    valor <- switch(tipo,
      valueInteger = as.integer(valor),
      valueBoolean = as.logical(valor),
      as.character(valor)
    )
    stats::setNames(list(nombre, valor), c("name", tipo))
  }
  # Un parámetro repetido por cada elemento de un vector
  otros <- unlist(unname(Map(function(n, v) lapply(v, param, nombre = n),
                             names(parametros), parametros)),
                  recursive = FALSE)
  list(resourceType = "Parameters", parameter = c(
    list(list(name = "valueSet", resource = vs$recurso)), otros))
}

aplanar_contains <- function(contains) {
  unlist(lapply(contains, function(k) {
    propio <- if (!isTRUE(k$abstract) && es_texto(k$code)) list(k)
    c(propio, aplanar_contains(k$contains))
  }), recursive = FALSE)
}

tabla_codigos <- function(codigos) {
  campo <- function(nm) {
    vapply(codigos, function(k) {
      v <- k[[nm]]
      if (is.null(v)) NA_character_ else as.character(v)
    }, character(1))
  }
  tabla <- data.frame(system = campo("system"), code = campo("code"),
                      display = campo("display"), stringsAsFactors = FALSE)
  version <- campo("version")
  if (any(!is.na(version))) tabla$version <- version
  tabla
}

# Valor de un parámetro (value[x]) de un Parameters como texto
valor_parametro <- function(p, nombre) {
  for (x in p) {
    if (identical(x$name, nombre)) {
      campo <- grep("^value", names(x), value = TRUE)
      if (length(campo) == 0L) return(NA_character_)
      v <- x[[campo[1]]]
      if (is.list(v)) {
        # Coding: sistema|codigo (display)
        if (!is.null(v$code)) {
          return(paste0(if (!is.null(v$system)) paste0(v$system, "|"), v$code,
                        if (!is.null(v$display)) paste0(" (", v$display, ")")))
        }
        return(as.character(a_json(v, unbox = TRUE)))
      }
      return(as.character(v))
    }
  }
  NA_character_
}
