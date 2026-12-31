# Claves de las referencias (getReferenceKey) y servidor de los datos.
#
# Una referencia relativa (Patient/1) apunta al servidor del que salieron los
# datos. Una absoluta (https://otro.org/fhir/Patient/1) puede apuntar a otro, y
# allí el mismo id es otro recurso. Con `servidor`, esas referencias se quedan
# sin clave: SQL on FHIR pide una colección vacía cuando no se puede resolver.
# Sin `servidor` no se puede saber cuál es el propio y solo se avisa si hay
# referencias absolutas a varios.

# Referencia completa, incluida la versión opcional. Una ruta relativa debe
# empezar por el tipo: //otro.org/Patient/1 no pertenece al servidor local.
# Grupos: servidor (vacío si es relativa), tipo e id. Debe ser igual a la de
# inst/js/fhirviews.js y válida en RE2 (DuckDB).
patron_referencia <- paste0(
  "^(?:([A-Za-z][A-Za-z0-9+.-]*://[^/?#@\\x00-\\x20\\x7f]+(?:/[^?#\\x00-\\x20\\x7f]*)?)/)?",
  "([A-Z][A-Za-z0-9]*)/([A-Za-z0-9.-]{1,64})(?:/_history/[A-Za-z0-9.-]{1,64})?$")

# Reference.type puede abreviar la URL de la definición de un recurso.
# No deducir el tipo solo por el último tramo de una URL de otro perfil.
patron_tipo_referencia <- "^(?:https?://hl7[.]org/fhir/StructureDefinition/)?([A-Z][A-Za-z0-9]*)$"

# Direcciones del servidor, comparables entre sí, o NULL
leer_servidor <- function(servidor) {
  if (is.null(servidor)) {
    return(NULL)
  }
  if (!is.character(servidor) || !length(servidor) || anyNA(servidor) ||
      !all(grepl("^https?://[^/?#@[:space:][:cntrl:]]+(/[^?#[:space:][:cntrl:]]*)?$",
                 servidor, ignore.case = TRUE))) {
    abortar(c(
      "{.arg servidor} debe ser la direcci\u00f3n del servidor FHIR.",
      "i" = "Por ejemplo, {.val https://servidor.org/fhir}."
    ), class = "fhirviews_error", call = NULL)
  }
  unique(normalizar_base(servidor))
}

# Sin barra final y con el protocolo y el nombre del servidor en minúsculas
normalizar_base <- function(x) {
  x <- sub("/+$", "", x)
  sub("^([^:]+://[^/]+)", "\\L\\1", x, perl = TRUE)
}

normalizar_base_sql <- function(x) {
  sprintf(paste0("(lower(regexp_extract(%1$s, '^[^:]+://[^/]+')) || ",
                 "regexp_replace(rtrim(%1$s, '/'), '^[^:]+://[^/]+', ''))"), x)
}

# Reúne las direcciones de otros servidores de una ejecución (o de todos sus
# lotes): un vector de "Tipo/id" por servidor
nuevo_registro <- function() {
  registro <- new.env(parent = emptyenv())
  registro$externas <- list()
  registro
}

# Evalúa `codigo` con el servidor en el motor, que es compartido: al terminar
# vuelve a quedar sin servidor
con_servidor <- function(m, servidor, registro, codigo) {
  m$servidor(servidor)
  on.exit(m$servidor(NULL), add = TRUE)
  res <- force(codigo)
  registro$externas <- c(registro$externas, m$externas())
  res
}

# Un solo aviso por ejecución. `externas`: lista con nombre (servidor) de
# "Tipo/id", o vector con nombre con cuántos hay
avisar_servidores <- function(servidor, externas) {
  bases <- sort(unique(names(externas)))
  if (!length(bases) || (is.null(servidor) && length(bases) < 2L)) {
    return(invisible(NULL))
  }
  mostrar <- utils::head(bases, 5L)
  if (length(bases) > 5L) mostrar <- c(mostrar, "...")
  if (is.null(servidor)) {
    advertir(c(
      "Hay referencias a {length(bases)} servidores: {.url {mostrar}}.",
      "!" = "El mismo id en dos servidores da la misma clave.",
      "i" = "Indica el de tus datos con {.arg servidor}."
    ), class = c("fhirviews_aviso_servidores", "fhirviews_aviso"),
    servidores = bases)
    return(invisible(NULL))
  }
  n <- if (is.list(externas)) {
    sum(vapply(bases, function(b) {
      length(unique(unlist(externas[names(externas) == b])))
    }, integer(1)))
  } else {
    sum(externas)
  }
  advertir(c(
    "Quedaron sin clave las referencias a {n} recurso{?s} de otros servidores: {.url {mostrar}}.",
    "i" = "La direcci\u00f3n completa est\u00e1 en {.field reference}."
  ), class = c("fhirviews_aviso_servidores", "fhirviews_aviso"),
  servidores = bases, n = n)
}

# --- DuckDB --------------------------------------------------------------------
#
# Una consulta no puede avisar, así que se hace otra con la misma vista (mismos
# select, forEach y where), donde cada columna que es una clave devuelve la
# referencia de la que sale. Se marca solo la llamada final del árbol FHIRPath,
# sin recortar la expresión como texto. Se conservan los tipos de cada rama de
# unionAll y el servidor en where y forEach. Las claves dentro de una expresión
# mayor (a.getReferenceKey() = b) no se revisan.

vista_de_referencias <- function(vista) {
  claves <- character()
  columna <- function(col) {
    arbol <- fp_analizar(col$path)
    if (identical(arbol$t, "llamada") && identical(arbol$fn, "getReferenceKey")) {
      claves <<- c(claves, col$name)
      arbol$externas <- TRUE
    } else {
      arbol <- list(t = "vacio")
    }
    list(name = col$name, path = arbol, type = "Reference", collection = TRUE)
  }
  parte <- function(s) {
    if (!is.null(s$column)) s$column <- lapply(s$column, columna)
    if (!is.null(s$select)) s$select <- lapply(s$select, parte)
    if (!is.null(s$unionAll)) s$unionAll <- lapply(s$unionAll, parte)
    s
  }
  vista$select <- lapply(vista$select, parte)
  list(vista = vista, claves = unique(claves))
}

# Número de recursos de otros servidores, por servidor
externas_duckdb <- function(con, vista, origen, servidor) {
  revision <- vista_de_referencias(vista)
  if (!length(revision$claves)) {
    return(NULL)
  }
  trad <- traducir_vista(revision$vista, origen, servidor, columna_sql = fp_sql)
  columnas <- paste(sprintf("SELECT unnest(%s) AS x FROM v", comillas(revision$claves)),
                    collapse = " UNION ALL ")
  datos <- DBI::dbGetQuery(con, sprintf(paste0(
    "WITH v AS (%s), t AS (%s), ",
    "q AS (SELECT %s AS b, (x->>'t') || '/' || (x->>'i') AS k FROM t) ",
    "SELECT b, count(DISTINCT k) AS n FROM q%s GROUP BY b"),
    unclass(trad$sql), columnas, normalizar_base_sql("(x->>'b')"),
    if (is.null(servidor)) "" else
      sprintf(" WHERE b NOT IN (%s)", paste(texto_sql(servidor), collapse = ", "))))
  stats::setNames(as.numeric(datos$n), datos$b)
}
