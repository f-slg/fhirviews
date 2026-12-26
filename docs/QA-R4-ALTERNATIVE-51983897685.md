# Observed five alternative R4 fixtures
[CI 51983897685](https://github.com/f-slg/fhirviews/actions/runs/51983897685)
succeeded on exact SHA `97f647119e92cc250e07fdf577d0953102d42875` (job 160726434660).

Four new row fixtures succeeded in local assembly, exact expected domain fields
matched, and all four were accepted by the local pinned HAPI validator over
HTTP200 without error or fatal: CapabilityStatement, TerminologyCapabilities,
Media and ValueSet. Each had one warning. The positive Patient and negative
Observation controls behaved as expected (the latter two errors, cardinality
minimum). No evidence of error suppression or constructor changes.

Parameters new no-id payload exactly roundtripped through generic read/write.
The operation envelope returned HTTP200 with one error, zero warnings, two
information issues. The original direct request was HTTP400; prior wrapped
request with id HTTP200 one error. Removing id accords with the official
R4 Parameters specification but did not resolve the server-reported error.
Its exact cause is not identifiable from redacted issue text. Not validated
as acceptable; do not infer a server limitation as fact.

Combined with the original matrix, 134 of 146 types now have at least one
distinct accepted local fixture (original 130 plus 4 alternatives). The
original 130 accepted / 15 errors / 1 not validated remains unchanged.
The 12 types without an accepted fixture are Parameters, ImplementationGuide,
Library, MeasureReport, Medication, MedicationStatement, MessageDefinition,
Questionnaire, RequestGroup, StructureMap, TestScript and VisionPrescription.
No claim that earlier examples now pass, nor that all 134 meet every base
constraint, terminology or external profile. Check source documentation and
CSV for the bounded evidence. No real records, external terminology, country
IG or clinical/production certification. No code changes to candidate.
