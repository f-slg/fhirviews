# Official SQL on FHIR test suite

Runs the official SQL on FHIR conformance tests
([FHIR/sql-on-fhir.js](https://github.com/FHIR/sql-on-fhir.js), folder
`tests/`) with
[`view_run()`](https://f-slg.github.io/fhirviews/reference/view_run.md)
and reports how many pass.

## Usage

``` r
view_conformance(
  files = NULL,
  download = FALSE,
  ref = "main",
  dir = NULL,
  report = NULL,
  engine = c("v8", "duckdb")
)
```

## Arguments

- files:

  Names of the test files to run (for example `"basic.json"`). By
  default, all of them.

- download:

  If `TRUE`, downloads the suite from GitHub instead of using the
  included copy. Needs an internet connection.

- ref:

  Branch, tag or commit of `FHIR/sql-on-fhir.js` downloaded with
  `download = TRUE`.

- dir:

  Folder with the JSON files of the suite, if you have your own copy. It
  takes priority over `download`.

- report:

  Optional path of a JSON file where the result is saved in the official
  format of SQL on FHIR reports (the one used by the implementations
  page).

- engine:

  Engine that runs the views: `"v8"` (default,
  [`view_run()`](https://f-slg.github.io/fhirviews/reference/view_run.md))
  or `"duckdb"`
  ([`view_run_duckdb()`](https://f-slg.github.io/fhirviews/reference/view_run_duckdb.md),
  which needs the 'DBI' and 'duckdb' packages).

## Value

A `data.frame` of class `fhir_conformance` with one row per test:
`file`, `test`, `profile`, `passed` (logical) and `detail` (reason of
the failure). Printing it shows the summary by profile and the tests
that fail.

## Details

Each test applies a `ViewDefinition` to some resources and compares the
result with the expected rows (in any order, like the official runner),
with the expected column names or with an expected error. Tests have a
profile: `shareable` (those that every implementation must pass) or
`experimental`.

The package includes a copy of the suite (see `FUENTE` in
`system.file("sof-tests", package = "fhirviews")`), so no internet
connection is needed. With `download = TRUE` the latest version is used.

## Examples

``` r
view_conformance("basic.json")
#> SQL on FHIR test suite (FHIR/sql-on-fhir.js@6677c20, 2026-07-09) 
#> fhirviews 0.6.0 · fhirpath.js 5.2.2
#> 
#>   shareable       11 of  11 passed
#>   total           11 of  11 passed
# \donttest{
res <- view_conformance()
table(res$profile, res$passed)
#>               
#>                TRUE
#>   experimental   11
#>   shareable     133
# }
```
