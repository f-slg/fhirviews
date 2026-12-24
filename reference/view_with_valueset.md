# Filter a view with the codes of a ValueSet

Adds to a `ViewDefinition` a FHIRPath condition with the codes of an
expansion (from
[`tx_expand()`](https://f-slg.github.io/fhirviews/reference/tx_expand.md)
or written by hand), so that the view is self-contained:
[`view_run()`](https://f-slg.github.io/fhirviews/reference/view_run.md)
and
[`view_run_duckdb()`](https://f-slg.github.io/fhirviews/reference/view_run_duckdb.md)
apply it without asking the terminology server. An indicator defined
with a `ValueSet` (for example, "everyone with a diagnosis of diabetes")
is expanded once and computed on millions of resources without a network
connection.

## Usage

``` r
view_with_valueset(
  view,
  expansion,
  path = "code.coding",
  name = "vs",
  column = NULL
)
```

## Arguments

- view:

  A `ViewDefinition` in any form accepted by
  [`view_read()`](https://f-slg.github.io/fhirviews/reference/view_read.md).

- expansion:

  A `data.frame` with the columns `system` and `code`, like the one
  returned by
  [`tx_expand()`](https://f-slg.github.io/fhirviews/reference/tx_expand.md).

- path:

  FHIRPath expression, from the resource, that leads to the `Coding` to
  compare: `"code.coding"` (default, for `Condition`, `Observation` or
  `Procedure`), `"valueCodeableConcept.coding"`,
  `"medication.ofType(CodeableConcept).coding"`, `"class"`, etc.

- name:

  Prefix of the constants added to the view. It must be a valid FHIRPath
  name.

- column:

  If `NULL` (default), the condition is added as a `where` and the view
  only returns the resources with some code of the `ValueSet`. If it is
  a string, instead of filtering, a logical column with that name is
  added that tells whether the resource has some code of the `ValueSet`;
  useful to flag several groups in one view.

## Value

The modified view, of class `fhir_vista`.

## Details

Each code system and its list of codes are stored as constants of the
view (`%{name}_system` and `%{name}_codes`, or `_system_1`,
`_codes_1`... if there are several systems); the list is a string with
the codes separated by `|`. The condition is, for example:

`code.coding.where(system = %vs_system and %vs_codes.contains('|' & code & '|')).exists()`

This form (and not a chain of `or`) keeps the expression short even if
the `ValueSet` has thousands of codes, and the DuckDB engine translates
it to a single text search. The JSON of the view holds the exact list
that was used, which also documents the indicator.

## See also

[`tx_expand()`](https://f-slg.github.io/fhirviews/reference/tx_expand.md).

## Examples

``` r
# Expansion written by hand (it usually comes from tx_expand())
diabetes <- data.frame(
  system = "http://hl7.org/fhir/sid/icd-10",
  code = c("E10", "E11", "E13", "E14")
)
view <- view_create("Condition", c(
  patient = "subject.getReferenceKey(Patient)",
  code = "code.coding.first().code"
))
view <- view_with_valueset(view, diabetes, name = "diabetes")
view$where
#> [[1]]
#> [[1]]$path
#> [1] "code.coding.where(system = %diabetes_system and %diabetes_codes.contains('|' & code & '|')).exists()"
#> 
#> 

conditions <- fhir_resources(list(
  list(resourceType = "Condition", id = "c1",
       subject = list(reference = "Patient/p1"),
       code = list(coding = list(list(
         system = "http://hl7.org/fhir/sid/icd-10", code = "E11")))),
  list(resourceType = "Condition", id = "c2",
       subject = list(reference = "Patient/p2"),
       code = list(coding = list(list(
         system = "http://hl7.org/fhir/sid/icd-10", code = "I10"))))
))
view_run(conditions, view)
#>   id patient code
#> 1 c1      p1  E11
```
