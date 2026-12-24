#' Build a Bundle from resources
#'
#' Puts resources in a FHIR R4 Bundle, ready to send with [fhir_create()] or to save with
#' [fhir_write()]. Decimals are kept as they were written (`91.50`). To load many resources, use
#' [fhir_upload()], which splits them into several Bundles.
#'
#' @section Method:
#' With `"PUT"` each resource keeps its own `id`, which is required, and is created or replaced at
#' `Type/id`. Sending the same Bundle twice leaves the server in the same state. Two resources cannot
#' have the same type and `id`. References are kept as they are.
#'
#' With `"POST"` the server assigns the `id`. FHIR tells servers to ignore the `id` of a resource
#' sent with `POST`, so it is removed. The references to other resources of the Bundle, such as
#' `"Patient/p1"`, are changed to the `fullUrl` of the entry, a temporary `urn:uuid:...`; the server
#' then replaces them with the final address. References to resources outside the Bundle, absolute
#' URLs, searches (`"Patient?identifier=..."`) and contained resources (`"#id"`) do not change. Only
#' the `reference` elements are reviewed, not the links in narratives or in elements of type `uri`.
#'
#' @section Type:
#' A `"transaction"` is saved completely or not at all. In a `"batch"` each entry is independent, and
#' FHIR does not allow references to resources created in the same batch: with `"POST"` this is an
#' error; with `"PUT"` it is allowed, because the resources may already exist. A `"collection"` only
#' groups resources: it has no requests, `method` is not used, and the resources and their references
#' are kept as they are.
#'
#' @param resources Resources accepted by [fhir_resources()], including the path to a NDJSON file. If
#'   they come in a Bundle, its resources are taken out and its requests are ignored.
#' @param type Type of Bundle: `"transaction"` (default), `"batch"` or `"collection"`.
#' @param method `"PUT"` (default) to keep the `id` of each resource, or `"POST"` to let the server
#'   assign it.
#' @return A collection of class `fhir_recursos` with one resource, the Bundle. Views and tables see
#'   the Bundle and not the resources inside it.
#' @seealso [fhir_upload()], [fhir_create()], [fhir_write()].
#' @export
#' @examples
#' resources <- list(
#'   list(resourceType = "Patient", id = "p1", gender = "female"),
#'   list(resourceType = "Condition", id = "c1",
#'        subject = list(reference = "Patient/p1"))
#' )
#' bundle <- fhir_bundle(resources)
#' bundle[[1]]$entry[[2]]$request$url
#'
#' # With POST, the reference uses the temporary address of the patient
#' bundle <- fhir_bundle(resources, method = "POST")
#' bundle[[1]]$entry[[1]]$fullUrl
#' bundle[[1]]$entry[[2]]$resource$subject$reference
#'
#' file <- tempfile(fileext = ".json")
#' fhir_write(bundle, file)
#' unlink(file)
fhir_bundle <- function(resources, type = c("transaction", "batch", "collection"),
                        method = c("PUT", "POST")) {
  type <- match.arg(type)
  method <- match.arg(method)
  api_en(fhir_crear_bundle(resources, tipo = type, metodo = method))
}

#' Upload resources to a server
#'
#' Sends resources to a FHIR server in Bundles of up to `batch_size` and tells what happened with
#' each one. Together with [fhir_from_sql()] it takes the rows of a database to a FHIR server.
#'
#' @section Order:
#' Many servers reject a reference to a resource that does not exist yet. With `"PUT"`, resources that
#' are referenced by others are sent first, whatever their order in `resources`. In a `"batch"` they
#' also go in an earlier request, because a server may process the entries of a batch in any order, so
#' there can be more requests than `length(resources) / batch_size`. Resources that refer to each
#' other in a circle go together: use `"transaction"` for them, with a `batch_size` in which the
#' circle fits.
#'
#' With `"POST"` the new ids are only known by the server, which can resolve references only within a
#' transaction. Resources linked by references are therefore kept in the same transaction, and there
#' is an error, before sending anything, if they do not fit in `batch_size` or if `type` is `"batch"`.
#'
#' @section Errors:
#' A problem with one resource does not stop the upload. In a `"batch"` the other entries are saved.
#' If a `"transaction"` fails, none of its resources are saved and all its rows have `ok = FALSE` with
#' the message of the server; the next transactions are still sent, and the previous ones stay saved.
#' A server that does not check references may then keep resources that point to one that was not
#' saved. A warning says how many resources were not confirmed.
#'
#' The upload stops if the rest would fail too: no connection, no permission (401, 403), operation not
#' available (404, 405, 501), server overloaded or down (429, 502, 503, 504), or a response that does
#' not have one entry per resource. If this happens in the first request there is an error; later, the
#' table is returned and the resources that were not sent say so in `message`.
#'
#' With `"PUT"` it is safe to upload everything again. With `"POST"` that would create the resources
#' twice: upload only the rows with `ok = FALSE`, and after a lost connection or a response that is
#' not understood check first what the server saved. For the same reason, a request with `"POST"` is
#' only repeated automatically with the code 429, which means that it was not processed; with `"PUT"`,
#' also with 503.
#'
#' @param con Connection created with [fhir_connect()].
#' @param resources Resources accepted by [fhir_resources()], including the path to a NDJSON file. If
#'   they come in a Bundle, its resources are taken out and its requests are ignored; to send a Bundle
#'   as it is, use [fhir_create()].
#' @param batch_size Maximum number of resources per request.
#' @param type `"batch"` (default), where each resource is saved on its own, or `"transaction"`, where
#'   those of a request are saved together or not at all. Some servers save each entry of a batch
#'   separately, and a transaction is then many times faster.
#' @param method `"PUT"` (default) to create or replace each resource with its own `id`, or `"POST"`
#'   to create new ones with an `id` assigned by the server. See [fhir_bundle()].
#' @param progress Whether to show a progress bar.
#' @return A `data.frame` with one row per resource, in the order of `resources`:
#'   - `type` and `id`: those of the resource that was sent. With `"POST"` the new id is in `location`.
#'   - `status`: HTTP status, such as 200 (updated) or 201 (created).
#'   - `location`: address given by the server, usually with the version and without the address of
#'     the connection: `Patient/123/_history/1`. [fhir_read()] accepts it.
#'   - `ok`: whether the server confirmed that it was saved.
#'   - `message`: errors and warnings of the server (`OperationOutcome`). They may repeat data of
#'     the resource.
#' @seealso [fhir_bundle()], [fhir_from_sql()], [fhir_create()] for a single resource.
#' @export
#' @examples
#' resources <- list(
#'   list(resourceType = "Condition", id = "c1",
#'        subject = list(reference = "Patient/p1")),
#'   list(resourceType = "Patient", id = "p1", gender = "female")
#' )
#' @examplesIf interactive() && fhir_available("http://localhost:8080/fhir")
#' # With a local HAPI server
#' con <- fhir_connect("http://localhost:8080/fhir")
#' result <- fhir_upload(con, resources)
#' result[!result$ok, c("type", "id", "message")]
fhir_upload <- function(con, resources, batch_size = 100L,
                        type = c("batch", "transaction"),
                        method = c("PUT", "POST"), progress = interactive()) {
  type <- match.arg(type)
  method <- match.arg(method)
  res <- api_en(fhir_subir(con, resources, tamano_lote = batch_size, tipo = type,
                           metodo = method, progreso = progress))
  rename_columns(res, c(tipo = "type", estado = "status", ubicacion = "location",
                        mensaje = "message"))
}
