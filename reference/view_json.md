# Convert a ViewDefinition to JSON

Convert a ViewDefinition to JSON

## Usage

``` r
view_json(view, pretty = TRUE)
```

## Arguments

- view:

  A `ViewDefinition` in any form accepted by
  [`view_read()`](https://f-slg.github.io/fhirviews/reference/view_read.md).

- pretty:

  If `TRUE` (default), the JSON is indented.

## Value

JSON text of class `json`.

## Examples

``` r
view_json(view_create("Patient", c(sex = "gender")))
#> {
#>   "resourceType": "ViewDefinition",
#>   "status": "active",
#>   "resource": "Patient",
#>   "select": [
#>     {
#>       "column": [
#>         {
#>           "name": "id",
#>           "path": "getResourceKey()"
#>         },
#>         {
#>           "name": "sex",
#>           "path": "gender"
#>         }
#>       ]
#>     }
#>   ]
#> } 
```
