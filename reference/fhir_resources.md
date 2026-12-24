# Gather FHIR resources in a list

Converts the usual forms in which FHIR data arrive into a list of
resources, which is what
[`view_fhirpath()`](https://f-slg.github.io/fhirviews/reference/view_fhirpath.md)
and the other view functions use.

## Usage

``` r
fhir_resources(x)
```

## Arguments

- x:

  FHIR resources in any of these forms:

  - a resource (an R list with `resourceType`);

  - a `Bundle`: the resources in `entry[].resource` are taken;

  - a list of resources or Bundles;

  - JSON text with a resource, a Bundle or an array of resources;

  - NDJSON text (one resource per line) or a character vector with one
    JSON resource per element;

  - the path to a `.json`, `.ndjson` or `.ndjson.gz` file, or a vector
    of paths (the resources of all the files are combined).

## Value

A list of resources (R lists) of class `fhir_recursos`.

## Examples

``` r
patient <- '{"resourceType": "Patient", "id": "p1",
             "name": [{"family": "Paredes Cevallos", "given": ["Ana"]}]}'
fhir_resources(patient)
#> <fhir_resources> 1 resource
#>   Patient: 1

ndjson <- c('{"resourceType": "Patient", "id": "p1"}',
            '{"resourceType": "Observation", "id": "o1", "status": "final"}')
fhir_resources(ndjson)
#> <fhir_resources> 2 resources
#>   Observation: 1
#>   Patient: 1
```
