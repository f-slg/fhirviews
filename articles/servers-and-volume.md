# Real servers and large volumes

The other vignettes work with open test servers and with data that fit
easily in memory. In a hospital, a ministry or a network of services
there are four more needs, which fhirviews covers:

| Need | What to use | Section |
|----|----|----|
| The server requires logging in (OAuth2) | `auth = fhir_auth_*()` in [`fhir_connect()`](https://f-slg.github.io/fhirviews/reference/fhir_connect.md) | [1](#smart-on-fhir) |
| Download a whole population, not just a search | [`fhir_export()`](https://f-slg.github.io/fhirviews/reference/fhir_export.md) (FHIR Bulk Data, `$export`) | [2](#bulk-export) |
| Flatten millions of resources on a laptop | [`view_run_duckdb()`](https://f-slg.github.io/fhirviews/reference/view_run_duckdb.md) (DuckDB engine) | [3](#duckdb-engine) |
| Define an indicator with a `ValueSet` (all the codes of diabetes) | [`tx_expand()`](https://f-slg.github.io/fhirviews/reference/tx_expand.md) and [`view_with_valueset()`](https://f-slg.github.io/fhirviews/reference/view_with_valueset.md) | [4](#terminologies) |

At the end, [section 5](#full-workflow) puts the pieces together in an
epidemiological surveillance workflow.

``` r

library(fhirviews)
```

## 1. SMART on FHIR authentication

FHIR servers in production are almost never open: they use [SMART on
FHIR](https://hl7.org/fhir/smart-app-launch/), the OAuth2 profile of the
FHIR world. Instead of pasting a token by hand (which also expires),
[`fhir_connect()`](https://f-slg.github.io/fhirviews/reference/fhir_connect.md)
takes authentication settings and requests the token, renews it and
sends it only to the right server.

### Which flow to use

| Flow | Function | When | Credentials |
|----|----|----|----|
| *Client credentials* with a secret | [`fhir_auth_client()`](https://f-slg.github.io/fhirviews/reference/fhir_auth.md) | Simple integrations between systems | `client_id` + shared secret |
| SMART Backend Services | [`fhir_auth_backend_service()`](https://f-slg.github.io/fhirviews/reference/fhir_auth.md) | Automatic processes: ETL, dashboards, nightly exports. Most servers require this flow for `$export` | `client_id` + private key (RS384 or ES384); the server knows the public key |
| *Authorization code* + PKCE | [`fhir_auth_interactive()`](https://f-slg.github.io/fhirviews/reference/fhir_auth.md) | A person uses R and logs in with their own user | `client_id` (and secret, if the client is confidential); login in the browser |

### Backend Services step by step

1.  **Generate the key pair** (only once). The private key stays on your
    computer; the public key, in JWKS format, goes to the administrator
    of the authorization server to register the client:

    ``` r

    key <- openssl::rsa_keygen(2048)
    openssl::write_pem(key, "~/.keys/fhir-private.pem")
    # JWKS with the public key, to register the client
    cat(jose::write_jwk(key$pubkey))
    ```

2.  **Connect.** The URLs of the authorization server are discovered in
    `[base]/.well-known/smart-configuration` (or in the
    `CapabilityStatement`, as in SMART v1):

    ``` r

    con <- fhir_connect(
      "https://fhir.hospital.example/r4",
      auth = fhir_auth_backend_service(
        id = "surveillance-dashboard",
        private_key = "~/.keys/fhir-private.pem",
        scopes = c("system/Patient.rs", "system/Condition.rs"),
        kid = "key-2026"
      )
    )
    ```

3.  **Work as usual.**
    [`fhir_search()`](https://f-slg.github.io/fhirviews/reference/fhir_search.md),
    [`fhir_read()`](https://f-slg.github.io/fhirviews/reference/fhir_read.md),
    [`fhir_export()`](https://f-slg.github.io/fhirviews/reference/fhir_export.md)
    and the other functions use the token without any further action.

To see what a server publishes before setting anything up:

``` r

fhir_smart_configuration("https://launch.smarthealthit.org/v/r4/fhir")
```

### What fhirviews does with the token

- It requests it with the first request and keeps it in memory (never on
  disk, unless you ask for it with `cache_disk = TRUE` in the
  interactive flow).
- It renews it before it expires. If the server still rejects it (for
  example, because it was revoked), it requests a new one and retries
  once.
- In *Backend Services* it signs a new JWT for each token request, with
  a random `jti` and a validity of five minutes, as the specification
  requires.
- It only sends it to URLs of the FHIR server itself: a
  [`next`](https://rdrr.io/r/base/Control.html) link or a file that
  points to another domain does not receive it.
- It never prints it, nor the secret or the key. To keep secrets out of
  your code, store them in environment variables
  (`Sys.getenv("FHIR_SECRET")`) or in a credential manager.

## 2. Bulk export with `$export`

[`fhir_search()`](https://f-slg.github.io/fhirviews/reference/fhir_search.md)
is ideal for specific queries, but for a whole population (all the
patients of a network, all the notifications of a year) the standard is
[FHIR Bulk Data Access](https://hl7.org/fhir/uv/bulkdata/): the server
prepares NDJSON files in the background, one resource per line, and the
client downloads them when they are ready.

### The cycle of an export

| Step | Request | What [`fhir_export()`](https://f-slg.github.io/fhirviews/reference/fhir_export.md) does |
|----|----|----|
| 1\. Start | `GET [base]/Patient/$export` with `Prefer: respond-async` | Sends the filters and receives `202 Accepted` with the status URL |
| 2\. Wait | `GET [status]` → `202` | Respects `Retry-After`, shows the progress (`X-Progress`) and, if the server says nothing, waits increasingly longer (1, 2, 4… up to 60 s) |
| 3\. Manifest | `GET [status]` → `200` | Reads the list of files by resource type |
| 4\. Download | `GET [file]` | Saves each NDJSON file in the given folder, with the token only if the manifest requires it |

``` r

# SMART Health IT reference server (synthetic data, open)
con <- fhir_connect("https://bulk-data.smarthealthit.org/fhir")

exp <- fhir_export(
  con,
  level = "patient",                 # "system", "patient" or "group"
  types = c("Patient", "Condition", "Observation"),
  dir = "export"
)
exp
#> <fhir_export> completed (level patient)
#>   Folder:  export
#>   Condition                1 file, 639 resources
#>   Observation              2 files, 16315 resources
#>   Patient                  1 file, 100 resources
```

(Counts from a real export in October 2026, which took about 5 seconds.)
With `since = as.Date("2025-01-01")` (`_since`), only what changed since
that date is exported, which is useful for incremental updates.

The files are ready for the view engine:

``` r

patients <- fhir_resources(exp$files$Patient)
head(view_run(patients, view_create("Patient", c(sex = "gender",
                                                 birth_date = "birthDate"))), 3)
#>                                     id    sex birth_date
#> 1 58c297c4-d684-4677-8024-01131d93835e female 1971-04-05
#> 2 588675dc-e80e-4528-a78f-af10f9755f23   male 2015-10-04
#> 3 118616a4-f0b2-411f-8050-39d5d27c738c   male 1995-05-04
```

### Long exports

On large servers an export can take hours. With `wait = FALSE` it is
started and checked later, even from another R session if you save the
object. If the connection uses a token or a secret, the saved file
contains it: protect it as you would the credential.

``` r

job <- fhir_export(con, "group", group = "diabetes-cohort", wait = FALSE)
saveRDS(job, "export-job.rds")

# Later
job <- readRDS("export-job.rds")
job <- fhir_export_status(job)               # one check
job <- fhir_export_status(job, wait = TRUE)  # until it finishes
fhir_export_cancel(job)                      # or cancel it
```

The arguments `type_filters` (`_typeFilter`, for example
`"Condition?code=http://hl7.org/fhir/sid/icd-10|A90"`) and `max_wait`
control what is exported and how long to wait. If the server reports
problems (an `OperationOutcome` in the `error` list of the manifest),
they are downloaded to a subfolder and a warning is given.

## 3. DuckDB engine: millions of resources

The chunks of this section run when the vignette is built only with
`FHIRVIEWS_VINETAS_DUCKDB=true`. The standard build skips them to avoid
downloads. Without internet, first install the `json` extension for the
same version of DuckDB in the extension directory that the process will
use, and check `LOAD json` before running the SQL engine.

[`view_run()`](https://f-slg.github.io/fhirviews/reference/view_run.md)
evaluates FHIRPath with fhirpath.js inside R: it is complete and
precise, but it works in memory and its time grows with each resource.
For large volumes,
[`view_run_duckdb()`](https://f-slg.github.io/fhirviews/reference/view_run_duckdb.md)
**translates the `ViewDefinition` to an SQL query** and runs it with
[DuckDB](https://duckdb.org/) directly on the NDJSON files (also
compressed, and with wildcards such as `"export/*.ndjson"`) or Parquet
files, without loading them in R. It requires the packages duckdb (1.5.5
or later) and DBI.

### Same result, another engine

With the fictitious dengue cases included in the package:

``` r

file <- system.file("extdata", "dengue_2025.ndjson.gz", package = "fhirviews")

confirmed <- view_read(r"-({
  "resource": "Condition",
  "where": [{"path": "verificationStatus.coding.where(code = 'confirmed').exists()"}],
  "select": [{"column": [
    {"name": "patient", "path": "subject.getReferenceKey(Patient)"},
    {"name": "onset", "path": "onset.ofType(dateTime)", "type": "dateTime"},
    {"name": "severe", "type": "boolean",
     "path": "code.coding.where(system = 'http://hl7.org/fhir/sid/icd-10').code = 'A91'"}
  ]}]
})-")

with_duckdb <- view_run_duckdb(file, confirmed)
with_v8 <- view_run(fhir_resources(file), confirmed)
head(with_duckdb)
nrow(with_duckdb)

sorted <- function(d) d[order(d$patient), ]
all.equal(sorted(with_duckdb), sorted(with_v8), check.attributes = FALSE)
```

[`view_sql()`](https://f-slg.github.io/fhirviews/reference/view_sql.md)
shows the query that runs, useful to understand the engine or to run it
in another tool that speaks the SQL of DuckDB:

``` r

sql <- view_sql(view_create("Patient", c(sex = "gender")),
                from = "patients.ndjson")
cat(substr(sql, 1, 400), "...\n")
```

### Performance

End-to-end time, from the NDJSON file to the `data.frame`, with
synthetic patients and a view with `where`, four columns and a `forEach`
on `name`
([`data-raw/motor-duckdb.R`](https://github.com/f-slg/fhirviews/blob/main/data-raw/motor-duckdb.R)
in the repository; Linux, 8 cores, R 4.5.2, duckdb 1.5.6):

|  Patients | V8 engine (s) | DuckDB engine (s) | Times faster |
|----------:|--------------:|------------------:|-------------:|
|    10,000 |           2.3 |              0.22 |           11 |
|    50,000 |          11.0 |              0.92 |           12 |
|   100,000 |          23.2 |              1.18 |           20 |
|   250,000 |          58.9 |              1.56 |           38 |
| 1,000,000 |  not measured |               5.8 |              |

The V8 engine was not measured with one million patients: it needs more
memory than a typical laptop has. The DuckDB engine used at most about
1.3 GB.

### Comparison with fhircrackr

[fhircrackr](https://CRAN.R-project.org/package=fhircrackr) is a CRAN
package widely used to flatten FHIR resources in R: it describes the
columns with XPath on XML Bundles and expands the collections with
`fhir_melt()`. With the same synthetic patients and the same output
table (filter by date, four columns per patient and one row per name),
these are the end-to-end times, from the files to the `data.frame`, with
fhircrackr on one and on eight cores (`ncores`). They are the median of
three runs, after checking that the results were identical:

| Patients | Rows | fhircrackr, 1 core (s) | fhircrackr, 8 cores (s) | fhirviews V8 (s) | fhirviews DuckDB (s) |
|---:|---:|---:|---:|---:|---:|
| 1,000 | 1,752 | 0.56 | 0.35 | 0.16 | 0.10 |
| 10,000 | 17,824 | 4.4 | 1.6 | 1.3 | 0.18 |
| 50,000 | 89,180 | 25.1 | 6.9 | 7.2 | 0.60 |
| 100,000 | 178,316 | 48.5 | 15.8 | 15.4 | 1.11 |

Each package read its natural format: NDJSON in fhirviews and XML
Bundles of 500 resources in fhircrackr. When reading the numbers, take
into account that:

- The V8 engine uses a single core. Compared with fhircrackr on one core
  it is about **3 times faster** (4 to 5 times in the transformation
  alone, with the data already in memory); with `ncores = 8`, fhircrackr
  reaches times similar to those of V8. DuckDB uses all the cores, so
  its advantage combines the engine with parallelism.
- It is a single, simple type of synthetic resource (`Patient`),
  measured on a single computer (Linux, 12 cores, R 4.5.2, duckdb
  2.0.0). With more nested resources the result may change.
- In fhirviews the extraction is a standard `ViewDefinition` that can be
  reused in other tools. In fhircrackr, the filter by date and the
  numbering of the names are solved in R after `fhir_crack()`, because
  XPath 1.0 does not compare dates.

The reproducible script is
[`data-raw/benchmark-fhircrackr.R`](https://github.com/f-slg/fhirviews/blob/main/data-raw/benchmark-fhircrackr.R)
in the repository.

With a more nested resource, 100,000 `Observation` with two codings per
resource, choice elements, references and one row per component
(`forEachOrNull`), the pattern is the same:

| Observations | Rows | fhircrackr, 1 core (s) | fhircrackr, 8 cores (s) | fhirviews V8 (s) | fhirviews DuckDB (s) |
|---:|---:|---:|---:|---:|---:|
| 1,000 | 1,274 | 0.44 | 0.32 | 0.18 | 0.07 |
| 10,000 | 12,639 | 4.1 | 1.6 | 1.6 | 0.18 |
| 50,000 | 63,059 | 20.8 | 7.2 | 8.4 | 0.72 |
| 100,000 | 125,578 | 44.0 | out of memory | 17.6 | 1.42 |

On one core, V8 is about 2.5 times faster. On eight, fhircrackr matches
V8 or is slightly faster, but each parallel process copies the data:
with 100,000 observations the eight processes exceeded the 14 GB of
memory of the computer. The script is
[`data-raw/benchmark-fhircrackr-observation.R`](https://github.com/f-slg/fhirviews/blob/main/data-raw/benchmark-fhircrackr-observation.R).

### Conformance and limits

The DuckDB engine also passes **the 133 *shareable* tests** of the
official suite:

``` r

view_conformance(c("basic.json", "foreach.json", "union.json", "repeat.json"),
                 engine = "duckdb")
```

It is an **experimental** engine:

- It translates a large subset of FHIRPath: navigation, choice elements
  (`value`, `effective`, `onset`…), filters and subsets (`where()`,
  `select()`, `first()`, `last()`, `skip()`, `take()`, `distinct()`…),
  sets (`|`, [`union()`](https://rdrr.io/r/base/sets.html), `combine()`,
  [`intersect()`](https://rdrr.io/r/base/sets.html), `exclude()`, `in`),
  conversions ([`toString()`](https://rdrr.io/r/base/toString.html),
  `toInteger()`, `toDecimal()`, `toBoolean()`), string functions,
  arithmetic, rounding, dates with their precision, and
  `lowBoundary()`/`highBoundary()` of dates, times and decimals. Decimal
  boundaries keep the tokens of the source and support unsigned literals
  or static paths with indices, scales from -18 to 8 and values that fit
  in `DECIMAL(38,18)`, without the optional precision argument. Both
  engines pass the 144 included tests (133 shareable and 11
  experimental). The full inventory (in Spanish) is in
  [`data-raw/motor-duckdb.md`](https://github.com/f-slg/fhirviews/blob/main/data-raw/motor-duckdb.md)
  in the repository.
- It does not guess what it cannot translate: it gives an error of class
  `fhirviews_error_sql` that suggests using
  [`view_run()`](https://f-slg.github.io/fhirviews/reference/view_run.md).
  What can only be known from the data (for example, comparing a date
  without time with a date and time, which in fhirpath.js depends on the
  time zone of the computer) gives an error when the query runs.
- `repeat` goes through up to 12 levels of nesting (option
  `fhirviews.sql_depth`).

In practice: **develop and validate the view with
[`view_run()`](https://f-slg.github.io/fhirviews/reference/view_run.md)**
on a sample and **run it at scale with
[`view_run_duckdb()`](https://f-slg.github.io/fhirviews/reference/view_run_duckdb.md)**.

With `lazy = TRUE`, the result is a dplyr table on DuckDB (requires
dplyr and dbplyr): filters and summaries are computed in DuckDB and only
the result reaches R.

``` r

cases <- view_run_duckdb("export/Condition.ndjson", confirmed, lazy = TRUE)
cases |>
  dplyr::count(severe) |>
  dplyr::collect()
```

With your own DuckDB database, the result can be stored as a table
instead of bringing it to R:

``` r

db <- DBI::dbConnect(duckdb::duckdb(), "surveillance.duckdb")
view_run_duckdb("export/Condition.ndjson", confirmed,
                con_db = db, table = "dengue")
DBI::dbGetQuery(db, "SELECT count(*) FROM dengue")
```

## 4. Terminologies: indicators defined with ValueSets

Public health indicators are almost never defined with one code, but
with a set: “all the diagnoses of diabetes”, “the vaccines of the
regular schedule”, “the laboratory results of glucose”. In FHIR that set
is a `ValueSet`, and what knows its codes is a **terminology server**:
[tx.fhir.org](https://tx.fhir.org/r4) (the one of HL7, open), a
[Snowstorm](https://github.com/IHTSDO/snowstorm) with SNOMED CT or a
HAPI server with the national terminologies loaded.

The `tx_*` functions use the same connection as the rest of the package
(with `token` or `auth` if the server requires it):

| Function | Operation | What for |
|----|----|----|
| [`tx_expand()`](https://f-slg.github.io/fhirviews/reference/tx_expand.md) | `ValueSet/$expand` | The list of codes of a `ValueSet`, in pages |
| [`tx_lookup()`](https://f-slg.github.io/fhirviews/reference/tx_lookup.md) | `CodeSystem/$lookup` | Name, synonyms and properties (parents, children…) of a code |
| [`tx_validate_code()`](https://f-slg.github.io/fhirviews/reference/tx_validate_code.md) | `ValueSet/$validate-code` | Whether each code of a vector belongs to the `ValueSet` |
| [`view_with_valueset()`](https://f-slg.github.io/fhirviews/reference/view_with_valueset.md) | (no network) | Add the expanded codes to a `ViewDefinition` |

### Expand a ValueSet

[`tx_expand()`](https://f-slg.github.io/fhirviews/reference/tx_expand.md)
accepts the canonical URL of a published `ValueSet` or your own
`ValueSet`. This one, for example, defines diabetes as the concept
73211009 of SNOMED CT and all its descendants:

``` r

tx <- fhir_connect("https://tx.fhir.org/r4", pane = FALSE)

diabetes_vs <- list(
  resourceType = "ValueSet",
  compose = list(include = list(list(
    system = "http://snomed.info/sct",
    filter = list(list(property = "concept", op = "is-a", value = "73211009"))
  )))
)
diabetes <- tx_expand(tx, diabetes_vs)
nrow(diabetes)
#> [1] 124
head(diabetes[, c("code", "display")], 3)
#>       code                                                       display
#> 1 73211009                                             Diabetes mellitus
#> 2  2751001                            Fibrocalculous pancreatic diabetes
#> 3  4783006 Maternal diabetes mellitus with hypoglycemia affecting fetus OR newborn
```

Large expansions are requested in pages (`page_size`, 1000 codes by
default, with the parameters `offset` and `count`); `max` limits the
total and `filter` searches by name. Other parameters of `$expand`, such
as the language, go in `params = list(displayLanguage = "es")`.

### Check codes

``` r

tx_validate_code(tx, diabetes_vs, "http://snomed.info/sct",
                 c("44054006", "38341003"))[, c("code", "valid")]
#>       code valid
#> 1 44054006  TRUE
#> 2 38341003 FALSE

dm2 <- tx_lookup(tx, "http://snomed.info/sct", "44054006")
dm2$display
#> [1] "Type 2 diabetes mellitus"
subset(dm2$properties, property == "parent")
#>   property    value       description
#> 3   parent 73211009 Diabetes mellitus
```

### Use the expansion in a view

The expansion is done once and stored inside the view with
[`view_with_valueset()`](https://f-slg.github.io/fhirviews/reference/view_with_valueset.md):
the system and the list of codes become constants of the
`ViewDefinition`, and a `where` is added. The resulting view needs no
network, works the same with
[`view_run()`](https://f-slg.github.io/fhirviews/reference/view_run.md)
and with
[`view_run_duckdb()`](https://f-slg.github.io/fhirviews/reference/view_run_duckdb.md),
and its JSON documents the exact codes used in the indicator. Here, with
an expansion written by hand in ICD-10:

``` r

icd10_diabetes <- data.frame(
  system = "http://hl7.org/fhir/sid/icd-10",
  code = c("E10", "E11", "E12", "E13", "E14")
)
v_diabetes <- view_create("Condition", c(
  patient = "subject.getReferenceKey(Patient)",
  code = "code.coding.first().code",
  onset = "onset.ofType(dateTime)"
))
v_diabetes <- view_with_valueset(v_diabetes, icd10_diabetes, name = "dm")
v_diabetes$where[[1]]$path
#> [1] "code.coding.where(system = %dm_system and %dm_codes.contains('|' & code & '|')).exists()"

conditions <- fhir_resources(lapply(
  list(c("1", "E11", "2025-03-02"), c("2", "I10", "2025-04-11"),
       c("3", "E10", "2025-06-20")),
  function(x) list(
    resourceType = "Condition", id = x[1],
    subject = list(reference = paste0("Patient/p", x[1])),
    code = list(coding = list(list(system = "http://hl7.org/fhir/sid/icd-10",
                                   code = x[2]))),
    onsetDateTime = x[3]
  )
))
view_run(conditions, v_diabetes)
#>   id patient code      onset
#> 1  1      p1  E11 2025-03-02
#> 2  3      p3  E10 2025-06-20
```

With `column = "diabetes"`, instead of filtering, a logical column is
added: useful to flag several groups (diabetes, hypertension…) in one
view. The list is stored as text separated by `|` and not as a chain of
`or`, so the expression stays short with thousands of codes and the
DuckDB engine solves it with a single text search per resource.

## 5. Full workflow

From a protected server to rates by canton (the municipalities of
Ecuador), without passing the resources through the memory of R:

``` r

library(fhirviews)

# 1. Connection with SMART Backend Services
con <- fhir_connect(
  "https://fhir.ministry.example/r4",
  auth = fhir_auth_backend_service("surveillance", "~/.keys/private.pem",
                                   scopes = "system/*.rs", kid = "k1")
)

# 2. Export of the cases of the year
exp <- fhir_export(con, "system", types = c("Patient", "Condition"),
                   type_filters = "Condition?code=http://hl7.org/fhir/sid/icd-10|A90,A91",
                   since = as.Date("2025-01-01"), dir = "dengue-2025")

# 3. Views at scale with DuckDB
cases <- view_run_duckdb(exp$files$Condition, confirmed)
patients <- view_run_duckdb(exp$files$Patient, v_patient)

# 4. Rates with the official population of Ecuador (pobecu)
by_canton <- aggregate(patient ~ dpa_canton,
                       merge(cases, patients, by.x = "patient", by.y = "id"),
                       length)
names(by_canton)[2] <- "casos"
by_canton$anio <- 2025
pobecu::pob_tasa(by_canton, "casos")
```

The view `v_patient` (with the DPA code of the canton) and the
computation of rates are explained, in Spanish, in the article [*Tasas
por cantón con FHIR y
pobecu*](https://f-slg.github.io/fhirviews/articles/tasas-pobecu.html).
