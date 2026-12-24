# Quick table of FHIR resources

Converts resources into a table with one row per resource and one column
per first-level element, without writing a `ViewDefinition`. It is meant
for a first look at the data (it is the preview of the RStudio
*Connections* pane); for final and reproducible tables use
[`view_run()`](https://f-slg.github.io/fhirviews/reference/view_run.md).

## Usage

``` r
fhir_table(resources, type = NULL, max_chars = 200L)
```

## Arguments

- resources:

  FHIR resources in any form accepted by
  [`fhir_resources()`](https://f-slg.github.io/fhirviews/reference/fhir_resources.md).

- type:

  Optional resource type, to keep only that type.

- max_chars:

  Maximum length of the text in each complex cell; longer text is cut
  with `...`.

## Value

A `data.frame` with the columns `resourceType`, `id` and one per
first-level element (except `text`, the HTML narrative).

## Details

Simple values are copied as they are; lists of simple values are joined
with `"; "`; complex elements (for example `name` or `code`) are shown
as compact JSON.

## Examples

``` r
fhir_table(list(
  list(resourceType = "Patient", id = "p1", gender = "female",
       name = list(list(family = "Paredes Cevallos", given = list("Ana")))),
  list(resourceType = "Patient", id = "p2", birthDate = "2001-11-30")
))
#>   resourceType id gender                                            name
#> 1      Patient p1 female [{"family":"Paredes Cevallos","given":["Ana"]}]
#> 2      Patient p2   <NA>                                            <NA>
#>    birthDate
#> 1       <NA>
#> 2 2001-11-30
```
