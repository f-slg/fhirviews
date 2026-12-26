## Update

This release answers the CRAN request of 2026-12-24 (to be corrected before
2027-01-14).

1. "Do use English messages in an English locale": all messages, warnings,
errors and printed output are now in English unless R runs in a Spanish
locale. A test checks that every message in the package has its English version.

2. To avoid any further language problem, the functions, arguments, help pages,
vignettes and README are now in English too. The original Spanish names are kept
as working equivalents, documented in `?spanish_names`, so existing code does not
break.

3. It fixes the test ERROR of fhirviews 0.5.1 on
r-devel-linux-x86_64-fedora-clang. There, 'duckdb' is built with libc++ and
does not allow loading extensions, and two tests needed the 'DuckDB' 'json'
extension. Both tests are now skipped on CRAN and wherever the extension cannot
be loaded, and the error message of `view_run_duckdb()` explains this case.

4. Checking in other settings found more problems, also fixed: UTF-8 files read in
blocks failed in non-UTF-8 locales (ISO8859-15 and C), a test needed 'rstudioapi'
without checking that it was installed, and one example sent a request to a
public server.

5. Three fixes in the FHIR client: updates and deletions without a valid resource
id are rejected, creations are not repeated after a 503, and text is never treated
as a URL to download when JSON is expected.

Some tests set `options(fhirviews.idioma = "es")` because they check the messages
in both languages, so a test log may contain Spanish text.

## Test environments

Maintainer-reported checks from the original corrective release comments:

* Local: Ubuntu Linux, R 4.5.2 (`R CMD check --as-cran`)
* Local container: R-devel (2026-12-22 r91143), clang 23 with libc++ and
  duckdb 2.0.1 without extensions (`R CMD check`, no manual or vignettes).
  It reproduces the two failures with 0.5.1; this version passes
* Local, also: without the packages in Suggests
  (`_R_CHECK_DEPENDS_ONLY_=true`) and in the C, ISO8859-15 and Spanish locales
* GitHub Actions: R release on Windows, macOS and Ubuntu; client/V8 on
  R 4.1 and R-devel; DuckDB engine with duckdb 1.5.5 and the current CRAN
  version; isolated HAPI integration on Ubuntu/R release

Additional independent checks on the same corrective package 0.6.0 source
(commit `364106e780db7719f5d8e84be09b21ceddd60be9`):

* GitHub Actions check on 2026-12-24:
  [run 51649719971](https://github.com/f-slg/fhirviews/actions/runs/51649719971).
  Ubuntu R 4.6.2, Windows R 4.6.2 UCRT, macOS Intel R 4.6.2 and Ubuntu
  R-devel (2026-12-22 r91143): Status OK (0 errors, 0 warnings, 0 notes).
  Ubuntu R 4.1.3: 0 errors, 0 warnings, 1 note because the suggested
  package 'duckdb' was unavailable.
* Independent local-container approximation of the relevant clang/libc++
  failure mechanism on 2026-12-26:
  [run 52002698442](https://github.com/f-slg/fhirviews/actions/runs/52002698442).
  Ubuntu 26.04.1 x86_64, R-devel (2026-12-25 r91158), clang 23.1.9,
  C++ package compiler configured with libc++, exact DuckDB 2.0.1
  binary from the R-hub libc++ repository (published archive SHA256
  verified, loaded library linked against libc++).
  The actual default installation refused `LOAD json`, without
  overriding extension safety settings. The corrective error message
  identified the disabled extensions and V8 fallback; the V8 projection
  succeeded. With `NOT_CRAN=true`, the two formerly failing test
  cases (test-mapeo-laboratorio.R:91 and test-piloto.R:52) skipped
  because the real DuckDB JSON capability was unavailable, rather
  than merely because they were on CRAN. The targeted suite recorded
  137 passing assertions and 3 capability skips.
* On that same isolated container, `R CMD build` followed by
  `R CMD check --as-cran --no-manual` (all Suggests required,
  `NOT_CRAN=false`) completed Status OK: 0 errors, 0 warnings,
  0 notes; testthat 1719 PASS, 27 SKIP, 0 FAIL/WARN; examples and
  vignette checks passed. Network disconnected before testing;
  remote incoming and remote system-clock checks disabled. The
  container is an approximation of the ABI issue, not the actual
  Fedora CRAN check host. Binary installation reported two internal
  metadata checksum discrepancies despite the archive SHA256 matching
  the published value; the binary installed and the runtime checks passed.
  No independent source rebuild of DuckDB was done.

## R CMD check results

Independent checks of the unchanged corrective source are summarized above.
The original maintainer-reported local check had:

0 errors | 0 warnings | 1 note

* Days since last update: this update fixes the ERROR described above.
  The same NOTE lists <https://orcid.org/0000-0001-5077-1522> with status 403;
  the address is valid and orcid.org rejects automated requests.

## Notes for the reviewers

* Bundled third-party code and data (listed in `inst/COPYRIGHTS`, with the
  copyright holders also in `Authors@R`):
  - `inst/js/fhirpath/`: the browser build of 'fhirpath.js' 5.2.2
    (<https://github.com/HL7/fhirpath.js>), unmodified, under a BSD-style
    license from the U.S. National Library of Medicine and Health Samurai.
    It bundles 'ucum-lhc' (NLM, BSD-style; includes the UCUM table under the
    UCUM license <https://ucum.org/license>), 'antlr4' (BSD-3), 'date-fns',
    'decimal.js', 'url-join', 'is-finite' (MIT) and 'is-integer' (ISC).
    It is evaluated with the 'V8' package. The unminified source code is
    available at <https://github.com/HL7/fhirpath.js> (tag 5.2.2), as
    stated in `inst/COPYRIGHTS`. The minified file contains 0x1A
    bytes inside the ANTLR parser tables, so it is read in binary mode.
  - `inst/sof-tests/`: the official SQL on FHIR conformance test suite
    (<https://github.com/FHIR/sql-on-fhir.js>, MIT), unmodified, used by
    `view_conformance()` and the package tests.

* New since 0.5.0, also listed in `inst/COPYRIGHTS` and `Authors@R`:
  - `inst/js/lossless-json/`: 'lossless-json' 4.3.3
    (<https://github.com/josdejong/lossless-json>, MIT), unmodified UMD
    build, used to keep decimal precision when reading and writing FHIR JSON.
  - `inst/schema/mapeo-r4.json`: metadata derived from the FHIR R4 4.0.1
    definitions published by HL7 (CC0), generated by
    `data-raw/mapeo_r4.py`.

* `fhir_rust_component()` lets users select an optional external
  executable that they compiled or downloaded themselves. The package never
  downloads, compiles or installs it, and never runs it unless the user
  passes it explicitly. Examples do not run it; the tests only use R's own
  `Rscript` as a stand-in executable, and tests of the real component run only
  when the `FHIRVIEWS_RUST_BIN` environment variable is set.
  Data are exchanged through files in a private temporary directory that is
  removed afterwards.

* Optional features use packages in Suggests, always checked with
  `rlang::check_installed()` or `requireNamespace()`: 'duckdb' (>= 1.5.5) and
  'DBI' (views as 'DuckDB' tables and the experimental 'DuckDB' SQL engine),
  'RSQLite' (tests of SQL to FHIR mappings),
  'jose' and 'openssl' (SMART on FHIR Backend Services, signing a JWT with
  the user's private key), 'httpuv' (interactive OAuth2 login),
  'rstudioapi' (addins), and 'dplyr' and 'dbplyr' (lazy 'DuckDB' results with
  `lazy = TRUE`). Tests and vignette chunks that need them are skipped
  when they are not installed.

* The 'DuckDB' engine needs the 'json' extension, which 'duckdb' downloads
  the first time it is used (`INSTALL json`). It is never downloaded during
  standard builds or `R CMD check`: the examples that use it run only interactively, the tests
  are skipped on CRAN and the vignette chunks are not evaluated when
  `_R_CHECK_PACKAGE_NAME_` is set. Vignette DuckDB chunks also require an
  explicit `FHIRVIEWS_VINETAS_DUCKDB=true` opt-in, including during builds.

* Authentication tokens are kept in memory only (on disk only if the user
  asks for it explicitly with `cache_disk = TRUE`, through 'httr2'), are never
  printed and are only sent to the URL of the connected FHIR server.

* Examples that need a FHIR server (the public test servers
  <https://hapi.fhir.org/baseR4> and, for the terminology functions `tx_*`,
  <https://tx.fhir.org/r4>) only run in interactive sessions and when the
  server responds (`@examplesIf interactive() && fhir_available(...)`, also
  enabled on the pkgdown site), so `R CMD check` never depends on a public
  server. Examples that write to a server only run interactively against a
  local server. Tests that use the network are skipped on CRAN; all client
  tests use mocked HTTP responses.

* The package does not write to the user's home directory: DuckDB
  connections created by `view_duckdb()` use `shared_home = FALSE`.

* Some texts of the example data in `inst/extdata` are in Spanish because they
  represent fictitious patients of Ecuador.
