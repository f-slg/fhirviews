#' History of a resource, a type or the whole server
#'
#' Lists the versions kept by the server, following the `next` links of the
#' history Bundle as [fhir_search()] does:
#'
#' * with `resource` and `id`, the versions of one resource
#'   (`GET [base]/[type]/[id]/_history`);
#' * with only a type, those of all its resources (`GET [base]/[type]/_history`);
#' * with neither, those of the whole server (`GET [base]/_history`).
#'
#' To read a single version, use [fhir_read()] with `version`.
#'
#' @param con Connection created with [fhir_connect()].
#' @param resource Resource type (`"Patient"`), reference (`"Patient/123"`) or
#'   the resource itself. `NULL` asks for the history of the whole server.
#' @param id Id of the resource; not needed if `resource` is a reference or a
#'   resource.
#' @param since Only the versions created since that moment (`_since`
#'   parameter): `POSIXct`, `Date` (from 00:00 UTC) or text such as
#'   `"2025-06-01T00:00:00Z"`.
#' @param params Named list of other parameters, for example
#'   `` list(`_count` = 50) `` or `` list(`_at` = "2025-06-01") ``.
#' @param max_pages Maximum number of pages to download. The history of a type
#'   or of a server can be very long.
#' @param progress If `TRUE`, shows progress (by default, in interactive
#'   sessions).
#'
#' @return A `data.frame` of class `fhir_history` with one row per version, in
#'   the order sent by the server (normally the newest first):
#'   * `type`, `id` and `version` of the resource;
#'   * `updated`: when the version was created, as sent by the server (text);
#'   * `method`: how it was created (`POST`, `PUT`, `PATCH` or `DELETE`; some
#'     servers, such as HAPI, report a patch as `PUT`);
#'   * `status`: HTTP status of that request, as an integer;
#'   * `deleted`: `TRUE` if the version is a deletion;
#'   * `resource`: list column with the resource in that version, or `NULL` for
#'     a deletion. It is not shown when printing.
#'
#'   A value the server does not send is `NA` (HAPI, for example, does not give
#'   the date of a deletion). The attribute `resources` holds
#'   the resources of all the rows that have one as a [fhir_resources()]
#'   collection, ready for [view_run()] and with the original decimals. The
#'   attribute `total` holds the total reported by the server, if any.
#' @seealso [fhir_read()], [fhir_update()]
#' @export
#' @examplesIf interactive() && fhir_available("http://localhost:8080/fhir")
#' # With a local HAPI server
#' con <- fhir_connect("http://localhost:8080/fhir")
#' patient <- fhir_create(con, list(resourceType = "Patient", gender = "female"))
#' patient$birthDate <- "1985-03-12"
#' fhir_update(con, patient)
#' fhir_delete(con, patient)
#'
#' history <- fhir_history(con, "Patient", patient$id)
#' history
#' history$resource[[2]]$birthDate
#' view_run(attr(history, "resources"),
#'          view_create("Patient", c(version = "meta.versionId",
#'                                   birth_date = "birthDate")))
#'
#' # What changed today, among all the patients
#' fhir_history(con, "Patient", since = Sys.Date())
fhir_history <- function(con, resource = NULL, id = NULL, since = NULL,
                         params = list(), max_pages = Inf,
                         progress = interactive()) {
  x <- api_en(fhir_historial(con, resource, id = id, desde = since,
                             parametros = params, max_paginas = max_pages,
                             progreso = progress))
  x <- rename_columns(x, history_columns)
  attr(x, "resources") <- attr(x, "recursos")
  attr(x, "recursos") <- NULL
  class(x) <- c("fhir_history", "data.frame")
  x
}

history_columns <- c(tipo = "type", actualizado = "updated", metodo = "method",
                     estado = "status", borrado = "deleted",
                     recurso = "resource")

#' @export
print.fhir_history <- function(x, ...) {
  imprimir_historial(x, "resource")
}

#' Count the resources that match a search
#'
#' Asks the server how many resources match a search, without downloading them
#' (`GET [base]/[type]?parameters&_summary=count`).
#'
#' @param con Connection created with [fhir_connect()].
#' @param resource Resource type, for example `"Patient"` or `"Observation"`.
#' @param ...,params Search parameters, as in [fhir_search()]. Those that only
#'   change how the results are returned (`_count`, `_sort`, `_include`,
#'   `_revinclude`, `_elements`, `_summary` and `_total`) are ignored, so the
#'   parameters of a search can be used as they are.
#'
#' @return The number of matches (`Bundle.total`). If the server does not
#'   report it, there is an error of class `fhirviews_error`.
#' @seealso [fhir_search()]
#' @export
#' @examplesIf interactive() && fhir_available("http://localhost:8080/fhir")
#' # With a local HAPI server
#' con <- fhir_connect("http://localhost:8080/fhir")
#' fhir_count(con, "Patient")
#' fhir_count(con, "Patient", gender = "female", birthdate = "ge1980-01-01")
fhir_count <- function(con, resource, ..., params = list()) {
  api_en(fhir_contar(con, resource, ..., parametros = params))
}

#' Change part of a resource (JSON Patch)
#'
#' Sends only the changes to a resource (`PATCH [base]/[type]/[id]`) as a JSON
#' Patch document ([RFC 6902](https://www.rfc-editor.org/info/rfc6902/)), instead
#' of the whole resource as [fhir_update()] does. The operations are checked
#' before they are sent, and the server applies all of them or none.
#'
#' @param con Connection created with [fhir_connect()].
#' @param resource Resource type (`"Patient"`), reference (`"Patient/123"`) or
#'   the resource itself.
#' @param id Id of the resource; not needed if `resource` is a reference or a
#'   resource.
#' @param patch The changes: a list of operations, or JSON text. Each operation
#'   is a list with these fields:
#'   * `op`: `"add"`, `"remove"`, `"replace"`, `"move"`, `"copy"` or `"test"`;
#'   * `path`: where, as a JSON pointer (`"/name/0/family"`). Positions start at
#'     0, and `-` is the end of an array (`"/telecom/-"`);
#'   * `value`: the new value, for `add`, `replace` and `test`;
#'   * `from`: the origin, for `move` and `copy`.
#' @param version Version expected on the server (header `If-Match`), as in
#'   [fhir_update()]: `TRUE` uses the `meta.versionId` of `resource`, which must
#'   then be the resource itself. If the resource changed, there is an error of
#'   class `fhirviews_error_version`.
#'
#' @section Values:
#' A single value is sent as a JSON scalar, and an unnamed list as an array: for
#' a field that repeats write `value = list("Ana")`, not `value = "Ana"`. A
#' named list is an object. `value = NULL` sends a JSON `null`; to delete a
#' field use `remove`. R numbers do not keep trailing zeros: if `72.50` must
#' arrive as such, write the patch as JSON text, which is sent unchanged (the
#' server may still drop them when it applies the patch, as HAPI does).
#'
#' `add` in a field that does not exist creates it, but its parent must exist:
#' if the patient has no `telecom`, add `/telecom` with an array instead of
#' `/telecom/-`.
#'
#' @return The resource as stored by the server after the change.
#' @seealso [fhir_update()], [fhir_history()]
#' @export
#' @examplesIf interactive() && fhir_available("http://localhost:8080/fhir")
#' # With a local HAPI server
#' con <- fhir_connect("http://localhost:8080/fhir")
#' patient <- fhir_create(con, list(
#'   resourceType = "Patient", gender = "unknown",
#'   name = list(list(family = "Paredes", given = list("Ana")))
#' ))
#' patient <- fhir_patch(con, patient, patch = list(
#'   list(op = "replace", path = "/gender", value = "female"),
#'   list(op = "add", path = "/name/0/given/-", value = "Eva"),
#'   list(op = "add", path = "/telecom",
#'        value = list(list(system = "phone", value = "0991234567")))
#' ), version = TRUE)
#' patient$gender
#'
#' # The same, with a reference and JSON text
#' fhir_patch(con, paste0("Patient/", patient$id),
#'            patch = '[{"op": "remove", "path": "/telecom"}]')
fhir_patch <- function(con, resource, id = NULL, patch, version = NULL) {
  response_en(api_en(fhir_parchar(con, resource, id = id, parche = patch,
                                  version = version)))
}
