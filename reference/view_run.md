# Run a ViewDefinition

Applies a [SQL on FHIR](https://sql-on-fhir.org/) `ViewDefinition` to a
set of resources and returns the resulting table.

## Usage

``` r
view_run(resources, view, validate = TRUE)
```

## Arguments

- resources:

  FHIR resources in any form accepted by
  [`fhir_resources()`](https://f-slg.github.io/fhirviews/reference/fhir_resources.md).
  Only those of the type given in `resource` are used.

- view:

  A `ViewDefinition` in any form accepted by
  [`view_read()`](https://f-slg.github.io/fhirviews/reference/view_read.md).

- validate:

  If `TRUE` (default), validates the view with
  [`view_validate()`](https://f-slg.github.io/fhirviews/reference/view_validate.md)
  before running it.

## Value

A `data.frame` with one column per `column` of the view, in the order
defined by the specification. The R types follow the `type` of each
column when it is given (`boolean` to logical; `integer`, `positiveInt`
and `unsignedInt` to integer; `decimal` to numeric; the rest to
character); if a value is not compatible (for example 1.7 in an
`integer` column) a warning is given and the column is not converted.
Without `type`, the type comes from the values; if the column has none,
it is inferred from the FHIR R4 model (for example `birthDate` is
character and `active` is logical), so that the same view always gives
the same types. Dates are kept as ISO 8601 text because FHIR supports
partial dates (`"2024"`, `"2024-05"`). Columns with `collection: true`
are lists.

## Details

All the elements of the specification are supported: nested `select`,
`column` (with `collection` and `type`), `forEach`, `forEachOrNull`,
`repeat`, `unionAll`, `where`, `constant` and the `%rowIndex` variable,
as well as the functions `getResourceKey()` and `getReferenceKey()`.

The engine evaluates each expression on all the resources at once (one
call to FHIRPath per expression and level), so the time grows slowly
with the number of resources.

## See also

[`view_create()`](https://f-slg.github.io/fhirviews/reference/view_create.md)
and
[`view_read()`](https://f-slg.github.io/fhirviews/reference/view_read.md)
to define the view and
[`view_fhirpath()`](https://f-slg.github.io/fhirviews/reference/view_fhirpath.md)
to try expressions.

## Examples

``` r
patients <- list(
  list(resourceType = "Patient", id = "p1", gender = "female",
       birthDate = "1985-03-12",
       name = list(list(use = "official", family = "Paredes Cevallos",
                        given = list("Ana", "Luc\u00eda"))),
       address = list(list(city = "Loja", district = "Loja"))),
  list(resourceType = "Patient", id = "p2", gender = "male",
       birthDate = "2001-11-30",
       name = list(list(family = "Salazar Moreno", given = list("Jorge"))))
)

view <- view_create(
  "Patient",
  c(sex = "gender", birth_date = "birthDate",
    family = "name.first().family", city = "address.first().city")
)
view_run(patients, view)
#>   id    sex birth_date           family city
#> 1 p1 female 1985-03-12 Paredes Cevallos Loja
#> 2 p2   male 2001-11-30   Salazar Moreno <NA>

# One row per name, from JSON
view_run(patients, '{
  "resource": "Patient",
  "select": [
    {"column": [{"name": "id", "path": "getResourceKey()"}]},
    {"forEach": "name", "column": [
      {"name": "position", "path": "%rowIndex"},
      {"name": "family", "path": "family"},
      {"name": "given", "path": "given", "collection": true}
    ]}
  ]
}')
#>   id position           family      given
#> 1 p1        0 Paredes Cevallos Ana, Lucía
#> 2 p2        0   Salazar Moreno      Jorge
```
