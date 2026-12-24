# Evaluate a FHIRPath expression

Evaluates a [FHIRPath](https://hl7.org/fhirpath/) expression on each
resource. It is useful to explore the data and to try expressions before
using them in the columns of a `ViewDefinition`.

## Usage

``` r
view_fhirpath(resources, expression, variables = list(), simplify = TRUE)
```

## Arguments

- resources:

  FHIR resources in any form accepted by
  [`fhir_resources()`](https://f-slg.github.io/fhirviews/reference/fhir_resources.md).

- expression:

  String with the FHIRPath expression.

- variables:

  Named list of variables for the expression, used as `%name`. `Date`
  and `POSIXct` objects are passed as FHIRPath dates.

- simplify:

  If `TRUE` (default) and each resource gives at most one simple value,
  returns a vector (with `NA` where there is no value); if some resource
  gives several simple values, a list of vectors. If `FALSE`, or if the
  result includes complex elements, returns the list of results as given
  by FHIRPath, with one element per resource.

## Value

A vector or a list with one element per resource.

## Details

In addition to the FHIRPath functions, those defined by SQL on FHIR are
available: `getResourceKey()` and `getReferenceKey([type])`.

## See also

[`fhirviews_engine()`](https://f-slg.github.io/fhirviews/reference/fhirviews_engine.md)
to know which engine and version of fhirpath.js are in use.

## Examples

``` r
patients <- list(
  list(resourceType = "Patient", id = "p1", gender = "female",
       birthDate = "1985-03-12",
       name = list(list(family = "Paredes Cevallos",
                        given = list("Ana", "Luc\u00eda")))),
  list(resourceType = "Patient", id = "p2", gender = "male",
       birthDate = "2001-11-30",
       name = list(list(family = "Salazar Moreno", given = list("Jorge"))))
)
view_fhirpath(patients, "getResourceKey()")
#> [1] "p1" "p2"
view_fhirpath(patients, "name.given.join(' ')")
#> [1] "Ana Lucía" "Jorge"    
view_fhirpath(patients, "birthDate < %cutoff",
              variables = list(cutoff = as.Date("2000-01-01")))
#> [1]  TRUE FALSE
view_fhirpath(patients, "name.given")
#> [[1]]
#> [1] "Ana"   "Lucía"
#> 
#> [[2]]
#> [1] "Jorge"
#> 
```
