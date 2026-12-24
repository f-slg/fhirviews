# Write FHIR resources as JSON or NDJSON

Keeps the decimal literals of the JSON source when they are available.
It does not validate profiles or send resources to a server. A JSON file
holds an array of resources; NDJSON, one per line. The content of the
file is replaced.

## Usage

``` r
fhir_write(resources, file, format = c("ndjson", "json"))
```

## Arguments

- resources:

  Resources accepted by
  [`fhir_resources()`](https://f-slg.github.io/fhirviews/reference/fhir_resources.md).

- file:

  Output path.

- format:

  `"ndjson"` (default) or `"json"`.

## Value

The output path, invisibly.

## Examples

``` r
file <- tempfile(fileext = ".ndjson")
fhir_write(list(resourceType = "Patient", id = "p1"), file)
fhir_resources(file)
#> <fhir_resources> 1 resource
#>   Patient: 1
unlink(file)
```
