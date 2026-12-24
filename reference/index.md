# Package index

## FHIR client

Connect to a FHIR R4 server and send requests, as in Postman.

- [`fhir_connect()`](https://f-slg.github.io/fhirviews/reference/fhir_connect.md)
  : Connect to a FHIR server

- [`fhir_search()`](https://f-slg.github.io/fhirviews/reference/fhir_search.md)
  : Search for resources with automatic paging

- [`fhir_read()`](https://f-slg.github.io/fhirviews/reference/fhir_read.md)
  : Read a resource

- [`fhir_get_everything()`](https://f-slg.github.io/fhirviews/reference/fhir_get_everything.md)
  : All the data of a patient or another compartment (\$everything)

- [`fhir_export()`](https://f-slg.github.io/fhirviews/reference/fhir_export.md)
  [`fhir_export_status()`](https://f-slg.github.io/fhirviews/reference/fhir_export.md)
  [`fhir_export_cancel()`](https://f-slg.github.io/fhirviews/reference/fhir_export.md)
  :

  Bulk data export (FHIR Bulk Data, `$export`)

- [`fhir_create()`](https://f-slg.github.io/fhirviews/reference/fhir_create.md)
  [`fhir_update()`](https://f-slg.github.io/fhirviews/reference/fhir_create.md)
  [`fhir_delete()`](https://f-slg.github.io/fhirviews/reference/fhir_create.md)
  : Create, update and delete resources

- [`fhir_validate()`](https://f-slg.github.io/fhirviews/reference/fhir_validate.md)
  : Validate a resource on the server (\$validate)

- [`fhir_capabilities()`](https://f-slg.github.io/fhirviews/reference/fhir_capabilities.md)
  : Capabilities of the server

- [`fhir_send_request()`](https://f-slg.github.io/fhirviews/reference/fhir_send_request.md)
  : Send any FHIR request

- [`fhir_run_text()`](https://f-slg.github.io/fhirviews/reference/fhir_run_text.md)
  : Run a request written as text

- [`fhir_view()`](https://f-slg.github.io/fhirviews/reference/fhir_view.md)
  : Run a view against a FHIR server

- [`fhir_available()`](https://f-slg.github.io/fhirviews/reference/fhir_available.md)
  : Check whether a FHIR server responds

## SMART on FHIR authentication

OAuth2 for protected servers: client credentials, SMART Backend Services
(signed JWT) and login in the browser with PKCE.

- [`fhir_auth_client()`](https://f-slg.github.io/fhirviews/reference/fhir_auth.md)
  [`fhir_auth_backend_service()`](https://f-slg.github.io/fhirviews/reference/fhir_auth.md)
  [`fhir_auth_interactive()`](https://f-slg.github.io/fhirviews/reference/fhir_auth.md)
  : SMART on FHIR authentication (OAuth2)
- [`fhir_smart_configuration()`](https://f-slg.github.io/fhirviews/reference/fhir_smart_configuration.md)
  : Discover the SMART configuration of a server

## RStudio

Connections pane, active connection and addins.

- [`fhir_active_connection()`](https://f-slg.github.io/fhirviews/reference/fhir_active_connection.md)
  [`fhir_disconnect()`](https://f-slg.github.io/fhirviews/reference/fhir_active_connection.md)
  : Active connection and RStudio Connections pane
- [`addin_request()`](https://f-slg.github.io/fhirviews/reference/addin_request.md)
  [`addin_view()`](https://f-slg.github.io/fhirviews/reference/addin_request.md)
  : RStudio addins

## FHIR resources

- [`fhir_resources()`](https://f-slg.github.io/fhirviews/reference/fhir_resources.md)
  : Gather FHIR resources in a list
- [`fhir_table()`](https://f-slg.github.io/fhirviews/reference/fhir_table.md)
  : Quick table of FHIR resources

## SQL on FHIR views

Convert FHIR resources into tables with a ViewDefinition.

- [`view_run()`](https://f-slg.github.io/fhirviews/reference/view_run.md)
  : Run a ViewDefinition
- [`view_run_batches()`](https://f-slg.github.io/fhirviews/reference/view_run_batches.md)
  : Run a view on NDJSON files in batches
- [`view_create()`](https://f-slg.github.io/fhirviews/reference/view_create.md)
  : Create a simple ViewDefinition
- [`view_read()`](https://f-slg.github.io/fhirviews/reference/view_read.md)
  : Read a ViewDefinition
- [`view_validate()`](https://f-slg.github.io/fhirviews/reference/view_validate.md)
  : Validate a ViewDefinition
- [`view_json()`](https://f-slg.github.io/fhirviews/reference/view_json.md)
  : Convert a ViewDefinition to JSON
- [`view_duckdb()`](https://f-slg.github.io/fhirviews/reference/view_duckdb.md)
  : Store views in DuckDB

## From SQL to FHIR

Build seven R4 resource types from R or DBI, checked in R or by an
optional Rust component.

- [`fhir_mapping()`](https://f-slg.github.io/fhirviews/reference/fhir_mapping.md)
  [`fhir_from_table()`](https://f-slg.github.io/fhirviews/reference/fhir_mapping.md)
  [`fhir_from_sql()`](https://f-slg.github.io/fhirviews/reference/fhir_mapping.md)
  : Build FHIR R4 resources from tables or SQL queries
- [`fhir_write()`](https://f-slg.github.io/fhirviews/reference/fhir_write.md)
  : Write FHIR resources as JSON or NDJSON
- [`fhir_rust_component()`](https://f-slg.github.io/fhirviews/reference/fhir_rust_component.md)
  : Optional Rust component to build FHIR R4 resources from SQL

## Catalog of views

ViewDefinition ready for surveillance and public health.

- [`view_catalog()`](https://f-slg.github.io/fhirviews/reference/view_catalog.md)
  : Catalog of ready-to-use views
- [`view_template()`](https://f-slg.github.io/fhirviews/reference/view_template.md)
  : Get a view of the catalog

## DuckDB engine (experimental)

Translate views to SQL and run them on NDJSON or Parquet without loading
the resources in R.

- [`view_run_duckdb()`](https://f-slg.github.io/fhirviews/reference/view_run_duckdb.md)
  : Run a ViewDefinition with DuckDB (experimental)
- [`view_sql()`](https://f-slg.github.io/fhirviews/reference/view_sql.md)
  : Translate a ViewDefinition to DuckDB SQL (experimental)

## Terminologies

Expand ValueSets, look up and validate codes on a terminology server,
and use the expansions in views.

- [`tx_expand()`](https://f-slg.github.io/fhirviews/reference/tx_expand.md)
  : Expand a ValueSet on a terminology server (\$expand)
- [`tx_lookup()`](https://f-slg.github.io/fhirviews/reference/tx_lookup.md)
  : Look up a code in a code system (\$lookup)
- [`tx_validate_code()`](https://f-slg.github.io/fhirviews/reference/tx_validate_code.md)
  : Validate codes against a ValueSet (\$validate-code)
- [`view_with_valueset()`](https://f-slg.github.io/fhirviews/reference/view_with_valueset.md)
  : Filter a view with the codes of a ValueSet

## Conformance

- [`view_conformance()`](https://f-slg.github.io/fhirviews/reference/view_conformance.md)
  : Official SQL on FHIR test suite

## FHIRPath

- [`view_fhirpath()`](https://f-slg.github.io/fhirviews/reference/view_fhirpath.md)
  : Evaluate a FHIRPath expression
- [`fhirviews_engine()`](https://f-slg.github.io/fhirviews/reference/fhirviews_engine.md)
  [`fhirviews_fhirpath_version()`](https://f-slg.github.io/fhirviews/reference/fhirviews_engine.md)
  : FHIRPath engine and version of fhirpath.js

## Package

- [`fhirviews`](https://f-slg.github.io/fhirviews/reference/fhirviews-package.md)
  [`fhirviews-package`](https://f-slg.github.io/fhirviews/reference/fhirviews-package.md)
  : fhirviews: HL7 FHIR client and SQL on FHIR view engine
- [`fhir_auth_cliente()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  [`fhir_auth_backend()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  [`fhir_auth_interactiva()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  [`fhir_smart_configuracion()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  [`fhir_exportar()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  [`fhir_exportar_estado()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  [`fhir_exportar_cancelar()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  [`vista_catalogo()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  [`vista_plantilla()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  [`fhir_conectar()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  [`fhir_disponible()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  [`fhir_peticion()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  [`fhir_buscar()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  [`fhir_leer()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  [`fhir_everything()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  [`fhir_crear()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  [`fhir_actualizar()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  [`fhir_borrar()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  [`fhir_validar()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  [`fhir_capacidades()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  [`fhir_componente_rust()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  [`vista_conformidad()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  [`vista_duckdb()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  [`fhir_mapa()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  [`fhir_desde_tabla()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  [`fhir_desde_sql()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  [`fhir_escribir()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  [`vista_fhirpath()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  [`fhirviews_motor()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  [`fhirviews_version_fhirpath()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  [`vista_ejecutar_lotes()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  [`fhir_recursos()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  [`fhir_conexion_activa()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  [`fhir_desconectar()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  [`fhir_vista()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  [`fhir_ejecutar_texto()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  [`addin_peticion()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  [`addin_vista()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  [`vista_sql()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  [`vista_ejecutar_duckdb()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  [`fhir_tabla()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  [`tx_expandir()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  [`tx_buscar_codigo()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  [`tx_validar_codigo()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  [`vista_con_valueset()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  [`vista_validar()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  [`vista_leer()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  [`vista_crear()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  [`vista_json()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  [`vista_ejecutar()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  : Spanish names of the functions
