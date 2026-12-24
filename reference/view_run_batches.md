# Run a view on NDJSON files in batches

Reads at most `batch_size` lines at a time and passes each table to
`callback`. The resources and V8 nodes of each batch are released before
the next one. The memory used by the result depends on what `callback`
keeps. Each line must hold a complete FHIR resource. Empty lines and
gzip files are supported. The order of files and resources is kept.

## Usage

``` r
view_run_batches(files, view, callback, batch_size = 10000L, strict = FALSE)
```

## Arguments

- files:

  Paths of NDJSON files, including `.ndjson.gz`.

- view:

  A ViewDefinition accepted by
  [`view_read()`](https://f-slg.github.io/fhirviews/reference/view_read.md).

- callback:

  Function that receives a table and its batch number
  (`function(table, batch)`). Its result is discarded. It can write to a
  database or accumulate summaries. It is also called for batches
  without resulting rows. Types without an explicit `type` are inferred
  in each batch; declare the types in the view if you need a fixed
  output schema.

- batch_size:

  Maximum number of lines read per batch.

- strict:

  If `TRUE`, requires a primitive FHIR R4 `type` in every column and the
  same contract (`type` and `collection`) in each branch. Each value is
  validated before converting it and before calling `callback`. Implicit
  conversions between text, numbers and logicals are not allowed.
  Missing values are kept as `NA` of the declared type and empty
  collections as empty vectors of that type. The default is `FALSE`.

## Value

Invisibly, a list with the totals `batches`, `resources` and `rows`.
`callback` is not called if there are no lines with resources. An error
stops the process; the previous effects of `callback` remain.

## Details

These batches are blocks of lines; they are not related to FHIR Bundles
of type `batch`.

The strict mode checks R types, cardinality and numeric limits: finite
integers that R can represent, the ranges of `positiveInt` and
`unsignedInt`, and finite decimals. It rejects non-finite numbers in the
input and in the results. The other primitives are represented as text;
the formats of dates, URIs and codes, and FHIR profiles, are not
validated here.

Strict errors have class `fhirviews_error_lotes` (and
`fhirviews_error_esquema` if the contract fails). Their fields have
Spanish names: `bloque` (batch), `fase` (stage), `columna` (column) and
`tipo_esperado` (expected type) when known, `motivo` (reason),
`indice_archivo` (file index) and `completados` (totals of the calls to
`callback` that returned without error). Batch 0 means a definition
error, before reading the files. Messages do not include values, input
paths or the original error of the destination. Messages or warnings
issued by the callback are its own responsibility. In strict mode,
reading or evaluation warnings stop the batch.

The function does not roll back writes, does not retry and does not save
checkpoints. If `callback` fails, the current batch may have partial
writes; `completados` does not prove persistence, and an external
transaction may roll back even those batches. Do not use it to decide
automatically which batches to skip when resuming.

To retry without accumulating duplicates, use a transaction that covers
the whole load and replaces the result, or write to a new temporary
destination that is only published at the end. Keep the same input,
order, view and batch size. The installed example
`system.file("examples", "batches-transaction.R", package = "fhirviews")`
shows a rollback and a full replacement with 'DuckDB' and fictitious
data.

## Examples

``` r
file <- system.file("extdata", "caso_clinico.ndjson", package = "fhirviews")
view <- view_create("Patient", c(sex = "gender"))
view_run_batches(file, view,
  function(table, batch) cat(batch, nrow(table), "rows\n"), batch_size = 20)
#> 1 1 rows
#> 2 0 rows
#> 3 0 rows
```
