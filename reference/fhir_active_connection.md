# Active connection and RStudio Connections pane

[`fhir_connect()`](https://f-slg.github.io/fhirviews/reference/fhir_connect.md)
stores the last connection as the *active connection*, used by the
RStudio addins and by
[`fhir_run_text()`](https://f-slg.github.io/fhirviews/reference/fhir_run_text.md).
In RStudio it also registers the connection in the *Connections* pane,
which shows the resource types of the server, their columns and a
preview of the data (with
[`fhir_table()`](https://f-slg.github.io/fhirviews/reference/fhir_table.md)).

## Usage

``` r
fhir_active_connection()

fhir_disconnect(con)
```

## Arguments

- con:

  Connection created with
  [`fhir_connect()`](https://f-slg.github.io/fhirviews/reference/fhir_connect.md).

## Value

`fhir_active_connection()` returns a connection object (class
`fhir_conexion`). `fhir_disconnect()` returns `TRUE` invisibly.

## Details

- `fhir_active_connection()` returns the active connection.

- `fhir_disconnect()` removes it from the pane and stops using it as the
  active one.

## Examples

``` r
if (FALSE) { # (interactive() || identical(Sys.getenv("IN_PKGDOWN"), "true")) && fhir_available("https://hapi.fhir.org/baseR4")
con <- fhir_connect("https://hapi.fhir.org/baseR4", pane = FALSE)
identical(fhir_active_connection()$url, con$url)
fhir_disconnect(con)
}
```
