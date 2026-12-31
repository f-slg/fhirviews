# Search for resources with automatic paging

Runs a FHIR search (`GET [base]/[type]?parameters`) and follows the
[`next`](https://rdrr.io/r/base/Control.html) links of each Bundle until
all the results have been collected.

## Usage

``` r
fhir_search(
  con,
  resource,
  ...,
  params = list(),
  max_pages = Inf,
  progress = interactive()
)
```

## Arguments

- con:

  Connection created with
  [`fhir_connect()`](https://f-slg.github.io/fhirviews/reference/fhir_connect.md).

- resource:

  Resource type, for example `"Patient"` or `"Observation"`.

- ...:

  Named search parameters, for example `family = "Paredes"`,
  `birthdate = "ge1980-01-01"` or `` `_count` = 100 ``. A vector repeats
  the parameter (logical AND); for a logical OR use commas inside the
  string (`code = "8480-6,8462-4"`).

- params:

  Named list of additional parameters, useful for names such as
  `"subject:Patient"` or names built by a program.

- max_pages:

  Maximum number of pages to download.

- progress:

  If `TRUE`, shows progress (by default, in interactive sessions).

## Value

A list of resources of class `fhir_recursos` (see
[`fhir_resources()`](https://f-slg.github.io/fhirviews/reference/fhir_resources.md))
that can be passed directly to
[`view_run()`](https://f-slg.github.io/fhirviews/reference/view_run.md).
The `total` attribute holds the total reported by the server, if any.

## Name clash

The 'fhircrackr' package also exports `fhir_search()`. If both packages
are attached, write `fhirviews::fhir_search()`.

## Examples

``` r
if (FALSE) { # (interactive() || identical(Sys.getenv("IN_PKGDOWN"), "true")) && fhir_available("https://hapi.fhir.org/baseR4")
con <- fhir_connect("https://hapi.fhir.org/baseR4")
patients <- fhir_search(con, "Patient", gender = "female", `_count` = 5,
                        max_pages = 1)
patients
view_run(patients, view_create("Patient", c(birth_date = "birthDate")))
}
```
