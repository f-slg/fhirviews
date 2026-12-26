# CRAN readiness audit: fhirviews 0.6.0 correction candidate

**Read-only review, 26 December 2026.** This note does not alter the release
artifact or `cran-comments.md`. It is prepared on a separate documentation
branch. Do not merge the later expansion, submit, upload to win-builder, or
send a confirmation without the maintainer's explicit release instruction.

## Release decision

| Item | Verified state |
|---|---|
| Published version | [CRAN 0.5.1](https://CRAN.R-project.org/package=fhirviews), 23 December 2026, Spanish public API. |
| Correction deadline | CRAN package page says issues need fixing before **2027-01-14**. This is not a release acceptance date. |
| Corrective source | [main 364106e780db7719f5d8e84be09b21ceddd60be9](https://github.com/f-slg/fhirviews/tree/364106e780db7719f5d8e84be09b21ceddd60be9), DESCRIPTION 0.6.0. |
| Expansion | [PR #49](https://github.com/f-slg/fhirviews/pull/49), exact SHA `672ada20e29a878cd34ea05a5efcc4d6674c1f09`, version 0.6.0.9000, remains draft until the correction is accepted. |
| Recommendation | Confirm the corrective artifact and remaining CRAN-specific checks; no feature expansion in this submission path. |

[Official checks](https://cran.r-project.org/web/checks/check_results_fhirviews.html),
last updated 26 December 2026 14:51:13 CET as observed in this audit:
**10 OK, 1 ERROR**, all on published 0.5.1. The Fedora clang / libc++ build
of DuckDB refuses extension loading, causing two errors in the laboratory
mapping and complete pilot tests. Do not enable `allow_extensions = TRUE`
to force a potentially incompatible binary extension.

## Code and test evidence for the corrective candidate

Read-only inspection of the exact main SHA confirms:

- [PR #43](https://github.com/f-slg/fhirviews/pull/43) introduced
  `skip_sin_json_duckdb()` (in
  [test helper](https://github.com/f-slg/fhirviews/blob/364106e780db7719f5d8e84be09b21ceddd60be9/tests/testthat/helper.R)).
  Both previously failing extension-dependent tests use it. It skips on CRAN
  and checks optional package and JSON-extension availability outside CRAN.
  This does not mean DuckDB extensions are available on all builds.
- [R/sql.R](https://github.com/f-slg/fhirviews/blob/364106e780db7719f5d8e84be09b21ceddd60be9/R/sql.R)
  provides an informative diagnostic for extension-disabled drivers and
  directs users to the V8 route; it does not set `allow_extensions = TRUE`.
- The English APIs and locale-aware messages are present, while Spanish
  names remain exported. The correction also addresses UTF-8 locales and
  conditional optional dependencies. [PR #50](https://github.com/f-slg/fhirviews/pull/50)
  rejects invalid write IDs, avoids retry of ambiguous create requests
  after 503, and prevents text interpreted as JSON from triggering a URL download.
- The [existing cran-comments.md](https://github.com/f-slg/fhirviews/blob/364106e780db7719f5d8e84be09b21ceddd60be9/cran-comments.md)
  reports maintainer-run local R 4.5.2 as-CRAN checks, and an R-devel clang 23,
  libc++/DuckDB 2.0.1 container reproducing 0.5.1 failures and passing the
  corrected code without manual/vignettes. Those local checks are reported
  by the maintainer; they were not rerun within this audit. Its separate note
  mentions update interval / ORCID automated HTTP 403; confirm the final
  artifact's actual NOTE and don't reuse an old comment as fresh evidence.

Independent **CI log review** on the exact corrective commit:
[run 51649719971](https://github.com/f-slg/fhirviews/actions/runs/51649719971).
All five jobs ran `R CMD check --no-manual --as-cran` (not merely a generic
R CMD check). Observed results:

| GitHub environment | Check outcome |
|---|---|
| Ubuntu R 4.6.2 | OK |
| Ubuntu R-devel | OK |
| Windows R 4.6.2 UCRT | OK |
| macOS Intel R 4.6.2 | OK |
| Ubuntu 22.04, R 4.1.3 | 1 NOTE: suggested package duckdb unavailable for checking; zero errors/warnings. |

These are successful GitHub checks, not the exact CRAN Fedora-clang farm or
CRAN incoming checks. The other exact-commit workflows also succeeded on
24 December: [DuckDB version tests](https://github.com/f-slg/fhirviews/actions/runs/51649719947),
[HAPI](https://github.com/f-slg/fhirviews/actions/runs/51649720035),
[SQL DBI](https://github.com/f-slg/fhirviews/actions/runs/51649720126),
[Rust component](https://github.com/f-slg/fhirviews/actions/runs/51649719938)
and [Rust distribution](https://github.com/f-slg/fhirviews/actions/runs/51649719940).
A successful optional Rust build does not mean Rust is built into the CRAN
package.

## Policy review

Reference [CRAN submission checklist](https://cran.r-project.org/web/packages/submission_checklist.html),
[repository policy](https://cran.r-project.org/web/packages/policies.html)
and [Rust guidance](https://cran.r-project.org/web/packages/using_rust.html).

- **Dependencies**: DESCRIPTION includes standard CRAN imports cli, httr2,
  jsonlite, rlang, tools and V8, R >= 4.1.0. DBI, DuckDB (>= 1.5.5), RSQLite,
  OAuth optional packages, and doc/test packages are Suggests. No new
  companion package is a mandatory dependency. Current DuckDB itself
  requires R >= 4.2; keep V8 and the hard-dependency path independently
  working on the package's minimum R version. Confirm all optional
  code/examples/tests are guarded on the final built source.
- **Licenses and sources**: MIT plus LICENSE and
  [inst/COPYRIGHTS](https://github.com/f-slg/fhirviews/blob/364106e780db7719f5d8e84be09b21ceddd60be9/inst/COPYRIGHTS)
  and `Authors@R` account for bundled JavaScript, SQL-on-FHIR tests and R4
  metadata. Inspect final tarball to ensure no compiled executables,
  unlicensed material or unexpected archives. Approximate tracked uncompressed
  `inst/` content is 1,884,274 bytes; this is not the tarball measurement.
  The actual source tar and documentation/data sizes still need checking
  against CRAN limits.
- **Rust**: [.Rbuildignore](https://github.com/f-slg/fhirviews/blob/364106e780db7719f5d8e84be09b21ceddd60be9/.Rbuildignore)
  excludes `componentes/`, `data-raw/`, `docs/`, GitHub workflows and other
  development content. The documented optional external component in
  `R/componente-rust.R` runs only when an explicit executable is selected
  and a nonempty batch is built. It does not install or compile Rust itself.
  Verify no native binary is bundled and tests do not depend on it. Keep
  the optional extension separate in this correction. A future linked crate
  would require source/vendor dependency audit, reproducible toolchain,
  both Cargo and rustc requirements, checksums/source pins, bounded build
  parallelism, portable static library handling, and no automatic rustup
  installation. Do not import those requirements into a pure-R package
  merely for an externally selected CLI.
- **Network, temporary files, and examples**: review every example and
  vignette under CRAN/noninteractive checks. Public read-only examples must
  be guarded and fail gracefully, all write examples local and opt-in. Never
  disable TLS. Ensure no unrequested server requests or extension downloads
  during build or check; the existing guarded tests/vignette flags account
  for DuckDB's JSON extension, but final built artifact behavior must be
  checked, including temp cleanup and locale settings. Do not run large
  integration/benchmark gates during CRAN checks.

## Proposed final check matrix (not executed here)

Use a fresh checkout of the exact main correction commit, **not** PR49, and
an isolated R library. Preserve output logs, environment, tarball SHA-256,
file list and reproduction notes privately for the maintainer. Do not copy
this development-only documentation branch or candidate APIs into the CRAN
artifact without reviewing package content and CRAN rules about recommending
development versions.

```sh
# Instructions for the maintainer; not a submission or executed command here.
git clone https://github.com/f-slg/fhirviews.git
cd fhirviews
git checkout --detach 364106e780db7719f5d8e84be09b21ceddd60be9
git status --porcelain
R CMD build --compact-vignettes=gs+qpdf .
sha256sum fhirviews_0.6.0.tar.gz
tar -tzf fhirviews_0.6.0.tar.gz
R CMD check --as-cran fhirviews_0.6.0.tar.gz
```

Run the same built archive with the platform-appropriate R executable and
hashing utility:

1. Current R release (Linux, Windows, macOS Intel and arm64) and current
   R-devel (Linux, Windows), including documentation/manual checks where
   supported. R 4.1 minimum with no unavailable optional features.
2. **Fedora clang + libc++** equivalent to the failing CRAN environment:
   verify actual compiler, standard library and DuckDB version; reproduce
   the disabled-extension case of 0.5.1 in isolation and re-run 0.6.0
   with `--as-cran` and standard CRAN noninteractive checks. Do not force
   incompatible extensions. Confirm the local/V8 path stays useful and the
   correct two tests do not fail. Test real working DuckDB JSON separately
   on supported Linux/GCC or other environment; an intentionally skipped
   feature must not be counted as a verified SQL test.
3. Repeat with only hard dependencies:
   `_R_CHECK_DEPENDS_ONLY_=true _R_CHECK_FORCE_SUGGESTS_=false R CMD check --as-cran fhirviews_0.6.0.tar.gz`.
   Repeat applicable tests in C, ISO8859-15 and Spanish/English locales
   already reported by maintainer. Ensure default messages are English in
   English locale and optional package absence fails gracefully.
4. Inspect warnings, notes, archive size/licenses and incoming checks.
   Maintain no unexplained warnings/errors, explain every unavoidable NOTE.
   Confirm archive contains no executables or development-only bulk
   benchmarks. Rebuild/re-run if package code, dependencies or sources change.
5. After explicit maintainer authorization, consider win-builder or R-hub
   supplemental checks and the official CRAN submission process. No such
   service was contacted or used in this read-only audit. Review the current
   CRAN service status/holiday notice and submit before the published
   corrective deadline. Verify the accepted package version on CRAN before
   considering any later 143-resource draft release. A GitHub green check
   is not acceptance.

**Gate:** corrective source appears technically promising and existing CI
evidence is strong. A fresh CRAN-specific final artifact check, especially
Fedora clang/libc++, and maintainer authorization are still required before
submission. Do not upgrade the published version or merge PR49 as part of
this documentation effort.
