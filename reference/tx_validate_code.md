# Validate codes against a ValueSet (\$validate-code)

Asks the terminology server whether each code belongs to a `ValueSet`,
with the `ValueSet/$validate-code` operation. It is useful, for example,
to review the diagnoses of a database before computing an indicator.

## Usage

``` r
tx_validate_code(con, valueset, system, code, display = NULL, batch = TRUE)
```

## Arguments

- con:

  Connection to the terminology server created with
  [`fhir_connect()`](https://f-slg.github.io/fhirviews/reference/fhir_connect.md).

- valueset:

  The `ValueSet`: its canonical URL (with an optional version,
  `"http://.../ValueSet/x|2.0"`), or the full resource as an R list,
  JSON text or path to a JSON file (useful for your own `ValueSet`, not
  published on the server; for example, one with `compose.include` and
  an `is-a` filter of SNOMED CT).

- system:

  URL of the code system of the codes; it is recycled if there is only
  one.

- code:

  Vector of codes.

- display:

  Optional vector of names (*display*) that the server also checks.

- batch:

  If `TRUE` (default), there are several codes and `valueset` is a
  canonical URL, they are sent in `batch` Bundles of up to 100 codes,
  with one request per Bundle. If the server does not support `batch`,
  or if `valueset` is a resource, one code is validated per request, as
  with `batch = FALSE`.

## Value

A `data.frame` with one row per code and the columns `system`, `code`,
`valid` (logical), `display` (the name given by the server) and
`message` (the explanation of the server, mostly when the code is not
valid).

## See also

[`tx_expand()`](https://f-slg.github.io/fhirviews/reference/tx_expand.md),
[`tx_lookup()`](https://f-slg.github.io/fhirviews/reference/tx_lookup.md).

## Examples

``` r
tx <- fhir_connect("https://tx.fhir.org/r4", pane = FALSE)
tx_validate_code(tx, "http://hl7.org/fhir/ValueSet/administrative-gender",
                 "http://hl7.org/fhir/administrative-gender",
                 c("female", "woman"))
#>                                      system   code valid display
#> 1 http://hl7.org/fhir/administrative-gender female  TRUE  Female
#> 2 http://hl7.org/fhir/administrative-gender  woman FALSE    <NA>
#>                                                                                                                                                                                                                                                      message
#> 1                                                                                                                                                                                                                                                       <NA>
#> 2 The provided code 'http://hl7.org/fhir/administrative-gender#woman' is not in the value set 'http://hl7.org/fhir/ValueSet/administrative-gender|4.0.1'; Unknown code 'woman' in the CodeSystem 'http://hl7.org/fhir/administrative-gender' version '4.0.1'
```
