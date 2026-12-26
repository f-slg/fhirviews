# Observed strict JSON integration, 26 December 2026

**Tested source** `8c5f4805699398f66080965fe4de7cf87510d8de`, branch `qa/pr49-strict-integration`; [run 51995036500](https://github.com/f-slg/fhirviews/actions/runs/51995036500), both jobs successful. No merge, release, CRAN submission, clinical data or HAPI rerun. This report is documentation only, written after CI.

## Scope and compatibility

Base PR49 `672ada20e29a878cd34ea05a5efcc4d6674c1f09`, version 0.6.0.9000, plus opt-in strict parser `48e607453a0512864ef0a8245976af014c448962`. The strict parser initially added a single export, retaining all 120 PR49 exports and all 50 exports from published 0.5.1 (tag commit `ea59c05f98abdeb3e77ba95d64ba3a415381a229`). This is an export inventory comparison, not proof of every published behavior. The published package remains separate.

Initial [run 51994594042](https://github.com/f-slg/fhirviews/actions/runs/51994594042) on `4b8bc61c16265db6a35ae0c7eb884b3255ac51fc` passed the strict/matrix job but found one as-CRAN regression: the bilingual inventory assertion in test-english.R lacked a counterpart for fhir_resources_strict. Full suite 3264 pass, 1 fail, 35 skip, 0 warnings; 1 ERROR and 2 NOTEs. This failure was retained and corrected narrowly with `fhir_recursos_estrictos(x, origen = c("text", "file"), max_bytes, max_depth)`, identical strict behavior, same defaults, documented counterpart and argument map. No old function or parser changed; no test suppression.

## Corrected CI observed

| Gate | Observation |
|---|---|
| Installed strict JSON suite, isolation with only loopback and no routes | 110 assertions pass including bilingual equivalence, raw/escaped NUL, duplicates, UTF-8, literal-vs-file, byte/depth bounds and lexical wire preservation |
| R4 catalogue and local assembly | 143/143 ordinary declarations and malformed-id/unknown-field refusals; 139/139 normalized official examples across 135 distinct types; 8/8 domain-field synthetic alternatives. Three special and two abstract row mapping refusals; Binary and Parameters generic read/write/view; Bundle collection/transaction and negatives |
| Linux R4.6.2 as-CRAN built source | R CMD build and R CMD check --as-cran --no-manual, all Suggests, DuckDB JSON prerequisite, isolated local loopback only; remote incoming checks disabled |
| Full check results | 0 ERROR, 0 WARNING, 2 NOTEs: development version 0.6.0.9000 and unavailable system clock verification offline |
| Full testthat | 3275 PASS, 0 FAIL/WARN, 35 SKIP (6 optional Rust binary not set; 29 tests intentionally skipped on CRAN) |
| Examples, run-donttest, documentation and vignettes | OK |

As-CRAN job 160761804891 and strict/matrix job 160761805116. Existing HAPI base fixture evidence is separate and not rerun; no profile or terminology conformance claim. R-devel, R-minimum, macOS, Windows, Fedora-clang/libc++, optional Rust, remote checks and non-CRAN server/SQL integration were not rerun in this branch. Strict parsing is not full FHIR validation and the generic legacy reader remains opt-in only for strict use. The pending 0.6.0 correction on main and PR49 were not modified.
