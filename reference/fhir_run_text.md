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
con <- fhir_connect("https://hapi.fhir.org/baseR4")
fhir_run_text("GET Patient?_summary=count", con)
#> <fhir_response> 200 · Bundle (searchset, total 45616, 0 entries)
#> {
#>   "resourceType": "Bundle",
#>   "id": "54d2ecb9-172c-48c3-956f-0d1bce8ed4aa",
#>   "meta": {
#>     "lastUpdated": "2026-12-24T09:28:29.087-05:00",
#>     "tag": [
#>       {
#>         "system": "http://terminology.hl7.org/CodeSystem/v3-ObservationValue",
#>         "code": "SUBSETTED",
#>         "display": "Resource encoded in summary mode"
#>       }
#>     ]
#>   },
#>   "type": "searchset",
#>   "total": 45616
#> }

fhir_run_text('
POST Patient/$validate
Prefer: return=OperationOutcome

{"resourceType": "Patient", "gender": "female"}
', con)
#> <fhir_response> 200 · OperationOutcome
#> {
#>   "resourceType": "OperationOutcome",
#>   "text": {
#>     "status": "generated",
#>     "div": "<div xmlns=\"http://www.w3.org/1999/xhtml\"><h1>Operation Outcome<\/h1><table border=\"0\"><tr><td style=\"font-weight: bold;\">WARNING<\/td><td>[Patient, Line[1] Col[48]]<\/td><td>Constraint failed: dom-6: 'A resource should have narrative for robust management' (defined in http://hl7.org/fhir/StructureDefinition/DomainResource) (Best Practice Recommendation)<\/td><\/tr><\/table><\/div>"
#>   },
#>   "issue": [
#>     {
#>       "extension": [
#>         {
#>           "url": "http://hl7.org/fhir/StructureDefinition/operationoutcome-issue-line",
#>           "valueInteger": 1
#>         },
#>         {
#>           "url": "http://hl7.org/fhir/StructureDefinition/operationoutcome-issue-col",
#>           "valueInteger": 48
#>         },
#>         {
#>           "url": "http://hl7.org/fhir/StructureDefinition/operationoutcome-message-id",
#>           "valueString": "http://hl7.org/fhir/StructureDefinition/DomainResource#dom-6"
#>         }
#>       ],
#>       "severity": "warning",
#>       "code": "processing",
#>       "details": {
#>         "coding": [
#>           {
#>             "system": "http://hl7.org/fhir/java-core-messageId",
#>             "code": "http://hl7.org/fhir/StructureDefinition/DomainResource#dom-6"
#>           }
#>         ]
#>       },
#>       "diagnostics": "Constraint failed: dom-6: 'A resource should have narrative for robust management' (defined in http://hl7.org/fhir/StructureDefinition/DomainResource) (Best Practice Recommendation)",
#>       "location": [
#>         "Patient",
#>         "Line[1] Col[48]"
#>       ],
#>       "expression": [
#>         "Patient"
#>       ]
#> ... (3 more lines)
```
