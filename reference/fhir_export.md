# Bulk data export (FHIR Bulk Data, `$export`)

Asks the server for a bulk export following the [FHIR Bulk Data
Access](https://hl7.org/fhir/uv/bulkdata/) specification: the server
prepares NDJSON files (one resource per line) in the background and
`fhir_export()` then downloads them to a local folder. It is the right
way to collect the data of a whole population (epidemiological
surveillance, indicators), and NDJSON is the format that
[`view_run()`](https://f-slg.github.io/fhirviews/reference/view_run.md)
processes fastest.

## Usage

``` r
fhir_export(
  con,
  level = c("system", "patient", "group"),
  group = NULL,
  types = NULL,
  since = NULL,
  type_filters = NULL,
  dir = tempfile("fhir_export_"),
  wait = TRUE,
  interval = NULL,
  max_wait = 3600,
  progress = interactive()
)

fhir_export_status(
  x,
  wait = FALSE,
  download = TRUE,
  interval = NULL,
  max_wait = 3600,
  progress = interactive()
)

fhir_export_cancel(x)
```

## Arguments

- con:

  Connection created with
  [`fhir_connect()`](https://f-slg.github.io/fhirviews/reference/fhir_connect.md).

- level:

  What to export: `"system"` (all the data of the server,
  `[base]/$export`), `"patient"` (all the patients and their data,
  `Patient/$export`) or `"group"` (the patients of a `Group`,
  `Group/[id]/$export`). If `group` is given, the default is `"group"`.

- group:

  Id of the `Group` resource, for `level = "group"`.

- types:

  Vector of resource types to export (`_type` parameter), for example
  `c("Patient", "Condition")`. By default, all of them.

- since:

  Export only the resources modified since that moment (`_since`
  parameter): a `Date`, a `POSIXct` or a string in FHIR `instant` format
  (`"2025-01-01T00:00:00Z"`).

- type_filters:

  Vector of search filters by type (`_typeFilter` parameter), for
  example `"Condition?code=http://hl7.org/fhir/sid/icd-10|A90"`.

- dir:

  Folder where the NDJSON files are saved. It is created if it does not
  exist.

- wait:

  If `TRUE` (default in `fhir_export()`), waits for the server to finish
  and downloads the files. If `FALSE`, returns the export in progress.

- interval:

  Seconds between status checks. By default `Retry-After` is used; if
  given, the status is never checked earlier than the server asks.

- max_wait:

  Maximum number of seconds to wait. When they run out, a warning is
  given and the export in progress is returned; it can still be checked
  with `fhir_export_status()`.

- progress:

  If `TRUE`, shows progress (by default, in interactive sessions).

- x:

  Export returned by `fhir_export()` or `fhir_export_status()`.

- download:

  If `TRUE` (default), downloads the files when the export is ready.

## Value

An object of class `fhir_export`, a list with:

- `status`: `"in_progress"`, `"completed"` or `"cancelled"`;

- `files`: named list by resource type with the paths of the downloaded
  files (they can be passed to
  [`fhir_resources()`](https://f-slg.github.io/fhirviews/reference/fhir_resources.md)
  or
  [`view_run()`](https://f-slg.github.io/fhirviews/reference/view_run.md));

- `errors`: paths of the `OperationOutcome` files with the problems
  reported by the server during the export;

- `manifest`: the manifest of the server as an R list;

- `status_url`, `dir`, `level` and `progress` (last `X-Progress`).

## Details

The process has three steps:

1.  *Start*: `GET [base]/$export` (or `Patient/$export`, or
    `Group/[id]/$export`) with `Prefer: respond-async`. The server
    responds `202 Accepted` and a status URL in `Content-Location`.

2.  *Wait*: the status URL is polled; while it responds `202`, the
    function waits as long as `Retry-After` says (or, without it,
    increasingly longer, up to one minute) and shows the progress of
    `X-Progress`. When it responds `200`, the body is the manifest with
    the list of files.

3.  *Download*: each file of the manifest is saved in `dir`. If the
    manifest states `requiresAccessToken`, the token of the connection
    is sent, but only to files on the same server.

With `wait = FALSE`, `fhir_export()` returns the export in progress
right after the start; it is then checked with `fhir_export_status()`
(which downloads it when it is ready) or cancelled with
`fhir_export_cancel()` (`DELETE` to the status URL).

Downloads are first written to a temporary file. When they finish, a
`.fhirviews.json` record is saved next to each NDJSON file, with the
identity of the export and its MD5 checksum. Checking the same export
again verifies and reuses the complete files. Missing or altered files
are downloaded again from the start; partial files are not resumed. Keep
the export object and the folder to recover the work with
`fhir_export_status()`.

`fhir_export_status()` checks the status once (or, with `wait = TRUE`,
until the export finishes) and returns the updated export, which must be
stored again: `job <- fhir_export_status(job)`. `fhir_export_cancel()`
sends `DELETE` to the status URL and returns, invisibly, the export with
`status = "cancelled"`.

## See also

[`fhir_resources()`](https://f-slg.github.io/fhirviews/reference/fhir_resources.md),
[`view_run()`](https://f-slg.github.io/fhirviews/reference/view_run.md),
[`fhir_search()`](https://f-slg.github.io/fhirviews/reference/fhir_search.md)
for small queries.

## Examples

``` r
if (FALSE) { # interactive() && fhir_available("https://bulk-data.smarthealthit.org/fhir")
# SMART reference server (synthetic data, no authentication)
con <- fhir_connect("https://bulk-data.smarthealthit.org/fhir")
exp <- fhir_export(con, "patient", types = c("Patient", "Condition"))
exp
patients <- view_run(exp$files$Patient,
                     view_create("Patient", c(sex = "gender")))
table(patients$sex)

# Without waiting: check later or cancel
job <- fhir_export(con, "system", wait = FALSE)
job <- fhir_export_status(job)
fhir_export_cancel(job)
}
```
