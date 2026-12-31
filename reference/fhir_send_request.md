# Send any FHIR request

Sends an HTTP request to the server, in the style of Postman, and
returns the body of the response as an R list. The other `fhir_*`
functions cover the usual cases; this one is for everything else (`$`
operations, `_history`, conditional requests, etc.).

## Usage

``` r
fhir_send_request(
  con,
  method = "GET",
  path = "",
  body = NULL,
  params = list(),
  headers = list()
)
```

## Arguments

- con:

  Connection created with
  [`fhir_connect()`](https://f-slg.github.io/fhirviews/reference/fhir_connect.md).

- method:

  HTTP method: `"GET"`, `"POST"`, `"PUT"`, `"PATCH"` or `"DELETE"`.

- path:

  Path relative to the base (for example `"Patient/123/_history"` or
  `"Patient?family=Paredes"`) or a full URL.

- body:

  Body of the request: an R list, JSON text or the path to a JSON file.

- params:

  Named list of query parameters. A vector repeats the parameter (a
  logical *AND* in FHIR searches).

- headers:

  Named list of additional headers.

## Value

The body of the response as an R list of class `fhir_respuesta` (empty
if the server returned no body), with the attributes `status` (HTTP
status code) and `headers`. Printing it shows the status and the
indented JSON. A Bundle can be passed to
[`fhir_resources()`](https://f-slg.github.io/fhirviews/reference/fhir_resources.md),
[`fhir_table()`](https://f-slg.github.io/fhirviews/reference/fhir_table.md)
or
[`view_run()`](https://f-slg.github.io/fhirviews/reference/view_run.md).

## Examples

``` r
if (FALSE) { # (interactive() || identical(Sys.getenv("IN_PKGDOWN"), "true")) && fhir_available("https://hapi.fhir.org/baseR4")
con <- fhir_connect("https://hapi.fhir.org/baseR4")
r <- fhir_send_request(con, "GET", "Patient",
                       params = list(`_count` = 1, `_summary` = "count"))
r$total
}
```
