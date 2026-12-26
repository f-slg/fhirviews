# Per-resource R4 QA matrix — candidate PR49

This is a bounded experimental test of the **public R API** of exact PR49
(`672ada20e29a878cd34ea05a5efcc4d6674c1f09`, version 0.6.0.9000), not an
alteration of the protected correction 0.6.0 or a claim of clinical profile
validation. No FHIR endpoint, external validator, model download or Rust
binary is used. 

[QA coverage CSV](QA-R4-COVERAGE-PR49.csv) preserves every R4 base type from
the independently imported [fhircore 4.0.1 catalog](https://github.com/f-slg/fhircore/blob/efab263b806be621404039ac9ac277be4fe634db/inst/extdata/model-observed.csv)
and compares against the source [PR49 metadata](https://github.com/f-slg/fhirviews/blob/672ada20e29a878cd34ea05a5efcc4d6674c1f09/inst/schema/mapeo-r4.json):
146 concrete R4 types (143 row, 3 special) and two abstract models. The
independent catalog's [archive replay CI](https://github.com/f-slg/fhircore/actions/runs/51969831241)
was green. Name-set equality is not schema or instance validation.

| Coverage layer | Scope |
|---|---:|
| R4 concrete names | 146 exact set |
| Row-resource mapping declarations | 143 |
| Upstream labels `verified` / `general` | 19 / 124 |
| Abstract types rejected for row mapping | 2 |
| Special payload names excluded from row mappings | 3 |
| Existing normalized HL7 fixture rows | 139, covering 135 row types |
| Synthetic domain-field gap fixtures | 8 remaining row types |

The [upstream test file](https://github.com/f-slg/fhirviews/blob/672ada20e29a878cd34ea05a5efcc4d6674c1f09/tests/testthat/test-mapeo-recursos-r4.R)
identifies eight types without usable included official examples:
DeviceMetric, DeviceUseStatement, GuidanceResponse, SubstanceNucleicAcid,
SubstancePolymer, SubstanceProtein, SubstanceReferenceInformation and
SubstanceSourceMaterial. The new small fixtures exercise meaningful
type-specific fields, not just IDs. Existing normalized examples omit
narratives, primitive extensions and null/empty structures by design.
This is exact reconstruction of the normalized expected JSON shipped
by source PR49, not proof of arbitrary lossless conversion.

The planned gate checks 143/143 map declarations, public top-level field
metadata, unknown field/invalid ID rejection, 139 normalized reconstruction
cases, eight synthetic domain-field construction/readback cases and specific
required, reference and choice negatives. Special payloads have separate
paths: Bundle's own collection and transaction PUT constructors plus
duplicate/missing-ID negatives; Binary and Parameters through generic
read/write and view projection. Explicitly reject all three as ordinary
row-mapping inputs. The generic reader/writer is not a validation engine.
The CSV's gate column means planned by this experiment, not individual
clinical certification. Runtime results must be checked at the exact branch
SHA before reporting success.

The `verified` label in upstream means its SQL example was validated against
a HAPI base profile in the repository's own tests; other types use common
structural metadata and applicable normalized examples. The upstream
[HAPI CI for exact PR49](https://github.com/f-slg/fhirviews/actions/runs/51674239892)
passed. This separate gate does not rerun HAPI or verify every invariant,
binding, profile, reference resolution or national terminology. No real
patient data, public endpoints, large artifact uploads, or production writes.

To reproduce on the experimental branch in an isolated library with required
R package dependencies installed:

```sh
R CMD INSTALL .
Rscript --vanilla data-raw/qa-r4-coverage.R
```

Only run on exact tested source and environment. Do not promote the draft
PR49 before the CRAN 0.6.0 correction is accepted.
