# Observed Windows/macOS checks of strict integrated candidate

[CI 51999276823](https://github.com/f-slg/fhirviews/actions/runs/51999276823) passed both jobs, exact QA-only workflow SHA `43000421d2bf4de428f85c133ed8f9c0286f4255`, unchanged runtime `8c5f4805699398f66080965fe4de7cf87510d8de` (0.6.0.9000). Recorded after CI; no code change, main/PR49/release/CRAN submission.

| Gate | Windows (x86_64-w64-mingw32, UCRT) | macOS (aarch64-apple-darwin23) |
|---|---:|---:|
| Runtime | R 4.6.2 | R 4.6.2 |
| Full suite PASS | 5563 | 5571 |
| FAIL / WARN | 0 / 0 | 0 / 0 |
| SKIP | 24 | 21 |
| R CMD check ERROR / WARNING / NOTE | 0 / 0 / 1 | 0 / 0 / 1 |
| DuckDB JSON preflight (DuckDB 2.0.1) | TRUE | TRUE |
| R CMD check examples, run-donttest, documentation, vignettes | OK | OK |

The single NOTE in both is development version 0.6.0.9000. The source package was built and checked with `R CMD check --as-cran --no-manual`, all Suggests required, remote incoming and system clock verification disabled. Setup actions inherited `NOT_CRAN=true`, so some package-maintainer tests ran as well; these are not the same skip policy/count as the previous [isolated Linux check](https://github.com/f-slg/fhirviews/actions/runs/51995036500). Windows omitted 6 optional Rust-binary tests, 14 tests requiring a configured writing server, and 4 Windows-specific omissions; macOS omitted 6 optional Rust-binary, 14 writing-server tests, and one unavailable GitHub API conformance lookup. No writing server or Rust binary configured. The ordinary platform jobs were not network-isolated; no model download code was added and no public validation service was used. Dependency versions on both: DBI 1.4.0, V8 8.3.0, jsonlite 2.1.0, testthat 3.3.2.

Jobs: macOS 160775413562, Windows 160775413807. Linux x86_64, Windows x86_64, macOS arm64 release checks now have evidence, but macOS Intel, R-devel, R-minimum, Fedora-clang/libc++, optional Rust, incoming remote CRAN checks and full public server integration on this exact candidate remain separate gates. No certification, full profile validation or production claim.
