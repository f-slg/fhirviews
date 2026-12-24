# Catalog of ready-to-use views

Lists the `ViewDefinition` included in the package for the most common
tables in surveillance and public health: patients with their home
address, vital signs, conditions, notifiable conditions, immunizations,
encounters, medication requests and allergies. All of them use
`getResourceKey()` for the `id` column and `getReferenceKey()` for the
keys of other resources (for example `patient`), so that the tables can
be joined.

## Usage

``` r
view_catalog()
```

## Value

A `data.frame` with one row per view and the columns `name` (for
[`view_template()`](https://f-slg.github.io/fhirviews/reference/view_template.md)),
`resource` (FHIR resource type), `title` and `description`.

## Details

The views are standard SQL on FHIR JSON, stored in the `views` folder of
the package (`system.file("views", package = "fhirviews")`), and give
the same results with
[`view_run()`](https://f-slg.github.io/fhirviews/reference/view_run.md)
and
[`view_run_duckdb()`](https://f-slg.github.io/fhirviews/reference/view_run_duckdb.md).

Two of them reflect the public health system of Ecuador and serve as an
example for other countries: `notifiable_conditions` (its default list
of codes) and `patients` (the columns `canton`, `province` and
`dpa_code`, the code of the administrative division).

The `allergies` view gives one row per manifestation of each reaction,
and keeps one row when there are no reactions. To count allergies, count
the distinct values of `id`; `category` is a list column.

## See also

[`view_template()`](https://f-slg.github.io/fhirviews/reference/view_template.md)
to get a view of the catalog.

## Examples

``` r
view_catalog()[, c("name", "resource", "title")]
#>                    name           resource
#> 1             allergies AllergyIntolerance
#> 2            conditions          Condition
#> 3            encounters          Encounter
#> 4         immunizations       Immunization
#> 5           medications  MedicationRequest
#> 6 notifiable_conditions          Condition
#> 7              patients            Patient
#> 8           vital_signs        Observation
#>                                         title
#> 1 Allergies and intolerances by manifestation
#> 2                                  Conditions
#> 3                                  Encounters
#> 4                               Immunizations
#> 5                         Medication requests
#> 6  Notifiable conditions (example of Ecuador)
#> 7                                    Patients
#> 8                                 Vital signs
```
