# English names of the exported functions and their arguments
#
# The engine is written with Spanish names. Each English function calls its
# Spanish counterpart inside api_en(), which makes messages mention the English
# names and lets a few functions return English constants and templates.

function_names <- c(
  addin_peticion = "addin_request",
  addin_vista = "addin_view",
  fhir_actualizar = "fhir_update",
  fhir_auth_backend = "fhir_auth_backend_service",
  fhir_auth_cliente = "fhir_auth_client",
  fhir_auth_interactiva = "fhir_auth_interactive",
  fhir_borrar = "fhir_delete",
  fhir_buscar = "fhir_search",
  fhir_capacidades = "fhir_capabilities",
  fhir_componente_rust = "fhir_rust_component",
  fhir_conectar = "fhir_connect",
  fhir_conexion_activa = "fhir_active_connection",
  fhir_contar = "fhir_count",
  fhir_crear = "fhir_create",
  fhir_crear_bundle = "fhir_bundle",
  fhir_desconectar = "fhir_disconnect",
  fhir_desde_sql = "fhir_from_sql",
  fhir_desde_sql_lotes = "fhir_from_sql_batches",
  fhir_desde_tabla = "fhir_from_table",
  fhir_disponible = "fhir_available",
  fhir_ejecutar_texto = "fhir_run_text",
  fhir_escribir = "fhir_write",
  fhir_everything = "fhir_get_everything",
  fhir_exportar = "fhir_export",
  fhir_exportar_cancelar = "fhir_export_cancel",
  fhir_exportar_estado = "fhir_export_status",
  fhir_historial = "fhir_history",
  fhir_leer = "fhir_read",
  fhir_mapa = "fhir_mapping",
  fhir_mapa_campos = "fhir_mapping_fields",
  fhir_mapa_codigos = "fhir_mapping_codes",
  fhir_mapa_recursos = "fhir_mapping_resources",
  fhir_mapa_revisar = "fhir_mapping_check",
  fhir_parchar = "fhir_patch",
  fhir_peticion = "fhir_send_request",
  fhir_recursos = "fhir_resources",
  fhir_recursos_estrictos = "fhir_resources_strict",
  fhir_smart_configuracion = "fhir_smart_configuration",
  fhir_subir = "fhir_upload",
  fhir_tabla = "fhir_table",
  fhir_validar = "fhir_validate",
  fhir_vista = "fhir_view",
  fhirviews_motor = "fhirviews_engine",
  fhirviews_version_fhirpath = "fhirviews_fhirpath_version",
  tx_buscar_codigo = "tx_lookup",
  tx_expandir = "tx_expand",
  tx_validar_codigo = "tx_validate_code",
  vista_catalogo = "view_catalog",
  vista_con_valueset = "view_with_valueset",
  vista_conformidad = "view_conformance",
  vista_crear = "view_create",
  vista_duckdb = "view_duckdb",
  vista_ejecutar = "view_run",
  vista_ejecutar_duckdb = "view_run_duckdb",
  vista_ejecutar_lotes = "view_run_batches",
  vista_fhirpath = "view_fhirpath",
  vista_json = "view_json",
  vista_leer = "view_read",
  vista_plantilla = "view_template",
  vista_sql = "view_sql",
  vista_validar = "view_validate"
)

# `desde` depends on the function: see argument_name()
argument_names <- c(
  alcances = "scopes", archivo = "file", archivos = "files",
  autenticacion = "auth", binario = "binary", bonito = "pretty",
  cabeceras = "headers", cache_disco = "cache_disk", campo = "field", campos = "fields",
  carpeta = "dir", clave_privada = "private_key", codigo = "code",
  columna = "column", columnas = "columns",
  columnas_recurso = "resource_columns", como_recursos = "as_resources",
  componente = "component", constantes = "constants",
  contrasena = "password", cuerpo = "body", datos = "data",
  descargar = "download", desde = "from", diferido = "lazy",
  directorio = "dir", envio = "secret_in", esperar = "wait",
  estricto = "strict", expresion = "expression", filtro = "filter",
  filtros = "type_filters", formato = "format", grupo = "group",
  incluir_vacios = "keep_empty", informe = "report", intervalo = "interval",
  lote = "batch", mapa = "mapping", max_caracteres = "max_chars",
  max_errores = "max_errors", max_espera = "max_wait", max_paginas = "max_pages",
  metodo = "method", motor = "engine", nivel = "level",
  nombre = "name", obligatorios = "required", origen = "source", panel = "pane",
  parametros = "params", parche = "patch", perfil = "profile",
  por_cada = "for_each", procesar = "callback", profundidad = "depth",
  progreso = "progress", propiedades = "properties",
  recurso = "resource", recursos = "resources", redireccion = "redirect_uri",
  referencias = "references", ruta = "path", secreto = "secret",
  servidor = "server", si_no_existe = "if_none_exist", simplificar = "simplify", sistema = "system", sobrescribir = "overwrite",
  tabla = "table", tamano_lote = "batch_size", tamano_pagina = "page_size",
  texto = "text", tiempo = "timeout", tipo = "type", tipos = "types",
  url_autorizacion = "authorize_url", url_token = "token_url",
  validar = "validate", verificar = "verify", vista = "view",
  vistas = "views"
)

# Runs `code` on behalf of the English function that calls it
api_en <- function(code) {
  before <- .fhirviews$api
  .fhirviews$api <- parent.frame()
  on.exit(.fhirviews$api <- before, add = TRUE)
  force(code)
}

is_api_en <- function() !is.null(.fhirviews$api)

argument_name <- function(x) {
  if (!is_api_en()) return(x)
  known <- x %in% names(argument_names)
  since <- x == "desde" & exists("since", envir = .fhirviews$api, inherits = FALSE)
  x[known] <- argument_names[x[known]]
  x[since] <- "since"
  unname(x)
}

# Replaces the names inside a message template
use_english_names <- function(x) {
  replace <- function(x, pattern, f) {
    where <- gregexpr(pattern, x, perl = TRUE)
    regmatches(x, where) <- lapply(regmatches(x, where), function(m) {
      if (length(m) == 0L) m else f(m)
    })
    x
  }
  labels <- names(x)
  x <- replace(x, paste0("\\b(", paste(names(function_names), collapse = "|"),
                         ")\\b"),
               function(m) unname(function_names[m]))
  x <- replace(x, "(?<=\\{\\.arg )[a-z_]+(?=\\})", argument_name)
  x <- replace(x, "[a-z_]+(?= = (TRUE|FALSE|\\\"))", argument_name)
  x <- gsub("level = \"grupo\"", "level = \"group\"", x, fixed = TRUE)
  names(x) <- labels
  x
}

# Option with an English and a Spanish name; the English one wins
package_option <- function(en, es, default = NULL) {
  getOption(paste0("fhirviews.", en),
            getOption(paste0("fhirviews.", es), default))
}

rename_columns <- function(x, names_en) {
  i <- match(names(x), names(names_en))
  names(x)[!is.na(i)] <- unname(names_en[i[!is.na(i)]])
  x
}
