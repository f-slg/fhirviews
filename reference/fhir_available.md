# Check whether a FHIR server responds

Sends a quick request to `[base]/metadata`. Useful to skip examples or
tests when there is no connection.

## Usage

``` r
fhir_available(url, timeout = 5)
```

## Arguments

- url:

  Base URL of the server.

- timeout:

  Maximum number of seconds to wait.

## Value

`TRUE` if the server responds successfully, `FALSE` otherwise.

## Examples

``` r
# Nothing responds at this local address
fhir_available("http://localhost:9/fhir", timeout = 1)
#> [1] FALSE
if (interactive()) {
  fhir_available("https://hapi.fhir.org/baseR4")
}
```
