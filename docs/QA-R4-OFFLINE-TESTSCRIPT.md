# Focused TestScript constructor and validator regression

The prior alternative failed at local construction (not HTTP), while the
original normalized fixture exactly reconstructed but returned HAPI errors.
Source inspection of the exact PR49 metadata
[`inst/schema/mapeo-r4.json`](https://github.com/f-slg/fhirviews/blob/672ada20e29a878cd34ea05a5efcc4d6674c1f09/inst/schema/mapeo-r4.json)
shows `test.action.assert` is contentReference to `setup.action.assert`.
The [official R4 TestScript model](https://hl7.org/fhir/R4/testscript.html)
requires `warningOnly` (1..1) on assert and `encodeRequestUrl` (1..1)
on operation; the R3 defaults were explicitly removed for R4. The old
alternative did not contain warningOnly.

This regression uses the exact prior negative, records the condition and
field path (fixed synthetic input only), then checks a second negative
omitting encodeRequestUrl. The positive uses a relative metadata operation
with method get and encodeRequestUrl true, followed by an assert for HTTP
200 with warningOnly false, not an empty shell. These TestScript actions
are NOT executed; only the serialized resource is sent to the isolated
HAPI validator once, after exact field comparison, plus two controls.
No fake canonical references; synthetic self identifier only.
Previous evidence remains unchanged. No package source or PR49 modification,
no real data or external network.

Parameters: [R4 Parameters §2.45.3.1](https://hl7.org/fhir/R4/parameters.html)
states that Parameters does not have its own endpoint or persistence and
does not have an id/versionId/lastUpdated. The direct type endpoint returned
400; enveloping the no-id payload as the [Resource $validate](https://hl7.org/fhir/R4/resource-operation-validate.html)
resource parameter returned 200 with one error. The exact redacted error
cause is unknown. This may involve the operation or validator handling of
nonpersistent Parameters but that is not established; no blind retries.
