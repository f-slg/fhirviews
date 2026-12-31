# Capabilities of the server

Reads the `CapabilityStatement` (`GET [base]/metadata`) and summarizes
which resources the server supports and what can be done with each one.

## Usage

``` r
fhir_capabilities(con)
```

## Arguments

- con:

  Connection created with
  [`fhir_connect()`](https://f-slg.github.io/fhirviews/reference/fhir_connect.md).

## Value

A `data.frame` with one row per resource type: `resource`,
`interactions` (`read`, `search-type`, `create`...) and `search_params`.
The full `CapabilityStatement` is kept in the `capability` attribute.

## Examples

``` r
if (FALSE) { # (interactive() || identical(Sys.getenv("IN_PKGDOWN"), "true")) && fhir_available("https://hapi.fhir.org/baseR4")
con <- fhir_connect("https://hapi.fhir.org/baseR4")
head(fhir_capabilities(con))
}
```
