# All the data of a patient or another compartment (\$everything)

Runs the `$everything` operation (`GET [base]/Patient/[id]/$everything`)
and follows the paging of the Bundle it returns.

## Usage

``` r
fhir_get_everything(
  con,
  resource = "Patient",
  id,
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

  Resource type of the compartment, almost always `"Patient"` (some
  servers also support `"Encounter"`).

- id:

  Id of the resource.

- params:

  Named list of additional parameters, useful for names such as
  `"subject:Patient"` or names built by a program.

- max_pages:

  Maximum number of pages to download.

- progress:

  If `TRUE`, shows progress (by default, in interactive sessions).

## Value

A list of resources of class `fhir_recursos`.

## Examples

``` r
if (FALSE) { # (interactive() || identical(Sys.getenv("IN_PKGDOWN"), "true")) && fhir_available("https://hapi.fhir.org/baseR4")
con <- fhir_connect("https://hapi.fhir.org/baseR4")
one <- fhir_search(con, "Patient", `_count` = 1, max_pages = 1)
fhir_get_everything(con, "Patient", one[[1]]$id, max_pages = 1)
}
```
