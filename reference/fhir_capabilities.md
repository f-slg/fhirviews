# Capabilities of the server

Reads the `CapabilityStatement` (`GET [base]/metadata`) and summarizes
which resources the server supports and what can be done with each one.

## Usage

``` r
fhir_capabilities(con)
```

## Arguments

- con:

  Connection created with
  [`fhir_connect()`](https://f-slg.github.io/fhirviews/reference/fhir_connect.md).

## Value

A `data.frame` with one row per resource type: `resource`,
`interactions` (`read`, `search-type`, `create`...) and `search_params`.
The full `CapabilityStatement` is kept in the `capability` attribute.

## Examples

``` r
con <- fhir_connect("https://hapi.fhir.org/baseR4")
head(fhir_capabilities(con))
#>              resource
#> 1             Account
#> 2  ActivityDefinition
#> 3        AdverseEvent
#> 4  AllergyIntolerance
#> 5         Appointment
#> 6 AppointmentResponse
#>                                                                              interactions
#> 1 search-type, update, vread, read, patch, history-type, history-instance, delete, create
#> 2 search-type, update, vread, read, patch, history-type, history-instance, delete, create
#> 3 search-type, update, vread, read, patch, history-type, history-instance, delete, create
#> 4 search-type, update, vread, read, patch, history-type, history-instance, delete, create
#> 5 search-type, update, vread, read, patch, history-type, history-instance, delete, create
#> 6 search-type, update, vread, read, patch, history-type, history-instance, delete, create
#>                                                                                                                                                                                                                                                                                                                                            search_params
#> 1                                                                                                                                                                                                owner, _language, identifier, period, subject, _lastUpdated, _security, type, _filter, _list, _profile, patient, _tag, _has, name, _source, _id, status
#> 2 date, _language, successor, context-type-value, _lastUpdated, jurisdiction, derived-from, description, context-type, predecessor, composed-of, title, _list, context-quantity, depends-on, effective, context, context-type-quantity, identifier, _security, version, url, _filter, _profile, _tag, _has, name, publisher, topic, _source, _id, status
#> 3                                                                                                                                     date, severity, _language, recorder, study, actuality, subject, _lastUpdated, resultingcondition, substance, _security, _filter, _list, _profile, seriousness, _tag, _has, _source, location, _id, category, event
#> 4                                                                                       date, _language, code, _lastUpdated, verification-status, criticality, clinical-status, type, _list, patient, severity, identifier, manifestation, recorder, _security, onset, _filter, asserter, route, _profile, _tag, _has, _source, _id, category, last-date
#> 5                                                     date, _language, specialty, service-category, _lastUpdated, slot, reason-code, _list, based-on, patient, supporting-info, identifier, practitioner, appointment-type, part-status, service-type, _security, _filter, actor, _profile, _tag, _has, reason-reference, _source, location, _id, status
#> 6                                                                                                                                                                                   _language, identifier, practitioner, part-status, _lastUpdated, _security, appointment, _filter, actor, _list, _profile, patient, _tag, _has, _source, location, _id
```
