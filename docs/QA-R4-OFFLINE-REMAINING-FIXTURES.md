# Remaining eleven ordinary R4 alternative fixtures
Only 11 remaining ordinary resource types, two validator controls, maximum
13 calls. Same pinned HAPI, internal network, no ports, credentials,
external terminology, real patient records, persistence or artifacts.
Prior 146-type original matrix and 16-type triage and five alternatives
remain unchanged. Parameters already received no-id payload in correct
operation envelope and returned HTTP200 with one error; do not retry
or relabel this result as success.

The new distinct synthetic fixtures are defined explicitly against the
published R4 4.0.1 model and then mapped via the candidate's public
fhir_mapping and fhir_from_table, checked for exact serialized domain
fields (including nested arrays), and sent only if the check succeeds.

| Resource model | Fixture |
| --- | --- |
| [ImplementationGuide](https://hl7.org/fhir/R4/implementationguide.html) | Own synthetic URL (not claimed resolvable), name, status, packageId, fhirVersion; no references to phantom artifacts |
| [Library](https://hl7.org/fhir/R4/library.html) | draft, required type asset-collection from [LibraryType](https://hl7.org/fhir/R4/codesystem-library-type.html), inline fictional text; no clinical executable content |
| [MeasureReport](https://hl7.org/fhir/R4/measurereport.html) | status complete, type data-collection, period, contained draft Measure; fragment canonical per [R4 references §2.3.0.6](https://hl7.org/fhir/R4/references.html), no clinical scores or group |
| [Medication](https://hl7.org/fhir/R4/medication.html) | status active and synthetic identity CodeableConcept.text, no actual drug or dose |
| [MedicationStatement](https://hl7.org/fhir/R4/medicationstatement.html) | status unknown, medication text, contained synthetic Patient subject; no treatment claim |
| [MessageDefinition](https://hl7.org/fhir/R4/messagedefinition.html) | draft, date, notification, standard HL7 [v2 table 0003](https://hl7.org/fhir/R4/v2/0003/index.html) A01 event coding; no external profile reference |
| [Questionnaire](https://hl7.org/fhir/R4/questionnaire.html) | draft and single string question with linkId/type; no external answers or health question |
| [RequestGroup](https://hl7.org/fhir/R4/requestgroup.html) | draft proposal with contained draft Task option (resource, no nested action); no real request |
| [StructureMap](https://hl7.org/fhir/R4/structuremap.html) | own non-resolvable synthetic identifier, draft named mapping, source and target Patient input and copied id rule; no claim execution or transform completeness |
| [TestScript](https://hl7.org/fhir/R4/testscript.html) | own synthetic artifact URL, status/name, one responseCode assertion, no real endpoint, never executed as script |
| [VisionPrescription](https://hl7.org/fhir/R4/visionprescription.html) | draft, created/dateWritten, contained Patient and Practitioner, right eye and example product [lens](https://hl7.org/fhir/R4/valueset-vision-product.html), no powers or clinical prescription |

The URI example.invalid is a self identifier for a synthetic artifact only,
not a purported external reference target. Contained targets are materialized
in the same JSON. Code systems are public HL7 administrative or example
codes, not licensed clinical vocabularies. No HAPI acceptance is asserted
until actual results are available; the previous matrix is never overwritten.
Acceptance of this alternative does not retroactively validate original
fixtures, all possible resources, country IG or production clinical data.
