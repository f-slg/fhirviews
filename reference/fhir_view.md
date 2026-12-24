# Run a view against a FHIR server

Searches the server for the resources of the type of the view (with
[`fhir_search()`](https://f-slg.github.io/fhirviews/reference/fhir_search.md))
and applies the `ViewDefinition` to them with
[`view_run()`](https://f-slg.github.io/fhirviews/reference/view_run.md).
The `where` conditions of the view are applied after downloading the
data; to download less, also filter with search parameters in `...`.

## Usage

``` r
fhir_view(
  con,
  view,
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

- view:

  A `ViewDefinition` in any form accepted by
  [`view_read()`](https://f-slg.github.io/fhirviews/reference/view_read.md).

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

A `data.frame`, as returned by
[`view_run()`](https://f-slg.github.io/fhirviews/reference/view_run.md).

## Examples

``` r
con <- fhir_connect("https://hapi.fhir.org/baseR4")
fhir_view(con, view_create("Patient", c(sex = "gender",
                                        birth_date = "birthDate")),
          `_count` = 10, max_pages = 1)
#>               id    sex birth_date
#> 1  nhanes-121041   male 1983-06-27
#> 2  nhanes-113082 female 1978-12-12
#> 3  nhanes-114425 female 1982-11-09
#> 4  nhanes-119155 female 1955-03-14
#> 5  nhanes-111827   male 1985-11-09
#> 6  nhanes-112919 female 1964-10-02
#> 7  nhanes-114926 female 1964-06-16
#> 8  nhanes-116466 female 2009-08-01
#> 9  nhanes-120302 female 2008-02-17
#> 10 nhanes-117292   male 1945-08-12
```
