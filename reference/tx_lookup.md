# Look up a code in a code system (\$lookup)

Looks up a code on a terminology server with the `CodeSystem/$lookup`
operation and returns its name (*display*), its designations (for
example, in other languages) and its properties (parents, status,
synonyms, etc., depending on the system).

## Usage

``` r
tx_lookup(con, system, code, version = NULL, properties = NULL)
```

## Arguments

- con:

  Connection to the terminology server created with
  [`fhir_connect()`](https://f-slg.github.io/fhirviews/reference/fhir_connect.md).

- system:

  URL of the code system, for example `"http://snomed.info/sct"`,
  `"http://loinc.org"` or `"http://hl7.org/fhir/sid/icd-10"`.

- code:

  The code.

- version:

  Optional version of the system.

- properties:

  Optional character vector with the properties to ask for (`property`
  parameter); by default, those the server returns.

## Value

A list with `system`, `code`, `name` (name of the system), `version`,
`display`, `designations` (`data.frame` with `language`, `use` and
`value`) and `properties` (`data.frame` with `property`, `value` and
`description`). The full response (`Parameters`) is kept in the
`response` attribute.

## See also

[`tx_expand()`](https://f-slg.github.io/fhirviews/reference/tx_expand.md),
[`tx_validate_code()`](https://f-slg.github.io/fhirviews/reference/tx_validate_code.md).

## Examples

``` r
tx <- fhir_connect("https://tx.fhir.org/r4", pane = FALSE)
glucose <- tx_lookup(tx, "http://loinc.org", "2345-7")
glucose$display
#> [1] "Glucose [Mass/volume] in Serum or Plasma"
head(glucose$properties)
#>     property     value description
#> 1   inactive     FALSE        <NA>
#> 2      CLASS      CHEM        <NA>
#> 3  COMPONENT LP14635-4     Glucose
#> 4   PROPERTY  LP6827-2        MCnc
#> 5 TIME_ASPCT  LP6960-1          Pt
#> 6     SYSTEM  LP7576-4    Ser/Plas
```
