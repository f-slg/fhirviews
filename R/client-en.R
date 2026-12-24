#' Connect to a FHIR server
#'
#' Creates a connection to an HL7 FHIR R4 server, used by the other `fhir_*`
#' functions. Requests ask for and send `application/fhir+json`, and errors show
#' the `OperationOutcome` returned by the server. Requests are retried when the
#' server is overloaded (status 429 and 503). Those that create or patch
#' resources are only retried with 429, because after a 503 the server may have
#' processed them and a second attempt could duplicate the data.
#'
#' @param url Base URL of the server, for example
#'   `"https://hapi.fhir.org/baseR4"` or `"http://localhost:8080/fhir"`.
#' @param token Optional access token (OAuth2 *bearer*). It is not shown when
#'   the connection is printed, it is only sent to URLs of the server itself
#'   and, if the server does not use https (and is not local), a warning says
#'   that it would travel unencrypted. To keep it out of your code, store it in
#'   an environment variable and use, for example, `Sys.getenv("FHIR_TOKEN")`.
#'   For tokens that expire, prefer `auth`.
#' @param headers Named list of additional HTTP headers.
#' @param timeout Maximum number of seconds to wait for each request.
#' @param verify If `TRUE` (default), reads the `CapabilityStatement`
#'   (`GET [base]/metadata`) to check that the server responds and to record
#'   its software and FHIR version.
#' @param pane If `TRUE` (default) and RStudio is in use, registers the
#'   connection in the *Connections* pane (see [fhir_active_connection()]).
#' @param auth SMART on FHIR / OAuth2 authentication created with
#'   [fhir_auth_client()], [fhir_auth_backend_service()] or
#'   [fhir_auth_interactive()]. The URLs of the authorization server are
#'   discovered with [fhir_smart_configuration()] when they are not given. The
#'   token is requested with the first request, renewed when it expires and,
#'   as with `token`, only sent to the server itself. It cannot be combined
#'   with `token`.
#'
#' @return A connection object (class `fhir_conexion`), which also becomes the
#'   active connection for the addins and [fhir_run_text()].
#' @seealso [fhir_search()], [fhir_read()], [fhir_create()],
#'   [fhir_send_request()], [fhir_auth].
#' @export
#' @examplesIf (interactive() || identical(Sys.getenv("IN_PKGDOWN"), "true")) && fhir_available("https://hapi.fhir.org/baseR4")
#' con <- fhir_connect("https://hapi.fhir.org/baseR4")
#' con
#' @examplesIf interactive()
#' # Server protected with SMART Backend Services
#' con <- fhir_connect(
#'   "https://fhir.example.org/r4",
#'   auth = fhir_auth_backend_service("my-client", "private.pem",
#'                                    kid = "key-2026")
#' )
fhir_connect <- function(url, token = NULL, headers = list(), timeout = 60,
                         verify = TRUE, pane = TRUE, auth = NULL) {
  api_en(fhir_conectar(url, token = token, cabeceras = headers,
                       tiempo = timeout, verificar = verify, panel = pane,
                       autenticacion = auth))
}

#' Check whether a FHIR server responds
#'
#' Sends a quick request to `[base]/metadata`. Useful to skip examples or tests
#' when there is no connection.
#'
#' @param url Base URL of the server.
#' @param timeout Maximum number of seconds to wait.
#'
#' @return `TRUE` if the server responds successfully, `FALSE` otherwise.
#' @export
#' @examples
#' # Nothing responds at this local address
#' fhir_available("http://localhost:9/fhir", timeout = 1)
#' if (interactive()) {
#'   fhir_available("https://hapi.fhir.org/baseR4")
#' }
fhir_available <- function(url, timeout = 5) {
  api_en(fhir_disponible(url, tiempo = timeout))
}

#' Send any FHIR request
#'
#' Sends an HTTP request to the server, in the style of Postman, and returns
#' the body of the response as an R list. The other `fhir_*` functions cover the
#' usual cases; this one is for everything else (`$` operations, `_history`,
#' conditional requests, etc.).
#'
#' @param con Connection created with [fhir_connect()].
#' @param method HTTP method: `"GET"`, `"POST"`, `"PUT"`, `"PATCH"` or
#'   `"DELETE"`.
#' @param path Path relative to the base (for example `"Patient/123/_history"`
#'   or `"Patient?family=Paredes"`) or a full URL.
#' @param body Body of the request: an R list, JSON text or the path to a JSON
#'   file.
#' @param params Named list of query parameters. A vector repeats the
#'   parameter (a logical *AND* in FHIR searches).
#' @param headers Named list of additional headers.
#'
#' @return The body of the response as an R list of class `fhir_respuesta`
#'   (empty if the server returned no body), with the attributes `status` (HTTP
#'   status code) and `headers`. Printing it shows the status and the indented
#'   JSON. A Bundle can be passed to [fhir_resources()], [fhir_table()] or
#'   [view_run()].
#' @export
#' @examplesIf (interactive() || identical(Sys.getenv("IN_PKGDOWN"), "true")) && fhir_available("https://hapi.fhir.org/baseR4")
#' con <- fhir_connect("https://hapi.fhir.org/baseR4")
#' r <- fhir_send_request(con, "GET", "Patient",
#'                        params = list(`_count` = 1, `_summary` = "count"))
#' r$total
fhir_send_request <- function(con, method = "GET", path = "", body = NULL,
                              params = list(), headers = list()) {
  response_en(api_en(fhir_peticion(con, metodo = method, ruta = path,
                                   cuerpo = body, parametros = params,
                                   cabeceras = headers)))
}

#' Search for resources with automatic paging
#'
#' Runs a FHIR search (`GET [base]/[type]?parameters`) and follows the `next`
#' links of each Bundle until all the results have been collected.
#'
#' @param con Connection created with [fhir_connect()].
#' @param resource Resource type, for example `"Patient"` or `"Observation"`.
#' @param ... Named search parameters, for example `family = "Paredes"`,
#'   `birthdate = "ge1980-01-01"` or `` `_count` = 100 ``. A vector repeats the
#'   parameter (logical AND); for a logical OR use commas inside the string
#'   (`code = "8480-6,8462-4"`).
#' @param params Named list of additional parameters, useful for names such as
#'   `"subject:Patient"` or names built by a program.
#' @param max_pages Maximum number of pages to download.
#' @param progress If `TRUE`, shows progress (by default, in interactive
#'   sessions).
#'
#' @return A list of resources of class `fhir_recursos` (see
#'   [fhir_resources()]) that can be passed directly to [view_run()]. The
#'   `total` attribute holds the total reported by the server, if any.
#' @section Name clash:
#' The 'fhircrackr' package also exports `fhir_search()`. If both packages are
#' attached, write `fhirviews::fhir_search()`.
#' @export
#' @examplesIf (interactive() || identical(Sys.getenv("IN_PKGDOWN"), "true")) && fhir_available("https://hapi.fhir.org/baseR4")
#' con <- fhir_connect("https://hapi.fhir.org/baseR4")
#' patients <- fhir_search(con, "Patient", gender = "female", `_count` = 5,
#'                         max_pages = 1)
#' patients
#' view_run(patients, view_create("Patient", c(birth_date = "birthDate")))
fhir_search <- function(con, resource, ..., params = list(), max_pages = Inf,
                        progress = interactive()) {
  api_en(fhir_buscar(con, resource, ..., parametros = params,
                     max_paginas = max_pages, progreso = progress))
}

#' Read a resource
#'
#' Reads a resource by type and id (`GET [base]/[type]/[id]`), or a specific
#' version of it (`_history`).
#'
#' @param con Connection created with [fhir_connect()].
#' @param resource Resource type (`"Patient"`), full reference (`"Patient/123"`) or address on the
#'   same server, such as the `location` given by [fhir_upload()].
#' @param id Id of the resource; not needed if `resource` is a reference.
#' @param version Optional version (`vid`) to read from the history.
#' @param as_resources If `TRUE`, returns [fhir_resources()] with the original
#'   JSON source, which keeps the decimal scale when running views or writing
#'   NDJSON. If `FALSE` (default), returns a plain R list, whose numbers do not
#'   keep trailing zeros. A Bundle follows the extraction rules of
#'   [fhir_resources()].
#'
#' @return The resource as an R list; with `as_resources = TRUE`, a
#'   `fhir_recursos` collection with its source JSON.
#' @export
#' @examplesIf (interactive() || identical(Sys.getenv("IN_PKGDOWN"), "true")) && fhir_available("https://hapi.fhir.org/baseR4")
#' con <- fhir_connect("https://hapi.fhir.org/baseR4")
#' one <- fhir_search(con, "Patient", `_count` = 1, max_pages = 1)
#' patient <- fhir_read(con, "Patient", one[[1]]$id)
#' patient$resourceType
fhir_read <- function(con, resource, id = NULL, version = NULL,
                      as_resources = FALSE) {
  response_en(api_en(fhir_leer(con, resource, id = id, version = version,
                               como_recursos = as_resources)))
}

#' All the data of a patient or another compartment ($everything)
#'
#' Runs the `$everything` operation (`GET [base]/Patient/[id]/$everything`) and
#' follows the paging of the Bundle it returns.
#'
#' @inheritParams fhir_search
#' @param resource Resource type of the compartment, almost always `"Patient"`
#'   (some servers also support `"Encounter"`).
#' @param id Id of the resource.
#'
#' @return A list of resources of class `fhir_recursos`.
#' @export
#' @examplesIf (interactive() || identical(Sys.getenv("IN_PKGDOWN"), "true")) && fhir_available("https://hapi.fhir.org/baseR4")
#' con <- fhir_connect("https://hapi.fhir.org/baseR4")
#' one <- fhir_search(con, "Patient", `_count` = 1, max_pages = 1)
#' fhir_get_everything(con, "Patient", one[[1]]$id, max_pages = 1)
fhir_get_everything <- function(con, resource = "Patient", id, params = list(),
                                max_pages = Inf, progress = interactive()) {
  api_en(fhir_everything(con, resource, id = id, parametros = params,
                         max_paginas = max_pages, progreso = progress))
}

#' Create, update and delete resources
#'
#' * `fhir_create()` sends a new resource (`POST [base]/[type]`); the server
#'   assigns its id. A Bundle of type `transaction` or `batch` is sent to the
#'   base of the server (`POST [base]`), which processes it: it creates, updates
#'   or deletes each entry according to its `request`.
#' * `fhir_update()` replaces an existing resource (`PUT [base]/[type]/[id]`),
#'   or creates it with that id if the server allows it.
#' * `fhir_delete()` deletes it (`DELETE [base]/[type]/[id]`).
#'
#' @param con Connection created with [fhir_connect()].
#' @param resource To create or update: the resource as an R list, JSON text or
#'   the path to a JSON file. To delete: the resource type (`"Patient"`), a
#'   reference (`"Patient/123"`), its address on the same server or the resource itself.
#' @param id To delete, the id of the resource when `resource` is only the
#'   type.
#' @param if_none_exist Optional search to create the resource only if nothing
#'   matches it (conditional create, header `If-None-Exist`): a named list of
#'   parameters, as in [fhir_search()], for example
#'   `list(identifier = "http://example.org/id|0102030405")`, or the text of the
#'   query already encoded (`"identifier=..."`, without the resource type). Not
#'   allowed with a `transaction` or `batch` Bundle, where the condition goes in
#'   `entry[].request.ifNoneExist`.
#' @param version Version expected on the server (header `If-Match`), so as not
#'   to overwrite the changes of others. `TRUE` uses the `meta.versionId` of the
#'   resource itself; the version can also be given as text or a number. With
#'   `NULL` (the default) it is not checked.
#'
#' @section Safe writes:
#' With `version`, the server rejects the update if the resource changed since
#' it was read, and there is an error of class `fhirviews_error_version` (codes
#' 409 or 412). Read the resource again, apply the changes and send it again.
#'
#' With `if_none_exist`, if a matching resource already exists the server does
#' not create another one and the existing resource is returned; the attribute
#' `created` of the result says whether it was created (`TRUE`) or already
#' existed (`FALSE`). In the second case, some servers return only an
#' `OperationOutcome`. If several match, there is an error of class
#' `fhirviews_error_condicion` (code 412).
#'
#' Both depend on the server: one that ignores the headers writes without any
#' check. See `versioning` and `conditionalCreate` in its
#' `CapabilityStatement`.
#'
#' @return `fhir_create()` and `fhir_update()` return the resource as stored by
#'   the server (with its id and `meta.versionId`); for a `transaction` or
#'   `batch` Bundle, the response Bundle of the server. `fhir_delete()` returns
#'   `TRUE` invisibly.
#' @export
#' @examplesIf interactive() && fhir_available("http://localhost:8080/fhir")
#' # With a local HAPI server
#' con <- fhir_connect("http://localhost:8080/fhir")
#' patient <- fhir_create(con, list(
#'   resourceType = "Patient",
#'   name = list(list(family = "Paredes Cevallos", given = list("Ana"))),
#'   gender = "female", birthDate = "1985-03-12"
#' ))
#' patient$id
#'
#' patient$telecom <- list(list(system = "phone", value = "0991234567"))
#' patient <- fhir_update(con, patient)
#' patient$meta$versionId
#'
#' # Only if nobody changed it since it was read
#' patient$active <- TRUE
#' patient <- fhir_update(con, patient, version = TRUE)
#'
#' fhir_delete(con, patient)
fhir_create <- function(con, resource, if_none_exist = NULL) {
  res <- response_en(api_en(fhir_crear(con, resource, si_no_existe = if_none_exist)))
  if (!is.null(attr(res, "creado"))) {
    attr(res, "created") <- attr(res, "creado")
    attr(res, "creado") <- NULL
  }
  res
}

#' @rdname fhir_create
#' @export
fhir_update <- function(con, resource, version = NULL) {
  response_en(api_en(fhir_actualizar(con, resource, version = version)))
}

#' @rdname fhir_create
#' @export
fhir_delete <- function(con, resource, id = NULL) {
  invisible(api_en(fhir_borrar(con, resource, id = id)))
}

#' Validate a resource on the server ($validate)
#'
#' Sends a resource to the `$validate` operation of the server
#' (`POST [base]/[type]/$validate`) and returns the issues found.
#'
#' @param con Connection created with [fhir_connect()].
#' @param resource The resource as an R list, JSON text or the path to a file.
#' @param profile Optional canonical URL of a profile (`StructureDefinition`)
#'   to validate against.
#'
#' @return A `data.frame` of class `fhir_validation` with one row per issue
#'   (`severity`, `code`, `message`, `location`) and the attribute `valid`
#'   (`TRUE` without errors, `FALSE` with errors, `NA` if the server could not
#'   validate or did not return a complete OperationOutcome). The attribute
#'   `status` holds the HTTP status. Printing it summarizes the result.
#' @export
#' @examplesIf (interactive() || identical(Sys.getenv("IN_PKGDOWN"), "true")) && fhir_available("https://hapi.fhir.org/baseR4")
#' con <- fhir_connect("https://hapi.fhir.org/baseR4")
#' fhir_validate(con, list(resourceType = "Patient", gender = "woman"))
fhir_validate <- function(con, resource, profile = NULL) {
  x <- api_en(fhir_validar(con, resource, perfil = profile))
  x <- rename_columns(x, validation_columns)
  attr(x, "status") <- attr(x, "estado")
  attr(x, "valid") <- attr(x, "valido")
  attr(x, "estado") <- NULL
  attr(x, "valido") <- NULL
  class(x) <- c("fhir_validation", "data.frame")
  x
}

validation_columns <- c(severidad = "severity", codigo = "code",
                        mensaje = "message", ubicacion = "location")

#' @export
print.fhir_validation <- function(x, ...) {
  imprimir_validacion(x, attr(x, "valid"), x$severity,
                      c("severity", "code", "location", "message"))
}

#' Capabilities of the server
#'
#' Reads the `CapabilityStatement` (`GET [base]/metadata`) and summarizes which
#' resources the server supports and what can be done with each one.
#'
#' @param con Connection created with [fhir_connect()].
#'
#' @return A `data.frame` with one row per resource type: `resource`,
#'   `interactions` (`read`, `search-type`, `create`...) and `search_params`. The
#'   full `CapabilityStatement` is kept in the `capability` attribute.
#' @export
#' @examplesIf (interactive() || identical(Sys.getenv("IN_PKGDOWN"), "true")) && fhir_available("https://hapi.fhir.org/baseR4")
#' con <- fhir_connect("https://hapi.fhir.org/baseR4")
#' head(fhir_capabilities(con))
fhir_capabilities <- function(con) {
  rename_columns(api_en(fhir_capacidades(con)),
                 c(recurso = "resource", interacciones = "interactions",
                   parametros_busqueda = "search_params"))
}

#' Active connection and RStudio Connections pane
#'
#' [fhir_connect()] stores the last connection as the *active connection*, used
#' by the RStudio addins and by [fhir_run_text()]. In RStudio it also registers
#' the connection in the *Connections* pane, which shows the resource types of
#' the server, their columns and a preview of the data (with [fhir_table()]).
#'
#' * `fhir_active_connection()` returns the active connection.
#' * `fhir_disconnect()` removes it from the pane and stops using it as the
#'   active one.
#'
#' @param con Connection created with [fhir_connect()].
#'
#' @return `fhir_active_connection()` returns a connection object (class
#'   `fhir_conexion`). `fhir_disconnect()` returns `TRUE` invisibly.
#' @export
#' @examplesIf (interactive() || identical(Sys.getenv("IN_PKGDOWN"), "true")) && fhir_available("https://hapi.fhir.org/baseR4")
#' con <- fhir_connect("https://hapi.fhir.org/baseR4", pane = FALSE)
#' identical(fhir_active_connection()$url, con$url)
#' fhir_disconnect(con)
fhir_active_connection <- function() {
  api_en(fhir_conexion_activa())
}

#' @rdname fhir_active_connection
#' @export
fhir_disconnect <- function(con) {
  invisible(api_en(fhir_desconectar(con)))
}

#' Run a view against a FHIR server
#'
#' Searches the server for the resources of the type of the view (with
#' [fhir_search()]) and applies the `ViewDefinition` to them with [view_run()].
#' The `where` conditions of the view are applied after downloading the data; to
#' download less, also filter with search parameters in `...`.
#'
#' @param con Connection created with [fhir_connect()].
#' @param view A `ViewDefinition` in any form accepted by [view_read()].
#' @inheritParams fhir_search
#'
#' @return A `data.frame`, as returned by [view_run()].
#' @export
#' @examplesIf (interactive() || identical(Sys.getenv("IN_PKGDOWN"), "true")) && fhir_available("https://hapi.fhir.org/baseR4")
#' con <- fhir_connect("https://hapi.fhir.org/baseR4")
#' fhir_view(con, view_create("Patient", c(sex = "gender",
#'                                         birth_date = "birthDate")),
#'           `_count` = 10, max_pages = 1)
fhir_view <- function(con, view, ..., params = list(), max_pages = Inf,
                      progress = interactive()) {
  api_en(fhir_vista(con, view, ..., parametros = params,
                    max_paginas = max_pages, progreso = progress))
}

#' Run a request written as text
#'
#' Runs a request written as in Postman or in the `.http` files of VS Code: a
#' first line with the method and the path, optional header lines
#' (`Name: value`) and, after a blank line, the JSON body. Lines starting with
#' `#` or `//` are comments. This is what the *Run FHIR request* addin of
#' RStudio does with the selected text.
#'
#' @param text Text of the request, for example
#'   `"GET Patient?family=Paredes&_count=5"`. Without a method, `GET` is used.
#' @param con Connection; by default, the active one
#'   ([fhir_active_connection()]).
#'
#' @return The response, as in [fhir_send_request()].
#' @export
#' @examplesIf (interactive() || identical(Sys.getenv("IN_PKGDOWN"), "true")) && fhir_available("https://hapi.fhir.org/baseR4")
#' con <- fhir_connect("https://hapi.fhir.org/baseR4")
#' fhir_run_text("GET Patient?_summary=count", con)
#'
#' fhir_run_text('
#' POST Patient/$validate
#' Prefer: return=OperationOutcome
#'
#' {"resourceType": "Patient", "gender": "female"}
#' ', con)
fhir_run_text <- function(text, con = fhir_active_connection()) {
  response_en(api_en(fhir_ejecutar_texto(text, con = con)))
}

# Adds the English attributes; the Spanish ones are used when printing
response_en <- function(x) {
  if (inherits(x, "fhir_respuesta")) {
    attr(x, "status") <- attr(x, "estado")
    attr(x, "headers") <- attr(x, "cabeceras")
  }
  x
}

#' RStudio addins
#'
#' Functions called by the RStudio addins (*Addins* menu). There is no need to
#' call them directly.
#'
#' * *Run FHIR request*: takes the selected text (or the line of the cursor) and
#'   runs it with [fhir_run_text()] in the console.
#' * *Run ViewDefinition*: takes the selected JSON (or the open file), runs it
#'   against the active server with [fhir_view()] and opens the result. It
#'   downloads at most `getOption("fhirviews.addin_pages", 5)` pages.
#'
#' @return `NULL`, invisibly.
#' @keywords internal
#' @export
addin_request <- function() {
  invisible(api_en(addin_peticion()))
}

#' @rdname addin_request
#' @export
addin_view <- function() {
  invisible(api_en(addin_vista()))
}

#' SMART on FHIR authentication (OAuth2)
#'
#' Create the authentication settings passed to [fhir_connect()] in the `auth`
#' argument, for servers protected with
#' [SMART on FHIR](https://hl7.org/fhir/smart-app-launch/):
#'
#' * `fhir_auth_client()`: *client credentials* flow with a shared secret
#'   (symmetric confidential client).
#' * `fhir_auth_backend_service()`: [SMART Backend
#'   Services](https://hl7.org/fhir/smart-app-launch/backend-services.html),
#'   *client credentials* in which the client identifies itself with a JWT
#'   signed (RS384 or ES384) with its private key, without a shared secret. It
#'   is the usual flow between systems (exports, dashboards, ETL).
#' * `fhir_auth_interactive()`: *authorization code* flow with PKCE and
#'   *standalone* launch: opens the browser so that a person can log in and
#'   authorize the access. Only in interactive sessions.
#'
#' If `token_url` (or `authorize_url`, in the interactive flow) is not given,
#' [fhir_connect()] discovers it with [fhir_smart_configuration()]. The token is
#' requested with the first request, kept in memory, renewed when it expires (or
#' with the *refresh token*, in the interactive flow) and only sent to URLs of
#' the FHIR server itself. Neither the token, the secret nor the key are shown
#' when the connection or this object is printed.
#'
#' @param id Client identifier (`client_id`) registered with the authorization
#'   server.
#' @param secret Client secret (`client_secret`). To keep it out of your code,
#'   store it in an environment variable and use, for example,
#'   `Sys.getenv("FHIR_SECRET")`. It is optional in `fhir_auth_interactive()`
#'   (only for confidential clients).
#' @param scopes Vector of SMART scopes, for example
#'   `c("system/Patient.read", "system/Observation.read")` or, in SMART v2,
#'   `"system/*.rs"`. The default uses the SMART v1 syntax (`.read`), which most
#'   v2 servers also accept; if the server only supports v2, write the scopes
#'   with `.rs`.
#' @param token_url URL of the token endpoint. If `NULL`, it is discovered.
#' @param secret_in How the secret is sent when requesting the token: `"header"`
#'   (HTTP Basic, `client_secret_basic`) or `"body"` (`client_secret_post`). If
#'   `NULL`, the header is used unless the server states that it only supports
#'   the body.
#' @param private_key RSA private key (at least 2048 bits, RS384 signature) or
#'   EC private key on the P-384 curve (ES384 signature): path to a PEM file,
#'   the PEM text or a `key` object of the 'openssl' package. The matching
#'   public key (its JWKS) must be registered with the server.
#' @param kid Key identifier (`kid`) written in the header of the JWT; SMART
#'   requires it so that the server can choose the public key.
#' @param password Password of the private key, if it is encrypted.
#' @param authorize_url URL of the authorization endpoint. If `NULL`, it is
#'   discovered.
#' @param redirect_uri Redirect URL registered for the client. With a local
#'   address (`http://localhost:port/`), R receives the response from the browser
#'   (requires the 'httpuv' package).
#' @param cache_disk If `TRUE`, stores the token on disk (encrypted by 'httr2')
#'   to avoid logging in again in every R session.
#'
#' @return An object of class `fhir_auth` for the `auth` argument of
#'   [fhir_connect()].
#' @seealso [fhir_connect()], [fhir_smart_configuration()].
#' @name fhir_auth
#' @examplesIf interactive()
#' # Client with a secret (client credentials)
#' con <- fhir_connect(
#'   "https://fhir.example.org/r4",
#'   auth = fhir_auth_client("my-client", Sys.getenv("FHIR_SECRET"),
#'                           scopes = "system/*.read")
#' )
#'
#' # SMART Backend Services with a private key
#' con <- fhir_connect(
#'   "https://fhir.example.org/r4",
#'   auth = fhir_auth_backend_service(
#'     "my-client", "~/.keys/fhir-private.pem",
#'     scopes = c("system/Patient.read", "system/Observation.read"),
#'     kid = "key-2026"
#'   )
#' )
#'
#' # Log in with the browser (authorization code + PKCE)
#' con <- fhir_connect(
#'   "https://launch.smarthealthit.org/v/r4/fhir",
#'   auth = fhir_auth_interactive("my-app")
#' )
NULL

#' @rdname fhir_auth
#' @export
fhir_auth_client <- function(id, secret, scopes = "system/*.read",
                             token_url = NULL, secret_in = NULL) {
  if (!is.null(secret_in)) {
    secret_in <- rlang::arg_match(secret_in, c("header", "body"))
    secret_in <- c(header = "cabecera", body = "cuerpo")[[secret_in]]
  }
  api_en(fhir_auth_cliente(id, secret, alcances = scopes,
                           url_token = token_url, envio = secret_in))
}

#' @rdname fhir_auth
#' @export
fhir_auth_backend_service <- function(id, private_key, scopes = "system/*.read",
                                      kid = NULL, password = NULL,
                                      token_url = NULL) {
  api_en(fhir_auth_backend(id, private_key, alcances = scopes, kid = kid,
                           contrasena = password, url_token = token_url))
}

#' @rdname fhir_auth
#' @export
fhir_auth_interactive <- function(id,
                                  scopes = c("openid", "fhirUser",
                                             "launch/patient",
                                             "patient/*.read"),
                                  secret = NULL, authorize_url = NULL,
                                  token_url = NULL,
                                  redirect_uri = "http://localhost:1410/",
                                  cache_disk = FALSE) {
  api_en(fhir_auth_interactiva(id, alcances = scopes, secreto = secret,
                               url_autorizacion = authorize_url,
                               url_token = token_url,
                               redireccion = redirect_uri,
                               cache_disco = cache_disk))
}

#' Discover the SMART configuration of a server
#'
#' Reads `[base]/.well-known/smart-configuration` and, if the server does not
#' publish it, looks for the `oauth-uris` extensions in the security section of
#' the `CapabilityStatement` (`[base]/metadata`), as in SMART v1. This gives the
#' URLs of the authorization server that [fhir_connect()] uses with
#' [fhir_auth_client()], [fhir_auth_backend_service()] or
#' [fhir_auth_interactive()].
#'
#' @param url Base URL of the FHIR server.
#' @param timeout Maximum number of seconds to wait for each request.
#'
#' @return A list with `token_endpoint`, `authorization_endpoint` (or `NULL`),
#'   `source` (`"smart-configuration"` or `"CapabilityStatement"`) and
#'   `configuration` (the full document).
#' @seealso [fhir_auth].
#' @export
#' @examplesIf interactive()
#' cfg <- fhir_smart_configuration("https://launch.smarthealthit.org/v/r4/fhir")
#' cfg$token_endpoint
fhir_smart_configuration <- function(url, timeout = 30) {
  rename_columns(api_en(fhir_smart_configuracion(url, tiempo = timeout)),
                 c(fuente = "source", configuracion = "configuration"))
}

#' Bulk data export (FHIR Bulk Data, `$export`)
#'
#' Asks the server for a bulk export following the
#' [FHIR Bulk Data Access](https://hl7.org/fhir/uv/bulkdata/) specification: the
#' server prepares NDJSON files (one resource per line) in the background and
#' `fhir_export()` then downloads them to a local folder. It is the right way to
#' collect the data of a whole population (epidemiological surveillance,
#' indicators), and NDJSON is the format that [view_run()] processes fastest.
#'
#' The process has three steps:
#'
#' 1. *Start*: `GET [base]/$export` (or `Patient/$export`, or
#'    `Group/[id]/$export`) with `Prefer: respond-async`. The server responds
#'    `202 Accepted` and a status URL in `Content-Location`.
#' 2. *Wait*: the status URL is polled; while it responds `202`, the function
#'    waits as long as `Retry-After` says (or, without it, increasingly longer,
#'    up to one minute) and shows the progress of `X-Progress`. When it responds
#'    `200`, the body is the manifest with the list of files.
#' 3. *Download*: each file of the manifest is saved in `dir`. If the manifest
#'    states `requiresAccessToken`, the token of the connection is sent, but only
#'    to files on the same server.
#'
#' With `wait = FALSE`, `fhir_export()` returns the export in progress right
#' after the start; it is then checked with `fhir_export_status()` (which
#' downloads it when it is ready) or cancelled with `fhir_export_cancel()`
#' (`DELETE` to the status URL).
#'
#' Downloads are first written to a temporary file. When they finish, a
#' `.fhirviews.json` record is saved next to each NDJSON file, with the identity
#' of the export and its MD5 checksum. Checking the same export again verifies
#' and reuses the complete files. Missing or altered files are downloaded again
#' from the start; partial files are not resumed. Keep the export object and the
#' folder to recover the work with `fhir_export_status()`.
#'
#' `fhir_export_status()` checks the status once (or, with `wait = TRUE`, until
#' the export finishes) and returns the updated export, which must be stored
#' again: `job <- fhir_export_status(job)`. `fhir_export_cancel()` sends
#' `DELETE` to the status URL and returns, invisibly, the export with
#' `status = "cancelled"`.
#'
#' @param con Connection created with [fhir_connect()].
#' @param level What to export: `"system"` (all the data of the server,
#'   `[base]/$export`), `"patient"` (all the patients and their data,
#'   `Patient/$export`) or `"group"` (the patients of a `Group`,
#'   `Group/[id]/$export`). If `group` is given, the default is `"group"`.
#' @param group Id of the `Group` resource, for `level = "group"`.
#' @param types Vector of resource types to export (`_type` parameter), for
#'   example `c("Patient", "Condition")`. By default, all of them.
#' @param since Export only the resources modified since that moment (`_since`
#'   parameter): a `Date`, a `POSIXct` or a string in FHIR `instant` format
#'   (`"2025-01-01T00:00:00Z"`).
#' @param type_filters Vector of search filters by type (`_typeFilter`
#'   parameter), for example
#'   `"Condition?code=http://hl7.org/fhir/sid/icd-10|A90"`.
#' @param dir Folder where the NDJSON files are saved. It is created if it does
#'   not exist.
#' @param wait If `TRUE` (default in `fhir_export()`), waits for the server to
#'   finish and downloads the files. If `FALSE`, returns the export in progress.
#' @param interval Seconds between status checks. By default `Retry-After` is
#'   used; if given, the status is never checked earlier than the server asks.
#' @param max_wait Maximum number of seconds to wait. When they run out, a
#'   warning is given and the export in progress is returned; it can still be
#'   checked with `fhir_export_status()`.
#' @param progress If `TRUE`, shows progress (by default, in interactive
#'   sessions).
#' @param x Export returned by `fhir_export()` or `fhir_export_status()`.
#' @param download If `TRUE` (default), downloads the files when the export is
#'   ready.
#'
#' @return An object of class `fhir_export`, a list with:
#'   * `status`: `"in_progress"`, `"completed"` or `"cancelled"`;
#'   * `files`: named list by resource type with the paths of the downloaded
#'     files (they can be passed to [fhir_resources()] or [view_run()]);
#'   * `errors`: paths of the `OperationOutcome` files with the problems
#'     reported by the server during the export;
#'   * `manifest`: the manifest of the server as an R list;
#'   * `status_url`, `dir`, `level` and `progress` (last `X-Progress`).
#' @seealso [fhir_resources()], [view_run()], [fhir_search()] for small queries.
#' @export
#' @examplesIf interactive() && fhir_available("https://bulk-data.smarthealthit.org/fhir")
#' # SMART reference server (synthetic data, no authentication)
#' con <- fhir_connect("https://bulk-data.smarthealthit.org/fhir")
#' exp <- fhir_export(con, "patient", types = c("Patient", "Condition"))
#' exp
#' patients <- view_run(exp$files$Patient,
#'                      view_create("Patient", c(sex = "gender")))
#' table(patients$sex)
#'
#' # Without waiting: check later or cancel
#' job <- fhir_export(con, "system", wait = FALSE)
#' job <- fhir_export_status(job)
#' fhir_export_cancel(job)
fhir_export <- function(con, level = c("system", "patient", "group"),
                        group = NULL, types = NULL, since = NULL,
                        type_filters = NULL, dir = tempfile("fhir_export_"),
                        wait = TRUE, interval = NULL, max_wait = 3600,
                        progress = interactive()) {
  if (missing(level) && !is.null(group)) level <- "group"
  level <- match.arg(level)
  export_en(api_en(fhir_exportar(
    con, nivel = to_spanish(level, export_levels), grupo = group,
    tipos = types, desde = since, filtros = type_filters, carpeta = dir,
    esperar = wait, intervalo = interval, max_espera = max_wait,
    progreso = progress)))
}

#' @rdname fhir_export
#' @export
fhir_export_status <- function(x, wait = FALSE, download = TRUE,
                               interval = NULL, max_wait = 3600,
                               progress = interactive()) {
  export_en(api_en(fhir_exportar_estado(
    export_es(x), esperar = wait, descargar = download, intervalo = interval,
    max_espera = max_wait, progreso = progress)))
}

#' @rdname fhir_export
#' @export
fhir_export_cancel <- function(x) {
  invisible(export_en(api_en(fhir_exportar_cancelar(export_es(x)))))
}

#' @export
print.fhir_export <- function(x, ...) {
  imprimir_exportacion(export_es(x), "<fhir_export> ", x$level)
  invisible(x)
}

export_levels <- c(sistema = "system", paciente = "patient", grupo = "group")
export_status <- c(en_curso = "in_progress", completada = "completed",
                   cancelada = "cancelled")
export_fields <- c(estado = "status", nivel = "level",
                   url_estado = "status_url", carpeta = "dir",
                   progreso = "progress", manifiesto = "manifest",
                   archivos = "files", errores = "errors")

to_spanish <- function(x, dictionary) names(dictionary)[match(x, dictionary)]

export_en <- function(x) {
  x$estado <- export_status[[x$estado]]
  x$nivel <- export_levels[[x$nivel]]
  x <- rename_columns(unclass(x), export_fields)
  structure(x, class = "fhir_export")
}

# Anything else is left as is, so that the Spanish function reports it
export_es <- function(x) {
  if (!inherits(x, "fhir_export")) return(x)
  x$status <- to_spanish(x$status, export_status)
  x$level <- to_spanish(x$level, export_levels)
  spanish <- stats::setNames(names(export_fields), export_fields)
  structure(rename_columns(unclass(x), spanish), class = "fhir_exportacion")
}
