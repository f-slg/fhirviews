#' Spanish names of the functions
#'
#' The package was first published with Spanish names. They still work, with the same
#' behaviour, so existing code does not have to change. Each one is equivalent to an English
#' function, which has the full documentation:
#'
#' | Spanish | English |
#' |---|---|
#' | `addin_peticion()` | [addin_request()] |
#' | `addin_vista()` | [addin_view()] |
#' | `fhir_actualizar()` | [fhir_update()] |
#' | `fhir_auth_backend()` | [fhir_auth_backend_service()] |
#' | `fhir_auth_cliente()` | [fhir_auth_client()] |
#' | `fhir_auth_interactiva()` | [fhir_auth_interactive()] |
#' | `fhir_borrar()` | [fhir_delete()] |
#' | `fhir_buscar()` | [fhir_search()] |
#' | `fhir_capacidades()` | [fhir_capabilities()] |
#' | `fhir_componente_rust()` | [fhir_rust_component()] |
#' | `fhir_conectar()` | [fhir_connect()] |
#' | `fhir_conexion_activa()` | [fhir_active_connection()] |
#' | `fhir_contar()` | [fhir_count()] |
#' | `fhir_crear()` | [fhir_create()] |
#' | `fhir_crear_bundle()` | [fhir_bundle()] |
#' | `fhir_desconectar()` | [fhir_disconnect()] |
#' | `fhir_desde_sql()` | [fhir_from_sql()] |
#' | `fhir_desde_tabla()` | [fhir_from_table()] |
#' | `fhir_disponible()` | [fhir_available()] |
#' | `fhir_ejecutar_texto()` | [fhir_run_text()] |
#' | `fhir_escribir()` | [fhir_write()] |
#' | `fhir_everything()` | [fhir_get_everything()] |
#' | `fhir_exportar()` | [fhir_export()] |
#' | `fhir_exportar_cancelar()` | [fhir_export_cancel()] |
#' | `fhir_exportar_estado()` | [fhir_export_status()] |
#' | `fhir_historial()` | [fhir_history()] |
#' | `fhir_leer()` | [fhir_read()] |
#' | `fhir_mapa()` | [fhir_mapping()] |
#' | `fhir_mapa_campos()` | [fhir_mapping_fields()] |
#' | `fhir_mapa_codigos()` | [fhir_mapping_codes()] |
#' | `fhir_mapa_recursos()` | [fhir_mapping_resources()] |
#' | `fhir_mapa_revisar()` | [fhir_mapping_check()] |
#' | `fhir_parchar()` | [fhir_patch()] |
#' | `fhir_peticion()` | [fhir_send_request()] |
#' | `fhir_recursos()` | [fhir_resources()] |
#' | `fhir_recursos_estrictos()` | [fhir_resources_strict()] |
#' | `fhir_smart_configuracion()` | [fhir_smart_configuration()] |
#' | `fhir_subir()` | [fhir_upload()] |
#' | `fhir_tabla()` | [fhir_table()] |
#' | `fhir_validar()` | [fhir_validate()] |
#' | `fhir_vista()` | [fhir_view()] |
#' | `fhirviews_motor()` | [fhirviews_engine()] |
#' | `fhirviews_version_fhirpath()` | [fhirviews_fhirpath_version()] |
#' | `tx_buscar_codigo()` | [tx_lookup()] |
#' | `tx_expandir()` | [tx_expand()] |
#' | `tx_validar_codigo()` | [tx_validate_code()] |
#' | `vista_catalogo()` | [view_catalog()] |
#' | `vista_con_valueset()` | [view_with_valueset()] |
#' | `vista_conformidad()` | [view_conformance()] |
#' | `vista_crear()` | [view_create()] |
#' | `vista_duckdb()` | [view_duckdb()] |
#' | `vista_ejecutar()` | [view_run()] |
#' | `vista_ejecutar_duckdb()` | [view_run_duckdb()] |
#' | `vista_ejecutar_lotes()` | [view_run_batches()] |
#' | `vista_fhirpath()` | [view_fhirpath()] |
#' | `vista_json()` | [view_json()] |
#' | `vista_leer()` | [view_read()] |
#' | `vista_plantilla()` | [view_template()] |
#' | `vista_sql()` | [view_sql()] |
#' | `vista_validar()` | [view_validate()] |
#'
#' The Spanish functions return Spanish column names (for example `severidad` instead of
#' `severity`), accept Spanish values (`nivel = "paciente"` instead of `level = "patient"`,
#' `envio = "cabecera"` instead of `secret_in = "header"`) and use the Spanish view templates
#' (`vista_plantilla("pacientes")` instead of `view_template("patients")`). Both sets of functions
#' can be mixed: connections, resources, views and mappings are the same objects.
#'
#' @param con Same argument as in the English function.
#' @param recurso Same as `resource` in the English function.
#' @param id Same argument as in the English function.
#' @param clave_privada Same as `private_key` in the English function.
#' @param alcances Same as `scopes` in the English function.
#' @param kid Same argument as in the English function.
#' @param contrasena Same as `password` in the English function.
#' @param url_token Same as `token_url` in the English function.
#' @param secreto Same as `secret` in the English function.
#' @param envio Same as `secret_in` in the English function.
#' @param url_autorizacion Same as `authorize_url` in the English function.
#' @param redireccion Same as `redirect_uri` in the English function.
#' @param cache_disco Same as `cache_disk` in the English function.
#' @param ... Same argument as in the English function.
#' @param parametros Same as `params` in the English function.
#' @param max_paginas Same as `max_pages` in the English function.
#' @param progreso Same as `progress` in the English function.
#' @param binario Same as `binary` in the English function.
#' @param fallback Same argument as in the English function.
#' @param tiempo Same as `timeout` in the English function.
#' @param url Same argument as in the English function.
#' @param token Same argument as in the English function.
#' @param cabeceras Same as `headers` in the English function.
#' @param verificar Same as `verify` in the English function.
#' @param panel Same as `pane` in the English function.
#' @param autenticacion Same as `auth` in the English function.
#' @param con_db Same argument as in the English function.
#' @param sql Same argument as in the English function.
#' @param mapa Same as `mapping` in the English function.
#' @param componente Same as `component` in the English function.
#' @param datos Same as `data` in the English function.
#' @param texto Same as `text` in the English function.
#' @param recursos Same as `resources` in the English function.
#' @param archivo Same as `file` in the English function.
#' @param formato Same as `format` in the English function.
#' @param nivel Same as `level` in the English function.
#' @param grupo Same as `group` in the English function.
#' @param tipos Same as `types` in the English function.
#' @param desde Same as `since` in [fhir_export()] and [fhir_history()], and `from` in [view_sql()].
#' @param filtros Same as `type_filters` in the English function.
#' @param carpeta Same as `dir` in the English function.
#' @param esperar Same as `wait` in the English function.
#' @param intervalo Same as `interval` in the English function.
#' @param max_espera Same as `max_wait` in the English function.
#' @param x Same argument as in the English function.
#' @param descargar Same as `download` in the English function.
#' @param version Same argument as in the English function.
#' @param como_recursos Same as `as_resources` in the English function.
#' @param campos Same as `fields` in the English function.
#' @param constantes Same as `constants` in the English function.
#' @param referencias Same as `references` in the English function.
#' @param metodo Same as `method` in the English function.
#' @param ruta Same as `path` in the English function.
#' @param cuerpo Same as `body` in the English function.
#' @param tipo Same as `type` in the English function.
#' @param max_caracteres Same as `max_chars` in the English function.
#' @param parche Same as `patch` in the English function.
#' @param perfil Same as `profile` in the English function.
#' @param vista Same as `view` in the English function.
#' @param sistema Same as `system` in the English function.
#' @param codigo Same as `code` in the English function.
#' @param propiedades Same as `properties` in the English function.
#' @param valueset Same argument as in the English function.
#' @param filtro Same as `filter` in the English function.
#' @param max Same argument as in the English function.
#' @param tamano_pagina Same as `page_size` in the English function.
#' @param display Same argument as in the English function.
#' @param lote Same as `batch` in the English function.
#' @param expansion Same argument as in the English function.
#' @param nombre Same as `name` in the English function.
#' @param columna Same as `column` in the English function.
#' @param archivos Same as `files` in the English function.
#' @param ref Same argument as in the English function.
#' @param directorio Same as `dir` in the English function.
#' @param informe Same as `report` in the English function.
#' @param motor Same as `engine` in the English function.
#' @param columnas Same as `columns` in the English function.
#' @param por_cada Same as `for_each` in the English function.
#' @param incluir_vacios Same as `keep_empty` in the English function.
#' @param columnas_recurso Same as `resource_columns` in the English function.
#' @param where Same argument as in the English function.
#' @param vistas Same as `views` in the English function.
#' @param sobrescribir Same as `overwrite` in the English function.
#' @param servidor Same as `server` in the English function.
#' @param validar Same as `validate` in the English function.
#' @param tabla Same as `table` in the English function.
#' @param diferido Same as `lazy` in the English function.
#' @param procesar Same as `callback` in the English function.
#' @param tamano_lote Same as `batch_size` in the English function.
#' @param estricto Same as `strict` in the English function.
#' @param expresion Same as `expression` in the English function.
#' @param variables Same argument as in the English function.
#' @param si_no_existe Same as `if_none_exist` in the English function.
#' @param simplificar Same as `simplify` in the English function.
#' @param bonito Same as `pretty` in the English function.
#' @param profundidad Same as `depth` in the English function.
#' @param obligatorios Same as `required` in the English function.
#' @param campo Same as `field` in the English function.
#' @param max_errores Same as `max_errors` in the English function.
#'
#' @return The same as the equivalent English function, with Spanish column names.
#' @examples
#' view <- vista_crear("Patient", c(sexo = "gender"))
#' vista_ejecutar(list(resourceType = "Patient", id = "p1", gender = "female"), view)
#' @name spanish_names
NULL
