# Create a simple ViewDefinition

Builds a `ViewDefinition` with one column per FHIRPath expression,
without writing JSON. For views with several levels (nested `select`,
`unionAll`, `repeat`), write the JSON or the full list and read it with
[`view_read()`](https://f-slg.github.io/fhirviews/reference/view_read.md).

## Usage

``` r
view_create(
  resource,
  columns,
  for_each = NULL,
  keep_empty = FALSE,
  resource_columns = c(id = "getResourceKey()"),
  where = NULL,
  constants = NULL,
  name = NULL
)
```

## Arguments

- resource:

  FHIR resource type, for example `"Patient"`.

- columns:

  Named character vector: the names are the column names and the values
  are the FHIRPath expressions.

- for_each:

  Optional FHIRPath expression (`forEach`): one row is produced for each
  element it returns, and the columns are evaluated on that element.

- keep_empty:

  With `for_each`, if `TRUE` uses `forEachOrNull`: resources without
  elements give one row with `NA` instead of being dropped.

- resource_columns:

  Named character vector, like `columns`, with columns evaluated on the
  resource (not on each element of `for_each`). By default, the key of
  the resource in the column `id`.

- where:

  Character vector with FHIRPath conditions; only the resources that
  meet all of them are included.

- constants:

  Named list of constants, used in the expressions as `%name`.

- name:

  Name of the view (optional).

## Value

A list of class `fhir_vista`.

## Examples

``` r
view_create("Patient", c(sex = "gender", birth_date = "birthDate"))
#> <ViewDefinition> 
#>   Resource: Patient
#>   Columns (3): id, sex, birth_date

# One row per name of the patient
view_create("Patient", c(family = "family", given = "given.join(' ')"),
            for_each = "name")
#> <ViewDefinition> 
#>   Resource: Patient
#>   Columns (3): id, family, given

# Blood pressure observations
view_create(
  "Observation",
  c(patient = "subject.getReferenceKey(Patient)",
    value = "value.ofType(Quantity).value"),
  where = "code.coding.where(code = %bp_code).exists()",
  constants = list(bp_code = "85354-9")
)
#> <ViewDefinition> 
#>   Resource: Observation
#>   Columns (3): id, patient, value
#>   Conditions: code.coding.where(code = %bp_code).exists()
```
