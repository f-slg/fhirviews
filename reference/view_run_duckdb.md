# Run a ViewDefinition with DuckDB (experimental)

**Experimental.** This engine is a prototype: its interface and the
FHIRPath subset it supports may change. For reference results use
[`view_run()`](https://f-slg.github.io/fhirviews/reference/view_run.md).

## Usage

``` r
view_run_duckdb(files, view, con_db = NULL, table = NULL, lazy = FALSE)
```

## Arguments

- files:

  Paths of `.ndjson`, `.ndjson.gz` or `.parquet` files (wildcards such
  as `"data/*.ndjson"` are allowed), the name of a table of `con_db`
  with a `json` column, or resources in any form accepted by
  [`fhir_resources()`](https://f-slg.github.io/fhirviews/reference/fhir_resources.md),
  including JSON text and `.json` files with a resource or a Bundle
  (which are first written to a temporary NDJSON file).

- view:

  A `ViewDefinition` in any form accepted by
  [`view_read()`](https://f-slg.github.io/fhirviews/reference/view_read.md).

- con_db:

  DBI connection to DuckDB. If `NULL` (default), an in-memory database
  is used.

- table:

  Optional name of a table of `con_db` where the result is stored
  instead of bringing it to R; useful for very large results.

- lazy:

  If `TRUE`, does not run the view: returns a lazy 'dplyr' table
  (`tbl_dbi` of 'dbplyr') on the query, to filter, group and summarize
  inside DuckDB and bring only the result to R with
  [`dplyr::collect()`](https://dplyr.tidyverse.org/reference/compute.html).
  Requires the 'dplyr' and 'dbplyr' packages. DuckDB reads the files
  again each time the table is used.

## Value

A `data.frame` like that of
[`view_run()`](https://f-slg.github.io/fhirviews/reference/view_run.md);
if `table` is given, the DBI connection, invisibly; with `lazy = TRUE`,
a lazy 'dbplyr' table.

## Details

Translates the `ViewDefinition` to SQL with
[`view_sql()`](https://f-slg.github.io/fhirviews/reference/view_sql.md)
and runs it in [DuckDB](https://duckdb.org/) directly on NDJSON or
Parquet files, without loading the resources in R or in the FHIRPath
engine. DuckDB reads the files in parallel and in parts, so millions of
resources can be processed with little memory.

It is an alternative to
[`view_run()`](https://f-slg.github.io/fhirviews/reference/view_run.md),
which evaluates full FHIRPath with `fhirpath.js`. This engine supports a
subset of FHIRPath (see
[`view_sql()`](https://f-slg.github.io/fhirviews/reference/view_sql.md));
if the view uses something that cannot be translated, the error says so
and suggests using
[`view_run()`](https://f-slg.github.io/fhirviews/reference/view_run.md).

Requires the 'DBI' and 'duckdb' (version 1.5.5 or later) packages and
the `json` extension of DuckDB, which the 'duckdb' package does not
include: DuckDB downloads it the first time it is used in each R session
(an internet connection is needed). The connection created by this
function stores the extensions in the temporary folder of the session,
not in `~/.duckdb`.

With `lazy = TRUE` the table is tied to the connection: if `con_db` is
`NULL`, a connection is created that stays open as long as the table
exists (close it with `DBI::dbDisconnect(dbplyr::remote_con(table))`
when you finish), and if `files` are R resources, the temporary file is
deleted at the end of the R session. Columns whose type cannot be
inferred are converted according to their values, which means reading
the data once when the table is created. When the data are collected
with
[`dplyr::collect()`](https://dplyr.tidyverse.org/reference/compute.html),
complex elements (such as `name.first()`) arrive as JSON text and
collections as DuckDB lists, not as the R lists of
[`view_run()`](https://f-slg.github.io/fhirviews/reference/view_run.md).

## Examples

``` r
if (FALSE) { # requireNamespace("duckdb", quietly = TRUE) && interactive()
file <- system.file("extdata", "caso_clinico.ndjson", package = "fhirviews")
view <- view_create("Patient", c(sex = "gender", birth_date = "birthDate"))
view_run_duckdb(file, view)
}
if (FALSE) { # requireNamespace("duckdb", quietly = TRUE) && requireNamespace("dbplyr", quietly = TRUE) && interactive()
# Lazy result: the summary is computed in DuckDB
patients <- view_run_duckdb(file, view, lazy = TRUE)
dplyr::count(patients, sex) |> dplyr::collect()
DBI::dbDisconnect(dbplyr::remote_con(patients))
}
```
