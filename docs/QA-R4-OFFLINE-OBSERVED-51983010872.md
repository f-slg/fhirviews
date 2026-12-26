# Observed offline R4 HAPI results

CI [51983010872](https://github.com/f-slg/fhirviews/actions/runs/51983010872),
job 160723601467, tested SHA `1983e6d7eb3a9a0f4b6e83d27c541c81f57053d4`, passed on 2026-12-26.
The matrix CSV is transcribed from the 146 `VALIDATE_ROW` lines; 
separate controls CSV contains exactly the two control rows. No raw FHIR
resource, diagnostic string or patient identifier is included.

| Result | Count |
|---|---:|
| Concrete types attempted | 146 |
| HTTP 200 accepted without fatal/error | 130 |
| HTTP 200 with error/fatal | 15 |
| Not validated (HTTP 400) | 1 |
| Not attempted | 0 |
| Types having warnings | 144 |
| Types with terminology diagnostic hint | 67 |
| Types with profile diagnostic hint | 1 |
| Input had declared profile(s) | 3 |

Among the previously reconstructed 135 representative normalized HL7 fixtures,
120 accepted and 15 returned errors: CapabilityStatement, ImplementationGuide, Library, MeasureReport, Media, Medication, MedicationStatement, MessageDefinition, Questionnaire, RequestGroup, StructureMap, TerminologyCapabilities, TestScript, ValueSet, VisionPrescription.
Every one of eight synthetic domain-field fixtures was accepted; Binary and
Bundle also accepted. Parameters returned HTTP 400, hence **not validated**,
not invalid per [the R4 operation specification](https://hl7.org/fhir/R4/resource-operation-validate.html).
Positive Patient control HTTP200 accepted, negative Observation lacking required
fields HTTP200 returned two errors. The observed warnings and issue categories
are not proof of the exact cause of a rejection. Notably, 129 of 130 accepted
types had warnings and 59 accepted types had terminology diagnostic hints.
These results do not establish full base conformance or a clinical, national
profile, terminology or production guarantee. The experiment uses the first
normalized example per type, rather than every available example; its original
narratives, primitive extensions or empty constructs may have been removed.
No error was automatically attributed to fhirviews: exact normalized fixture
reconstruction passed before server validation.

The internal-only HAPI bridge assertion, fixed image digest, metadata R4
version check and control checks all passed. No artifact download or additional
FHIR server run occurred to produce this summary. The documentation commit
merely records the results from the tested source SHA above.
