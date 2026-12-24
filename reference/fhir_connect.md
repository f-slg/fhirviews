# Connect to a FHIR server

Creates a connection to an HL7 FHIR R4 server, used by the other
`fhir_*` functions. Requests ask for and send `application/fhir+json`,
and errors show the `OperationOutcome` returned by the server. Requests
are retried when the server is overloaded (status 429 and 503). Those
that create or patch resources are only retried with 429, because after
a 503 the server may have processed them and a second attempt could
duplicate the data.

## Usage

``` r
fhir_connect(
  url,
  token = NULL,
  headers = list(),
  timeout = 60,
  verify = TRUE,
  pane = TRUE,
  auth = NULL
)
```

## Arguments

- url:

  Base URL of the server, for example `"https://hapi.fhir.org/baseR4"`
  or `"http://localhost:8080/fhir"`.

- token:

  Optional access token (OAuth2 *bearer*). It is not shown when the
  connection is printed, it is only sent to URLs of the server itself
  and, if the server does not use https (and is not local), a warning
  says that it would travel unencrypted. To keep it out of your code,
  store it in an environment variable and use, for example,
  `Sys.getenv("FHIR_TOKEN")`. For tokens that expire, prefer `auth`.

- headers:

  Named list of additional HTTP headers.

- timeout:

  Maximum number of seconds to wait for each request.

- verify:

  If `TRUE` (default), reads the `CapabilityStatement`
  (`GET [base]/metadata`) to check that the server responds and to
  record its software and FHIR version.

- pane:

  If `TRUE` (default) and RStudio is in use, registers the connection in
  the *Connections* pane (see
  [`fhir_active_connection()`](https://f-slg.github.io/fhirviews/reference/fhir_active_connection.md)).

- auth:

  SMART on FHIR / OAuth2 authentication created with
  [`fhir_auth_client()`](https://f-slg.github.io/fhirviews/reference/fhir_auth.md),
  [`fhir_auth_backend_service()`](https://f-slg.github.io/fhirviews/reference/fhir_auth.md)
  or
  [`fhir_auth_interactive()`](https://f-slg.github.io/fhirviews/reference/fhir_auth.md).
  The URLs of the authorization server are discovered with
  [`fhir_smart_configuration()`](https://f-slg.github.io/fhirviews/reference/fhir_smart_configuration.md)
  when they are not given. The token is requested with the first
  request, renewed when it expires and, as with `token`, only sent to
  the server itself. It cannot be combined with `token`.

## Value

A connection object (class `fhir_conexion`), which also becomes the
active connection for the addins and
[`fhir_run_text()`](https://f-slg.github.io/fhirviews/reference/fhir_run_text.md).

## See also

[`fhir_search()`](https://f-slg.github.io/fhirviews/reference/fhir_search.md),
[`fhir_read()`](https://f-slg.github.io/fhirviews/reference/fhir_read.md),
[`fhir_create()`](https://f-slg.github.io/fhirviews/reference/fhir_create.md),
[`fhir_send_request()`](https://f-slg.github.io/fhirviews/reference/fhir_send_request.md),
[fhir_auth](https://f-slg.github.io/fhirviews/reference/fhir_auth.md).

## Examples

``` r
con <- fhir_connect("https://hapi.fhir.org/baseR4")
con
#> <fhir_connection> https://hapi.fhir.org/baseR4
#>   Server:         HAPI FHIR Server 8.13.10-SNAPSHOT/6bd250944e/2026-09-25
#>   FHIR version:   4.0.1
if (FALSE) { # interactive()
# Server protected with SMART Backend Services
con <- fhir_connect(
  "https://fhir.example.org/r4",
  auth = fhir_auth_backend_service("my-client", "private.pem",
                                   kid = "key-2026")
)
}
```
