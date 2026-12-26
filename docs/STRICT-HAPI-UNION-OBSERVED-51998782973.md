# Observed R4 HAPI revalidation of the strict integrated candidate

Run [51998782973](https://github.com/f-slg/fhirviews/actions/runs/51998782973) job 160773836588 passed. **Tested exact QA commit** `c67a755f20b5a90a57c071048d6730afb7a8d6b8`, with unchanged runtime from integrated candidate `8c5f4805699398f66080965fe4de7cf87510d8de` (0.6.0.9000). Documentation written after CI, no new runtime code.

Pinned HAPI image `docker.io/hapiproject/hapi:v8.12.0-2@sha256:0ff86aac4c7bd13a1ee226444a70263bb46ed1c28ef543c30a44f865b80ca04e`, exact R4 4.0.1 metadata. Container isolated on a Docker internal bridge, no host ports or volumes, no proxy or redirect, synthetic/bundled normalized examples only. No clinical records, public validator, external terminology or write operations.

## Results

One fixture per each of 146 concrete R4 types. Selection repeats the prior accepted union rather than original 146 fixture experiment: 120 normalized HL7 fixtures, 8 synthetic domain fixtures, 15 distinct accepted alternatives, Binary and Bundle special fixtures, plus the same no-id Parameters operation wrapper. The earlier [145/146 union report](https://github.com/f-slg/fhirviews/blob/cd70389c489a4380df4bee5de518f6e54106019f/docs/QA-R4-UNION-145-OF-146.md) remains intact, as does the original 130/146 result. This branch does not modify either.

| Gate | Observed |
|---|---|
| Local declaration/assembly | 143/143 ordinary types; 139/139 original normalized reconstructions (135 distinct types), 8 synthetic domain fixtures and separate special-container paths |
| Strict JSON opt-in | 146/146 selected payloads parsed; all ordinary types and Binary retained exact wire text; no byte-identical flattened Bundle claim |
| Independent HAPI validation | 145 accepted, 1 error, 0 not validated; all HTTP 200. Acceptance requires a valid OperationOutcome with no error/fatal |
| Severity | 0 fatal, 1 error, 412 warning issues across 144 of 146 fixtures, 17 informational |
| Diagnostic hints | 59 fixtures had terminology hints; not proof of cause |
| Controls | Positive Patient accepted; missing-required Observation returned two errors |

Parameters was tested with the prior explicit no-id Parameters wrapped as the standard resource argument with base profile URI. HTTP 200 returned one error and two informational issues, code processing; not accepted. No new evidence justifies a different operation approach here. The deliberately restricted diagnostic report avoids printing raw payloads or full arbitrary server text. This does not establish either that the resource fails the FHIR specification or that a validator accepts it.

No general profile, Ecuador national compliance, terminology completeness, clinical validity, production fitness, other version or other package runtime claim. Only fhirviews installed candidate was tested in this HAPI replay. Main, PR49, release, and CRAN unchanged.

Per-type data: [observed matrix](STRICT-HAPI-UNION-OBSERVED-51998782973.csv).
