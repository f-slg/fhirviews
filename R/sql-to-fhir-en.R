#' Build FHIR R4 resources from tables or SQL queries
#'
#' Defines an explicit mapping from columns to FHIR targets and builds one resource per
#' row. Supports the resource types of FHIR R4 except `Bundle`, `Parameters` and `Binary`; see
#' [fhir_mapping_resources()] for the list and how much each one has been tested. It does not try
#' to invert a `ViewDefinition`, which may have lost data.
#'
#' Targets use the JSON names of FHIR, dots and zero-based indices: `name[0].family`,
#' `code.coding[0].code`, `valueQuantity.value`. A target ending in `[]`, such as
#' `name[0].given[]`, takes a list column of primitive values. A collection of references
#' such as `result[].reference` is also supported: each key of the list produces one
#' reference. That collection cannot share targets with other fields or indices of the same
#' array. Other repeated objects use explicit indices; neither FHIRPath nor R code is
#' evaluated in the mapping.
#'
#' The extensions of a primitive field go in the same name with an underscore, as in FHIR JSON:
#' `_gender.extension[0].valueCoding.code` or `name[0]._family.extension[0].valueString`. When any
#' extension takes data from columns, it is only written in the rows that have some; its constants,
#' such as `url`, are not enough. In lists, values and extensions keep their positions:
#' `name[0]._prefix[0]` belongs to `name[0].prefix[0]`. Mappings with extensions are always checked
#' in R, also when `component` is given.
#'
#' `NA`, `NULL`, empty strings and empty lists are dropped. Indices without content are
#' compacted; empty objects and `null` are never written. Each row must give a non-empty and
#' unique `id`. To group rows of the same resource, first prepare one row per resource in
#' SQL or in R, with list columns for the collections.
#'
#' Types and cardinalities are checked with base metadata of FHIR R4 4.0.1: required fields,
#' choice elements, dates, identifiers, primitive types, reference targets and required
#' bindings that can be enumerated with the included R4 terminology. For `Coding` and
#' `CodeableConcept` the `system`/`code` pair is checked. `code` values only allow single
#' inner spaces; `uri`, `url` and `canonical` do not allow spaces or other separators. These
#' lexical checks do not verify that a URL exists. The restriction of `SimpleQuantity` is
#' kept: it does not allow `comparator`, for example in `Immunization.doseQuantity`. A general
#' `Quantity` may allow it. The status, the vaccine, the patient and a variant of
#' `occurrence[x]` are required in `Immunization`; if `protocolApplied` is built, each entry
#' requires a variant of `doseNumber[x]`. This does not replace the validation of
#' invariants, terminologies and profiles with [fhir_validate()]. Codes, units and statuses
#' are never made up. In base R4, `Specimen.status` and `Specimen.subject` are optional; the
#' subject may also be an environmental source. `DiagnosticReport` requires `status` and
#' `code`, supports multiple `result` references to `Observation` and `specimen` references to
#' `Specimen`, and requires `link` in each `media`.
#'
#' A contained resource is declared with its type in `constants`, for example
#' `"contained[0].resourceType" = "Medication"`. Its fields are then mapped as
#' `"contained[0].id"` or `"contained[0].code.text"`, and a reference such as
#' `medicationReference.reference` points to it with `"#"` and its id. Each contained resource
#' needs an id, unique in the row, and a reference that uses it. A contained resource without
#' values in a row is dropped. Rows with contained resources are always checked in R, also when
#' `component` is given.
#'
#' Decimal targets accept numbers or JSON numeric text. Text keeps the scale (`"1.00"` is
#' written as the JSON number `1.00`). To keep a `DECIMAL(p,s)` of SQL, extract it as text in
#' the query; once it is converted to an R number its zeros cannot be recovered. R
#' numbers are written with 15 significant digits; whole numbers are exact up to 2^53 and larger
#' ones that are not exact give an error, so pass them as text too. `Date` is
#' accepted as `date` or `dateTime`, keeping the date precision; `POSIXct`/`POSIXlt` are
#' converted to UTC. Identifiers also accept safe integers, converted to text; for BIGINT use a
#' CAST to text in SQL. Other text targets do not accept implicit conversions.
#'
#' @param resource FHIR R4 resource type, for example `"Patient"` or `"MedicationRequest"`.
#'   [fhir_mapping_resources()] lists all of them.
#' @param fields Character vector with FHIR targets as names and source columns as values.
#' @param constants Named list of fixed values, with FHIR targets as names. They are applied to
#'   every row.
#' @param references Named vector: target ending in `.reference` and resource type it points
#'   to. Converts the source key into a relative reference, for example `Patient/p1`. A
#'   reference needs `reference`, `identifier` or `display`. When both the literal and
#'   `Reference.type` identify a resource type, they must agree. The R constructor
#'   recognizes resource names and HTTP or HTTPS URLs under
#'   `hl7.org/fhir/StructureDefinition/`.
#' @param data A `data.frame`; each row represents one resource.
#' @param mapping Mapping created with `fhir_mapping()`.
#' @param con_db Open DBI connection (DuckDB, PostgreSQL, SQLite, SQL Server, etc., through its
#'   DBI driver).
#' @param sql Query that gives one row per resource. The query runs as it is received; using
#'   parameters for values is recommended.
#' @param params Optional list of parameters bound by the DBI driver, without interpolating them
#'   in the SQL.
#' @param component Optional component created with [fhir_rust_component()]. `NULL` keeps the
#'   structural validation in R. Type conversion, construction and serialization are the same in
#'   both cases.
#'
#' @return `fhir_mapping()` returns a mapping (class `fhir_mapa`). The other functions return
#'   [fhir_resources()], without sending resources to a FHIR server or creating tables. The SQL
#'   query runs as it is received. `fhir_from_sql()` brings the full result to memory. Use
#'   [fhir_write()] to save JSON or NDJSON keeping the decimals.
#' @export
#' @examples
#' mapping <- fhir_mapping("Patient", c(
#'   id = "patient_id", gender = "sex",
#'   "name[0].family" = "family", "name[0].given[0]" = "given"))
#' data <- data.frame(patient_id = "p1", sex = "female",
#'                    family = "Paredes", given = "Ana")
#' resources <- fhir_from_table(data, mapping)
#' view_fhirpath(resources, "name.given")
#'
#' # A prescription with the medication inside (contained)
#' prescription <- fhir_mapping("MedicationRequest", c(
#'   id = "id", "subject.reference" = "patient",
#'   "contained[0].id" = "drug_id", "contained[0].code.text" = "drug",
#'   "medicationReference.reference" = "drug_ref"),
#'   constants = list(status = "active", intent = "order",
#'                    "contained[0].resourceType" = "Medication"),
#'   references = c("subject.reference" = "Patient"))
#' fhir_from_table(data.frame(id = "r1", patient = "p1", drug_id = "med1",
#'                            drug = "Amoxicillin 500 mg", drug_ref = "#med1"), prescription)
fhir_mapping <- function(resource, fields = character(), constants = list(),
                         references = character()) {
  api_en(fhir_mapa(resource, campos = fields, constantes = constants,
                   referencias = references))
}

#' @rdname fhir_mapping
#' @export
fhir_from_table <- function(data, mapping, component = NULL) {
  api_en(fhir_desde_tabla(data, mapping, componente = component))
}

#' @rdname fhir_mapping
#' @export
fhir_from_sql <- function(con_db, sql, mapping, params = NULL,
                          component = NULL) {
  api_en(fhir_desde_sql(con_db, sql, mapping, parametros = params,
                        componente = component))
}

#' Build FHIR resources from an SQL query in batches
#'
#' Like [fhir_from_sql()], but reads the query in batches of rows and delivers or writes the
#' resources of each batch before reading the next one. It is meant for queries whose result, once
#' converted to resources, does not fit comfortably in memory.
#'
#' Each batch follows the same rules as [fhir_from_table()] and keeps the order of the query. The
#' `id` must be unique in the whole query, not only in its batch, so the ids already seen are kept in
#' memory. Mapping errors (class `fhirviews_error_mapeo`) give the position in the whole query in
#' `fila` and the batch in `bloque`.
#'
#' With `file`, resources are written to a temporary file in the same folder, which replaces the
#' target only if the whole query ends well. If something fails, there is no partial output and the
#' previous file does not change.
#'
#' With `callback`, the effects of the batches before an error remain: use a transaction or a
#' temporary target if you need all or nothing. The query stays open while `callback` runs, so do not
#' use `con_db` inside that function; open another connection to write.
#'
#' The memory saved also depends on the driver. RSQLite reads the rows as they are requested; duckdb
#' first brings the full table of the query to R, so with DuckDB only the memory of the resources is
#' saved.
#'
#' SQLite allows values of different types in a column. RSQLite chooses the type from the rows it
#' reads and warns if it converts others, so the result may depend on the batch: set the type with
#' `CAST` in the query.
#'
#' @inheritParams fhir_mapping
#' @param callback Function that receives the resources of a batch ([fhir_resources()]) and its number
#'   (`function(resources, batch)`). Its result is discarded.
#' @param file Path of an output NDJSON file. Give `callback` or `file`, not both.
#' @param batch_size Maximum number of rows per batch.
#'
#' @return Invisibly, a list with the totals `batches` and `resources`. If the query has no rows, both
#'   are 0, `callback` is not called and `file` is empty.
#' @seealso [fhir_from_sql()], and [view_run_batches()] for the opposite direction.
#' @export
#' @examplesIf requireNamespace("RSQLite", quietly = TRUE)
#' db <- DBI::dbConnect(RSQLite::SQLite(), ":memory:")
#' DBI::dbWriteTable(db, "patients", data.frame(
#'   key = c("p1", "p2", "p3"), sex = c("female", "male", "female")))
#' mapping <- fhir_mapping("Patient", c(id = "key", gender = "sex"))
#'
#' file <- tempfile(fileext = ".ndjson")
#' total <- fhir_from_sql_batches(
#'   db, "SELECT key, sex FROM patients ORDER BY key", mapping,
#'   file = file, batch_size = 2)
#' total$resources
#' readLines(file)
#'
#' unlink(file)
#' DBI::dbDisconnect(db)
fhir_from_sql_batches <- function(con_db, sql, mapping, callback = NULL, file = NULL,
                                  batch_size = 10000L, params = NULL, component = NULL) {
  totals <- api_en(fhir_desde_sql_lotes(con_db, sql, mapping, procesar = callback,
                                        archivo = file, tamano_lote = batch_size,
                                        parametros = params, componente = component))
  invisible(rename_columns(totals, c(bloques = "batches", recursos = "resources")))
}

#' FHIR R4 resources that can be built from tables
#'
#' Lists the resource types supported by [fhir_mapping()]. All of them use the same checks, taken
#' from the definitions of FHIR R4 4.0.1. The level tells how much each type has been tested:
#'
#' - `verified`: the package includes an SQL example, and its result is validated on a HAPI FHIR
#'   server.
#' - `general`: checked by rebuilding official HL7 examples, when there is a usable one.
#'
#' `Bundle`, `Parameters` and `Binary` are not supported, because they hold other resources or
#' binary data instead of one record per row.
#'
#' @return A `data.frame` with columns `resource` and `level`.
#' @export
#' @examples
#' types <- fhir_mapping_resources()
#' table(types$level)
#' types$resource[types$level == "verified"]
fhir_mapping_resources <- function() {
  x <- rename_columns(fhir_mapa_recursos(), c(recurso = "resource", nivel = "level"))
  x$level[x$level == "verificado"] <- "verified"
  x
}

#' Write FHIR resources as JSON or NDJSON
#'
#' Keeps the decimal literals of the JSON source when they are available. It does not validate
#' profiles or send resources to a server. A JSON file holds an array of resources; NDJSON, one per
#' line. The content of the file is replaced.
#'
#' @param resources Resources accepted by [fhir_resources()].
#' @param file Output path.
#' @param format `"ndjson"` (default) or `"json"`.
#' @return The output path, invisibly.
#' @export
#' @examples
#' file <- tempfile(fileext = ".ndjson")
#' fhir_write(list(resourceType = "Patient", id = "p1"), file)
#' fhir_resources(file)
#' unlink(file)
fhir_write <- function(resources, file, format = c("ndjson", "json")) {
  format <- match.arg(format)
  invisible(api_en(fhir_escribir(resources, file, formato = format)))
}

#' Optional Rust component to build FHIR R4 resources from SQL
#'
#' Selects a local executable of the `fhirviews-rust-validator` component. It is used through the
#' `component` argument of [fhir_from_table()] or [fhir_from_sql()]. It does not download, compile or
#' install Rust or executables. The installation and default use of fhirviews still rely on R.
#'
#' The component reviews structures that R has already built and typed. It does not evaluate
#' FHIRPath, does not convert FHIR versions and does not replace [fhir_validate()]. The protocol is
#' `fhirviews-r4-validator/1`. Capabilities, FHIR version, schema identity and number of reviewed
#' resources are checked. The plan is prepared once per session and reused between calls.
#'
#' When there is a data error, the R validator is used to give the same diagnosis, class, row and
#' field as the default constructor. If the executable is missing, times out or gives an incompatible
#' response, `fallback = TRUE` gives a warning and validates the batch with R; `FALSE` gives an error of
#' class `fhirviews_error_componente`. A data error does not trigger that fallback.
#'
#' Communication uses local temporary files in a private folder, deleted at the end. Resources are not
#' sent over a network. Choose an executable you trust: it runs with the permissions of the R process.
#' The SQL query and the result still live in memory.
#'
#' @param binary Path to the compiled executable of the component. The name of an executable in `PATH`
#'   is also accepted.
#' @param fallback Whether validation in R is allowed when the component cannot fulfil its contract; a
#'   warning is given in each affected call.
#' @param timeout Limit in whole seconds of each process, between 1 and 3600.
#' @return A component object (class `fhir_componente_rust`). The executable does not run until a
#'   non-empty batch is built.
#' @export
#' @examples
#' component <- fhir_rust_component("/path/to/fhirviews-rust-validator")
#' # fhir_from_table(data, mapping, component = component)
fhir_rust_component <- function(binary, fallback = TRUE, timeout = 60L) {
  api_en(fhir_componente_rust(binary, fallback = fallback, tiempo = timeout))
}
