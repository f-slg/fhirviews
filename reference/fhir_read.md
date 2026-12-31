# Read a resource

Reads a resource by type and id (`GET [base]/[type]/[id]`), or a
specific version of it (`_history`).

## Usage

``` r
fhir_read(con, resource, id = NULL, version = NULL, as_resources = FALSE)
```

## Arguments

- con:

  Connection created with
  [`fhir_connect()`](https://f-slg.github.io/fhirviews/reference/fhir_connect.md).

- resource:

  Resource type (`"Patient"`) or full reference (`"Patient/123"`).

- id:

  Id of the resource; not needed if `resource` is a reference.

- version:

  Optional version (`vid`) to read from the history.

- as_resources:

  If `TRUE`, returns
  [`fhir_resources()`](https://f-slg.github.io/fhirviews/reference/fhir_resources.md)
  with the original JSON source, which keeps the decimal scale when
  running views or writing NDJSON. If `FALSE` (default), returns a plain
  R list, whose numbers do not keep trailing zeros. A Bundle follows the
  extraction rules of
  [`fhir_resources()`](https://f-slg.github.io/fhirviews/reference/fhir_resources.md).

## Value

The resource as an R list; with `as_resources = TRUE`, a `fhir_recursos`
collection with its source JSON.

## Examples

``` r
if (FALSE) { # (interactive() || identical(Sys.getenv("IN_PKGDOWN"), "true")) && fhir_available("https://hapi.fhir.org/baseR4")
con <- fhir_connect("https://hapi.fhir.org/baseR4")
one <- fhir_search(con, "Patient", `_count` = 1, max_pages = 1)
patient <- fhir_read(con, "Patient", one[[1]]$id)
patient$resourceType
}
```
