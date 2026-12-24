# Validate a resource on the server (\$validate)

Sends a resource to the `$validate` operation of the server
(`POST [base]/[type]/$validate`) and returns the issues found.

## Usage

``` r
fhir_validate(con, resource, profile = NULL)
```

## Arguments

- con:

  Connection created with
  [`fhir_connect()`](https://f-slg.github.io/fhirviews/reference/fhir_connect.md).

- resource:

  The resource as an R list, JSON text or the path to a file.

- profile:

  Optional canonical URL of a profile (`StructureDefinition`) to
  validate against.

## Value

A `data.frame` of class `fhir_validation` with one row per issue
(`severity`, `code`, `message`, `location`) and the attribute `valid`
(`TRUE` without errors, `FALSE` with errors, `NA` if the server could
not validate or did not return a complete OperationOutcome). The
attribute `status` holds the HTTP status. Printing it summarizes the
result.

## Examples

``` r
con <- fhir_connect("https://hapi.fhir.org/baseR4")
fhir_validate(con, list(resourceType = "Patient", gender = "woman"))
#> Could not determine whether the resource is valid.
#>   severity code       location
#> 1 error    processing <NA>    
#>   message                                                                                                                                                                      
#> 1 HAPI-0450: Failed to parse request body as JSON resource. Error was: HAPI-1821: [element="gender"] Invalid attribute value "woman": Unknown AdministrativeGender code 'woman'
```
