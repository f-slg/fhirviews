# Expand a ValueSet on a terminology server (\$expand)

Asks a FHIR terminology server (for example `https://tx.fhir.org/r4`, a
Snowstorm or a HAPI server with terminologies loaded) for the list of
codes of a `ValueSet` with the `ValueSet/$expand` operation. Large
expansions are downloaded in pages (`offset` and `count` parameters), so
it works for sets of thousands of codes, such as all the diabetes
diagnoses of ICD-10 or SNOMED CT.

## Usage

``` r
tx_expand(
  con,
  valueset,
  filter = NULL,
  max = Inf,
  page_size = 1000L,
  params = list()
)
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

- filter:

  Optional text to filter the codes by name (`filter` parameter; each
  server decides how to apply it).

- max:

  Maximum number of codes to download.

- page_size:

  Number of codes asked for in each request.

- params:

  Named list of other parameters of `$expand`, for example
  `list(displayLanguage = "es", activeOnly = TRUE)`.

## Value

A `data.frame` with one row per code and the columns `system`, `code`,
`display` and, if the server gives it, `version`. Hierarchies (nested
`contains`) are flattened and abstract codes (`abstract = true`), which
are not used for coding, are dropped. The attributes `valueset` (URL),
`total` (total reported by the server) and `expansion` (data of the
expansion without the codes) document the origin of the list. It can be
passed to
[`view_with_valueset()`](https://f-slg.github.io/fhirviews/reference/view_with_valueset.md).

## Details

Terminology functions have the prefix `tx_` (the abbreviation of
*terminology* used by the FHIR community, as in `tx.fhir.org`). They use
the same connection as
[`fhir_connect()`](https://f-slg.github.io/fhirviews/reference/fhir_connect.md),
with its token or its SMART on FHIR authentication, and the same errors
with the `OperationOutcome` of the server.

## See also

[`tx_lookup()`](https://f-slg.github.io/fhirviews/reference/tx_lookup.md),
[`tx_validate_code()`](https://f-slg.github.io/fhirviews/reference/tx_validate_code.md),
[`view_with_valueset()`](https://f-slg.github.io/fhirviews/reference/view_with_valueset.md).

## Examples

``` r
tx <- fhir_connect("https://tx.fhir.org/r4", pane = FALSE)

# A published ValueSet, by its canonical URL
tx_expand(tx, "http://hl7.org/fhir/ValueSet/administrative-gender")
#>                                      system    code display
#> 1 http://hl7.org/fhir/administrative-gender    male    Male
#> 2 http://hl7.org/fhir/administrative-gender  female  Female
#> 3 http://hl7.org/fhir/administrative-gender   other   Other
#> 4 http://hl7.org/fhir/administrative-gender unknown Unknown

# Your own ValueSet: the descendants of "diabetes mellitus" in SNOMED CT
diabetes <- tx_expand(tx, list(
  resourceType = "ValueSet",
  compose = list(include = list(list(
    system = "http://snomed.info/sct",
    filter = list(list(property = "concept", op = "is-a",
                       value = "73211009"))
  )))
), max = 200)
head(diabetes)
#>                   system     code
#> 1 http://snomed.info/sct 73211009
#> 2 http://snomed.info/sct  2751001
#> 3 http://snomed.info/sct  4783006
#> 4 http://snomed.info/sct  5368009
#> 5 http://snomed.info/sct  5969009
#> 6 http://snomed.info/sct  8801005
#>                                                                   display
#> 1                                                       Diabetes mellitus
#> 2                                      Fibrocalculous pancreatic diabetes
#> 3 Maternal diabetes mellitus with hypoglycemia affecting fetus OR newborn
#> 4                                          Drug-induced diabetes mellitus
#> 5                      Diabetes mellitus associated with genetic syndrome
#> 6                                             Secondary diabetes mellitus
```
