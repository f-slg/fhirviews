#' Gather FHIR resources in a list
#'
#' Converts the usual forms in which FHIR data arrive into a list of resources,
#' which is what [view_fhirpath()] and the other view functions use.
#'
#' @param x FHIR resources in any of these forms:
#'   * a resource (an R list with `resourceType`);
#'   * a `Bundle`: the resources in `entry[].resource` are taken;
#'   * a list of resources or Bundles;
#'   * JSON text with a resource, a Bundle or an array of resources;
#'   * NDJSON text (one resource per line) or a character vector with one JSON
#'     resource per element;
#'   * the path to a `.json`, `.ndjson` or `.ndjson.gz` file, or a vector of paths
#'     (the resources of all the files are combined).
#'
#' @return A list of resources (R lists) of class `fhir_recursos`.
#' @export
#' @examples
#' patient <- '{"resourceType": "Patient", "id": "p1",
#'              "name": [{"family": "Paredes Cevallos", "given": ["Ana"]}]}'
#' fhir_resources(patient)
#'
#' ndjson <- c('{"resourceType": "Patient", "id": "p1"}',
#'             '{"resourceType": "Observation", "id": "o1", "status": "final"}')
#' fhir_resources(ndjson)
fhir_resources <- function(x) {
  api_en(fhir_recursos(x))
}

#' Quick table of FHIR resources
#'
#' Converts resources into a table with one row per resource and one column per
#' first-level element, without writing a `ViewDefinition`. It is meant for a
#' first look at the data (it is the preview of the RStudio *Connections* pane);
#' for final and reproducible tables use [view_run()].
#'
#' Simple values are copied as they are; lists of simple values are joined with
#' `"; "`; complex elements (for example `name` or `code`) are shown as compact
#' JSON.
#'
#' @param resources FHIR resources in any form accepted by [fhir_resources()].
#' @param type Optional resource type, to keep only that type.
#' @param max_chars Maximum length of the text in each complex cell; longer
#'   text is cut with `...`.
#'
#' @return A `data.frame` with the columns `resourceType`, `id` and one per
#'   first-level element (except `text`, the HTML narrative).
#' @export
#' @examples
#' fhir_table(list(
#'   list(resourceType = "Patient", id = "p1", gender = "female",
#'        name = list(list(family = "Paredes Cevallos", given = list("Ana")))),
#'   list(resourceType = "Patient", id = "p2", birthDate = "2001-11-30")
#' ))
fhir_table <- function(resources, type = NULL, max_chars = 200L) {
  api_en(fhir_tabla(resources, tipo = type, max_caracteres = max_chars))
}

#' Read a ViewDefinition
#'
#' Reads a SQL on FHIR `ViewDefinition` from JSON text, a file or an R list, and
#' validates it with [view_validate()].
#'
#' @param x JSON text, path to a `.json` file or R list with the
#'   `ViewDefinition`.
#' @param validate If `TRUE` (default), checks that the view is valid.
#'
#' @return A list of class `fhir_vista`.
#' @seealso [view_create()] to build simple views from R and [view_run()] to
#'   apply them.
#' @export
#' @examples
#' view <- view_read('{
#'   "resourceType": "ViewDefinition",
#'   "name": "patients",
#'   "resource": "Patient",
#'   "select": [{"column": [
#'     {"name": "id", "path": "getResourceKey()"},
#'     {"name": "sex", "path": "gender"}
#'   ]}]
#' }')
#' view
view_read <- function(x, validate = TRUE) {
  api_en(vista_leer(x, validar = validate))
}

#' Create a simple ViewDefinition
#'
#' Builds a `ViewDefinition` with one column per FHIRPath expression, without
#' writing JSON. For views with several levels (nested `select`, `unionAll`,
#' `repeat`), write the JSON or the full list and read it with [view_read()].
#'
#' @param resource FHIR resource type, for example `"Patient"`.
#' @param columns Named character vector: the names are the column names and the
#'   values are the FHIRPath expressions.
#' @param for_each Optional FHIRPath expression (`forEach`): one row is produced
#'   for each element it returns, and the columns are evaluated on that element.
#' @param keep_empty With `for_each`, if `TRUE` uses `forEachOrNull`: resources
#'   without elements give one row with `NA` instead of being dropped.
#' @param resource_columns Named character vector, like `columns`, with columns
#'   evaluated on the resource (not on each element of `for_each`). By default,
#'   the key of the resource in the column `id`.
#' @param where Character vector with FHIRPath conditions; only the resources
#'   that meet all of them are included.
#' @param constants Named list of constants, used in the expressions as `%name`.
#' @param name Name of the view (optional).
#'
#' @return A list of class `fhir_vista`.
#' @export
#' @examples
#' view_create("Patient", c(sex = "gender", birth_date = "birthDate"))
#'
#' # One row per name of the patient
#' view_create("Patient", c(family = "family", given = "given.join(' ')"),
#'             for_each = "name")
#'
#' # Blood pressure observations
#' view_create(
#'   "Observation",
#'   c(patient = "subject.getReferenceKey(Patient)",
#'     value = "value.ofType(Quantity).value"),
#'   where = "code.coding.where(code = %bp_code).exists()",
#'   constants = list(bp_code = "85354-9")
#' )
view_create <- function(resource, columns, for_each = NULL, keep_empty = FALSE,
                        resource_columns = c(id = "getResourceKey()"),
                        where = NULL, constants = NULL, name = NULL) {
  api_en(vista_crear(resource, columns, por_cada = for_each,
                     incluir_vacios = keep_empty,
                     columnas_recurso = resource_columns, where = where,
                     constantes = constants, nombre = name))
}

#' Convert a ViewDefinition to JSON
#'
#' @param view A `ViewDefinition` in any form accepted by [view_read()].
#' @param pretty If `TRUE` (default), the JSON is indented.
#'
#' @return JSON text of class `json`.
#' @export
#' @examples
#' view_json(view_create("Patient", c(sex = "gender")))
view_json <- function(view, pretty = TRUE) {
  api_en(vista_json(view, bonito = pretty))
}

#' Validate a ViewDefinition
#'
#' Checks that a `ViewDefinition` follows the structure of SQL on FHIR before
#' running it:
#'
#' * it has a `resource` and at least one `select`;
#' * each `select` only uses the allowed elements and at most one of `forEach`,
#'   `forEachOrNull` and `repeat`;
#' * each column has a `name` and a `path`; names are valid in SQL (they start
#'   with a letter and only use letters, digits and `_`) and are not repeated;
#' * the `select` branches of a `unionAll` produce the same columns, in the same
#'   order;
#' * `column`, `select` and `unionAll`, when present, have at least one element;
#' * each constant has a name and a single value (`valueString`, `valueInteger`,
#'   etc.), and its name is not a reserved variable of FHIRPath or of the engine
#'   (`resource`, `rootResource`, `context`, `rowIndex`, `ucum`, `sct`,
#'   `loinc`...);
#' * all the FHIRPath expressions can be compiled.
#'
#' All the problems found are reported at once.
#'
#' @param view A `ViewDefinition`: R list, JSON text or path to a file.
#'
#' @return The view, invisibly, if it is valid. Otherwise, an error of class
#'   `fhirviews_error_vista` with the list of problems found. Warnings of the R4 model have
#'   class `fhirviews_aviso_vista`.
#' @export
#' @examples
#' view <- view_create("Patient", c(sex = "gender"))
#' view_validate(view)
#'
#' try(view_validate(list(resource = "Patient",
#'                        select = list(list(column = list(list(name = "1id",
#'                                                              path = "id")))))))
view_validate <- function(view) {
  invisible(api_en(vista_validar(view)))
}

#' Run a ViewDefinition
#'
#' Applies a [SQL on FHIR](https://sql-on-fhir.org/) `ViewDefinition` to a set of
#' resources and returns the resulting table.
#'
#' All the elements of the specification are supported: nested `select`, `column`
#' (with `collection` and `type`), `forEach`, `forEachOrNull`, `repeat`,
#' `unionAll`, `where`, `constant` and the `%rowIndex` variable, as well as the
#' functions `getResourceKey()` and `getReferenceKey()`.
#'
#' The engine evaluates each expression on all the resources at once (one call to
#' FHIRPath per expression and level), so the time grows slowly with the number
#' of resources.
#'
#' @param resources FHIR resources in any form accepted by [fhir_resources()].
#'   Only those of the type given in `resource` are used.
#' @param view A `ViewDefinition` in any form accepted by [view_read()].
#' @param validate If `TRUE` (default), validates the view with
#'   [view_validate()] before running it.
#' @param server Address of the FHIR server the resources come from, such as
#'   `"https://server.org/fhir"`, or several addresses of the same server. With
#'   it, `getReferenceKey()` gives no key to the references to other servers. See
#'   the section *Keys of the references*.
#'
#' @section Keys of the references:
#' `getReferenceKey()` gives the `id` of the resource, to join it with the
#' `getResourceKey()` of another view. `https://a.org/fhir/Patient/1` and
#' `https://b.org/fhir/Patient/1` have the same `id` and may be different people:
#'
#' * With `server`, a relative reference or an absolute reference to that
#'   server can have a key. References to other servers give an empty result.
#'   A warning reports the number of distinct external resources.
#' * Without `server`, valid absolute references can also produce a key.
#'   A warning reports references to two or more servers.
#'
#' The warnings have the class `fhirviews_aviso_servidores`. The original
#' address remains in `reference`, for example `subject.reference`.
#'
#' The supported paths are `Type/id` and `Type/id/_history/version`, optionally
#' preceded by a server URL. Both identifiers must use 1 to 64 ASCII letters,
#' digits, hyphens or periods. A versioned path gives the resource id.
#' Ambiguous paths such as `//example.org/Patient/1`, incomplete versions,
#' URLs with user information, fragments, URNs and conditional references
#' give no key. A conflicting `Reference.type` also gives no key when it is a
#' resource name or its HTTP or HTTPS URL under `hl7.org/fhir/StructureDefinition/`.
#'
#' A resource does not say which server it comes from. To join data of several
#' servers, run the view on each one with its `server` and add a column with the
#' origin.
#'
#' @return A `data.frame` with one column per `column` of the view, in the order
#'   defined by the specification. The R types follow the `type` of each column
#'   when it is given (`boolean` to logical; `integer`, `positiveInt` and
#'   `unsignedInt` to integer; `decimal` to numeric; the rest to character); if
#'   a value is not compatible (for example 1.7 in an `integer` column) a warning
#'   is given and the column is not converted. Without `type`, the type comes from
#'   the values; if the column has none, it is inferred from the FHIR R4 model
#'   (for example `birthDate` is character and `active` is logical), so that the
#'   same view always gives the same types. Dates are kept as ISO 8601 text
#'   because FHIR supports partial dates (`"2024"`, `"2024-05"`). Columns with
#'   `collection: true` are lists.
#' @seealso [view_create()] and [view_read()] to define the view and
#'   [view_fhirpath()] to try expressions.
#' @export
#' @examples
#' patients <- list(
#'   list(resourceType = "Patient", id = "p1", gender = "female",
#'        birthDate = "1985-03-12",
#'        name = list(list(use = "official", family = "Paredes Cevallos",
#'                         given = list("Ana", "Luc\u00eda"))),
#'        address = list(list(city = "Loja", district = "Loja"))),
#'   list(resourceType = "Patient", id = "p2", gender = "male",
#'        birthDate = "2001-11-30",
#'        name = list(list(family = "Salazar Moreno", given = list("Jorge"))))
#' )
#'
#' view <- view_create(
#'   "Patient",
#'   c(sex = "gender", birth_date = "birthDate",
#'     family = "name.first().family", city = "address.first().city")
#' )
#' view_run(patients, view)
#'
#' # One row per name, from JSON
#' view_run(patients, '{
#'   "resource": "Patient",
#'   "select": [
#'     {"column": [{"name": "id", "path": "getResourceKey()"}]},
#'     {"forEach": "name", "column": [
#'       {"name": "position", "path": "%rowIndex"},
#'       {"name": "family", "path": "family"},
#'       {"name": "given", "path": "given", "collection": true}
#'     ]}
#'   ]
#' }')
view_run <- function(resources, view, validate = TRUE, server = NULL) {
  api_en(vista_ejecutar(resources, view, validar = validate,
                        servidor = server))
}

#' Run a view on NDJSON files in batches
#'
#' Reads at most `batch_size` lines at a time and passes each table to
#' `callback`. The resources and V8 nodes of each batch are released before the
#' next one. The memory used by the result depends on what `callback` keeps. Each
#' line must hold a complete FHIR resource. Empty lines and gzip files are
#' supported. The order of files and resources is kept.
#'
#' These batches are blocks of lines; they are not related to FHIR Bundles of type
#' `batch`.
#'
#' @param files Paths of NDJSON files, including `.ndjson.gz`.
#' @param view A ViewDefinition accepted by [view_read()].
#' @param callback Function that receives a table and its batch number
#'   (`function(table, batch)`). Its result is discarded. It can write to a
#'   database or accumulate summaries. It is also called for batches without
#'   resulting rows. Types without an explicit `type` are inferred in each batch;
#'   declare the types in the view if you need a fixed output schema.
#' @param batch_size Maximum number of lines read per batch.
#' @param strict If `TRUE`, requires a primitive FHIR R4 `type` in every column
#'   and the same contract (`type` and `collection`) in each branch. Each value is
#'   validated before converting it and before calling `callback`. Implicit
#'   conversions between text, numbers and logicals are not allowed. Missing
#'   values are kept as `NA` of the declared type and empty collections as empty
#'   vectors of that type. The default is `FALSE`.
#' @param server Same as in [view_run()]. The warning about other servers is given
#'   once, after the last batch, and does not stop the strict mode.
#'
#' @details
#' With `strict = TRUE`, the reader checks each nonblank line before the
#' callback. It rejects duplicate JSON members, raw or escaped NUL characters,
#' invalid UTF-8, unpaired UTF-16 surrogate escapes, invalid resource shapes
#' and nesting deeper than 128 levels. A UTF-8 byte order mark at the start
#' of each file, LF or CRLF endings and a final line without a newline are
#' accepted. The batch size limits lines. To set an aggregate byte limit
#' when reading a complete file, use [fhir_resources_strict()].
#'
#' The strict mode checks R types, cardinality and numeric limits: finite
#' integers that R can represent, the ranges of `positiveInt` and `unsignedInt`,
#' and finite decimals. It rejects non-finite numbers in the input and in the
#' results. The other primitives are represented as text; the formats of dates,
#' URIs and codes, and FHIR profiles, are not validated here.
#'
#' Strict errors have class `fhirviews_error_lotes` (and
#' `fhirviews_error_esquema` if the contract fails). Their fields have Spanish
#' names: `bloque` (batch), `fase` (stage), `columna` (column) and `tipo_esperado`
#' (expected type) when known, `motivo` (reason), `indice_archivo` (file index)
#' and `completados` (totals of the calls to `callback` that returned without
#' error). Batch 0 means a definition error, before reading the files. Messages do
#' not include values, input paths or the original error of the destination.
#' Messages or warnings issued by the callback are its own responsibility. In
#' strict mode, reading or evaluation warnings stop the batch.
#'
#' The function does not roll back writes, does not retry and does not save
#' checkpoints. If `callback` fails, the current batch may have partial writes;
#' `completados` does not prove persistence, and an external transaction may roll
#' back even those batches. Do not use it to decide automatically which batches
#' to skip when resuming.
#'
#' To retry without accumulating duplicates, use a transaction that covers the
#' whole load and replaces the result, or write to a new temporary destination
#' that is only published at the end. Keep the same input, order, view and batch
#' size. The installed example
#' `system.file("examples", "batches-transaction.R", package = "fhirviews")` shows
#' a rollback and a full replacement with 'DuckDB' and fictitious data.
#' @return Invisibly, a list with the totals `batches`, `resources` and `rows`.
#'   `callback` is not called if there are no lines with resources. An error stops
#'   the process; the previous effects of `callback` remain.
#' @export
#' @examples
#' file <- system.file("extdata", "caso_clinico.ndjson", package = "fhirviews")
#' view <- view_create("Patient", c(sex = "gender"))
#' view_run_batches(file, view,
#'   function(table, batch) cat(batch, nrow(table), "rows\n"), batch_size = 20)
view_run_batches <- function(files, view, callback, batch_size = 10000L,
                             strict = FALSE, server = NULL) {
  totals <- api_en(vista_ejecutar_lotes(files, view, callback,
                                        tamano_lote = batch_size,
                                        estricto = strict, servidor = server))
  invisible(rename_columns(totals, c(bloques = "batches",
                                     recursos = "resources", filas = "rows")))
}

#' Store views in DuckDB
#'
#' Runs one or more `ViewDefinition` with [view_run()] and stores each result as a
#' table in a [DuckDB](https://duckdb.org/) database, to query and join them with
#' SQL. It is the original idea of SQL on FHIR: tabular views of FHIR resources
#' ready for any SQL engine.
#'
#' Columns with `collection: true` are stored as DuckDB lists (for example
#' `VARCHAR[]`), which can be queried with `unnest()` or `len()`. Complex elements
#' (FHIR objects) are stored as JSON text. Dates are kept as ISO 8601 text; to
#' convert them, use `CAST(column AS DATE)` in the query when they are full dates.
#'
#' Requires the 'DBI' and 'duckdb' packages. It also works with another DBI
#' connection (SQLite, PostgreSQL...) as long as it supports the column types.
#'
#' All the views are stored in one transaction: if any of them fails, the writes
#' of this call are rolled back.
#'
#' If `con_db` is a database in a file, note that a file created with DuckDB 2.0
#' or later cannot be opened with earlier versions of DuckDB. To share results
#' with teams that use DuckDB 1.x, export the tables to Parquet.
#'
#' @param resources FHIR resources in any form accepted by [fhir_resources()].
#' @param views A `ViewDefinition` (in any form accepted by [view_read()]) or a
#'   list of them. Tables are named after each element of the list or, if it has no
#'   name, after the `name` element of the view.
#' @param con_db DBI connection where the tables are stored. If `NULL` (default),
#'   an in-memory DuckDB database is created.
#' @param overwrite If `TRUE` (default), replaces the tables that already exist;
#'   if `FALSE`, appends the rows.
#' @param server Same as in [view_run()], for all the views.
#'
#' @return The DBI connection, invisibly, to query it with [DBI::dbGetQuery()].
#'   Close it with `DBI::dbDisconnect(con_db)` when you finish.
#' @export
#' @examplesIf requireNamespace("duckdb", quietly = TRUE)
#' patients <- list(
#'   list(resourceType = "Patient", id = "p1", gender = "female",
#'        birthDate = "1985-03-12",
#'        name = list(list(family = "Paredes Cevallos",
#'                         given = list("Ana", "Luc\u00eda")))),
#'   list(resourceType = "Patient", id = "p2", gender = "male",
#'        birthDate = "2001-11-30",
#'        name = list(list(family = "Salazar Moreno", given = list("Jorge"))))
#' )
#' observations <- list(
#'   list(resourceType = "Observation", id = "o1", status = "final",
#'        code = list(text = "Glucose"), subject = list(reference = "Patient/p1"),
#'        valueQuantity = list(value = 98, unit = "mg/dL")),
#'   list(resourceType = "Observation", id = "o2", status = "final",
#'        code = list(text = "Glucose"), subject = list(reference = "Patient/p2"),
#'        valueQuantity = list(value = 131, unit = "mg/dL"))
#' )
#'
#' db <- view_duckdb(
#'   c(fhir_resources(patients), observations),
#'   list(
#'     patient = view_create("Patient", c(sex = "gender",
#'                                        given = "name.given.join(' ')")),
#'     glucose = view_create("Observation", c(
#'       patient = "subject.getReferenceKey(Patient)",
#'       value = "value.ofType(Quantity).value"))
#'   )
#' )
#' DBI::dbGetQuery(db, "
#'   SELECT p.given, p.sex, g.value
#'   FROM glucose g JOIN patient p ON g.patient = p.id
#'   ORDER BY g.value DESC")
#' DBI::dbDisconnect(db)
view_duckdb <- function(resources, views, con_db = NULL, overwrite = TRUE,
                        server = NULL) {
  invisible(api_en(vista_duckdb(resources, views, con_db = con_db,
                                sobrescribir = overwrite, servidor = server)))
}

#' Translate a ViewDefinition to DuckDB SQL (experimental)
#'
#' **Experimental**, like [view_run_duckdb()]. Translates a `ViewDefinition` to a
#' [DuckDB](https://duckdb.org/) SQL query that reads the FHIR resources as JSON
#' and returns the table of the view. It is the engine used by
#' [view_run_duckdb()]; this function only builds the text, to review it or run it
#' in another tool (for example the DuckDB command line).
#'
#' The translator covers the full structure of a `ViewDefinition` (nested
#' `select`, `column`, `forEach`, `forEachOrNull`, `repeat`, `unionAll`, `where`,
#' `constant` and `%rowIndex`) and a large part of FHIRPath: navigation (choice
#' elements such as `value` or `effective` look for their variants
#' `valueQuantity`, `valueString`...), indices (`name[0]`), `where()`, `select()`,
#' `exists()`, `empty()`, `all()`, `allTrue()` and similar, `count()`, `first()`,
#' `last()`, `tail()`, `skip()`, `take()`, `single()`, `distinct()`,
#' `isDistinct()`, `union()`/`|`, `combine()`, `intersect()`, `exclude()`,
#' `subsetOf()`, `supersetOf()`, `in`, `contains`, `not()`, `iif()`, `trace()`,
#' `is`, `as`, `ofType()`, `extension(url)`, `getResourceKey()`,
#' `getReferenceKey()`, string functions (`join()`, `startsWith()`, `endsWith()`,
#' `contains()`, `indexOf()`, `substring()`, `upper()`, `lower()`, `trim()`,
#' `length()`, `replace()`, `matches()`, `replaceMatches()`, `split()`,
#' `toChars()`), conversions (`toString()`, `toInteger()`, `toDecimal()`,
#' `toBoolean()` and their `convertsTo...()`), arithmetic, `abs()`, `ceiling()`,
#' `floor()`, `round()`, `truncate()`, `sqrt()`, exact `power()`, comparisons of
#' dates and times with their precision, and `lowBoundary()`/`highBoundary()` of
#' dates, times and decimals. Decimal boundaries keep the JSON literal. They
#' support unsigned numeric literals or paths from the resource with explicit
#' indices (for example
#' `component[0].value.ofType(Quantity).value.lowBoundary()`), scales from -18 to 8
#' and values that fit in `DECIMAL(38,18)`. The scale is not inferred after
#' operations, filters or iterations; those expressions are rejected. The optional
#' precision argument is not supported in SQL. With Parquet files or tables that
#' were normalized before, the available precision is that of their current JSON.
#'
#' The translation reproduces the result of `fhirpath.js` ([view_run()]). If an
#' expression uses something that cannot be translated with certainty, an error of
#' class `fhirviews_error_sql` suggests using [view_run()]. What can only be
#' decided with the data (for example, comparing a date without time with a date
#' and time, which depends on the time zone of the computer, or text with
#' characters that DuckDB and JavaScript convert to upper case differently) gives
#' an error when the query runs, never a different result.
#'
#' `repeat` elements are translated up to a fixed depth (12 levels by default; the
#' option `fhirviews.sql_depth` changes it); if the data have more levels, the
#' query gives an error instead of dropping rows.
#'
#' Column types come from the `type` of each column, from the type of the
#' expression or, otherwise, from the FHIR R4 model. Columns whose type cannot be
#' inferred are left as `JSON`; [view_run_duckdb()] converts them later according to
#' their values.
#'
#' @param view A `ViewDefinition` in any form accepted by [view_read()].
#' @param from Source of the resources: paths of NDJSON (also gzip compressed) or
#'   Parquet files, or the name of a DuckDB table or view with a `json` column (one
#'   FHIR resource per row).
#' @param server Same as in [view_run()], but this function only builds the text and
#'   gives no warning about other servers.
#'
#' @return The text of the query (class `fhir_sql`).
#' @seealso [view_run_duckdb()] to run it.
#' @export
#' @examples
#' view <- view_create("Patient", c(sex = "gender",
#'                                  family = "name.first().family"))
#' view_sql(view, "patients.ndjson")
view_sql <- function(view, from = "resources", server = NULL) {
  api_en(vista_sql(view, desde = from, servidor = server))
}

#' Run a ViewDefinition with DuckDB (experimental)
#'
#' **Experimental.** This engine is a prototype: its interface and the FHIRPath
#' subset it supports may change. For reference results use [view_run()].
#'
#' Translates the `ViewDefinition` to SQL with [view_sql()] and runs it in
#' [DuckDB](https://duckdb.org/) directly on NDJSON or Parquet files, without
#' loading the resources in R or in the FHIRPath engine. DuckDB reads the files in
#' parallel and in parts, so millions of resources can be processed with little
#' memory.
#'
#' It is an alternative to [view_run()], which evaluates full FHIRPath with
#' `fhirpath.js`. This engine supports a subset of FHIRPath (see [view_sql()]); if
#' the view uses something that cannot be translated, the error says so and
#' suggests using [view_run()].
#'
#' Requires the 'DBI' and 'duckdb' (version 1.5.5 or later) packages and the `json`
#' extension of DuckDB. By default, fhirviews uses the session's temporary
#' directory where supported and may download a missing extension.
#'
#' To use a trusted local cache without installing extensions, set
#' `options(fhirviews.duckdb_extensions = "~/.duckdb/extensions")` before
#' opening a connection. Point to the root containing the version and platform
#' directories. DuckDB must support extensions and have a matching copy of
#' `json`. Connections opened by fhirviews then disable automatic extension
#' installation. If you supply `con_db`, its settings stay unchanged and
#' `LOAD json` must work on that connection. With the option set, fhirviews
#' skips `INSTALL json` in both cases. This option only controls extensions.
#'
#' @param files Paths of `.ndjson`, `.ndjson.gz` or `.parquet` files (wildcards such
#'   as `"data/*.ndjson"` are allowed), the name of a table of `con_db` with a `json`
#'   column, or resources in any form accepted by [fhir_resources()], including JSON
#'   text and `.json` files with a resource or a Bundle (which are first written to
#'   a temporary NDJSON file).
#' @param view A `ViewDefinition` in any form accepted by [view_read()].
#' @param con_db DBI connection to DuckDB. If `NULL` (default), an in-memory
#'   database is used.
#' @param table Optional name of a table of `con_db` where the result is stored
#'   instead of bringing it to R; useful for very large results.
#' @param lazy If `TRUE`, does not run the view: returns a lazy 'dplyr' table
#'   (`tbl_dbi` of 'dbplyr') on the query, to filter, group and summarize inside
#'   DuckDB and bring only the result to R with [dplyr::collect()]. Requires the
#'   'dplyr' and 'dbplyr' packages. DuckDB reads the files again each time the
#'   table is used.
#' @param server Same as in [view_run()]. If the view has columns with
#'   `getReferenceKey()`, the data are read once more to give the warning about other
#'   servers. Keys inside a longer expression are not included in it, and with
#'   `lazy = TRUE` there is no warning.
#'
#' @details
#' With `lazy = TRUE` the table is tied to the connection: if `con_db` is `NULL`, a
#' connection is created that stays open as long as the table exists (close it with
#' `DBI::dbDisconnect(dbplyr::remote_con(table))` when you finish), and if `files`
#' are R resources, the temporary file is deleted at the end of the R session.
#' Columns whose type cannot be inferred are converted according to their values,
#' which means reading the data once when the table is created. When the data are
#' collected with [dplyr::collect()], complex elements (such as `name.first()`)
#' arrive as JSON text and collections as DuckDB lists, not as the R lists of
#' [view_run()].
#'
#' @return A `data.frame` like that of [view_run()]; if `table` is given, the DBI
#'   connection, invisibly; with `lazy = TRUE`, a lazy 'dbplyr' table.
#' @export
#' @examplesIf requireNamespace("duckdb", quietly = TRUE) && interactive()
#' file <- system.file("extdata", "caso_clinico.ndjson", package = "fhirviews")
#' view <- view_create("Patient", c(sex = "gender", birth_date = "birthDate"))
#' view_run_duckdb(file, view)
#' @examplesIf requireNamespace("duckdb", quietly = TRUE) && requireNamespace("dbplyr", quietly = TRUE) && interactive()
#' # Lazy result: the summary is computed in DuckDB
#' patients <- view_run_duckdb(file, view, lazy = TRUE)
#' dplyr::count(patients, sex) |> dplyr::collect()
#' DBI::dbDisconnect(dbplyr::remote_con(patients))
view_run_duckdb <- function(files, view, con_db = NULL, table = NULL,
                            lazy = FALSE, server = NULL) {
  result <- api_en(vista_ejecutar_duckdb(files, view, con_db = con_db,
                                         tabla = table, diferido = lazy,
                                         servidor = server))
  if (is.null(table)) result else invisible(result)
}

#' Evaluate a FHIRPath expression
#'
#' Evaluates a [FHIRPath](https://hl7.org/fhirpath/) expression on each resource.
#' It is useful to explore the data and to try expressions before using them in the
#' columns of a `ViewDefinition`.
#'
#' In addition to the FHIRPath functions, those defined by SQL on FHIR are
#' available: `getResourceKey()` and `getReferenceKey([type])`.
#'
#' @param resources FHIR resources in any form accepted by [fhir_resources()].
#' @param expression String with the FHIRPath expression.
#' @param variables Named list of variables for the expression, used as `%name`.
#'   `Date` and `POSIXct` objects are passed as FHIRPath dates.
#' @param simplify If `TRUE` (default) and each resource gives at most one simple
#'   value, returns a vector (with `NA` where there is no value); if some resource
#'   gives several simple values, a list of vectors. If `FALSE`, or if the result
#'   includes complex elements, returns the list of results as given by FHIRPath,
#'   with one element per resource.
#' @param server Same as in [view_run()].
#'
#' @return A vector or a list with one element per resource.
#' @seealso [fhirviews_engine()] to know which engine and version of fhirpath.js are
#'   in use.
#' @export
#' @examples
#' patients <- list(
#'   list(resourceType = "Patient", id = "p1", gender = "female",
#'        birthDate = "1985-03-12",
#'        name = list(list(family = "Paredes Cevallos",
#'                         given = list("Ana", "Luc\u00eda")))),
#'   list(resourceType = "Patient", id = "p2", gender = "male",
#'        birthDate = "2001-11-30",
#'        name = list(list(family = "Salazar Moreno", given = list("Jorge"))))
#' )
#' view_fhirpath(patients, "getResourceKey()")
#' view_fhirpath(patients, "name.given.join(' ')")
#' view_fhirpath(patients, "birthDate < %cutoff",
#'               variables = list(cutoff = as.Date("2000-01-01")))
#' view_fhirpath(patients, "name.given")
view_fhirpath <- function(resources, expression, variables = list(),
                          simplify = TRUE, server = NULL) {
  api_en(vista_fhirpath(resources, expression, variables = variables,
                        simplificar = simplify, servidor = server))
}

#' FHIRPath engine and version of fhirpath.js
#'
#' fhirviews evaluates FHIRPath with an *engine*. For now the only one is `"v8"`:
#' the [fhirpath.js](https://github.com/HL7/fhirpath.js) library run by the 'V8'
#' package. The option `fhirviews.engine` is reserved to choose other engines in the
#' future.
#'
#' @return `fhirviews_engine()` returns a list of class `fhirviews_engine` with the
#'   engine (`engine`), the version of fhirpath.js (`fhirpath_js`) and that of the
#'   JavaScript engine (`v8`), printed as a summary. `fhirviews_fhirpath_version()`
#'   returns the version of fhirpath.js included in the package, without starting V8.
#' @export
#' @examples
#' fhirviews_fhirpath_version()
#' fhirviews_engine()
fhirviews_engine <- function() {
  x <- rename_columns(unclass(api_en(fhirviews_motor())), c(motor = "engine"))
  structure(x, class = "fhirviews_engine")
}

#' @export
print.fhirviews_engine <- function(x, ...) {
  print.fhirviews_motor(list(motor = x$engine, fhirpath_js = x$fhirpath_js,
                             v8 = x$v8))
  invisible(x)
}

#' @rdname fhirviews_engine
#' @export
fhirviews_fhirpath_version <- function() {
  api_en(fhirviews_version_fhirpath())
}

#' Catalog of ready-to-use views
#'
#' Lists the `ViewDefinition` included in the package for the most common tables in
#' surveillance and public health: patients with their home address, vital signs,
#' conditions, notifiable conditions, immunizations, encounters, medication requests
#' and allergies. All of them use `getResourceKey()` for the `id` column and
#' `getReferenceKey()` for the keys of other resources (for example `patient`), so
#' that the tables can be joined.
#'
#' The views are standard SQL on FHIR JSON, stored in the `views` folder of the
#' package (`system.file("views", package = "fhirviews")`), and give the same results
#' with [view_run()] and [view_run_duckdb()].
#'
#' The views can be used in any country. `patients` has the columns `district` and `state`
#' of the address; `canton` and `province` have the same values with the names used in
#' Ecuador, and `dpa_code` is the code of its administrative division. The default list of
#' codes of `notifiable_conditions` is only an example: change it for your country.
#'
#' The `allergies` view gives one row per manifestation of each reaction, and keeps
#' one row when there are no reactions. To count allergies, count the distinct values
#' of `id`; `category` is a list column.
#'
#' @return A `data.frame` with one row per view and the columns `name` (for
#'   [view_template()]), `resource` (FHIR resource type), `title` and `description`.
#' @seealso [view_template()] to get a view of the catalog.
#' @export
#' @examples
#' view_catalog()[, c("name", "resource", "title")]
view_catalog <- function() {
  rename_columns(api_en(vista_catalogo()),
                 c(nombre = "name", recurso = "resource", titulo = "title",
                   descripcion = "description"))
}

#' Get a view of the catalog
#'
#' Returns one of the `ViewDefinition` of [view_catalog()] ready for [view_run()],
#' [view_run_duckdb()], [view_duckdb()] or [view_sql()]. It is also a starting point for
#' your own view: [view_json()] shows its JSON to copy and modify it.
#'
#' Some views have constants that can be changed with `constants`. For example,
#' `notifiable_conditions` filters the conditions with the constant `codes`, a list of
#' ICD-10 categories (three characters) separated by commas, and `conditions` uses the
#' constants `icd10_system` and `snomed_system` with the URI of each code system.
#'
#' Both views look first for the international ICD-10 (`icd10_system`) and, if there is no code,
#' for the versions of the countries in `icd10_national_systems`, a list of URI separated by
#' commas: United States, Canada, the Netherlands, Germany, Brazil, Korea and Japan. The column
#' `icd10_source` says which one the code comes from. Write the list again to add another, or
#' use `list(icd10_national_systems = "")` to accept only `icd10_system`. The versions of the
#' countries can differ from the international one: check the codes before comparing countries.
#'
#' @param name Name of the view, one of those in the `name` column of
#'   [view_catalog()].
#' @param constants Optional named list to change the value of constants of the view, for
#'   example `list(codes = "A90,A91,A92")`. Only constants that the view already has can be
#'   changed.
#'
#' @return A list of class `fhir_vista` (see [view_read()]).
#' @seealso [view_catalog()] for the list of views.
#' @export
#' @examples
#' case <- system.file("extdata", "caso_clinico.ndjson", package = "fhirviews")
#' head(view_run(case, view_template("vital_signs")))
#'
#' allergies <- system.file("extdata", "alergias_r4.ndjson", package = "fhirviews")
#' view_run(allergies, view_template("allergies"))[, c("id", "patient", "reaction")]
#'
#' # Only the cases of dengue haemorrhagic fever (A91)
#' dengue <- system.file("extdata", "dengue_2025.ndjson.gz", package = "fhirviews")
#' notifiable <- view_template("notifiable_conditions",
#'                             constants = list(codes = "A91"))
#' head(view_run(dengue, notifiable))
view_template <- function(name, constants = NULL) {
  api_en(vista_plantilla(name, constantes = constants))
}

#' Official SQL on FHIR test suite
#'
#' Runs the official SQL on FHIR conformance tests
#' ([FHIR/sql-on-fhir.js](https://github.com/FHIR/sql-on-fhir.js), folder `tests/`) with
#' [view_run()] and reports how many pass.
#'
#' Each test applies a `ViewDefinition` to some resources and compares the result with the
#' expected rows (in any order, like the official runner), with the expected column names or
#' with an expected error. Tests have a profile: `shareable` (those that every
#' implementation must pass) or `experimental`.
#'
#' The package includes a copy of the suite (see `FUENTE` in
#' `system.file("sof-tests", package = "fhirviews")`). With `download = TRUE`
#' the latest version is used. To run the included tests offline with DuckDB,
#' see the local extension cache option in [view_run_duckdb()].
#'
#' @param files Names of the test files to run (for example `"basic.json"`). By default, all
#'   of them.
#' @param download If `TRUE`, downloads the suite from GitHub instead of using the included
#'   copy. Needs an internet connection.
#' @param ref Branch, tag or commit of `FHIR/sql-on-fhir.js` downloaded with
#'   `download = TRUE`.
#' @param dir Folder with the JSON files of the suite, if you have your own copy. It takes
#'   priority over `download`.
#' @param report Optional path of a JSON file where the result is saved in the official
#'   format of SQL on FHIR reports (the one used by the implementations page).
#' @param engine Engine that runs the views: `"v8"` (default, [view_run()]) or `"duckdb"`
#'   ([view_run_duckdb()], which needs the 'DBI' and 'duckdb' packages).
#'
#' @return A `data.frame` of class `fhir_conformance` with one row per test: `file`, `test`,
#'   `profile`, `passed` (logical) and `detail` (reason of the failure). Printing it shows the
#'   summary by profile and the tests that fail.
#' @export
#' @examples
#' view_conformance("basic.json")
#' \donttest{
#' res <- view_conformance()
#' table(res$profile, res$passed)
#' }
view_conformance <- function(files = NULL, download = FALSE, ref = "main",
                             dir = NULL, report = NULL,
                             engine = c("v8", "duckdb")) {
  engine <- match.arg(engine)
  x <- api_en(vista_conformidad(files, descargar = download, ref = ref,
                                directorio = dir, informe = report,
                                motor = engine))
  x <- rename_columns(x, conformance_columns)
  attr(x, "source") <- attr(x, "fuente")
  attr(x, "engine") <- attr(x, "motor")
  attr(x, "fuente") <- NULL
  attr(x, "motor") <- NULL
  class(x) <- c("fhir_conformance", "data.frame")
  x
}

conformance_columns <- c(archivo = "file", prueba = "test", perfil = "profile",
                         aprobada = "passed", detalle = "detail")

#' @export
print.fhir_conformance <- function(x, ...) {
  y <- rename_columns(x, stats::setNames(names(conformance_columns),
                                         conformance_columns))
  attr(y, "fuente") <- attr(x, "source")
  attr(y, "motor") <- attr(x, "engine")
  class(y) <- c("fhir_conformidad", "data.frame")
  print(y, ...)
  invisible(x)
}
