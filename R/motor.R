# Motores de FHIRPath
#
# El motor de vistas no llama a fhirpath.js directamente: usa un "motor", una
# lista de funciones con esta interfaz:
#
#   cargar(recursos)                      -> enteros (un nodo por recurso)
#   cargar_textos(textos, tipo)           -> list(ids, n): nodos de los recursos
#                                            de ese tipo y total de recursos,
#                                            sin crear listas de R, o NULL si
#                                            los textos necesitan la lectura
#                                            normal (errores, casos raros)
#   recursos_json(textos, campo, enteros) -> un texto JSON por recurso
#   grafo_carga(textos)                   -> tipo, id y referencias de cada
#                                            recurso, para ordenar una carga
#   armar_bundle(textos, tipo, metodo, urn) -> texto JSON del Bundle
#   evaluar(ids, expresion, variables, por_nodo, modo, estricto = FALSE)
#     estricto: rechaza resultados numericos no finitos antes de serializar
#                                         (por_nodo: lista con nombre de
#                                         vectores, un valor por nodo)
#                                         -> lista, un elemento por nodo:
#                                            valores (modo "valores") o
#                                            enteros de nodos (modo "nodos")
#   validar(expresion)                    -> TRUE o error
#   desconocido(contexto, expresion)      -> list(campo, tipo) con el primer
#                                            elemento que no existe en el
#                                            modelo, o NULL
#   es_recurso(tipo)                      -> TRUE si es un recurso de R4
#   tipo(contexto, expresion)             -> list(tipo, ruta) con el tipo FHIR
#                                            del resultado, o NULL si no se
#                                            puede deducir sin datos
#   tabla(ids, maximo)                    -> list(campos, columnas) para
#                                            fhir_tabla()
#   tamano()                              -> nodos guardados
#   liberar(desde)                        -> descarta los nodos desde `desde`
#   version()                             -> versión de la biblioteca
#
# Hoy existe el motor "v8" (fhirpath.js en V8). Un motor escrito en R solo
# tendría que implementar la misma interfaz y registrarse en motor_crear().

.fhirviews <- new.env(parent = emptyenv())

motores_disponibles <- function() {
  "v8"
}

# Devuelve el motor elegido con options(fhirviews.motor = ...), creándolo la
# primera vez.
motor_actual <- function() {
  nombre <- package_option("engine", "motor", "v8")
  if (!is.character(nombre) || length(nombre) != 1L ||
      !nombre %in% motores_disponibles()) {
    abortar(c(
      "El motor de FHIRPath {.val {nombre}} no est\u00e1 disponible.",
      "i" = "Motores disponibles: {.val {motores_disponibles()}}."
    ), class = "fhirviews_error")
  }
  m <- .fhirviews$motores[[nombre]]
  if (is.null(m)) {
    m <- motor_crear(nombre)
    if (is.null(.fhirviews$motores)) .fhirviews$motores <- list()
    .fhirviews$motores[[nombre]] <- m
  }
  m
}

motor_crear <- function(nombre) {
  switch(nombre,
    v8 = motor_v8()
  )
}

# Lee el archivo en binario: fhirpath.min.js contiene bytes 0x1A (Ctrl-Z) en
# las tablas del analizador ANTLR, y en Windows la lectura en modo texto
# (como la de V8::source()) los toma como fin de archivo y corta el script.
cargar_js <- function(ct, ruta) {
  codigo <- rawToChar(readBin(ruta, "raw", file.size(ruta)))
  Encoding(codigo) <- "UTF-8"
  invisible(ct$eval(codigo))
}

ruta_js <- function(...) {
  system.file("js", ..., package = "fhirviews", mustWork = TRUE)
}

# --- Motor V8 ----------------------------------------------------------------

motor_v8 <- function() {
  ct <- V8::v8()
  ct$eval("var window = globalThis;")
  cargar_js(ct, ruta_js("fhirpath", "fhirpath.min.js"))
  cargar_js(ct, ruta_js("fhirpath", "fhirpath.r4.min.js"))
  cargar_js(ct, ruta_js("lossless-json", "lossless-json.js"))
  cargar_js(ct, ruta_js("fhirviews.js"))

  llamar <- function(codigo, expresion = NULL) {
    texto <- tryCatch(
      ct$eval(codigo),
      error = function(e) error_fhirpath(conditionMessage(e), expresion)
    )
    jsonlite::fromJSON(texto, simplifyVector = FALSE)
  }

  list(
    nombre = "v8",
    version = function() ct$eval("fhirviews.version()"),
    servidor = function(bases) {
      ct$eval(sprintf("fhirviews.servidor(%s)",
                      if (is.null(bases)) "null" else a_json(I(bases))))
      invisible(NULL)
    },
    externas = function() {
      lapply(llamar("JSON.stringify(fhirviews.externas())"),
             function(x) as.character(unlist(x)))
    },
    recursos_json = function(textos, campo = NULL, enteros = FALSE) {
      ct$assign("fhirviews_entrada", I(textos))
      on.exit(ct$eval("fhirviews_entrada = null;"))
      res <- llamar(sprintf(
        "JSON.stringify(fhirviews.recursosJSON(fhirviews_entrada, %s, %s))",
        if (is.null(campo)) "null" else a_json(campo, unbox = TRUE),
        if (enteros) "true" else "false"))
      as.character(unlist(res))
    },
    serializar_recursos = function(recursos) {
      ct$assign("fhirviews_entrada", as.character(a_json(recursos)))
      on.exit(ct$eval("fhirviews_entrada = null;"))
      as.character(unlist(llamar(paste0(
        "JSON.stringify(fhirviews.serializarRecursos(fhirviews_entrada))"))))
    },
    grafo_carga = function(textos) {
      ct$assign("fhirviews_entrada", I(enc2utf8(textos)))
      on.exit(ct$eval("fhirviews_entrada = null;"))
      jsonlite::fromJSON(ct$eval(
        "JSON.stringify(fhirviews.grafoCarga(fhirviews_entrada))"))
    },
    armar_bundle = function(textos, tipo, metodo, urn) {
      ct$assign("fhirviews_entrada",
                list(textos = I(enc2utf8(textos)), urn = I(urn)))
      on.exit(ct$eval("fhirviews_entrada = null;"))
      texto <- ct$eval(sprintf(
        "fhirviews.armarBundle(fhirviews_entrada.textos, %s, %s, fhirviews_entrada.urn)",
        a_json(tipo, unbox = TRUE),
        if (is.null(metodo)) "null" else a_json(metodo, unbox = TRUE)))
      Encoding(texto) <- "UTF-8"
      texto
    },
    cargar = function(recursos) {
      fuente <- attr(recursos, "fuente")
      if (!is.null(fuente)) {
        # Texto JSON original: V8 lo lee sin pasar por jsonlite::toJSON()
        inicio <- as.integer(ct$eval("fhirviews.tamano()"))
        ct$assign("fhirviews_entrada", I(fuente))
        ids <- llamar(sprintf(
          "JSON.stringify(fhirviews.cargarTextos(fhirviews_entrada, %s))",
          if (is.null(fuente_alineada(recursos))) "false" else "true"))
        ct$eval("fhirviews_entrada = null;")
        ids <- as.integer(unlist(ids))
        if (length(ids) == length(recursos)) {
          return(ids)
        }
        ct$eval(sprintf("fhirviews.liberar(%d)", inicio))
      }
      ct$assign("fhirviews_entrada",
                as.character(a_json(unclass(sin_fuente(recursos)))))
      ids <- llamar("JSON.stringify(fhirviews.cargar(fhirviews_entrada))")
      ct$eval("fhirviews_entrada = null;")
      as.integer(unlist(ids))
    },
    cargar_textos = function(textos, tipo) {
      inicio <- as.integer(ct$eval("fhirviews.tamano()"))
      ct$assign("fhirviews_entrada", I(enc2utf8(textos)))
      on.exit(ct$eval("fhirviews_entrada = null;"))
      res <- tryCatch(
        jsonlite::fromJSON(ct$eval(sprintf(
          "JSON.stringify(fhirviews.cargarTipo(fhirviews_entrada, %s))",
          a_json(tipo, unbox = TRUE)))),
        error = function(e) NULL)
      if (is.null(res)) {
        ct$eval(sprintf("fhirviews.liberar(%d)", inicio))
        return(NULL)
      }
      list(ids = as.integer(res$ids), n = res$n)
    },
    evaluar = function(ids, expresion, variables = NULL, por_nodo = NULL,
                       modo = c("valores", "nodos"), estricto = FALSE) {
      modo <- match.arg(modo)
      if (length(ids) == 0L) {
        return(list())
      }
      # JSON.stringify convierte Infinity/NaN en null: comprobar antes de
      # serializar para que el contrato estricto no los confunda con ausentes.
      reemplazo <- if (estricto) paste0(
        ", function(k, v) { if (typeof v === 'number' && !Number.isFinite(v)) ",
        "throw new Error('Resultado numerico no finito'); return v; }") else ""
      codigo <- sprintf(
        "JSON.stringify(fhirviews.evaluar(%s, %s, %s, %s, %s)%s)",
        jsonlite::toJSON(as.integer(ids)),
        a_json(expresion, unbox = TRUE),
        a_json_variables(variables),
        if (is.null(por_nodo)) "null" else
          jsonlite::toJSON(por_nodo, digits = NA, na = "null"),
        a_json(modo, unbox = TRUE), reemplazo
      )
      res <- llamar(codigo, expresion)
      if (modo == "nodos") {
        res <- lapply(res, function(x) as.integer(unlist(x)))
      }
      res
    },
    tipo = function(contexto, expresion) {
      res <- llamar(sprintf("JSON.stringify(fhirviews.tipo(%s, %s))",
                            a_json(contexto, unbox = TRUE),
                            a_json(expresion, unbox = TRUE)), expresion)
      if (is.null(res$tipo)) NULL else res
    },
    desconocido = function(contexto, expresion) {
      res <- llamar(sprintf("JSON.stringify(fhirviews.desconocido(%s, %s))",
                            a_json(contexto, unbox = TRUE),
                            a_json(expresion, unbox = TRUE)), expresion)
      if (is.null(res$campo)) NULL else res
    },
    es_recurso = function(tipo) {
      isTRUE(ct$eval(sprintf("fhirviews.esRecurso(%s)",
                             a_json(tipo, unbox = TRUE))) == "true")
    },
    modelo_r4 = function() {
      ct$eval(paste0(
        "JSON.stringify({p: fhirpath_r4_model.path2Type,",
        " t: fhirpath_r4_model.type2Parent,",
        " c: fhirpath_r4_model.choiceTypePaths,",
        " o: fhirpath_r4_model.pathsDefinedElsewhere})"))
    },
    validar = function(expresion) {
      llamar(sprintf("JSON.stringify(fhirviews.validar(%s))",
                     a_json(expresion, unbox = TRUE)), expresion)
      invisible(TRUE)
    },
    tabla = function(ids, maximo) {
      texto <- tryCatch(
        ct$eval(sprintf("JSON.stringify(fhirviews.tabla(%s, %d))",
                        jsonlite::toJSON(as.integer(ids)), as.integer(maximo))),
        error = function(e) error_fhirpath(conditionMessage(e))
      )
      res <- jsonlite::fromJSON(texto, simplifyVector = FALSE)
      # Cada columna pasa a un vector (null a NA) con el tipo común de sus
      # valores, como unlist()
      list(campos = as.character(unlist(res$campos)),
           columnas = lapply(res$columnas, jsonlite::fromJSON,
                             simplifyVector = TRUE))
    },
    tamano = function() as.integer(ct$eval("fhirviews.tamano()")),
    liberar = function(desde = 0L) {
      ct$eval(sprintf("fhirviews.liberar(%d)", as.integer(desde)))
      invisible(NULL)
    }
  )
}

# --- JSON y variables --------------------------------------------------------

a_json <- function(x, unbox = FALSE) {
  if (unbox) {
    return(jsonlite::toJSON(x, auto_unbox = TRUE))
  }
  jsonlite::toJSON(x, auto_unbox = TRUE, null = "null", na = "null",
                   digits = NA)
}

a_json_variables <- function(variables) {
  if (length(variables) == 0L) {
    return("{}")
  }
  a_json(preparar_variables(variables))
}

# Las fechas y horas de R se pasan como literales de FHIRPath para que se
# comparen como fechas y no como texto.
preparar_variables <- function(variables) {
  if (length(variables) == 0L) {
    return(structure(list(), names = character()))
  }
  if (is.null(names(variables)) || any(names(variables) == "")) {
    abortar("Todas las variables deben tener nombre.",
            class = "fhirviews_error")
  }
  lapply(variables, function(v) {
    if (inherits(v, "Date")) {
      list(literal = paste0("@", format(v, "%Y-%m-%d")))
    } else if (inherits(v, "POSIXt")) {
      list(literal = paste0("@", format(v, "%Y-%m-%dT%H:%M:%S", tz = "UTC"),
                            "Z"))
    } else {
      v
    }
  })
}

error_fhirpath <- function(mensaje, expresion = NULL) {
  mensaje <- tr(sub("^Error: ", "", mensaje))
  mensaje <- paste(strsplit(mensaje, "\n", fixed = TRUE)[[1]], collapse = "; ")
  abortar(c(
    if (is.null(expresion)) "Error al evaluar FHIRPath." else
      "Error al evaluar la expresi\u00f3n FHIRPath {.code {expresion}}.",
    "x" = "{mensaje}"
  ), class = c("fhirviews_error_fhirpath", "fhirviews_error"), call = NULL)
}
