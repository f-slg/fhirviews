# R4 independent offline validator experiment

This branch is evidence-only lab QA of exact fhirviews PR #49 local coverage
commit 852da6109691a8675ff011e00dcfef13ccafbfea. It does not alter package
code, PR49 or the protected CRAN corrective path.

A single pinned HAPI image (same digest as the existing test workflow) is
started on an internal Docker bridge, with no published ports, host volumes,
external terminology servers or remote FHIR endpoint. The runner accesses
the container directly by private bridge IP. Redirects and proxies are
disabled. The image is downloaded before test data is generated.

One representative per 146 concrete R4 types: first existing normalized
HL7 fixture for 135 types, eight domain-field synthetic fixtures, three
synthetic special payload fixtures. The exact local reconstruction is rerun
before posting. No real data, licensed terminology files or writes.
Only type-level POST $validate with explicit corresponding R4 base canonical
profile, default general validation mode, is attempted. Declared profile
counts are retained; additional declarations may affect outcomes.
Positive/negative controls precede the matrix; failures stop interpretation.

Results are logged one type per row: HTTP status, accepted/error/not_validated,
severity counts, declared profile count, and heuristic terminology, profile,
structure and reference signals plus allowed FHIR issue codes. Detailed
diagnostics and payloads are not logged. No artifacts are uploaded. Status
0 indicates transport/no response; HTTP 4xx/5xx is not validated per
[FHIR R4 $validate](https://hl7.org/fhir/R4/resource-operation-validate.html);
severity on these responses is evidence only, not a conformance judgment.
No errors on HTTP 200 means accepted by this local server for this input,
not clinical validity. Warnings, unavailable vocabularies/profiles,
unresolved references and offline/incomplete terminology are recorded;
flags are diagnostic hints, not established causes. No country IG, full
terminology, real workflow or production certification.

One bounded run, maximum 420 seconds of matrix calls, 15 minute CI timeout.
If the local server cannot initialize on its internal bridge, no result is
inferred. Abstract Resource and DomainResource are intentionally excluded.
