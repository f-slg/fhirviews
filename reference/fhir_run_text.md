# Run a request written as text

Runs a request written as in Postman or in the `.http` files of VS Code:
a first line with the method and the path, optional header lines
(`Name: value`) and, after a blank line, the JSON body. Lines starting
with `#` or `//` are comments. This is what the *Run FHIR request* addin
of RStudio does with the selected text.

## Usage

``` r
fhir_run_text(text, con = fhir_active_connection())
```

## Arguments

- text:

  Text of the request, for example
  `"GET Patient?family=Paredes&_count=5"`. Without a method, `GET` is
  used.

- con:

  Connection; by default, the active one
  ([`fhir_active_connection()`](https://f-slg.github.io/fhirviews/reference/fhir_active_connection.md)).

## Value

The response, as in
[`fhir_send_request()`](https://f-slg.github.io/fhirviews/reference/fhir_send_request.md).

## Examples

``` r
if (FALSE) { # (interactive() || identical(Sys.getenv("IN_PKGDOWN"), "true")) && fhir_available("https://hapi.fhir.org/baseR4")
con <- fhir_connect("https://hapi.fhir.org/baseR4")
fhir_run_text("GET Patient?_summary=count", con)

fhir_run_text('
POST Patient/$validate
Prefer: return=OperationOutcome

{"resourceType": "Patient", "gender": "female"}
', con)
}
```
