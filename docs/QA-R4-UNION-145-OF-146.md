# R4 combined fixture evidence across all 146 concrete types

This evidence-only QA branch preserves the original matrix and records
distinct alternatives from the isolated pinned HAPI experiment. No
package code, main or PR49 changes.

| Run | Observed outcome |
|---|---|
| [51983010872](https://github.com/f-slg/fhirviews/actions/runs/51983010872) (original 146) | 130 accepted, 15 errors, 1 not validated (Parameters HTTP400) |
| [51983476500](https://github.com/f-slg/fhirviews/actions/runs/51983476500) (16 source vs reconstructed) | 16 byte-identical pairs and identical outcome counts; 32 identical error issue rows; Parameters wrapped HTTP200 with error |
| [51983897685](https://github.com/f-slg/fhirviews/actions/runs/51983897685) (5 alternatives) | four additional types accepted; corrected no-id Parameters still error |
| [51984408825](https://github.com/f-slg/fhirviews/actions/runs/51984408825) (11 ordinary alternatives) | ten additional types accepted; TestScript missing mandatory field rejected before HTTP |
| [51984829256](https://github.com/f-slg/fhirviews/actions/runs/51984829256) (focused TestScript) | two mandatory-field negatives correctly rejected; completed TestScript accepted |

The focused TestScript run at exact SHA `fc71aff9add956a361fd6721c3c03e2662092c38`, job 160729386218,
confirmed precise constructor conditions:
- Missing `test.action.assert.warningOnly`: required field missing or incompatible choice; target path `test.action.assert.warningOnly`.
- Missing `test.action.operation.encodeRequestUrl`: same class/condition; target path `test.action.operation.encodeRequestUrl`.
Both fields are mandatory booleans under the R4 TestScript content references.
The positive GET metadata *description* and assert responseCode 200
with both boolean fields explicit constructed exact serialized fields and
returned HTTP200 with no fatal/error and one warning. No TestScript action
was executed. This is a fixture correction, not a package patch.

## Union (deduplicated resource types)

**145/146 concrete types have at least one accepted local fixture (143
ordinary row resource types plus Binary and Bundle).** Parameters remains
without accepted fixture. Local generic read/write and no-id wrapped
operation payload work at transport/serialization level; the validator
still reports one error on HTTP200, exact cause not established. We do not
assert conformance for Parameters nor convert this into a success. The
CSV records original vs alternative statuses and accepted run for each
type. Original 130/146 is unchanged. Additional accepted examples do not
validate the original rejected examples or every possible instance.

Acceptance indicates one bounded independent validation result, not
complete type-wide FHIR conformance. Warnings and offline terminology
limitations remain. No country IG, clinical validation, full terminology
resolution, real patient data, production system or certification.
