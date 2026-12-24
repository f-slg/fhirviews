#' Expand a ValueSet on a terminology server ($expand)
#'
#' Asks a FHIR terminology server (for example `https://tx.fhir.org/r4`, a Snowstorm or
#' a HAPI server with terminologies loaded) for the list of codes of a `ValueSet` with
#' the `ValueSet/$expand` operation. Large expansions are downloaded in pages (`offset`
#' and `count` parameters), so it works for sets of thousands of codes, such as all the
#' diabetes diagnoses of ICD-10 or SNOMED CT.
#'
#' Terminology functions have the prefix `tx_` (the abbreviation of *terminology* used
#' by the FHIR community, as in `tx.fhir.org`). They use the same connection as
#' [fhir_connect()], with its token or its SMART on FHIR authentication, and the same
#' errors with the `OperationOutcome` of the server.
#'
#' @param con Connection to the terminology server created with [fhir_connect()].
#' @param valueset The `ValueSet`: its canonical URL (with an optional version,
#'   `"http://.../ValueSet/x|2.0"`), or the full resource as an R list, JSON text or path to
#'   a JSON file (useful for your own `ValueSet`, not published on the server; for
#'   example, one with `compose.include` and an `is-a` filter of SNOMED CT).
#' @param filter Optional text to filter the codes by name (`filter` parameter; each
#'   server decides how to apply it).
#' @param max Maximum number of codes to download.
#' @param page_size Number of codes asked for in each request.
#' @param params Named list of other parameters of `$expand`, for example
#'   `list(displayLanguage = "es", activeOnly = TRUE)`.
#'
#' @return A `data.frame` with one row per code and the columns `system`, `code`,
#'   `display` and, if the server gives it, `version`. Hierarchies (nested `contains`) are
#'   flattened and abstract codes (`abstract = true`), which are not used for coding, are
#'   dropped. The attributes `valueset` (URL), `total` (total reported by the server) and
#'   `expansion` (data of the expansion without the codes) document the origin of the
#'   list. It can be passed to [view_with_valueset()].
#' @seealso [tx_lookup()], [tx_validate_code()], [view_with_valueset()].
#' @export
#' @examplesIf (interactive() || identical(Sys.getenv("IN_PKGDOWN"), "true")) && fhir_available("https://tx.fhir.org/r4")
#' tx <- fhir_connect("https://tx.fhir.org/r4", pane = FALSE)
#'
#' # A published ValueSet, by its canonical URL
#' tx_expand(tx, "http://hl7.org/fhir/ValueSet/administrative-gender")
#'
#' # Your own ValueSet: the descendants of "diabetes mellitus" in SNOMED CT
#' diabetes <- tx_expand(tx, list(
#'   resourceType = "ValueSet",
#'   compose = list(include = list(list(
#'     system = "http://snomed.info/sct",
#'     filter = list(list(property = "concept", op = "is-a",
#'                        value = "73211009"))
#'   )))
#' ), max = 200)
#' head(diabetes)
tx_expand <- function(con, valueset, filter = NULL, max = Inf,
                      page_size = 1000L, params = list()) {
  api_en(tx_expandir(con, valueset, filtro = filter, max = max,
                     tamano_pagina = page_size, parametros = params))
}

#' Look up a code in a code system ($lookup)
#'
#' Looks up a code on a terminology server with the `CodeSystem/$lookup` operation and
#' returns its name (*display*), its designations (for example, in other languages) and
#' its properties (parents, status, synonyms, etc., depending on the system).
#'
#' @inheritParams tx_expand
#' @param system URL of the code system, for example `"http://snomed.info/sct"`,
#'   `"http://loinc.org"` or `"http://hl7.org/fhir/sid/icd-10"`.
#' @param code The code.
#' @param version Optional version of the system.
#' @param properties Optional character vector with the properties to ask for (`property`
#'   parameter); by default, those the server returns.
#'
#' @return A list with `system`, `code`, `name` (name of the system), `version`,
#'   `display`, `designations` (`data.frame` with `language`, `use` and `value`) and
#'   `properties` (`data.frame` with `property`, `value` and `description`). The full
#'   response (`Parameters`) is kept in the `response` attribute.
#' @seealso [tx_expand()], [tx_validate_code()].
#' @export
#' @examplesIf (interactive() || identical(Sys.getenv("IN_PKGDOWN"), "true")) && fhir_available("https://tx.fhir.org/r4")
#' tx <- fhir_connect("https://tx.fhir.org/r4", pane = FALSE)
#' glucose <- tx_lookup(tx, "http://loinc.org", "2345-7")
#' glucose$display
#' head(glucose$properties)
tx_lookup <- function(con, system, code, version = NULL, properties = NULL) {
  x <- api_en(tx_buscar_codigo(con, system, code, version = version,
                               propiedades = properties))
  x <- rename_columns(x, c(sistema = "system", codigo = "code",
                           nombre = "name", designaciones = "designations",
                           propiedades = "properties"))
  x$designations <- rename_columns(
    x$designations, c(idioma = "language", uso = "use", valor = "value"))
  x$properties <- rename_columns(
    x$properties, c(propiedad = "property", valor = "value",
                    descripcion = "description"))
  attr(x, "response") <- attr(x, "respuesta")
  attr(x, "respuesta") <- NULL
  x
}

#' Validate codes against a ValueSet ($validate-code)
#'
#' Asks the terminology server whether each code belongs to a `ValueSet`, with the
#' `ValueSet/$validate-code` operation. It is useful, for example, to review the
#' diagnoses of a database before computing an indicator.
#'
#' @inheritParams tx_expand
#' @param system URL of the code system of the codes; it is recycled if there is only
#'   one.
#' @param code Vector of codes.
#' @param display Optional vector of names (*display*) that the server also checks.
#' @param batch If `TRUE` (default), there are several codes and `valueset` is a canonical
#'   URL, they are sent in `batch` Bundles of up to 100 codes, with one request per Bundle.
#'   If the server does not support `batch`, or if `valueset` is a resource, one code is
#'   validated per request, as with `batch = FALSE`.
#'
#' @return A `data.frame` with one row per code and the columns `system`, `code`, `valid`
#'   (logical), `display` (the name given by the server) and `message` (the explanation of
#'   the server, mostly when the code is not valid).
#' @seealso [tx_expand()], [tx_lookup()].
#' @export
#' @examplesIf (interactive() || identical(Sys.getenv("IN_PKGDOWN"), "true")) && fhir_available("https://tx.fhir.org/r4")
#' tx <- fhir_connect("https://tx.fhir.org/r4", pane = FALSE)
#' tx_validate_code(tx, "http://hl7.org/fhir/ValueSet/administrative-gender",
#'                  "http://hl7.org/fhir/administrative-gender",
#'                  c("female", "woman"))
tx_validate_code <- function(con, valueset, system, code, display = NULL,
                             batch = TRUE) {
  rename_columns(api_en(tx_validar_codigo(con, valueset, system, code,
                                          display = display, lote = batch)),
                 c(sistema = "system", codigo = "code", valido = "valid",
                   mensaje = "message"))
}

#' Filter a view with the codes of a ValueSet
#'
#' Adds to a `ViewDefinition` a FHIRPath condition with the codes of an expansion (from
#' [tx_expand()] or written by hand), so that the view is self-contained: [view_run()] and
#' [view_run_duckdb()] apply it without asking the terminology server. An indicator
#' defined with a `ValueSet` (for example, "everyone with a diagnosis of diabetes") is
#' expanded once and computed on millions of resources without a network connection.
#'
#' Each code system and its list of codes are stored as constants of the view
#' (`%{name}_system` and `%{name}_codes`, or `_system_1`, `_codes_1`... if there are
#' several systems); the list is a string with the codes separated by `|`. The condition
#' is, for example:
#'
#' `code.coding.where(system = %vs_system and %vs_codes.contains('|' & code & '|')).exists()`
#'
#' This form (and not a chain of `or`) keeps the expression short even if the `ValueSet`
#' has thousands of codes, and the DuckDB engine translates it to a single text search.
#' The JSON of the view holds the exact list that was used, which also documents the
#' indicator.
#'
#' @param view A `ViewDefinition` in any form accepted by [view_read()].
#' @param expansion A `data.frame` with the columns `system` and `code`, like the one
#'   returned by [tx_expand()].
#' @param path FHIRPath expression, from the resource, that leads to the `Coding` to
#'   compare: `"code.coding"` (default, for `Condition`, `Observation` or `Procedure`),
#'   `"valueCodeableConcept.coding"`,
#'   `"medication.ofType(CodeableConcept).coding"`, `"class"`, etc.
#' @param name Prefix of the constants added to the view. It must be a valid FHIRPath
#'   name.
#' @param column If `NULL` (default), the condition is added as a `where` and the view
#'   only returns the resources with some code of the `ValueSet`. If it is a string,
#'   instead of filtering, a logical column with that name is added that tells whether the
#'   resource has some code of the `ValueSet`; useful to flag several groups in one view.
#'
#' @return The modified view, of class `fhir_vista`.
#' @seealso [tx_expand()].
#' @export
#' @examples
#' # Expansion written by hand (it usually comes from tx_expand())
#' diabetes <- data.frame(
#'   system = "http://hl7.org/fhir/sid/icd-10",
#'   code = c("E10", "E11", "E13", "E14")
#' )
#' view <- view_create("Condition", c(
#'   patient = "subject.getReferenceKey(Patient)",
#'   code = "code.coding.first().code"
#' ))
#' view <- view_with_valueset(view, diabetes, name = "diabetes")
#' view$where
#'
#' conditions <- fhir_resources(list(
#'   list(resourceType = "Condition", id = "c1",
#'        subject = list(reference = "Patient/p1"),
#'        code = list(coding = list(list(
#'          system = "http://hl7.org/fhir/sid/icd-10", code = "E11")))),
#'   list(resourceType = "Condition", id = "c2",
#'        subject = list(reference = "Patient/p2"),
#'        code = list(coding = list(list(
#'          system = "http://hl7.org/fhir/sid/icd-10", code = "I10"))))
#' ))
#' view_run(conditions, view)
view_with_valueset <- function(view, expansion, path = "code.coding",
                               name = "vs", column = NULL) {
  api_en(vista_con_valueset(view, expansion, ruta = path, nombre = name,
                            columna = column))
}
