# Validate a ViewDefinition

Checks that a `ViewDefinition` follows the structure of SQL on FHIR
before running it:

## Usage

``` r
view_validate(view)
```

## Arguments

- view:

  A `ViewDefinition`: R list, JSON text or path to a file.

## Value

The view, invisibly, if it is valid. Otherwise, an error of class
`fhirviews_error_vista` with the list of problems found. Warnings of the
R4 model have class `fhirviews_aviso_vista`.

## Details

- it has a `resource` and at least one `select`;

- each `select` only uses the allowed elements and at most one of
  `forEach`, `forEachOrNull` and `repeat`;

- each column has a `name` and a `path`; names are valid in SQL (they
  start with a letter and only use letters, digits and `_`) and are not
  repeated;

- the `select` branches of a `unionAll` produce the same columns, in the
  same order;

- `column`, `select` and `unionAll`, when present, have at least one
  element;

- each constant has a name and a single value (`valueString`,
  `valueInteger`, etc.), and its name is not a reserved variable of
  FHIRPath or of the engine (`resource`, `rootResource`, `context`,
  `rowIndex`, `ucum`, `sct`, `loinc`...);

- all the FHIRPath expressions can be compiled.

All the problems found are reported at once.

## Examples

``` r
view <- view_create("Patient", c(sex = "gender"))
view_validate(view)

try(view_validate(list(resource = "Patient",
                       select = list(list(column = list(list(name = "1id",
                                                             path = "id")))))))
#> Error : The ViewDefinition is not valid.
#> ✖ Column name "1id" (select[1].column[1]) is not valid: it must start with a
#>   letter and use only letters, digits and _.
```
