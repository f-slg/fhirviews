# Evidence for fhirviews

[Back to the README](../README.md) · [Español](EVIDENCIA.md)

This document keeps the records that used to be in the README: frozen sources, SHA
checksums, pull requests, CI runs, historical measurements and pilot protocols. The
text was moved in full on 31 December 2026. It describes what was observed on each
date and has not been checked again here. GitHub artifacts expire. The data are
fictitious.

## Contents

- [Status and versions](#status-and-versions)
- [Release readiness and independent validation](#release-readiness-and-independent-validation)
  - [Corrective release: exact source, not a CRAN submission](#corrective-release-exact-source-not-a-cran-submission)
  - [Experimental R4 breadth: distinguish assembly, parsing and validation](#experimental-r4-breadth-distinguish-assembly-parsing-and-validation)
  - [Exact PR #49 versus strict descendant (26 December 2026)](#exact-pr-49-versus-strict-descendant-26-december-2026)
- [Companion packages and their boundaries](#companion-packages-and-their-boundaries)
- [Installing the tested candidates](#installing-the-tested-candidates)
- [Conformance and tests](#conformance-and-tests)
  - [SQL → FHIR validation against R4 profiles](#sql--fhir-validation-against-r4-profiles)
  - [SQL → FHIR with PostgreSQL and SQL Server](#sql--fhir-with-postgresql-and-sql-server)
  - [Candidate check sequence](#candidate-check-sequence)
- [Performance](#performance)
  - [Measuring the Rust API in 0.5.0.9002](#measuring-the-rust-api-in-0509002)
  - [Experimental Rust evaluation](#experimental-rust-evaluation)
  - [Earlier V8 and DuckDB measurements](#earlier-v8-and-duckdb-measurements)
  - [Comparison with fhircrackr](#comparison-with-fhircrackr)
- [Stabilising R4](#stabilising-r4)
- [Supported resources and next groups](#supported-resources-and-next-groups)
- [Remaining work and priorities](#remaining-work-and-priorities)
- [Pilot and local documentation](#pilot-and-local-documentation)
  - [Current R4 protocol](#current-r4-protocol)
  - [Previous participant kit: candidate 0.5.0](#previous-participant-kit-candidate-050)
  - [Advanced alternative: run the package's technical check](#advanced-alternative-run-the-packages-technical-check)
- [Version note that opened the README](#version-note-that-opened-the-readme)

## Status and versions

| Version or component | Status and use |
|---|---|
| **GitHub `0.6.0` corrective source (frozen; not submitted)** | [Exact source `364106e`](https://github.com/f-slg/fhirviews/tree/364106e780db7719f5d8e84be09b21ceddd60be9); English API, help and vignettes alongside Spanish aliases, locale-aware messages, corrective DuckDB-extension error and tests. The prepared source is distinct from CRAN publication. See [release evidence](#release-readiness-and-independent-validation). |
| **`0.5.1` (published CRAN)** | Spanish API (English aliases not exported). First version published on [CRAN](https://CRAN.R-project.org/package=fhirviews), on 23 December 2026. SQL → FHIR for seven R4 resources, variable reference collections and an API for an optional external Rust component; eight catalog views; the DuckDB engine requires duckdb >= 1.5.5. Version DOI: [10.5281/zenodo.25581998](https://doi.org/10.5281/zenodo.25581998). |
| **Experimental PR #49 / `0.6.0.9000` (planned 0.7.0)** | [Original PR #49](https://github.com/f-slg/fhirviews/pull/49) at [exact head `672ada20`](https://github.com/f-slg/fhirviews/tree/672ada20e29a878cd34ea05a5efcc4d6674c1f09), and separate [strict JSON integration candidate `8c5f480`](https://github.com/f-slg/fhirviews/tree/8c5f4805699398f66080965fe4de7cf87510d8de). 143 ordinary R4 row types have local assembly evidence; Binary, Bundle and Parameters have separate payload paths. Not present in 0.5.1 or 0.6.0. |
| **Pilot candidate `0.5.0.9003`** | Updated external R4 kit with the exact checked package, seven constructors and bilingual scope-based evaluation; seven-type scope requires the Specimen/DiagnosticReport task. Human evaluation remains pending. |
| **Archived `0.5.0.9000`** | Earlier source preserved in [Zenodo](https://doi.org/10.5281/zenodo.24238726). Its DOI identifies that specific archive. |
| **`0.5.0`** | [GitHub release](https://github.com/f-slg/fhirviews/releases/tag/v0.5.0), submitted to CRAN on 7 November 2026 and returned to fix the description formatting; superseded by 0.5.1. Does not include SQL → FHIR. |
| **Rust** | Optional CLI component selected by the user; R remains the default. Separate ZIPs for Linux x86_64, Windows x64 and macOS Intel/Apple Silicon, with SHA-256 and provenance. [Usage](../README.md#validation-with-the-optional-rust-component) · [Results and limits](#performance). |
| **Federation and R4/R6** | Planned work, currently unavailable. [Remaining work and priorities](#remaining-work-and-priorities). |

The priority is to close R4 with the installed candidate and an external pilot.
Project profiles require additional validation.
GitHub or Zenodo publication is independent of CRAN acceptance.

## Release readiness and independent validation

### Corrective release: exact source, not a CRAN submission

| Evidence | What it establishes | Boundary |
|---|---|---|
| [CRAN listing](https://CRAN.R-project.org/package=fhirviews) | Published 0.5.1 as of 26 December 2026. | The corrective 0.6.0 is prepared separately; CRAN acceptance is not established. |
| [Corrective R CMD checks, exact source](https://github.com/f-slg/fhirviews/actions/runs/51649719971) | Windows x86_64, macOS Intel, Linux release and R-devel Status OK; R 4.1.3 had one note for unavailable suggested DuckDB. | Does not establish actual CRAN Fedora results. |
| [LLVM 23/libc++ corrective check](https://github.com/f-slg/fhirviews/blob/7b452313483916339249a2710e33bc6680bd190a/docs/CRAN060-CLANG-LIBCXX-OBSERVED-52002698442.md) | With DuckDB 2.0.1, actual disabled JSON-extension default reproduced, error diagnostic and V8 fallback verified; 137 targeted assertions, 3 capability skips (including the two former failing cases). R-devel as-CRAN/no-manual: 1719 pass, 27 skip, zero errors/warnings/notes. | Ubuntu approximation of the critical ABI, **not Fedora CRAN infrastructure**. Remote incoming and clock checks disabled. |
| [Final five-source freeze and manifest](https://github.com/f-slg/fhircore/blob/qa/final-five-source-freeze-no-submission/docs/FINAL-FIVE-SOURCE-FREEZE.md) · [CI 52006642444](https://github.com/f-slg/fhircore/actions/runs/52006642444) | Exact 0.6.0 source tarball built and verified together with four companion packages, R4/R5 synthetic interoperability smoke tests, private no-egress execution and file/content integrity gates. | Source staging only; no release, CRAN upload, acceptance, full remote checks or production validation. |

> **Replaced on 31 December 2026.** Source `364106e` and its two files,
> described below, have the bug fixed in [#53](https://github.com/f-slg/fhirviews/pull/53). Do not submit
> them to CRAN. The current 0.6.0 source is `73ca3290824a80a9f3fc2d0278fc5cf0dfee1a7b`.

Earlier frozen source: `364106e780db7719f5d8e84be09b21ceddd60be9`. The
`fhirviews_0.6.0.tar.gz` prepared for CRAN is 2,040,943 bytes with SHA256
`54553c31792ca138c13a9587a8e513eeae0efee9236458c6e7cf7adcd3d6aeb6`.
A separate GitHub build of the same commit, used in the five-package check, is
2,040,560 bytes with SHA256
`1f70beba95470bdb3f9649100ebe5ab482f18effd631a884bc518f9de6d644d1`.
The [durable manifest](https://github.com/f-slg/fhircore/blob/qa/final-five-source-freeze-no-submission/docs/FINAL-FIVE-SOURCE-FREEZE.md) records that GitHub build, its source identities
and artifact retention; a GitHub artifact expires, and a new build may have a
different archive hash. Documentation edits to the default branch are **not**
a change to the frozen source commit or tarball. The CRAN corrective deadline
is before 14 January 2027; current CRAN release and eventual acceptance are
separate from staging. Final review of submission policy, manual and remote checks,
trademark permission and actual CRAN results remains distinct.

### Experimental R4 breadth: distinguish assembly, parsing and validation

Only on the explicitly pinned `0.6.0.9000` candidate (not 0.5.1 or 0.6.0):

| Gate | Observed evidence |
|---|---|
| Local construction | [Strict integrated QA](https://github.com/f-slg/fhirviews/blob/45141bc8b5ed767ef2a733266e22412bbbb681d1/docs/STRICT-INTEGRATION-OBSERVED-51995036500.md): 143 ordinary R4 row-resource declarations, 139 exact normalized examples representing 135 distinct types, 8 further synthetic domain-field fixtures. Binary/Bundle/Parameters tested separately; two abstract resource types excluded. |
| Strict input | 110 assertions at exact `8c5f480`, including opt-in bilingual `fhir_resources_strict()` / `fhir_recursos_estrictos()`, duplicate-member, NUL and malformed-input refusal, wire-lexeme preservation for unchanged supported payloads. Legacy generic parser remains unchanged. |
| HAPI offline independent base fixture check | [145/146](https://github.com/f-slg/fhirviews/blob/351a4e70b89be012c5177ff15c9860fc2d7b8292/docs/STRICT-HAPI-UNION-OBSERVED-51998782973.md) selected per-type fixtures accepted without error/fatal, Parameters operation wrapper retained one error. 412 warning issues across 144 fixtures. No clinical or terminology/profile-completeness claim. |
| Official HL7 Validator independent diagnostic check | [59/146](https://github.com/f-slg/fhircore/blob/d05d96dac2b83f350d8f138b1a23ec57ac0c0cb1/docs/OFFICIAL-VALIDATOR-R4-ALL-146.md) same selected per-type payloads had zero error/fatal; 87 had errors (485 error and 526 warning issues overall). Offline unresolved references, terminology, extensions and example-policy diagnostics preserved. Parameters wrapper static validation is not HAPI operation execution. |

The stricter independent Validator result and HAPI result are different
methodologies; neither is a clinical certification, and neither resolves the
other's failures. Local construction evidence is not full base or national
implementation-guide validation. No claim that every field combination, FHIR
release or terminology is supported.

### Exact PR #49 versus strict descendant (26 December 2026)

[CI 52025738599, two installed lanes](https://github.com/f-slg/fhirstack/blob/07004f543eaa2601f9a9c5d40a511cc436b20b32/benchmarks/PR49-HEAD-STRICT-COMPARE-OBSERVED.md) compares the actual open draft head `672ada20e29a878cd34ea05a5efcc4d6674c1f09` against its separate strict descendant `8c5f4805699398f66080965fe4de7cf87510d8de`. Both report **0.6.0.9000**; 0.7.0 is planned, not their declared version or a release. The descendant has four additional commits for strict JSON, documentation and QA, without changes to mapping core. Of these two commits, only 8c5f exports the strict JSON reader. Reviewing the actual head is not equivalent to adopting the strict integration candidate; current exact stack pin handshake refuses 672ada for strict integration.

| Additional reproducible gate | Observed result |
|---|---|
| Both installed R lanes | 143 ordinary types, 139 exact normalized upstream examples (135 distinct types) plus 8 synthetic gap fixtures = 147 records covering all 143 ordinary types. 19 upstream verified / 124 general; 3 special payloads and 2 abstract types handled separately. Not full profile tests. |
| [Strict wire / SQLite ETL, CI 52026692069](https://github.com/f-slg/fhirstack/blob/6f762fa297a314dd4c7980f1db2128401cf86b5e/benchmarks/R4-STRICT-ETL-OBSERVED.md) | Exact 8c5f only: 147 strict wires parsed, 143 per-type SQLite managed transactions, 147 projected rows, unchanged replay, exact type/id/version and digest checks. Malformed UTF-8, duplicate keys and incorrect engine SHA rejected without replacement of prior state. No global cross-table transaction, real data, or database-general guarantee. |
| [Independent actual gap/priority replay, CI 52026585999](https://github.com/f-slg/fhircore/blob/f596be16c7dbefd27a98e021f5aef8b4c508281e/docs/OFFICIAL-VALIDATOR-R4-STRICT-GAPS.md) | Official Validator 7.0.11, R4. 7/8 synthetic gaps zero error/fatal; DeviceUseStatement: 2 missing references. Encounter, Immunization and Condition together still have 21 errors (20 references, 1 terminology). All 11 wire hashes and severity counts match the prior inventory; raw outcome hashes differ. No error downgraded. |
| [Six-project canonical development regression, CI 52031657764](https://github.com/f-slg/fhirstack/blob/73822a6be6e7a4b105c7e419ef3f144c3c7cb3c9/benchmarks/SIX-PROJECT-FHIRCDM-CONSOLIDATION-OBSERVED.md) | Tested strict 8c5f and exact companion revisions with renamed fhircdm, two independent lanes including six synthetic OMOP table previews and an optional PCORnet DEMOGRAPHIC projection. Not the stable five-source freeze and not a release. |

PR #49 and [earlier proposal #39](https://github.com/f-slg/fhirviews/pull/39) remain drafts. Do not merge or promote until corrective-source and release gates are resolved. No deployed FHIR server, national profile, complete terminology, all possible R4 field combinations, or native R5/R6 construction in released fhirviews is established by these results.

## Companion packages and their boundaries

The seven R packages are installed separately. The historical source
freeze covers five of them. Only fhirviews is available from CRAN.

| Repository | Responsibility |
|---|---|
| [fhircore](https://github.com/f-slg/fhircore) | Exact-version metadata, scoped identity/reference, provenance and structural capability contracts. |
| [fhirbuild](https://github.com/f-slg/fhirbuild) | Explicit mappings and experimental source-format/cross-version construction; not automatic universal conversion. |
| **fhirviews** | Client, FHIRPath, SQL-on-FHIR analytics, and explicit R4 table-to-resource mapping. Not a FHIR server. |
| [fhiretl](https://github.com/f-slg/fhiretl) | Bounded extraction, checkpointed/reconciled ETL and tested source adapters. Planned drivers are not working connections. |
| [fhirsafe](https://github.com/f-slg/fhirsafe) | Pseudonymizes a defined subset of R4 resources and measures risk in tables. Review remaining identifying information before sharing data. |
| [fhirstack](https://github.com/f-slg/fhirstack) | Explicit compatibility/version gates, synthetic integration and diagnostics. |
| [fhircdm](https://github.com/f-slg/fhircdm) | Independent experimental CDM-oriented package; OMOP CDM 5.4 is its first bounded synthetic adapter (three tables on main), outside the five-source freeze and not a validated research CDM. Separate tested development branches add six OMOP shapes and a bounded PCORnet DEMOGRAPHIC preview; see [six-project evidence](https://github.com/f-slg/fhirstack/blob/73822a6be6e7a4b105c7e419ef3f144c3c7cb3c9/benchmarks/SIX-PROJECT-FHIRCDM-CONSOLIDATION-OBSERVED.md). |

```mermaid
flowchart LR
    Input["Approved data source"] --> ETL["fhiretl"]
    ETL --> Build["fhirbuild"]
    Build --> Payload["FHIR resources"]
    Payload --> Views["fhirviews"]
    Views --> Table["R tables / SQL analytics"]
    Core["fhircore: contracts"] -.-> ETL
    Core -.-> Build
    Stack["fhirstack: tested pins"] -.-> Core
    Stack -.-> Views
    Payload -. "synthetic experiment" .-> OMOP["fhircdm: synthetic OMOP preview"]
```

Exact source package combinations and model versions are recorded in the
[final freeze manifest](https://github.com/f-slg/fhircore/blob/qa/final-five-source-freeze-no-submission/docs/FINAL-FIVE-SOURCE-FREEZE.md). The R5 structural smoke test uses
the companion ETL/core model path, **not native R5 support in the released
fhirviews reader or constructor**. For research or institutional workflows,
keep source/version identity and terminology provenance, validate against the
required implementation guide and test locally before any use of real data.

## Installing the tested candidates

Check the installed version with `packageVersion("fhirviews")`. CRAN 0.5.1
uses Spanish names; see the stable example below. In a separate R library,
an evaluator can optionally install the exact GitHub corrective source:

```r
install.packages("pak")  # once
# Optional: prepared English + Spanish API, NOT a CRAN release
pak::pak("f-slg/fhirviews@73ca3290824a80a9f3fc2d0278fc5cf0dfee1a7b")
packageVersion("fhirviews") # 0.6.0
```

For explicitly experimental local tests only, the distinct strict-integrated
development candidate can be pinned instead:

```r
# Optional; not the stable or corrective source
pak::pak("f-slg/fhirviews@8c5f4805699398f66080965fe4de7cf87510d8de")
```

Choose one version in an isolated library. Retain `sessionInfo()`, source
commit and the data/view identities. If you have a verified staged tarball,
see the [local installation](#pilot-and-local-documentation) instructions and
[freeze manifest](https://github.com/f-slg/fhircore/blob/qa/final-five-source-freeze-no-submission/docs/FINAL-FIVE-SOURCE-FREEZE.md) for hashes. Do not confuse GitHub installation
with CRAN publication.

## Conformance and tests

The package includes the
[official SQL on FHIR test suite](https://github.com/FHIR/sql-on-fhir.js/tree/main/tests).
Both engines pass **144/144 tests of the included suite**:

| Engine | Shareable | Experimental | Total |
|---|---:|---:|---:|
| V8 / fhirpath.js | 133/133 | 11/11 | 144/144 |
| DuckDB / native SQL | 133/133 | 11/11 | 144/144 |

The four experimental boundary cases now retain the precision of `1.0` and
complete missing DateTime offsets (`+14:00` for the low boundary, `-12:00`
for the high boundary), preserving explicit offsets. The runner preserves
the original numeric literals without changing expected outputs. V8 uses a
portable JSON reader; DuckDB matches raw numeric tokens to `json_tree()` paths.
Conformance refers to that suite and does not certify a clinical system.

```r
view_conformance()                   # V8 engine
view_conformance(engine = "duckdb")   # requires DuckDB and its json extension
view_conformance(download = TRUE)  # compare with the current GitHub suite
view_conformance(report = "sof-test-results.json") # public matrix report format
```

144/144 does not imply support for every FHIRPath expression in SQL. Decimal
boundaries in DuckDB support unsigned literals or static resource paths with
explicit indices, scales from -18 to 8, and numbers representable in
`DECIMAL(38,18)`. Negative scales represent positive exponents. The optional
precision argument and scale inference after operations, filters or iterations
are unsupported and produce explicit errors. For Parquet or previously
normalized tables, only their current JSON representation is available; an
earlier lost scale cannot be reconstructed. Views without decimal boundaries
do not incur the token and path extraction cost.

CI checks the package on Windows, macOS Intel and Linux, plus R-devel and R 4.1.
macOS uses `macos-26-intel` by default; this matrix does not validate Apple
Silicon. The workflow can be run manually, choosing between macOS 26 Intel and
macOS 15 Intel, to retry availability problems. The selector does not guarantee
provider capacity: macOS remains a required check. On R 4.1 and R-devel, the
client and V8 are checked. The three systems on R release include DuckDB and its
SQL tests.

The Bulk Data privacy test uses a complete fictitious credential and a folder
containing `abc`: it requires the path to be shown and the token to remain
hidden, without mistaking path text for an exposed credential. It also checks
the exact download authorization header.

HTTP tests use mocked responses. The write integration is enabled
separately against **your own test server**:

```sh
FHIRVIEWS_SERVIDOR_ESCRITURA=http://localhost:8080/fhir \
FHIRVIEWS_SOLO_SERVIDOR_PROPIO=true NOT_CRAN=true \
  Rscript -e 'testthat::test_local(filter = "^servidor$")'
```

That server must allow writes; some tests require terminology and Bulk Data. The
suite skips operations the server does not support. See
[`tests/testthat/test-servidor.R`](https://github.com/f-slg/fhirviews/blob/main/tests/testthat/test-servidor.R) to set up an
isolated HAPI server.

To run the full integration reproducibly from the repository, with Docker or
Podman and the test dependencies installed (in addition to the package's
required dependencies: `pkgload`, `testthat`, `DBI` and `duckdb`):

```sh
bash data-raw/probar-hapi.sh
```

The script uses an image pinned by digest, opens a random port on localhost only
and removes its own container when it finishes, even if the tests fail. It
prints the folder that keeps the logs, the JSON and CSV summary, the skips and
the R environment. The run requires writes, transactions, basic terminology and
Bulk Data and the SQL → FHIR → server → table round trip; an unexpected skip
makes the test fail. The inline ValueSet variant
that HAPI does not support is recorded separately. The **Integracion HAPI**
workflow runs this same script and keeps the results for 14 days. On its first
run it may download the image and DuckDB's JSON extension.

### SQL → FHIR validation against R4 profiles

The required `SQL a FHIR, perfiles R4, referencias y retorno a tablas` group
uses a fictional Patient and two Observations from parameterized DuckDB queries:

1. Builds and writes the resources, preserving the decimal `72.00`.
2. Calls `$validate` with the explicit base profiles
   `http://hl7.org/fhir/StructureDefinition/Patient` and
   `http://hl7.org/fhir/StructureDefinition/Observation`.
3. Persists the test resources and checks that `Observation.subject.reference`
   points to the created Patient.
4. Supplies an invalid `gender` and requires the validator to report an error.
5. Reads with `fhir_read(..., como_recursos = TRUE)` and compares values,
   references and decimal boundaries in V8 and native SQL.
6. Deletes the test resources; the script also removes its own container.

The summary records failures, errors, warnings, assertions and skip reasons.
Acceptance fails if this required group is missing. This covers **base R4
profiles**; clinical or national profiles need explicit checks against their
canonical URLs.

**Local R4 milestone run:** integration passed with digest-pinned HAPI 8.12.0-2,
**130 assertions** and no failures, errors or warnings: the 16 original
SQL → FHIR checks, 20 Encounter/Condition checks, 38 Immunization checks and
10 new candidate checks. The two expected skips (public-server reads and
inline ValueSet validation) were recorded, and the container was removed.
The [0.5.0.9000 integration evidence](https://github.com/f-slg/fhirviews/blob/main/data-raw/validacion-0.5.0.9000/cierre-r4/hapi/resumen.json)
records each group, with logs and the R environment alongside it. The
[previous 120-assertion run](https://github.com/f-slg/fhirviews/blob/main/data-raw/validacion-0.5.0.9000/immunization-hapi/resumen.json)
is retained as historical evidence. Both use fictional data.

The required `Encounter y Condition desde SQL, perfiles R4 y referencias`
group builds Patient → Encounter → Condition from bound DuckDB queries.
It validates explicit base profiles, persists and reads the three resources,
and checks references and V8/DuckDB tables. Negative controls require HAPI
to reject invalid Encounter status and Condition clinical codes, and an
incorrect reference target with explicit `Reference.type`. This server did
not reject the wrong literal reference when `Reference.type` was absent:
examples therefore declare it, and the mapper also checks identifiable
types in literal references.

The required `Immunization desde SQL, perfil R4, dosis y referencias` group
adds two fictional events with dateTime/string occurrence, integer/text dose
number and a `0.50` quantity. It checks profiles, persisted Patient/Encounter
references, scale-preserving reads, V8/DuckDB tables and the catalog view.
Negative controls require the server to reject invalid status, an incorrect
explicit patient type, a SimpleQuantity comparator and an education entry
violating imm-1. Acceptance fails if this group is skipped.

### SQL → FHIR with PostgreSQL and SQL Server

In addition to local DuckDB and SQLite tests,
`data-raw/probar-sql-dbi.sh` runs queries against **two real, isolated
databases**. It creates its own PostgreSQL and SQL Server Developer containers,
pinned by digest in `data-raw/postgres-image.txt` and
`data-raw/sqlserver-image.txt`, and removes them on exit. Random ports are
bound to localhost and random, single-use credentials are excluded from
reports. All data is fictional.

Requirements: Docker or Podman, `openssl`, the R packages below and a
**Microsoft ODBC Driver 18 for SQL Server** available to `odbc`.
`RPostgres` needs PostgreSQL libraries; `odbc` needs unixODBC. Running the
script starts SQL Server with `ACCEPT_EULA=Y` and the Developer edition for
development and testing under Microsoft's image terms.

```r
install.packages(c("DBI", "RPostgres", "odbc", "duckdb", "pkgload", "testthat"))
```

```sh
# Run from the repository root; the output directory must be new.
FHIRVIEWS_CONTENEDOR=podman bash data-raw/probar-sql-dbi.sh /tmp/fhirviews-sql-dbi
# FHIRVIEWS_CONTENEDOR=docker is also supported.
```

`FHIRVIEWS_ODBC_DRIVER` can specify another registered driver name or an
absolute library path; the default is `ODBC Driver 18 for SQL Server`.
`FHIRVIEWS_SQL_ESPERA` sets the connection wait in seconds, defaulting to 120.
The test ODBC connection uses encryption and trusts the local container's
certificate; this setting belongs to the isolated test environment.

Each database must pass five required groups:

1. Native `Date` values, booleans, accented text and BIGINT keys above `2^53`,
   read as text without rounding.
2. Patient construction with names, birth date, active status and omitted
   SQL `NULL` values.
3. Bound parameters (`$1` for RPostgres; `?` for ODBC), zero rows, text
   containing SQL characters, and rejected duplicate IDs or invalid codes.
4. Observation construction with patient references, UTC timestamps and a
   `DECIMAL(12,2)` read as text to preserve `72.00`. SQL Server explicitly
   converts `DATETIMEOFFSET` to UTC and `DATETIME2` before reading it as
   `POSIXct`.
5. NDJSON writing and reading and comparison of values and decimal boundaries
   when projecting the resources to tables with V8 and DuckDB.

Queries and casts are specific to each database; `fhir_from_sql()` runs
them through DBI. Base R4 profile validation is covered separately by the
HAPI integration described above.

**Local result on 14 November 2026:** 72 passing assertions with no failures,
errors, warnings or skips. Tested PostgreSQL 17.12 with RPostgres 1.4.10 and
SQL Server 2022 CU27 (16.0.4295.3) with `odbc` 1.7.2 and Microsoft ODBC
18.6.1.1. Both containers were removed. The
[DBI evidence](https://github.com/f-slg/fhirviews/blob/main/data-raw/validacion-0.5.0.9000/sql-dbi/resumen.json)
records versions and each group's results; fictional output resources,
logs and the R environment are kept alongside it. Executable queries are
in the repository script.

The **Integracion SQL DBI** workflow runs the same procedure and retains its
results for 14 days. All ten groups are required; any failure, warning or
skip fails acceptance. Check the CI results for the commit being published
to confirm its R coverage on Windows, macOS and Linux as well.

### Candidate check sequence

The R-CMD-check matrix first tests the package and then installs the built
source archive in a new library. Acceptance runs in a separate R process and
checks the load path, the help, the vignettes and the report for the requested
profile. Both profiles require the five R4 types; the complete profile adds
parameterised SQL, V8/DuckDB comparison and transactional recovery.

```mermaid
flowchart TD
    A["Commit on GitHub"] --> B["R CMD build with vignettes"]
    B --> C["R CMD check and package tests"]
    C --> D["Install the same tar.gz in a new library"]
    D --> E["Separate R process: check package and documentation"]
    E --> F["Five R4 types and basic or complete profile"]
    F --> G{"Technical result"}
    G -->|"No errors or warnings"| H["Approved for that profile"]
    G -->|"Warnings"| I["Needs review, non-zero exit"]
    G -->|"Error"| J["Not approved, non-zero exit"]
    A --> K["HAPI workflow: isolated integration"]
    A --> L["PostgreSQL and SQL Server integration"]
    A --> P["Local pkgdown; Pages on main"]
    H --> T["Review all checks for the same commit"]
    K --> T
    L --> T
    P --> T
    T --> M["External pilot with the R4 protocol"]
    M --> N["Address findings and select a stable version"]
```

Acceptance reports are stored as `piloto-*` artifacts for 14 days. Approval of
a basic profile does not evaluate recovery with DuckDB; that check is recorded
as `no_evaluado` (not evaluated). The workflows verify the declared scope, and
their result should be checked for the specific commit being delivered.

## Performance

### Measuring the Rust API in 0.5.0.9002

The [verification report](https://github.com/f-slg/fhirviews/tree/main/data-raw/validacion-0.5.0.9002)
uses the package installed with R bytecode from commit `8d6a122`, Ubuntu
26.04.1, Intel i7-10750H, R 4.5.2 and Rust 1.75.0. It compares the seven
fictitious mappings in `tests/testthat/helper-constructor-r4.R`: **126 samples**,
300 and 3,000 rows, three repetitions and randomized order. Every call
produced exactly the same JSON as the R path.

The measurement used the locally compiled GNU Linux executable. Distribution
ZIPs have separate functional tests; these timings do not measure the musl,
Windows or macOS executables.

Medians for **3,000 rows**, in seconds:

| Resource | R (s) | R with plan (s) | Rust component (s) | R / Rust |
|---|---:|---:|---:|---:|
| Condition | 6.983 | 6.703 | 2.307 | 3.03× |
| DiagnosticReport | 19.695 | 15.755 | 6.352 | 3.10× |
| Encounter | 8.666 | 5.500 | 2.642 | 3.28× |
| Immunization | 9.317 | 5.837 | 3.116 | 2.99× |
| Observation | 10.098 | 6.043 | 2.986 | 3.38× |
| Patient | 3.362 | 1.855 | 1.538 | 2.19× |
| Specimen | 9.564 | 6.382 | 3.447 | 2.77× |

For these maps and this machine, the component was **2.19–3.38 times** faster
than public R and **1.21–2.91 times** faster than the experimental prepared R
plan. The mappings have different structures; these numbers do not compare
resource complexity or establish that R optimization has been exhausted.

**Small batches can favor R.** For 300 Patient rows, R took 0.341 s, prepared
R 0.166 s and the component 0.437 s. Prepared R also outperformed Rust on some
other 300-row batches. Selection is therefore explicit and R remains the
default; no automatic activation threshold has been validated for other loads.

Experimental R plan preparation took 0.692 s, and the component's first call
with three Patient resources took 0.437 s; these are recorded separately.
Per-batch times include executable checks, startup, temporary-file transport
and plan parsing. Compilation, installation, input/map creation, result
comparison and prior GC are excluded. Individual samples are retained and
show variation; three repetitions do not constitute a general performance
study. This measurement does not cover memory, performance on other systems,
clinical profiles, SQL on FHIR queries or Helios.

The checked source archive passed `R CMD check --as-cran --no-manual` with
**0 errors, 0 warnings and 1 note for the development version numbering**.
All ten code CI checks passed: five R configurations, the Rust component on
three platforms, HAPI and SQL DBI. Each platform ran 286 targeted checks and
the 587 laboratory checks; the Rust core has 12 native tests. Results and
SHA-256 hashes are retained with the [measurement script](https://github.com/f-slg/fhirviews/blob/main/data-raw/medir-componente-rust.R).

<details>
<summary>Historical Rust laboratory for 0.5.0.9000</summary>

### Experimental Rust evaluation

The public constructor uses R by default; from 0.5.0.9002 it can select the
CLI component described above. The [Rust laboratory](https://github.com/f-slg/fhirviews/tree/main/data-raw/experimento-rust)
is outside the installed package. Its baseline measurements use **0.5.0.9000**,
Ubuntu 26.04.1, R 4.5.2, Rust 1.75.0 and Intel i7-10750H; they predate 0.5.0.9001.
Medians for 3,000 rows, three repeats per method:

| Resource | Current R (s) | R with plan (s) | R + Rust (s) | Current R / Rust |
|---|---:|---:|---:|---:|
| Patient | 6.031 | 3.444 | 2.856 | 2.11× |
| Encounter | 12.231 | 7.988 | 2.748 | 4.45× |
| Condition | 13.753 | 8.888 | 3.153 | 4.36× |
| Observation | 10.904 | 5.891 | 2.553 | 4.27× |
| Immunization | 11.799 | 7.173 | 3.052 | 3.87× |

The 90 timing samples compare exact JSON for every batch and include Rust
startup, plan parsing and temporary-file transport. Shared setup is 0.52 s.
Against the R plan, Rust was 1.21–2.91 times faster on this machine.
In one separate 3,000-Immunization run, sampled summed RSS was 170.2 MiB
(current R), 184.1 MiB (R plan) and 192.6 MiB (Rust); shared pages can be counted
twice. These Linux measurements do not establish memory savings.

Seven Rust tests and 587 differential checks passed on Windows, macOS and
Linux. CI also checks parity against later development versions. The
0.5.0.9002 CLI API retains complete R diagnostics and explicit fallback;
native linking, its ABI/toolchain and distribution inside the R package
would require additional work.
See [results, hashes and reproduction](https://github.com/f-slg/fhirviews/blob/main/data-raw/experimento-rust/README.md).

</details>

<details>
<summary>Historical engine benchmarks and fhircrackr comparison</summary>

### Earlier V8 and DuckDB measurements

The measurements below predate the precision changes in 0.5.0.9000 and have
not been repeated with this development version.

The following measurement compares both engines with synthetic patients and a
view that includes `where`, four columns and `forEach` over `name`.

<img src="../man/figures/README-rendimiento.png" width="90%" alt="Measured times to turn NDJSON into tables: V8 and DuckDB compared by number of patients" />

| Patients | Rows | V8 engine | DuckDB engine | Times faster |
|---:|---:|---:|---:|---:|
| 10,000 | 17,824 | 2.3 s | 0.22 s | 11 |
| 50,000 | 89,128 | 11.0 s | 0.92 s | 12 |
| 100,000 | 178,062 | 23.2 s | 1.18 s | 20 |
| 250,000 | 444,912 | 58.9 s | 1.56 s | 38 |
| 1,000,000 | 1,780,958 | — | 5.8 s | — |

End-to-end time, from the NDJSON file to the `data.frame`, with synthetic
patients and a view with `where`, four columns and `forEach` over `name`
(`data-raw/motor-duckdb.R`; Linux, 8 cores, R 4.5.2, duckdb 1.5.6).

These are results for that machine and that view, not a performance guarantee.
Collection expansion, result size, disk and memory can change the behaviour.
The reproducible script is in
[`data-raw/motor-duckdb.R`](https://github.com/f-slg/fhirviews/blob/main/data-raw/motor-duckdb.R).

### Comparison with fhircrackr

[fhircrackr](https://CRAN.R-project.org/package=fhircrackr) is a
CRAN package for flattening FHIR resources in R. It describes columns with
XPath over XML Bundles and expands collections with `fhir_melt()`. The
comparison produces **the same table** with both packages: a date filter, four
columns per patient and one row per name. Before timing, the script checks that
the three results are identical.

| Patients | Rows | fhircrackr 2.4.0 · 1 core | fhircrackr 2.4.0 · 8 cores | fhirviews · V8 | fhirviews · DuckDB |
|---:|---:|---:|---:|---:|---:|
| 1,000 | 1,752 | 0.56 s | 0.35 s | 0.16 s | 0.10 s |
| 10,000 | 17,824 | 4.4 s | 1.6 s | 1.3 s | 0.18 s |
| 50,000 | 89,180 | 25.1 s | 6.9 s | 7.2 s | 0.60 s |
| 100,000 | 178,316 | 48.5 s | 15.8 s | 15.4 s | 1.11 s |

End-to-end time, from the files to the `data.frame`, median of three runs. Each
package reads its natural format: NDJSON in fhirviews and XML Bundles of 500
resources in fhircrackr. With the data already in memory, transformation only,
the V8 engine is 4 to 5 times faster than `fhir_crack()` + `fhir_melt()`.

How to read these numbers:

- The V8 engine uses a single core. Compared with fhircrackr on one core it is
  about **3 times faster**; with `ncores = 8`, fhircrackr reaches times similar
  to V8. DuckDB uses all available cores, so its advantage combines the engine
  with parallelism.
- A single, simple synthetic resource type (`Patient`) was used, on a single
  machine (Linux, 12 cores, R 4.5.2, duckdb 2.0.0). With more deeply nested
  resources the result may differ.
- In fhirviews the extraction is a standard, portable `ViewDefinition`. In
  fhircrackr, the date filter and the numbering of names are done in R after
  `fhir_crack()`, because XPath 1.0 cannot compare dates.

The reproducible script is
[`data-raw/benchmark-fhircrackr.R`](https://github.com/f-slg/fhirviews/blob/main/data-raw/benchmark-fhircrackr.R), and the
results are in [`data-raw/benchmark-fhircrackr.csv`](https://github.com/f-slg/fhirviews/blob/main/data-raw/benchmark-fhircrackr.csv)
(one core) and
[`data-raw/benchmark-fhircrackr-ncores8.csv`](https://github.com/f-slg/fhirviews/blob/main/data-raw/benchmark-fhircrackr-ncores8.csv)
(eight cores).

#### A more nested resource: Observation

The same comparison with 100,000 more complex `Observation` resources: two
codings per resource that must be filtered by system, choice elements
(`effective[x]`, `value[x]`), the patient reference and one row per blood
pressure component (`forEachOrNull`).

| Observations | Rows | fhircrackr · 1 core | fhircrackr · 8 cores | fhirviews · V8 | fhirviews · DuckDB |
|---:|---:|---:|---:|---:|---:|
| 1,000 | 1,274 | 0.44 s | 0.32 s | 0.18 s | 0.07 s |
| 10,000 | 12,639 | 4.1 s | 1.6 s | 1.6 s | 0.18 s |
| 50,000 | 63,059 | 20.8 s | 7.2 s | 8.4 s | 0.72 s |
| 100,000 | 125,578 | 44.0 s | out of memory | 17.6 s | 1.42 s |

The result holds on one core: V8 is about 2.5 times faster than fhircrackr.
With eight cores, fhircrackr matches V8 or is slightly faster, but each parallel
process copies the data: with 100,000 observations the eight processes exceeded
the machine's 14 GB of memory and the system stopped them. V8 and DuckDB handled
that size without problems.

Script: [`data-raw/benchmark-fhircrackr-observation.R`](https://github.com/f-slg/fhirviews/blob/main/data-raw/benchmark-fhircrackr-observation.R).

</details>

## Stabilising R4

The current priority is to consolidate **FHIR R4 4.0.1** before federation or
R4/R6 conversion. The updated pilot candidate is `0.5.0.9003`. The kit's historical acceptance control covers six fictitious
resources across five types; a separate full-level task, required under seven-type scope, runs
the Specimen and DiagnosticReport laboratory example. Verifying a candidate
does not publish a release, change its version or issue a DOI.

| Component | Scope of the R4 milestone |
|---|---|
| Client and V8 views | R4 resources and operations supported by the connected server. |
| Construction from tables or DBI | Seven types: Patient, Observation, Encounter, Condition, Immunization, Specimen and DiagnosticReport; one row per resource, explicit mappings. |
| Local validation | Types, cardinalities, choices, dates, Reference targets and enumerable required bindings. Code permits only single internal spaces; URI, URL and canonical reject whitespace, including Unicode separators, following the [R4 primitive rules](https://hl7.org/fhir/R4/datatypes.html#primitive). Values are rejected rather than altered. |
| Profiles and terminology | HAPI checks base profiles; project profiles, invariants and external terminology require the agreed environment. |
| DuckDB engine | Remains experimental, with the documented FHIRPath subset and comparison against V8. |
| Rust component | Optional external CLI, with explicit R fallback. Executable distribution and native linking remain separate from the R package. |
| Additional resources and versions | Medication and actor constructors, server federation and R4/R6 conversion remain pending. No multiversion API is enabled. |

Both acceptance profiles of the pilot require `r4_cinco_recursos`: six fictitious resources
of five types, including two Immunization records. It checks references,
false booleans, missing optional objects, date and dose choices, JSON/NDJSON
round trips and the five V8 views. Decimal literals `72.00` and `0.50` retain
their lower boundaries `71.995` and `0.495`. Five invalid cases must be rejected:
missing required subject, duplicate ids, invalid status, missing patient and a
prohibited SimpleQuantity comparator.

The complete profile builds through parameterised DBI/DuckDB queries and checks
all five views with the SQL engine. A mandatory HAPI group validates the exact
six JSON resources against their base profiles and rejects an altered Patient.
The separate R09/F09 task, required for seven-type scope and excluded with a reason for core scope, runs the installed laboratory example for
Patient, Specimen, two Observations and DiagnosticReport, including variable
result references and V8/DuckDB comparison.
PostgreSQL and SQL Server integration continues to check native database types.

An external participant must install the exact tested candidate, interpret the
results, change a view, compare it with NDJSON and repeat the agreed tasks.
[`PILOTO-R4.md`](https://github.com/f-slg/fhirviews/blob/main/data-raw/piloto-r4-v2/PILOTO-R4.en.md), included in the updated kit, provides
the protocol in English, with matching Spanish materials. Automated reports retain
`validacion_usuario_externo = pendiente`; the local trial marks profile
validation as unevaluated, with HAPI evidence recorded separately.

After addressing the pilot findings, select the stable version and artifact.
The earlier 0.5.0.9000 archive has a verified DOI and author ORCID;
the 0.5.0.9003 candidate has separate citation metadata. Later work will address
federation between R4 servers, followed by resource-specific R4/R6 adapters
and export. Rust has an optional CLI interface and separately built and
consumer-tested platform ZIPs. Native integration within the R package
remains separate work. Historical timings belong to their frozen laboratory
commit; the current public API has its own measurement report.

## Supported resources and next groups

> **Historical text.** It describes the scope of 0.5.1 and 0.6.0, with seven types.
> In 0.6.0.9000, `fhir_mapping()` accepts 143 types, including those listed here as
> pending. See `fhir_mapping_resources()`.

The reader and view engine already work with other FHIR resource types.
Construction from SQL or tables supports **Patient, Observation, Encounter,
Condition, Immunization, Specimen and DiagnosticReport**. Further resources are added in verified groups.

| Status | Resources | Workflow |
|---|---|---|
| Supported | `Patient`, `Observation` | Patients and results with preserved decimal scale. |
| Supported | `Encounter`, `Condition` | Patient → encounter → diagnosis, with references between them. |
| Supported | `Immunization` | Patient → vaccination event, with an explicit vaccine, status and date. |
| Supported from 0.5.0.9002 | `Specimen`, `DiagnosticReport` | Specimen → observations → report, with variable reference collections. |
| Pending | `MedicationRequest`, `MedicationDispense` | Prescribing and dispensing, with explicit medication and dosage data. |
| Pending, as needed | `Organization`, `Practitioner` | Institutions and professionals referenced by these resources. |

This order prioritizes surveillance and can be adapted to the data source.
The path, type, cardinality and choice-field engine already uses canonical
**FHIR R4 4.0.1** snapshots. Adding a resource requires:

1. Extending the explicit list in `data-raw/mapeo_r4.py`, retaining dependent
   types, schema provenance, bindings and Reference targets.
2. Reviewing which required bindings can be fully enumerated; external
   terminology and project profiles need server validation.
3. Testing required fields and choices. Immunization, for example, requires
   status, vaccineCode, patient and one occurrence[x] variant.
4. Designing object collections. Primitive lists and `[].reference` are
   supported; other objects such as `dosageInstruction` need explicit
   indices and rules relating their columns.
5. Requiring valid and invalid cases and a reproducible SQL → FHIR →
   base-profile $validate → persist and read → V8/DuckDB table round trip.
   Add project profiles by canonical URL when available, and update examples
   and documentation for each group.

Pending resources remain unavailable to `fhir_mapping()`. References can point
to valid R4 types already present on the server, such as Practitioner, even
when this module does not yet construct them.

## Remaining work and priorities

Automated tests, the Zenodo archive and the Rust laboratory have recorded
evidence. The following work remains:

| Priority | Task | Completion criterion |
|---|---|---|
| 1 | **External R4 pilot** | An independent participant installs the identified candidate, repeats the tasks and records understanding, assistance and findings using the [R4 protocol](https://github.com/f-slg/fhirviews/blob/main/data-raw/piloto-r4-v2/PILOTO-R4.en.md). CI does not replace this assessment. |
| 2 | **Stable R4 delivery** | Address findings, select the version and artifact, check that exact archive and verify its citation. CRAN publication follows its own process. |
| 3 | **Further Rust evaluation** | The API, R fallback and ZIPs for four platforms have separate tests. Evaluate other loads, machines and memory. Existing API timings used the GNU Linux executable and do not measure the new ZIPs. Native linking within the R package would require separate ABI, toolchain, vendoring and licence work. |
| 4 | **More verified R4 constructors** | 143 types can be built and 19 are verified with SQL examples and base profiles. Others move to that level as needed, with a SQL → FHIR → profiles → tables round trip. |
| 5 | **Federation across R4 servers** | Preserve origin and provenance, distinguish repeated ids across servers, review references and compare joint queries. |
| 6 | **R4/R6 adapters** | Select resources and version-specific rules, preserve originals and document losses or unmapped fields before export. |

The new `allergies` view extends **AllergyIntolerance** extraction; SQL → FHIR
construction also supports this type. Neither replaces profile validation.

## Pilot and local documentation

### Current R4 protocol

**[Download the external R4 pilot kit ZIP](https://github.com/f-slg/fhirviews/raw/refs/heads/main/data-raw/fhirviews-kit-piloto-r4-v2.zip)**
· [ZIP SHA-256](https://github.com/f-slg/fhirviews/raw/refs/heads/main/data-raw/fhirviews-kit-piloto-r4-v2.zip.sha256)

Protocol **2.1** provides **English and Spanish** guides and a bilingual form.
It separates participant profile, technical level and core/seven scope. Each
profile has nine different tasks with understanding questions, observable
criteria, evidence, assistance, active/wait times and per-task repetition.
Seven-type scope requires full level and laboratory R09/F09; core excludes it
explicitly. Independence is limited to evidenced unassisted task repeats.
[Detailed evaluation](https://github.com/f-slg/fhirviews/blob/main/data-raw/piloto-r4-v2/EVALUACION-PILOTO.en.md)
· [Español](https://github.com/f-slg/fhirviews/blob/main/data-raw/piloto-r4-v2/EVALUACION-PILOTO.md).
Retain 2.0 records with their original kit/hash; they cannot be imported into 2.1.

The kit includes the **checked 0.5.0.9003 package**, its identity, a launcher,
R/FHIR protocols and a local bilingual form. Materials are available in English
and Spanish. Extract the
entire ZIP and open R in that folder. Install the dependencies listed in
`LEEME.en.md`, then run:

```r
source("INICIAR.R")
iniciar_piloto("basico", "sesion-P01-intento01")
abrir_sesion("sesion-P01-intento01")
```

The launcher verifies the archive before installing into an isolated library.
The complete profile adds DBI/DuckDB and requires R >= 4.2 in this kit; basic
uses R >= 4.1. The form keeps separate profiles, tasks, assistance and issues,
with JSON/CSV/text export. It does not run R or send results. Technical checks
leave human tasks and closure decisions pending. The
[kit instructions](https://github.com/f-slg/fhirviews/blob/main/data-raw/piloto-r4-v2/LEEME.en.md)
are the detailed participant guide: they explain download verification, profile
and technical-level selection, task execution and repetition, the five
acceptance checks, form export and privacy-aware evidence sharing. The
[R and FHIR profile protocols](https://github.com/f-slg/fhirviews/tree/main/data-raw/piloto-r4-v2)
describe the individual tasks. The form and launcher serve different purposes:
the form records the session; the launcher installs the candidate and runs
technical checks.

The [R4 participant guide](https://github.com/f-slg/fhirviews/blob/main/data-raw/piloto-r4-v2/PILOTO-R4.en.md) is included in the kit. The legacy acceptance run checks six resources across five types; R09/F09 is required for seven-type scope at full level and runs the Specimen and DiagnosticReport example. To run only the six-resource acceptance round trip:

```r
Sys.setenv(FHIRVIEWS_R4_SALIDA = "r4-basico-01", FHIRVIEWS_R4_SQL = "false")
source(system.file("examples", "r4-estabilidad.R", package = "fhirviews"))
```

Use `FHIRVIEWS_R4_SQL = "true"` for parameterised DBI/DuckDB queries and both
view engines. Each output folder must be new. The trial uses fictitious data
and retains the JSON resources and summary locally.

### Previous participant kit: candidate 0.5.0

<details>
<summary>Historical participant kit for 0.5.0</summary>

**[Download the pilot kit (ZIP)](https://github.com/f-slg/fhirviews/raw/refs/heads/main/data-raw/fhirviews-kit-piloto-v1.zip)**

1. Download and unzip the file.
2. Open `FORMULARIO-PILOTO.html` in a browser.
3. Choose the **R** or **FHIR** profile, record the candidate and follow the tasks.
4. Export the JSON to keep both forms and prepare the notice to the maintainer.
   It is sent manually through the agreed channel.

The kit includes detailed protocols, checklists, a log for time and help,
issues, closing criteria and an annex for the observer. The form works locally
and does not transmit any information automatically. Browser storage does not
replace exporting the report. The kit materials are in Spanish.

You can also read the protocols in the repository:

- [R profile: analyst, researcher or epidemiologist](https://github.com/f-slg/fhirviews/blob/main/data-raw/piloto-participantes-v1/PROTOCOLO-PERFIL-R.md).
- [FHIR profile: interoperability and health informatics](https://github.com/f-slg/fhirviews/blob/main/data-raw/piloto-participantes-v1/PROTOCOLO-PERFIL-FHIR.md).
- [Kit instructions and files](https://github.com/f-slg/fhirviews/blob/main/data-raw/piloto-participantes-v1/LEEME.md).

The ZIP contains the evaluation materials, not the R package. For a pilot,
the maintainer provides the candidate archive identified in the manifest,
so that exactly the same version is evaluated.
The v1 kit retains its historical reference to candidate 0.5.0. Use the current
R4 protocol above for the SQL → FHIR R4 milestone.

</details>

### Advanced alternative: run the package's technical check

This manual procedure installs a source archive and runs the technical example
bundled with the R package. **It does not replace the external pilot kit**: it
does not verify the complete ZIP, install into the kit's isolated library, or
include participant observation, session forms or human closure. To take part,
follow the section above and its
[detailed participant guide](https://github.com/f-slg/fhirviews/blob/main/data-raw/piloto-r4-v2/LEEME.en.md).

Use this procedure only when the maintainer explicitly asks you to repeat that
technical check. The source archive must be the exact candidate identified in
`CANDIDATO.json`; do not present another version's archive as a kit result.

#### Manual technical check (not a complete pilot session)

This check uses bundled fictitious data. Install the dependencies and the
source archive provided by the maintainer:

```r
install.packages(c("cli", "httr2", "jsonlite", "rlang", "V8"))
install.packages("fhirviews_0.5.0.9003.tar.gz", repos = NULL, type = "source")
```

Restart R, choose a new folder and run:

```r
Sys.setenv(
  FHIRVIEWS_PILOTO_SALIDA = "piloto-basico-01",
  FHIRVIEWS_PILOTO_PERFIL = "basico"
)
source(system.file("examples", "piloto.R", package = "fhirviews"))
```

Open `piloto-basico-01/aceptacion.csv` to see the checks and `aceptacion.json`
for their diagnostics. The statuses are `aprobado`, `fallo`,
`requiere_revision`, `pendiente` and `no_evaluado` (approved, failed, needs
review, pending and not evaluated). Any warning requires review and prevents
automatic approval; the report records safe codes without copying the original
messages.

Reports now use `esquema_informe = 2`. The `basico` profile checks the API,
surveillance results, strict rejection of an incompatible block and the five
R4 types constructed from tables. To also check rollback, parameterised SQL
and both implementations of the five views, install `DBI` and `duckdb`, change
the profile to `completo` and use another new folder.
The files stay local; fill in `experiencia-usuario.txt` with the obstacles, the
help you needed and your assessment. Technical approval leaves that human
evaluation pending and does not validate a server or your own data.

Help and vignettes are available in the installation:

```r
help(package = "fhirviews")
help("view_run_batches", package = "fhirviews")
browseVignettes("fhirviews")
```

The [maintainer's guide](https://github.com/f-slg/fhirviews/blob/main/inst/examples/PILOTO-MANTENEDOR.md) (in Spanish)
describes how to build and verify the candidate, interpret the codes and close
the pilot. It is also distributed with the package, in
`examples/PILOTO-MANTENEDOR.md`.

## Version note that opened the README

> **Choose your version.** For CRAN **0.5.1**, use the
> [offline example in Spanish](../README.md#from-a-table-to-fhir-and-back).
> The **0.6.0** corrective source adds English aliases and keeps the
> Spanish API. The [installation guide](../README.md#installation) distinguishes
> those versions from development builds.
>
> **This branch uses 0.6.0.9000.** It combines the R4 constructors,
> strict JSON reader and server-aware reference keys. Several revisions
> share this version number. Check the functions you need as shown below.
