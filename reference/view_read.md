# Read a ViewDefinition

Reads a SQL on FHIR `ViewDefinition` from JSON text, a file or an R
list, and validates it with
[`view_validate()`](https://f-slg.github.io/fhirviews/reference/view_validate.md).

## Usage

``` r
view_read(x, validate = TRUE)
```

## Arguments

- x:

  JSON text, path to a `.json` file or R list with the `ViewDefinition`.

- validate:

  If `TRUE` (default), checks that the view is valid.

## Value

A list of class `fhir_vista`.

## See also

[`view_create()`](https://f-slg.github.io/fhirviews/reference/view_create.md)
to build simple views from R and
[`view_run()`](https://f-slg.github.io/fhirviews/reference/view_run.md)
to apply them.

## Examples

``` r
view <- view_read('{
  "resourceType": "ViewDefinition",
  "name": "patients",
  "resource": "Patient",
  "select": [{"column": [
    {"name": "id", "path": "getResourceKey()"},
    {"name": "sex", "path": "gender"}
  ]}]
}')
view
#> <ViewDefinition> patients 
#>   Resource: Patient
#>   Columns (2): id, sex
```
