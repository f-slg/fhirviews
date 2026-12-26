# Independent corrective 0.6.0 check in an LLVM 23/libc++ approximation

**Observed CI:** [52002698442](https://github.com/f-slg/fhirviews/actions/runs/52002698442), job 160786440343 success. Tested QA commit `5094e7f6343962c13219ebbbccaf723ad00dc194` adds only excluded `data-raw/` and workflow files to the exact corrective source `364106e780db7719f5d8e84be09b21ceddd60be9` (0.6.0). No change to main, PR49 or CRAN submission. No published release claim.

## What environment was reproduced?

The [official CRAN flavor listing](https://cran.r-project.org/web/checks/check_flavors.html) records Fedora 44 x86_64, R-devel and clang/flang 23.1.0 at the check date. The linked [Oxford configuration](https://www.stats.ox.ac.uk/pub/bdr/Rconfig/r-devel-linux-x86_64-fedora-clang) describes LLVM 23.1.8 configured with libc++ as default. Exact Fedora CRAN infrastructure is unavailable here. [R-hub clang23](https://r-hub.github.io/containers/) is a justified pragmatic approximation with Ubuntu and the critical LLVM/libc++ ABI, not Fedora itself.

Observed: Ubuntu 26.04.1 LTS x86_64; R-devel 2026-12-25 r91158; clang 23.1.9; R package CXX and CXX17 both `clang++-23 -stdlib=libc++`. R itself built with GCC. Image digest `ghcr.io/r-hub/containers/clang23@sha256:5d5448b8e7060cba8549b0c945e71d57c6df6bcd0d9ac78212af20e69a9f1f3e`.

Exact DuckDB 2.0.1 binary from [R-hub experimental libc++ repository](https://github.com/r-hub/repos/tree/main/ubuntu-26.04/4.7/libc%2B%2B), archive SHA256 `dcc579ff4986a3787b1275fed488253fa02cd881379011195215da3dacd5804f` verified. Binary installation printed two internal metadata checksum discrepancies (DESCRIPTION, Meta/package.rds); archive integrity matched published hash, installer succeeded and actual ABI/runtime was verified. The binary was not independently rebuilt. Dynamic linker shows libc++.so.1, libc++abi.so.1; the R process loaded the package and established a real DuckDB connection. The [DuckDB documentation](https://cran.r-project.org/web/packages/duckdb/refman/duckdb.html) explains its default extension refusal on Linux libc++ rather than risk an ABI mismatch. No allow_extensions override, no downloaded JSON extension.

Container network was disconnected before all package tests, check and extension commands; zero attached networks verified with docker inspect. Tests ran as nonroot using an ephemeral home and R library. No external services or real data.

## Corrective package results

| Gate | Observed |
|---|---|
| Genuine default DuckDB `LOAD json` | refused with allow_extensions diagnostic |
| Corrective `cargar_json_duckdb` | expected fhirviews_error identifying disabled extensions and V8 fallback |
| Valid V8 synthetic Patient projection | PASS |
| Targeted NOT_CRAN=true | 137 assertions pass: mapeo-laboratorio 40, piloto 57, sql 40; three intentional capability skips |
| Previously failing tests | test-mapeo-laboratorio.R:91 and test-piloto.R:52 both skip because actual DuckDB JSON extension unavailable, not just because on CRAN |
| Full ordinary `R CMD build`; `R CMD check --as-cran --no-manual` | STATUS OK, zero ERROR/WARNING/NOTE |
| Full testthat NOT_CRAN=false | 1719 PASS, 0 FAIL/WARN, 27 SKIP (5 optional Rust, 22 on CRAN) |
| Examples including run-donttest, documentation, vignette build/rebuild | OK |

Remote incoming and remote system-clock checks intentionally disabled; all Suggests required. The initial [52001840818](https://github.com/f-slg/fhirviews/actions/runs/52001840818) run already demonstrated the genuine extension-disabled condition and corrective diagnostic, but stopped before targeted/full check because the new synthetic V8 harness used reserved implicit output column id. Only the QA fixture was changed to patient_id for this final run. No package source change. Prior 0.5.1 error was not rerun; observed actual default refusal and correct capability skip at both previously reported failing tests.

This is strong independent reproduction of the failure mechanism and corrective behavior, not a result from the actual CRAN Fedora host, not a formal acceptance or CRAN submission. The official deadline remains distinct.
