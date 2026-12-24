# Discover the SMART configuration of a server

Reads `[base]/.well-known/smart-configuration` and, if the server does
not publish it, looks for the `oauth-uris` extensions in the security
section of the `CapabilityStatement` (`[base]/metadata`), as in SMART
v1. This gives the URLs of the authorization server that
[`fhir_connect()`](https://f-slg.github.io/fhirviews/reference/fhir_connect.md)
uses with
[`fhir_auth_client()`](https://f-slg.github.io/fhirviews/reference/fhir_auth.md),
[`fhir_auth_backend_service()`](https://f-slg.github.io/fhirviews/reference/fhir_auth.md)
or
[`fhir_auth_interactive()`](https://f-slg.github.io/fhirviews/reference/fhir_auth.md).

## Usage

``` r
fhir_smart_configuration(url, timeout = 30)
```

## Arguments

- url:

  Base URL of the FHIR server.

- timeout:

  Maximum number of seconds to wait for each request.

## Value

A list with `token_endpoint`, `authorization_endpoint` (or `NULL`),
`source` (`"smart-configuration"` or `"CapabilityStatement"`) and
`configuration` (the full document).

## See also

[fhir_auth](https://f-slg.github.io/fhirviews/reference/fhir_auth.md).

## Examples

``` r
if (FALSE) { # interactive()
cfg <- fhir_smart_configuration("https://launch.smarthealthit.org/v/r4/fhir")
cfg$token_endpoint
}
```
