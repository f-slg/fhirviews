# Ayudas para escribir y revisar un mapa: qué destinos hay, qué códigos admiten
# y qué filas de la tabla tienen problemas.

#' @rdname spanish_names
#' @export
fhir_mapa_campos <- function(recurso, profundidad = 2, obligatorios = FALSE) {
  comprobar_recurso_mapeo(recurso)
  if (!is.numeric(profundidad) || length(profundidad) != 1L ||
      !profundidad %in% 0:profundidad_maxima) {
    error_mapeo("{.arg profundidad} debe ser un entero entre 0 y {profundidad_maxima}.")
  }
  if (!is.logical(obligatorios) || length(obligatorios) != 1L || is.na(obligatorios)) {
    error_mapeo("{.arg obligatorios} debe ser TRUE o FALSE.")
  }
  x <- campos_nodo_mapeo(list(tipo = recurso, prefijo = ""), as.integer(profundidad),
                         new.env(parent = emptyenv()))
  # fhir_mapa() exige el id aunque en FHIR sea opcional
  x$obligatorio[x$campo == "id"] <- TRUE
  x <- as.data.frame(x, stringsAsFactors = FALSE)
  if (obligatorios) {
    x <- x[x$obligatorio, , drop = FALSE]
    rownames(x) <- NULL
  }
  x
}

#' @rdname spanish_names
#' @export
fhir_mapa_codigos <- function(recurso, campo) {
  comprobar_recurso_mapeo(recurso)
  if (!es_texto(campo)) {
    error_mapeo("{.arg campo} debe ser un destino, por ejemplo {.val status}.")
  }
  vinculo <- vinculo_ruta_mapeo(campo, recurso)
  if (is.null(vinculo) || !identical(vinculo$fuerza, "required")) {
    error_mapeo(c("El campo no tiene un binding requerido en FHIR R4: el paquete no limita sus codigos.",
      if (!is.null(vinculo$valueSet)) "i" = "Su binding es {.val {vinculo$fuerza}}, con el ValueSet {.val {vinculo$valueSet}}."),
      campo = campo)
  }
  if (is.null(vinculo$codigos)) {
    error_mapeo("El esquema incluido no enumera los codigos del ValueSet {.val {vinculo$valueSet}}.",
                campo = campo)
  }
  texto <- function(nombre) {
    vapply(vinculo$codigos, function(x) as.character(x[[nombre]] %||% NA), character(1))
  }
  data.frame(codigo = texto("code"), sistema = texto("system"))
}

#' @rdname spanish_names
#' @export
fhir_mapa_revisar <- function(datos, mapa, max_errores = 100) {
  comprobar_datos_mapeo(datos, mapa)
  if (!is.numeric(max_errores) || length(max_errores) != 1L || is.na(max_errores) ||
      max_errores < 1) {
    error_mapeo("{.arg max_errores} debe ser un numero mayor o igual que 1.")
  }
  n <- nrow(datos)
  prep <- preparar_construccion_mapeo(datos, mapa)
  ids <- ids_revisados(prep, n)
  hallazgos <- list()
  anotar <- function(fila, error) {
    campo <- error$campo %||% NA_character_
    mensaje <- if (inherits(error, "rlang_error")) error$message else conditionMessage(error)
    hallazgos[[length(hallazgos) + 1L]] <<- list(
      fila = fila, id = ids$valores[fila], campo = campo,
      mensaje = gsub("\\s+", " ", cli::ansi_strip(mensaje)))
  }
  recursos <- vector("list", n)
  for (i in seq_len(n)) {
    if (length(hallazgos) >= max_errores) break
    error <- tryCatch({
      r <- construir_fila_preparada(prep, i)
      validar_recurso_mapeado(r, mapa$recurso, i)
      recursos[[i]] <- r
      NULL
    }, error = identity)
    if (!is.null(error)) anotar(i, error)
    # El id se revisa siempre, salvo que ya sea el error de la fila
    if (!is.null(ids$errores[[i]]) && !identical(error$campo, "id") &&
        length(hallazgos) < max_errores) {
      anotar(i, ids$errores[[i]])
    }
  }
  # fhir_desde_tabla() tambien falla si un recurso valido no se puede escribir
  if (length(hallazgos) < max_errores) {
    validas <- which(lengths(recursos) > 0L)
    escribir <- function(filas) {
      tryCatch({
        motor_actual()$serializar_recursos(recursos[filas])
        NULL
      }, error = identity)
    }
    if (length(validas) && !is.null(escribir(validas))) {
      for (i in validas) {
        error <- escribir(i)
        if (!is.null(error)) anotar(i, error)
        if (length(hallazgos) >= max_errores) break
      }
    }
  }
  columna <- function(nombre, tipo) vapply(hallazgos, `[[`, tipo, nombre)
  x <- data.frame(fila = columna("fila", integer(1)), id = columna("id", character(1)),
                  campo = columna("campo", character(1)),
                  mensaje = columna("mensaje", character(1)))
  x <- x[order(x$fila), , drop = FALSE]
  rownames(x) <- NULL
  x
}

# Id de cada fila, y el error de las que no lo tienen o lo repiten
ids_revisados <- function(prep, n) {
  k <- match("id", prep$destinos)
  valores <- rep(NA_character_, n)
  errores <- vector("list", n)
  for (i in seq_len(n)) {
    x <- if (prep$es_campo[k]) prep$cols[[k]] else prep$const_vals[[k]]
    id <- tryCatch(valor_mapeo(if (prep$es_campo[k]) x[[i]] else x, "id", i, "id",
                               prep$refs[[k]]), error = identity)
    if (inherits(id, "error")) errores[[i]] <- id else if (!is.null(id)) valores[i] <- id
  }
  invalidos <- lengths(errores) > 0L
  malos <- which(!invalidos & (is.na(valores) | duplicated(valores) |
                                 duplicated(valores, fromLast = TRUE)))
  if (length(malos)) {
    error <- tryCatch(
      error_mapeo("Cada fila debe producir un id no vacio y unico.", campo = "id"),
      error = identity)
    errores[malos] <- list(error)
  }
  list(valores = valores, errores = errores)
}

comprobar_recurso_mapeo <- function(recurso) {
  if (!es_texto(recurso) || !recurso %in% esquema_mapeo()$recursos) {
    error_mapeo("{.arg recurso} debe ser un recurso R4 admitido; consulta fhir_mapa_recursos().")
  }
}

# Cada nivel multiplica las filas; con mas, la tabla deja de ser util
profundidad_maxima <- 5L

# Tipos cuyo binding se aplica al codigo que contienen
tipos_codificados <- c("code", "string", "uri", "Coding", "CodeableConcept",
                       "Quantity", "SimpleQuantity")

# Binding que hereda un hijo: de CodeableConcept a coding y de ahi a code
vinculo_heredado <- function(vinculo, tipo, nombre) {
  hereda <- switch(tipo %||% "", CodeableConcept = "coding", Coding = , Quantity = ,
                   SimpleQuantity = "code", "")
  if (nombre == hereda) vinculo else NULL
}

# Hijos directos de un nodo del esquema, con las elecciones ya separadas
hijos_nodo_mapeo <- function(ctx) {
  esquema <- esquema_mapeo()$esquemas[[ctx$tipo]]
  inicio <- if (nzchar(ctx$prefijo)) paste0(ctx$prefijo, ".") else ""
  rutas <- names(esquema)[startsWith(names(esquema), inicio)]
  nombres <- substring(rutas, nchar(inicio) + 1L)
  directos <- !grepl(".", nombres, fixed = TRUE)
  unlist(lapply(which(directos), function(i) {
    if (!endsWith(nombres[i], "[x]")) return(list(list(nombre = nombres[i], eleccion = NA_character_)))
    tipos <- unlist(esquema[[rutas[i]]]$tipos)
    variantes <- con_sufijo(sub("\\[x\\]$", "", nombres[i]), tipos)
    lapply(variantes, function(v) {
      list(nombre = v, eleccion = if (length(tipos) > 1L) nombres[i] else NA_character_)
    })
  }), recursive = FALSE)
}

# Filas de un nodo hasta `profundidad`, con rutas relativas a el. Los tipos se
# repiten mucho y pueden ser recursivos: cada nodo se calcula una vez por nivel.
campos_nodo_mapeo <- function(ctx, profundidad, cache) {
  clave <- paste(ctx$tipo, ctx$prefijo, profundidad, sep = "|")
  if (!is.null(cache[[clave]])) return(cache[[clave]])
  partes <- list()
  raiz <- ctx$tipo %in% esquema_mapeo()$recursos && !nzchar(ctx$prefijo)
  for (h in hijos_nodo_mapeo(ctx)) {
    # Se admiten en todos los objetos, pero listarlos cada vez taparia el resto
    if (!raiz && h$nombre %in% c("id", "extension", "modifierExtension")) next
    e <- elemento_mapeo(ctx, h$nombre)
    if (identical(e$max, "0")) next
    tipo <- e$tipo %||% "BackboneElement"
    campo <- paste0(h$nombre, if (e$max == "*" || as.numeric(e$max) > 1) "[0]")
    vinculo <- if (tipo %in% tipos_codificados) e$vinculo
    obligatorio <- e$min > 0L && is.na(h$eleccion)
    partes[[length(partes) + 1L]] <- list(
      campo = campo, tipo = tipo, min = as.integer(e$min), max = e$max,
      # Una eleccion obligatoria se marca, pero basta una de sus variantes
      obligatorio = e$min > 0L, eleccion = h$eleccion,
      referencias = if (tipo == "Reference") destinos_texto(e$destinos) else NA_character_,
      valueset = vinculo$valueSet %||% NA_character_,
      binding = vinculo$fuerza %||% NA_character_)
    if (!grepl("^[A-Z]", tipo) || profundidad == 0L ||
        tipo %in% c("Resource", "Extension")) next
    hijo <- campos_nodo_mapeo(e$siguiente, profundidad - 1L, cache)
    if (!is.null(vinculo)) hijo <- poner_vinculo(hijo, vinculo, tipo)
    if (tipo == "Reference") {
      hijo$referencias[hijo$campo == "reference"] <- destinos_texto(e$destinos)
    }
    hijo$campo <- paste0(campo, ".", hijo$campo)
    hijo$obligatorio <- hijo$obligatorio & obligatorio
    partes[[length(partes) + 1L]] <- hijo
  }
  x <- do.call(Map, c(list(f = c), partes))
  cache[[clave]] <- x
  x
}

destinos_texto <- function(destinos) {
  destinos <- unlist(destinos, use.names = FALSE)
  if (length(destinos)) paste(destinos, collapse = ", ") else NA_character_
}

# Pasa el binding de un elemento a los codigos que contiene
poner_vinculo <- function(hijo, vinculo, tipo) {
  destinos <- switch(tipo, CodeableConcept = c("coding[0]", "coding[0].code"), "code")
  i <- hijo$campo %in% destinos
  hijo$valueset[i] <- vinculo$valueSet %||% NA_character_
  hijo$binding[i] <- vinculo$fuerza %||% NA_character_
  hijo
}

# Binding de un destino, que puede ser un campo primitivo o el objeto que lo
# contiene (clinicalStatus o clinicalStatus.coding[0].code). Los indices se omiten.
vinculo_ruta_mapeo <- function(campo, recurso) {
  ctx <- list(tipo = recurso, prefijo = "")
  tipos <- names(esquema_mapeo()$esquemas)
  tipo <- NULL
  vinculo <- NULL
  nombres <- sub("\\[[0-9]*\\]$", "", strsplit(campo, ".", fixed = TRUE)[[1]])
  for (nombre in nombres) {
    if (identical(tipo, "Resource")) {
      error_mapeo("Para un campo de contained, indica en {.arg recurso} el tipo contenido y el campo sin ese prefijo.",
                  campo = campo)
    }
    # Un campo primitivo no tiene esquema propio
    e <- if (isTRUE(ctx$tipo %in% tipos)) elemento_mapeo(ctx, nombre)
    if (is.null(e)) error_mapeo("El destino no existe en FHIR R4.", campo = campo)
    vinculo <- (if (isTRUE(e$tipo %in% tipos_codificados)) e$vinculo) %||%
      vinculo_heredado(vinculo, tipo, nombre)
    tipo <- e$tipo
    ctx <- e$siguiente
  }
  vinculo
}
