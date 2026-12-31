# fhirviews <img src="man/figures/logo.png" align="right" height="120" alt="fhirviews logo" />

**From FHIR resources to reproducible tables in R, and from SQL to FHIR through explicit mappings.**

**English** · [Español](https://github.com/f-slg/fhirviews/blob/main/README.es.md)

<!-- badges: start -->
[![CRAN](https://www.r-pkg.org/badges/version/fhirviews)](https://CRAN.R-project.org/package=fhirviews)
[![R-CMD-check](https://github.com/f-slg/fhirviews/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/f-slg/fhirviews/actions/workflows/R-CMD-check.yaml)
[![Documentation](https://github.com/f-slg/fhirviews/actions/workflows/pkgdown.yaml/badge.svg)](https://f-slg.github.io/fhirviews/)
[![SQL on FHIR: 144/144](https://img.shields.io/badge/SQL%20on%20FHIR-144%2F144-2a78d6.svg)](#conformance-and-tests)
[![FHIR R4](https://img.shields.io/badge/FHIR-R4-0F2233.svg)](https://hl7.org/fhir/R4/)
[![MIT license](https://img.shields.io/badge/license-MIT-blue.svg)](https://github.com/f-slg/fhirviews/blob/main/LICENSE.md)
[![DOI](https://zenodo.org/badge/DOI/10.5281/zenodo.24238725.svg)](https://doi.org/10.5281/zenodo.24238725)
<!-- badges: end -->

> **Status on 31 December 2026.** CRAN has **0.5.1**, with the Spanish API.
> **0.6.0** is prepared for CRAN and **has not been submitted**: it adds the
> English names. This README describes **0.6.0.9000**, the development version.
> Each walkthrough says which version it needs. Use fictitious data while you
> try things out.

**fhirviews** queries **HL7 FHIR R4** servers and turns their resources into
`data.frame`s using **SQL on FHIR** and **FHIRPath**. Define a view once, save it
as a `ViewDefinition` and reuse it on local files, server responses or
population-level exports.

The seven constructors in 0.5.1 and 0.6.0 cover **Patient, Observation,
Encounter, Condition, Immunization, Specimen and DiagnosticReport**.
This development branch accepts **143** R4 resource types for construction
from rows. Use `fhir_mapping_resources()` to check the evidence level for
each type. Explicit column, constant and reference mappings work with
a `data.frame` or a SQL query through DBI. JSON and NDJSON output preserve
the available decimal scale.

It is designed for clinical analysis, research, epidemiological surveillance and
teaching in R. It includes SMART on FHIR authentication, views for public health
and block-wise NDJSON processing, without installing Java or Spark.

The technical pipeline combines an HTTP client based on `httr2`, a FHIRPath
evaluator using `fhirpath.js` in V8, and an optional SQL translator for DuckDB.
The extraction definition is independent of the source: the same
`ViewDefinition` can be applied to resources fetched over REST or to local
files. Compatibility of the SQL engine is tested separately.

[Documentation](https://f-slg.github.io/fhirviews/) ·
[Reference](https://f-slg.github.io/fhirviews/reference/) ·
[What's new](https://f-slg.github.io/fhirviews/news/index.html) ·
[Report a problem](https://github.com/f-slg/fhirviews/issues/new/choose)

```mermaid
flowchart TB
    accTitle: fhirviews workflows with FHIR R4
    accDescr: A view projects FHIR resources into tables. A separate explicit mapping builds R4 resources from rows, preserves decimal scale and supports server profile validation.
    subgraph READ["FHIR → tables"]
        direction LR
        FHIR["FHIR R4<br/>server or files"] --> VIEW["ViewDefinition<br/>FHIRPath"]
        VIEW --> TABLE["Tables<br/>R and SQL"]
    end
    subgraph BUILD["Tables → FHIR R4"]
        direction LR
        ROWS["Rows<br/>R or DBI SQL"] --> MAP["Explicit<br/>mapping"]
        MAP --> MAKE["Type conversion and<br/>construction in R"]
        MAKE --> CHECK["Structural checks<br/>R or optional Rust component"]
        CHECK --> R4["Resources<br/>FHIR R4"]
        R4 --> OUT["JSON / NDJSON"]
        R4 --> PROFILE["Server profile<br/>validation"]
    end
```

Reading uses V8 or the experimental DuckDB translator. When constructing
resources from a projected table, explicitly map the columns and decide
how to handle missing or aggregated data.

## Contents

- [What problem it solves](#what-problem-it-solves)
  - [What you can do](#what-you-can-do)
- [Minimum concepts](#minimum-concepts)
- [Installation](#installation)
  - [Which version to install](#which-version-to-install)
  - [Install from CRAN](#install-from-cran)
  - [Install from GitHub](#install-from-github)
  - [System requirements](#system-requirements)
  - [Check the installation](#check-the-installation)
- [First steps](#first-steps)
  - [From a table to FHIR and back](#from-a-table-to-fhir-and-back)
  - [From FHIR to a table](#from-fhir-to-a-table)
- [Complete walkthroughs](#complete-walkthroughs)
  - [Walkthrough 1: from FHIR to a table](#walkthrough-1-from-fhir-to-a-table)
  - [Walkthrough 2: from SQL to FHIR](#walkthrough-2-from-sql-to-fhir)
  - [Walkthrough 3: query a server](#walkthrough-3-query-a-server)
- [Guide by topic](#guide-by-topic)
  - [Architecture and processing sequence](#architecture-and-processing-sequence)
  - [Semantics of a view](#semantics-of-a-view)
  - [Choosing how to process the data](#choosing-how-to-process-the-data)
  - [Processing files in blocks](#processing-files-in-blocks)
  - [Authentication and bulk export](#authentication-and-bulk-export)
  - [Keep patient keys separate across servers](#keep-patient-keys-separate-across-servers)
  - [Working with DuckDB](#working-with-duckdb)
  - [From SQL to FHIR: rules and cases](#from-sql-to-fhir-rules-and-cases)
  - [Public health views and terminologies](#public-health-views-and-terminologies)
- [Function reference](#function-reference)
  - [Spanish names](#spanish-names)
  - [All the functions](#all-the-functions)
  - [Connect to a server](#connect-to-a-server)
  - [Search and read](#search-and-read)
  - [Write to a server](#write-to-a-server)
  - [Export a population (Bulk Data)](#export-a-population-bulk-data)
  - [Read and save resources](#read-and-save-resources)
  - [Define views](#define-views)
  - [Run views](#run-views)
  - [Build resources from tables or SQL](#build-resources-from-tables-or-sql)
  - [Terminology](#terminology)
  - [Engine, conformance and RStudio](#engine-conformance-and-rstudio)
  - [Global options](#global-options)
- [Input and output formats](#input-and-output-formats)
- [Frequent errors](#frequent-errors)
  - [The most common ones](#the-most-common-ones)
  - [Other problems](#other-problems)
  - [Catching errors in a program](#catching-errors-in-a-program)
- [Frequently asked questions](#frequently-asked-questions)
- [Security, privacy and limitations](#security-privacy-and-limitations)
  - [Before using real data](#before-using-real-data)
  - [Validation and privacy](#validation-and-privacy)
  - [Known limitations](#known-limitations)
- [Place in the family of seven packages](#place-in-the-family-of-seven-packages)
- [Status, conformance and evidence](#status-conformance-and-evidence)
  - [Conformance and tests](#conformance-and-tests)
- [Guides and reference](#guides-and-reference)
- [Development and tests](#development-and-tests)
- [Contributing](#contributing)
- [Citing the package](#citing-the-package)
- [License](#license)

## What problem it solves

Imagine that you run disease surveillance for a district. The hospital hands you
a file with thousands of FHIR resources. Each diagnosis is a JSON object with
lists inside lists, and you need a table: one row per case, with the code, the
date and the patient. Writing that traversal by hand for each file is slow and
hard to review.

With fhirviews you write a **view**: "from the `Condition` resource I want these
four columns". The view is saved in a file, reviewed like any other document,
and gives the same table with a local file, with the answer of a server or with
an export of a whole population.

It also covers the opposite direction. If your data are in an SQL database and
another institution asks you for FHIR, you state which field each column goes to,
and the package builds the resources and checks their structure.

| Use it when | Look for another tool when |
|---|---|
| You have FHIR R4 resources in JSON, NDJSON or on a server and want tables. | Your data are FHIR XML, or R5 or R6. |
| You want the definition of the table written down and repeatable. | You need a FHIR server: this package is a client. |
| You have tables or SQL queries and must deliver R4 resources. | You want to convert any format automatically: here you write the mapping. |
| You work in R and do not want to install Java or Spark. | You need to anonymise data: fhirviews does not do it. |

### What you can do

| Need | Tools |
|---|---|
| Turn JSON, Bundles or R resources into tables | `view_create()`, `view_run()` |
| Query FHIR with automatic paging | `fhir_connect()`, `fhir_search()`, `fhir_read()` |
| Access protected servers | `fhir_auth_client()`, `fhir_auth_backend_service()`, `fhir_auth_interactive()` |
| Download a population with Bulk Data | `fhir_export()`, `fhir_export_status()` |
| Read NDJSON and gzip without holding the whole output in memory | `view_run_batches()` |
| Run a SQL-translatable view on NDJSON or Parquet | `view_run_duckdb()` — experimental |
| Query several tables with SQL | `view_duckdb()` — views evaluated with V8 and stored in one transaction |
| Build 143 R4 resource types from SQL queries or tables | `fhir_mapping()`, `fhir_from_table()`, `fhir_from_sql()` |
| Convert large queries in batches | `fhir_from_sql_batches()` |
| Find the fields and codes of a resource, and review a table before building | `fhir_mapping_fields()`, `fhir_mapping_codes()`, `fhir_mapping_check()` |
| Group resources in a Bundle and upload them to a server | `fhir_bundle()`, `fhir_upload()` |
| See earlier versions, change part of a resource and count results | `fhir_history()`, `fhir_patch()`, `fhir_count()` |
| Select the optional external Rust structural validator | `fhir_rust_component()` and the `component` argument |
| Save resources preserving original JSON decimals | `fhir_write()` — JSON or NDJSON |
| Start from public health views | `view_catalog()`, `view_template()` |
| Define cohorts with the codes of a ValueSet | `tx_expand()`, `view_with_valueset()` |
| Write and validate resources on the server | `fhir_create()`, `fhir_update()`, `fhir_delete()`, `fhir_validate()` |

A `ViewDefinition` describes the columns, filters and collections to extract,
using FHIRPath expressions. Keeping that definition next to the analysis makes
the transformation decisions explicit and easier to review.

## Minimum concepts

| Term | What it means here |
|---|---|
| **FHIR** | HL7 standard to exchange health data. This package uses version **R4** (4.0.1). |
| **Resource** | A record in JSON: a patient (`Patient`), a result (`Observation`), a diagnosis (`Condition`). |
| **Reference** | The link from one resource to another. `Patient/p1` points to the patient with `id` `p1`. |
| **Bundle** | An envelope that carries several resources together. |
| **NDJSON** | Text file with one JSON resource per line. It is the format of bulk exports. |
| **FHIRPath** | Short language to point to a part of a resource: `name.family`, `birthDate`. |
| **SQL on FHIR** | Specification that defines how to go from resources to tables. |
| **ViewDefinition** or **view** | The document that states which resource, which filters and which columns. |
| **CodeableConcept** and **Coding** | A concept with its text and one or more codes. Each code has its `system`, which says which catalog it comes from. |
| **ValueSet** | List of codes for a specific use. |
| **Required binding** | FHIR rule: that field only accepts the codes of its value set. |
| **Profile** | Additional rules of a country or institution on a base resource. |
| **SMART on FHIR** | Way to log in to protected servers, based on OAuth2. |
| **Bulk Data** or `$export` | Download of the data of a population as NDJSON files. |
| **Mapping** | In this package, the list of which column goes to which FHIR field. |

## Installation

### Which version to install

| Version | Where it is | What it has |
|---|---|---|
| **0.5.1** | CRAN | 50 functions with Spanish names. Builds seven resource types from tables. |
| **0.6.0** | GitHub, main branch. Prepared for CRAN, not submitted | The same, with English and Spanish names: 100 functions. Messages and help in English. |
| **0.6.0.9000** | GitHub, in development | 122 functions. Builds 143 resource types, reads strict JSON, uploads in groups, counts, patches and shows the history. |

If you start today and prefer the published version, install 0.5.1 and use the
Spanish names. Several revisions share the number 0.6.0.9000: write down the
commit. The [full version history](#status-conformance-and-evidence) is below.

### Install from CRAN

The client and the V8 engine require **R ≥ 4.1.0**. Install the released
version from CRAN:

```r
install.packages("fhirviews")
```

### Install from GitHub

You need the `pak` package. Install each version in a separate library if you do
not want to replace the one from CRAN.

```r
install.packages("pak")  # once

# 0.6.0: prepared for CRAN, not published there yet
pak::pak("f-slg/fhirviews@73ca3290824a80a9f3fc2d0278fc5cf0dfee1a7b")

# 0.6.0.9000: the development version described in this README
pak::pak("f-slg/fhirviews@3a61359b9fabc496bf7598023e542409aec85cf7")
```

Retain `sessionInfo()`, the commit and the identity of the data and views.
Installing from GitHub is not the same as publication on CRAN. The earlier
candidate with the strict reader and the frozen tarballs are described in the
[evidence](https://github.com/f-slg/fhirviews/blob/main/documentacion/EVIDENCE.md).

### System requirements

FHIRPath is evaluated with [fhirpath.js](https://github.com/HL7/fhirpath.js),
bundled with the package, through [V8](https://cran.r-project.org/package=V8).
On systems with binaries available, installing V8 needs no extra steps. If you
build from source, see its
[installation instructions](https://github.com/jeroen/V8#installation).

| System | What to do |
|---|---|
| Windows and macOS | CRAN offers V8 and duckdb already compiled. `install.packages()` is enough. |
| Linux | R usually compiles packages. For V8, follow its instructions or use a repository with binaries for your distribution. |

Install the optional dependencies that your workflow needs:

| Feature | Additional packages |
|---|---|
| DuckDB tables and SQL engine | `DBI`, `duckdb` ≥ 1.5.5; the current DuckDB version requires R ≥ 4.2 |
| Lazy queries on DuckDB | The above, plus `dplyr` and `dbplyr` |
| SMART Backend Services, with a signed JWT | `jose`, `openssl` |
| Interactive login, with PKCE | `httpuv` |
| RStudio addins and Connections pane | `rstudioapi` |

```r
# Example: enable DuckDB
install.packages(c("DBI", "duckdb"))
```

### Check the installation

This block works offline and without optional packages. It needs 0.6.0 or later;
in 0.5.1 the functions are called `fhirviews_motor()` and `vista_conformidad()`.

```r
library(fhirviews)
packageVersion("fhirviews")
#> [1] '0.6.0.9000'
fhirviews_engine()
#> FHIRPath engine:   v8
#> fhirpath.js:       5.2.2
#> V8:                12.4.254.21
view_conformance("basic.json")
#> SQL on FHIR test suite (FHIR/sql-on-fhir.js@6677c20, 2026-07-09)
#> fhirviews 0.6.0.9000 · fhirpath.js 5.2.2
#>
#>   shareable       11 of  11 passed
#>   total           11 of  11 passed
```

If you see the version of fhirpath.js and no failed tests, the package and V8
work. To find out whether your version has a given function:

```r
"fhir_upload" %in% getNamespaceExports("fhirviews")
#> [1] TRUE
```

`FALSE` means that you have 0.5.1 or 0.6.0.

## First steps

### From a table to FHIR and back

**Version: 0.5.1 or later.** It uses the Spanish names, the only ones in 0.5.1.

An offline two-patient round trip using invented IDs, the explicit Patient
constructor and V8. No server, optional packages or real data.

```r
library(fhirviews)

datos <- data.frame(pid = c("demo-p1", "demo-p2"),
                    sexo = c("female", "male"))
mapa <- fhir_mapa("Patient", c(id = "pid", gender = "sexo"))
recursos <- fhir_desde_tabla(datos, mapa)

vista <- vista_crear("Patient", c(sexo = "gender"))
tabla <- vista_ejecutar(recursos, vista)

stopifnot(identical(tabla$id, datos$pid),
          identical(tabla$sexo, datos$sexo))
tabla
#>        id   sexo
#> 1 demo-p1 female
#> 2 demo-p2   male
```

This reconciles the two IDs and mapped field only; not general round-trip
equivalence or profile validation.

### From FHIR to a table

**Version: 0.6.0 or later.**

The English function names below require the pinned **0.6.0 corrective
source** (Spanish equivalents also work). For published CRAN 0.5.1
use the Spanish API example above.

This example uses **fictitious data bundled with the package**. Once installed,
it works offline and needs no optional dependencies.

```r
library(fhirviews)

file <- system.file("extdata", "caso_clinico.ndjson", package = "fhirviews")

signs <- view_create(
  "Observation",
  c(date  = "effective.ofType(dateTime)",
    measure = "code.text",
    value  = "value.ofType(Quantity).value",
    unit = "value.ofType(Quantity).unit"),
  where = "value.ofType(Quantity).exists()"
)

table <- view_run(file, signs)
table[, c("id", "measure", "value", "unit")]
#>          id                 measure  value              unit
#> 1  obs-temp    Temperatura corporal  38.40                °C
#> 2    obs-fr Frecuencia respiratoria  20.00 respiraciones/min
#> 3    obs-fc     Frecuencia cardíaca 102.00       latidos/min
#> 4 obs-tumor        Tamaño del tumor   3.50                cm
#> 5   obs-bsa     Superficie corporal   1.77                m2
```

The view selects `Observation`, keeps those with a `valueQuantity` and extracts
four columns (date, measure, value and unit). `view_create()` adds the resource
key in `id`. You can also start from a view in the catalog:

```r
catalog_table <- view_run(file, view_template("vital_signs"))
head(catalog_table)
#>         id patient encounter status                      date   code
#> 1   obs-pa patient encounter  final 2025-03-20T07:30:00-05:00 8480-6
#> 2   obs-pa patient encounter  final 2025-03-20T07:30:00-05:00 8462-4
#> 3 obs-temp patient encounter  final 2025-03-20T07:30:00-05:00 8310-5
#> 4   obs-fr patient encounter  final 2025-03-20T07:30:00-05:00 9279-1
#> 5   obs-fc patient encounter  final 2025-03-20T07:30:00-05:00 8867-4
#> 6  obs-bsa patient      <NA>  final                2025-07-01 8277-6
#>               description  value              unit ucum_unit
#> 1       Presión sistólica 128.00              mmHg    mm[Hg]
#> 2      Presión diastólica  84.00              mmHg    mm[Hg]
#> 3    Temperatura corporal  38.40                °C       Cel
#> 4 Frecuencia respiratoria  20.00 respiraciones/min      /min
#> 5     Frecuencia cardíaca 102.00       latidos/min      /min
#> 6     Superficie corporal   1.77                m2        m2

# Save the definition as JSON to version or share it
view_text <- view_json(signs)
writeLines(view_text, "vital-signs.json")
reusable_view <- view_read("vital-signs.json")
```

## Complete walkthroughs

These are three cases from start to finish. All of them use fictitious data. You
can copy the blocks in order.

### Walkthrough 1: from FHIR to a table

**Version: 0.6.0 or later.** We start from the clinical case included in the
package: a fictitious person with their visits, results and diagnoses. The texts
of the case are in Spanish.

**Step 1. See what is in the file.** `fhir_resources()` reads it and summarises the types.

```r
library(fhirviews)
file <- system.file("extdata", "caso_clinico.ndjson", package = "fhirviews")
case <- fhir_resources(file)
length(case)
#> [1] 60
head(sort(table(vapply(case, function(r) r$resourceType, "")), decreasing = TRUE), 4)
#>
#>  Observation    Encounter Immunization Practitioner
#>           12            3            3            3
```

**Step 2. Try the expressions.** `view_fhirpath()` evaluates a path on each
resource. You learn what it returns before you write the view.

```r
patients <- case[vapply(case, function(r) r$resourceType == "Patient", NA)]
view_fhirpath(patients, "birthDate")
#> [1] "1979-03-12"
view_fhirpath(patients, "name.where(use = 'official').given")
#> [[1]]
#> [1] "Luis"    "Alberto"
```

The second path gives two values, because the person has two given names. In a
table that does not fit in one cell: choose one, join them or open one row per
value.

**Step 3. Define the patient view.** `join(' ')` joins the names.

```r
patient_view <- view_create("Patient", c(
  given      = "name.where(use = 'official').given.join(' ')",
  family     = "name.where(use = 'official').family",
  sex        = "gender",
  birth_date = "birthDate"
))
patient_table <- view_run(case, patient_view)
patient_table
#>        id        given           family  sex birth_date
#> 1 patient Luis Alberto Paredes Cevallos male 1979-03-12
```

**Step 4. Define the diagnosis view.** `getReferenceKey(Patient)` gives the `id`
of the patient, which joins the tables. The filter by `system` separates the
ICD-10 codes from the others.

```r
diagnosis_view <- view_create("Condition", c(
  patient = "subject.getReferenceKey(Patient)",
  icd10   = "code.coding.where(system = 'http://hl7.org/fhir/sid/icd-10').code.first()",
  text    = "code.text",
  status  = "clinicalStatus.coding.code.first()",
  onset   = "onset.ofType(dateTime)"
))
diagnoses <- view_run(case, diagnosis_view)
diagnoses[, c("id", "patient", "icd10", "status", "onset")]
#>                 id patient icd10   status      onset
#> 1  condition-intox patient A05.9 resolved 2025-03-17
#> 2 condition-cancer patient C50.4   active 2025-05-13
```

**Step 5. Join the tables.** They are ordinary `data.frame`s now.

```r
joined <- merge(diagnoses, patient_table, by.x = "patient", by.y = "id")
joined[, c("icd10", "status", "family", "sex")]
#>   icd10   status           family  sex
#> 1 A05.9 resolved Paredes Cevallos male
#> 2 C50.4   active Paredes Cevallos male
```

**Step 6. Open a list into several rows.** With `for_each` there is one row per
element. Here, one per identifier of the patient. `use` and `value` are read from
each identifier; `id` comes from the patient.

```r
view_run(case, view_create(
  "Patient", c(use = "use", value = "value"), for_each = "identifier"
))
#>        id      use      value
#> 1 patient official 9900000017
#> 2 patient    usual  HC-000123
```

**Step 7. Save the view and the table.** The view as JSON is the record of how
the table was made. Dates stay as text because FHIR allows incomplete dates, such
as `2025-03`.

```r
folder <- tempfile("analysis-")
dir.create(folder)
writeLines(view_json(diagnosis_view), file.path(folder, "diagnoses.json"))
write.csv(diagnoses, file.path(folder, "diagnoses.csv"), row.names = FALSE)

# Whoever receives the view gets the same table
again <- view_run(case, file.path(folder, "diagnoses.json"))
identical(again, diagnoses)
#> [1] TRUE
```

### Walkthrough 2: from SQL to FHIR

**Version: 0.6.0.9000.** It uses functions that are not in 0.5.1 or 0.6.0:
`fhir_mapping_fields()`, `fhir_mapping_codes()`, `fhir_mapping_check()` and
`fhir_upload()`. For those versions follow the
[complete SQL example](#complete-sql-example). You need `DBI` and `RSQLite`.

**Step 1. The source tables.** Two fictitious tables with the usual defects: sex
as `F` and `M`, and a date written in another way.

```r
db <- DBI::dbConnect(RSQLite::SQLite(), ":memory:")
DBI::dbWriteTable(db, "people", data.frame(
  id = c("p1", "p2", "p3"), sex = c("F", "M", "F"),
  born = c("1990-05-01", "1985-03-12", "30/07/2001"),
  family = c("Paredes", "Muñoz", "Vega")
))
DBI::dbWriteTable(db, "vaccinations", data.frame(
  id = c("v1", "v2", "v3"), person = c("p1", "p2", "p3"),
  vaccine = c("INF", "INF", "INF"), given = c(1L, 1L, 0L),
  day = c("2026-01-14", "2026-01-15", "2026-01-15"),
  reason = c(NA, NA, "Fever")
))
```

**Step 2. Find out which fields you need.** The rows that share a `choice` are
alternatives: one is enough.

```r
fhir_mapping_fields("Immunization", required = TRUE)[, c("field", "type", "choice")]
#>                field            type        choice
#> 1                 id              id          <NA>
#> 2             status            code          <NA>
#> 3        vaccineCode CodeableConcept          <NA>
#> 4            patient       Reference          <NA>
#> 5 occurrenceDateTime        dateTime occurrence[x]
#> 6   occurrenceString          string occurrence[x]
fhir_mapping_codes("Immunization", "status")$code
#> [1] "completed"        "entered-in-error" "not-done"
fhir_mapping_codes("Patient", "gender")$code
#> [1] "male"    "female"  "other"   "unknown"
```

**Step 3. Write the queries and the mappings.** The query translates the codes.
The mapping says which field each column goes to. `references` turns `p1` into
`Patient/p1`.

```r
people_sql <- "
  SELECT id, born, family,
         CASE sex WHEN 'F' THEN 'female' WHEN 'M' THEN 'male' ELSE 'unknown' END AS sex
  FROM people"
people_mapping <- fhir_mapping("Patient", c(
  id = "id", gender = "sex", birthDate = "born", "name[0].family" = "family"
))

vaccinations_sql <- "
  SELECT id, person, vaccine, day, reason,
         CASE given WHEN 1 THEN 'completed' WHEN 0 THEN 'not-done' END AS status
  FROM vaccinations"
vaccinations_mapping <- fhir_mapping("Immunization", c(
    id = "id", status = "status", "patient.reference" = "person",
    "vaccineCode.coding[0].code" = "vaccine", occurrenceDateTime = "day",
    "statusReason.text" = "reason"
  ),
  constants = list(
    "vaccineCode.coding[0].system" = "https://example.org/fhir/CodeSystem/vaccines"
  ),
  references = c("patient.reference" = "Patient")
)
```

The `system` address is fictitious. With your data use the real catalog, for
example CVX, SNOMED CT or ATC.

**Step 4. Review the rows before building.**

```r
people <- DBI::dbGetQuery(db, people_sql)
fhir_mapping_check(people, people_mapping)
#>   row id     field                    message
#> 1   3 p3 birthDate Invalid FHIR date or time.
```

The package does not guess: `03/07/2001` could be March or July. You know the
data, so you decide.

```r
wrong <- grepl("/", people$born)
people$born[wrong] <- format(as.Date(people$born[wrong], "%d/%m/%Y"))
nrow(fhir_mapping_check(people, people_mapping))
#> [1] 0
```

Zero problems: the table is ready.

**Step 5. Build the resources and look at the result.** A view turns them back
into a table to check that each value is in its place.

```r
resources <- c(
  fhir_from_table(people, people_mapping),
  fhir_from_sql(db, vaccinations_sql, vaccinations_mapping)
)
resources
#> <fhir_resources> 6 resources
#>   Immunization: 3
#>   Patient: 3
view_run(resources, view_create("Immunization", c(
  patient = "patient.getReferenceKey(Patient)", status = "status",
  day = "occurrence.ofType(dateTime)", reason = "statusReason.text"
)))
#>   id patient    status        day reason
#> 1 v1      p1 completed 2026-01-14   <NA>
#> 2 v2      p2 completed 2026-01-15   <NA>
#> 3 v3      p3  not-done 2026-01-15  Fever
```

**Step 6. Save.** NDJSON has one resource per line.

```r
output <- tempfile(fileext = ".ndjson")
fhir_write(resources, output)
readLines(output, n = 1)
#> [1] "{\"resourceType\":\"Patient\",\"id\":\"p1\",\"gender\":\"female\",\"birthDate\":\"1990-05-01\",\"name\":[{\"family\":\"Paredes\"}]}"
```

**Step 7. Upload and check.** The output of this step comes from a **simulated**
FHIR server that ran on the same computer, only for this README. On your server
the addresses and messages will differ.

```r
con <- fhir_connect("http://localhost:8099/fhir")
fhir_validate(con, resources[1])
#> Valid (0 warnings).
#>   severity    code          location message
#> 1 information informational <NA>     No issues detected during validation
result <- fhir_upload(con, resources, progress = FALSE)
result[, c("type", "id", "status", "ok")]
#>           type id status   ok
#> 1      Patient p1    201 TRUE
#> 2      Patient p2    201 TRUE
#> 3      Patient p3    201 TRUE
#> 4 Immunization v1    201 TRUE
#> 5 Immunization v2    201 TRUE
#> 6 Immunization v3    201 TRUE
fhir_count(con, "Immunization", patient = "p1")
#> [1] 1
DBI::dbDisconnect(db)
```

`fhir_upload()` sends the patients first, because the vaccinations point to them.
With the default method, `PUT`, repeating the upload replaces the resources and
does not create copies. It also **replaces** what someone else may have changed in
them. On a shared server, an `id` such as `p1` may belong to another patient: use
a prefix of your own or `method = "POST"`.

The long guide, with laboratory results and upload in batches, is
`vignette("sql-to-fhir")`. You can also read its
[source in the repository](https://github.com/f-slg/fhirviews/blob/3a61359b9fabc496bf7598023e542409aec85cf7/vignettes/sql-to-fhir.Rmd).
It is not on the website yet.

### Walkthrough 3: query a server

**Version: 0.6.0.9000.** The functions of steps 1, 3 and 4 exist since 0.6.0;
`fhir_count()`, `fhir_history()` and the `version` argument belong to the
development version. The output comes from the same simulated server, with three
fictitious patients and three results.

**Step 1. Connect and see what it supports.**

```r
con <- fhir_connect("http://localhost:8099/fhir")
con
#> <fhir_connection> http://localhost:8099/fhir
#>   Server:         Servidor simulado 1
#>   FHIR version:   4.0.1
fhir_capabilities(con)
#>       resource                              interactions  search_params
#> 1      Patient read, search-type, create, update, delete gender, family
#> 2  Observation read, search-type, create, update, delete  patient, code
#> 3 Immunization read, search-type, create, update, delete        patient
```

**Step 2. Count before downloading.**

```r
fhir_count(con, "Observation")
#> [1] 3
```

**Step 3. Search.** `_count` is the page size. Here the server delivers two pages
and the function gathers them.

```r
patients <- fhir_search(con, "Patient", `_count` = 2, progress = FALSE)
patients
#> <fhir_resources> 3 resources
#>   Patient: 3
view_run(patients, view_create("Patient", c(
  family = "name.family.first()", sex = "gender", birth_date = "birthDate"
)))
#>   id  family    sex birth_date
#> 1 a1 Paredes female 1990-05-01
#> 2 a2    Vega   male 1985-03-12
#> 3 a3 Salazar female 2001-07-30
```

**Step 4. Search and build the table in one step.** The parameters filter on the
server. The `where` of a view filters after downloading.

```r
glucose <- fhir_view(con, view_create("Observation", c(
  patient = "subject.getReferenceKey(Patient)",
  value = "value.ofType(Quantity).value", unit = "value.ofType(Quantity).unit"
)), patient = "a1", progress = FALSE)
glucose
#>   id patient value  unit
#> 1 g1      a1    98 mg/dL
#> 2 g3      a1   104 mg/dL
```

**Step 5. Correct a resource without overwriting the changes of others.** With
`version = TRUE`, the server rejects the update if someone changed the resource
since you read it.

```r
ana <- fhir_read(con, "Patient/a1")
ana$birthDate <- "1990-05-11"
ana2 <- fhir_update(con, ana, version = TRUE)
ana2$meta$versionId
#> [1] "2"

# `ana` is still version 1: the second update is rejected
fhir_update(con, ana, version = TRUE)
#> Error:
#> ! The resource was not updated: the server reported a conflict when expecting
#>   version "1".
#> ℹ Another person or system probably changed it after you read it. Read it again with
#>   `fhir_read()`, apply your changes and send it again.
#> Caused by error:
#> ! The server responded 412 Precondition Failed.
#> ✖ PUT http://localhost:8099/fhir/Patient/a1
fhir_history(con, "Patient/a1", progress = FALSE)[, c("version", "method", "deleted")]
#>   version method deleted
#> 1 2       PUT    FALSE
#> 2 1       PUT    FALSE
```

The next section explains how paging works, and protected servers are
[further below](#authentication-and-bulk-export).

#### How the query works, with a public server

The following example uses a public test server and needs an internet
connection:

```r
con <- fhir_connect("https://hapi.fhir.org/baseR4")

patients <- fhir_search(
  con, "Patient", `_count` = 20, max_pages = 2, progress = FALSE
)

patient_view <- view_create(
  "Patient", c(sex = "gender", birth_date = "birthDate")
)
view_run(patients, patient_view)
```

The search follows the server's `next` links. `_count` requests the page size;
`max_pages` limits the number of pages downloaded. Availability and results of
public servers may vary.

```mermaid
sequenceDiagram
    autonumber
    participant R as R session
    participant C as httr2 client
    participant S as FHIR server
    R->>C: fhir_search(con, type, parameters)
    C->>S: GET with search parameters
    S-->>C: Bundle with entry, total and next link
    loop While there is a next link and max_pages is not reached
        C->>S: GET the next URL
        S-->>C: Next Bundle
    end
    C-->>R: fhir_recursos with resources and source JSON
    R->>R: view_run(resources, view)
    Note over C,S: A repeated next link stops paging with a warning
```

Paging follows the link provided by the server; it does not compute page
numbers. The connection's headers and token are restricted to its FHIR base
URL. Bulk Data files have their own origin and authorisation policy.

Use `fhir_capabilities(con)` to see the resources and operations the server
supports, `fhir_read()` to read a specific resource and `fhir_get_everything()` to
request `$everything`. In RStudio, the **Connections** pane lets you browse
resources, and the addins run FHIR requests or views from the editor.

## Guide by topic

### Architecture and processing sequence

Extraction is split into four layers. The client fetches resources; the
definition declares the extraction; the engines produce rows; the consumer
decides how to store, summarise or query the result.
[Construction from SQL](#from-sql-to-fhir-rules-and-cases) has its own mapping and checks.

```mermaid
flowchart TB
    subgraph EN["1. Input"]
        REST["FHIR R4 server"]
        FILE["JSON, Bundle, NDJSON or gzip"]
        PAR["Parquet"]
    end
    subgraph AC["2. Access and definition"]
        HTTP["httr2: REST, SMART and Bulk Data"]
        RES["fhir_resources(): lists and source JSON"]
        VIEW["ViewDefinition: resource, where, select and constant"]
        VALID["view_validate(): structure and expressions"]
    end
    subgraph EX["3. Execution"]
        V8["view_run(): fhirpath.js in V8"]
        LOT["view_run_batches(): incremental reading and V8"]
        SQL["view_run_duckdb(): experimental SQL translation"]
    end
    subgraph OUT["4. Consumption"]
        DF["Complete data.frame"]
        CB["callback(table, batch)"]
        DB["DuckDB table or lazy query"]
        DBI["DBI tables in one transaction"]
    end
    REST --> HTTP --> RES
    FILE --> RES --> V8 --> DF
    FILE -->|"NDJSON and gzip only"| LOT --> CB
    HTTP -->|"Exported files"| LOT
    HTTP -->|"Exported files"| SQL
    FILE -->|"NDJSON"| SQL
    PAR --> SQL
    VIEW --> VALID
    VALID --> V8
    VALID --> LOT
    VALID --> SQL
    SQL --> DF
    SQL --> DB
    V8 -->|"view_duckdb"| DBI
```

To build a reproducible analysis, follow this sequence:

1. **Identify the input:** server, files and expected FHIR version.
2. **Define the view:** resource, filters, columns, types and list expansion.
3. **Check a sample:** compare the rows with the original JSON using V8.
4. **Choose the execution:** in-memory table, blocks or SQL over files.
5. **Control persistence:** a transaction or a temporary destination, depending on the consumer.
6. **Reconcile results:** included and excluded events, references and aggregates.
7. **Keep evidence:** view JSON, input identity, versions and checks.

Batch evaluation in `view_run()` groups V8 calls for resources that are
already loaded. Block-wise reading in `view_run_batches()` also splits the
input file; these are two different levels of processing.

### Semantics of a view

A `ViewDefinition` describes a declarative transformation. It is not a SQL
query written by the user: its paths are FHIRPath expressions, and the engine
applies them to resources of the type given in `resource`.

| Element | Responsibility | Effect on rows |
|---|---|---|
| `resource` | Choose the input FHIR type | Other types are ignored |
| `where` | Evaluate boolean conditions on the resource | Drops resources that do not match |
| `column` | Evaluate a path and give it a name and type | Adds columns to the current context |
| `forEach` | Iterate over a collection | One row per element; none if empty |
| `forEachOrNull` | Iterate, keeping the context when there are no elements | Keeps one row with missing values |
| `select` | Compose nested extractions | Parts are combined within the same source |
| `unionAll` | Concatenate branches with compatible columns | Keeps the rows of every branch, including duplicates |
| `constant` | Declare parameters used by the expressions | Lets you adjust filters without rewriting paths |
| `repeat` | Traverse nested structures along the declared paths | Expands descendants to extract rows from recursive structures |
| `collection: true` | Keep several values in one column | Produces a list column |

```mermaid
flowchart TD
    A["Resources of the declared type"] --> B["Evaluate where"]
    B --> C["Walk select"]
    C --> D["column: evaluate paths"]
    C --> E["forEach: expand collection"]
    C --> F["unionAll: run branches"]
    E --> G["Evaluate columns on the child element"]
    D --> H["Combine rows per source resource"]
    G --> H
    F --> H
    H --> I["Apply types and build the data.frame"]
```

A scalar column that returns several values raises an error: declare
`collection: true` to keep them, or use an expression that returns a single
value. Two collections expanded in sibling parts can multiply the rows of a
resource, so check both cardinality and keys before counting events or joining
tables. `%rowIndex` gives the index of the element within its expansion context;
it does not replace the resource key.

#### A view with several levels

`view_create()` covers views of one level. To combine parts, write the
`ViewDefinition` as an R list or as JSON and read it with `view_read()`. This
example uses a constant, a filter and a list that opens into rows:

```r
nested_view <- view_read(list(
  resource = "Condition",
  constant = list(list(name = "icd", valueString = "http://hl7.org/fhir/sid/icd-10")),
  where = list(list(path = "clinicalStatus.exists()")),
  select = list(
    list(column = list(list(name = "id", path = "getResourceKey()", type = "id"))),
    list(forEach = "code.coding.where(system = %icd)",
         column = list(list(name = "code", path = "code", type = "code")))
  )
))
view_run(system.file("extdata", "caso_clinico.ndjson", package = "fhirviews"),
         nested_view)
#>                 id  code
#> 1  condition-intox A05.9
#> 2 condition-cancer C50.4
```

### Choosing how to process the data

| Situation | Function | Where the result goes |
|---|---|---|
| Resources and table fit in memory | `view_run()` | A complete `data.frame` |
| You want to read NDJSON or gzip in blocks with FHIRPath in V8 | `view_run_batches()` | To the `callback(table, batch)` function you define |
| You have NDJSON or Parquet and a view supported by the SQL translator | `view_run_duckdb()` | In R, a DuckDB table or a lazy query |
| You want to query several views evaluated with V8 together | `view_duckdb()` | Tables in a DBI connection |

Block-wise processing limits the input read at each step. Total memory also
depends on the rows produced by the view and on what your function keeps. In
DuckDB, use `table` or `lazy = TRUE` to avoid bringing the whole output into
R.

### Processing files in blocks

This complete example walks through the bundled file and prints a summary per
block. The processing function can write each table to a database or compute
aggregates:

```r
file <- system.file("extdata", "caso_clinico.ndjson", package = "fhirviews")
view <- view_create("Observation", c(measure = "code.text"))

totals <- view_run_batches(
  file, view,
  callback = function(table, batch) {
    cat("Batch", batch, ":", nrow(table), "rows\n")
  },
  batch_size = 20
)
#> Batch 1 : 8 rows
#> Batch 2 : 2 rows
#> Batch 3 : 2 rows
totals
#> $batches
#> [1] 3
#>
#> $resources
#> [1] 60
#>
#> $rows
#> [1] 12
```

For your own export, replace `file` with your NDJSON or `.ndjson.gz` paths.
The return value contains `batches`, `resources` and `rows`; the results of the `callback()` function are discarded.

#### Strict contract before writing

Set `strict = TRUE` and declare `type` in **every** column. The contract is
checked up front and must match across the branches of `unionAll`:

```r
view <- view_read(list(
  resource = "Observation",
  where = list(list(path = "value.ofType(Quantity).exists()")),
  select = list(list(column = list(
    list(name = "id", path = "getResourceKey()", type = "id"),
    list(name = "value", path = "value.ofType(Quantity).value", type = "decimal")
  )))
))

view_run_batches(
  file, view,
  callback = function(table, batch) {
    cat("Checked batch:", batch, "Rows:", nrow(table), "\n")
  },
  batch_size = 20, strict = TRUE
)
#> Checked batch: 1 Rows: 3
#> Checked batch: 2 Rows: 1
#> Checked batch: 3 Rows: 1
```

Every value is validated **before** the block is delivered. Numeric strings are
not converted to numbers, nor numbers to strings. Integers must be finite,
integral and representable in R; the ranges of `positiveInt` and `unsignedInt`
are enforced. Non-finite numbers are rejected in the input and in the results
before serialisation could turn them into missing values. Decimals must be
finite. Missing values become typed `NA`s, and collection elements are checked
too. Text types do not validate the format of dates, URIs or clinical codes
here.

An error of class `fhirviews_error_lotes` has fields with Spanish names: `bloque`,
`fase`, `indice_archivo`, `completados` and, where relevant, `columna`,
`tipo_esperado` and `motivo` (block, phase, file index, completed blocks,
column, expected type and reason). The phase distinguishes `esquema`, `lectura`,
`evaluacion` and `procesar` (schema, reading, evaluation and processing).
Messages omit the values and the original error from the destination. Block 0
means an incompatible definition detected before reading.

With `strict = FALSE`, the usual behaviour applies: types can be inferred per
block, and incompatible conversions may produce warnings and keep the values
unconverted.

```mermaid
sequenceDiagram
    autonumber
    participant L as NDJSON reader
    participant V as V8 engine
    participant T as Strict contract
    participant P as callback
    L->>T: Check type and collection before reading
    loop For each block of lines
        L->>L: Parse resources and check finite numbers
        L->>V: Evaluate filters and columns
        V->>T: Validate values before converting
        alt Compatible block
            T-->>V: Columns with declared types
            V-->>L: Table and release of nodes
            L->>P: Deliver table and block number
            P-->>L: Return without error
            L->>L: Update completed counters
        else Incompatible value or cardinality
            T-->>L: Structured error
            Note over L,P: The rejected block is not delivered to the consumer
        end
    end
```

The error stops the run. Upfront validation protects the delivery of the block;
the atomicity of whatever `callback()` writes depends on the destination and on
the transaction set up by the consumer.

#### Recovery and partial writes

`view_run_batches()` stops the load on failure and does not retry writes.
The block that fails in `callback()` may have been partially written. The
`completados` counters count calls that returned without error; they do not
confirm persistence and are not a safe checkpoint for skipping blocks.

The following example uses fictitious data and a temporary DuckDB database. It
runs a load inside a transaction, forces a failure after writing, checks the
rollback and repeats the full load twice:

```r
# Requires DBI and duckdb; needs no server and no DuckDB JSON extension
source(system.file("examples", "batches-transaction.R", package = "fhirviews"))
#> Rollback checked; two full loads kept 5 rows without duplicates.
```

The strategy replaces the whole result within the same transaction, so a retry
does not add another copy. It does not deduplicate events already present in
the input. To use another database, check its transaction support and limits.
For files or destinations without rollback, write to a new temporary folder and
publish the set only after validating the full load. Keep the input, its order,
the view and the block size; do not resume with a blind `append` onto partial
output.

```mermaid
sequenceDiagram
    autonumber
    participant R as Load in R
    participant B as Database
    R->>B: BEGIN and replace the result within the transaction
    loop Validated blocks
        R->>B: Insert rows
    end
    alt The whole load succeeds
        R->>B: COMMIT
        B-->>R: New result persisted
    else Reading, evaluation or writing fails
        R->>B: ROLLBACK
        B-->>R: Previous result kept
        R->>R: Fix the cause and repeat the whole load
    end
```

### Authentication and bulk export

For SMART Backend Services, first register the client and its public key with
the authorisation server. The private key must be RSA with at least 2048 bits,
or EC P-384.

```r
# Replace the URL, the client ID and the key with those of your environment
con <- fhir_connect(
  "https://fhir.hospital.example/r4",
  auth = fhir_auth_backend_service(
    "surveillance-dashboard", "~/.keys/private.pem",
    scopes = "system/*.rs", kid = "key-2026"
  )
)

# Start the job and keep its reference before downloading
exp <- fhir_export(
  con, "patient", types = c("Patient", "Condition"),
  dir = "export", wait = FALSE
)
exp <- fhir_export_status(exp, wait = TRUE)
```

The client obtains and renews the token. The export honours `Retry-After` and
checks the NDJSON it receives before recording each file as complete: JSON
content, resource type and count when the manifest includes it. gzip files are
also supported.

If a download is interrupted, run
`exp <- fhir_export_status(exp, wait = TRUE)` again, keeping the object and
the folder. Complete files from the same job are reused if their checksum
matches; missing or altered files are downloaded again. Each incomplete file
restarts from the beginning. Recovery depends on the server keeping the job and
its download URLs.

```mermaid
sequenceDiagram
    autonumber
    participant R as R session
    participant A as Authorisation server
    participant F as FHIR server
    participant D as Local files
    R->>A: Request a token with SMART credentials
    A-->>R: access_token and expiry
    R->>F: GET Patient/$export with Prefer respond-async
    F-->>R: 202 and Content-Location
    loop Until finished or max_wait is reached
        R->>F: Poll Content-Location
        F-->>R: 202 with Retry-After, or 200 with manifest
    end
    loop For each ready file in the manifest
        R->>D: Check job identity and checksum
        alt Complete reusable file
            D-->>R: Use local file
        else Missing or altered file
            R->>F: Download output URL as authorised
            F-->>R: NDJSON or gzip
            R->>R: Validate JSON, type and declared count
            R->>D: Publish complete file and checksum record
        end
    end
    Note over R,D: A failed download keeps the previous complete files
```

The manifest is the contract for the download, not a guarantee of clinical
quality. Content validation and the checksum verify different things: the first
checks that the NDJSON is as expected; the second detects changes to the local
file between retries. Recovery works on whole files, without resuming partial
bytes or guaranteeing that the server's URLs are still valid.

*Client credentials* with a secret and interactive login with PKCE are also
available. See the
[authentication and Bulk Data guide](https://f-slg.github.io/fhirviews/articles/servers-and-volume.html).

### Keep patient keys separate across servers

Two servers can both have a patient named `Patient/p`. In this development
example, the file came from server A. The first reference is relative to A.
The second belongs to B, so the result contains `NA` and a warning.
Both URLs are examples. The code works offline.

```r
library(fhirviews)
stopifnot("fhir_resources_strict" %in% getNamespaceExports("fhirviews"),
          "server" %in% names(formals(view_run)))
x <- fhir_resources_strict(c(
  '{"resourceType":"Observation","subject":{"reference":"Patient/p"}}',
  '{"resourceType":"Observation","subject":{"reference":"https://b.example/fhir/Patient/p"}}'
))
v <- view_create("Observation", c(patient = "subject.getReferenceKey(Patient)"))
result <- view_run(x, v, server = "https://a.example/fhir")
#> Warning: The references to 1 resource on other servers have no key: <https://b.example/fhir>.
#> ℹ The full address is in reference.
stopifnot(identical(result$patient, c("p", NA_character_)))
```

Process each source separately. Use aliases only for the same server.
Without `server`, a warning about multiple absolute bases cannot tell
you where a relative reference came from. For NDJSON, use
`view_run_batches(strict = TRUE)` to check a batch before its callback.
A later error cannot undo callbacks that have already completed.

### Working with DuckDB

The **experimental** SQL engine translates a `ViewDefinition` into a DuckDB
query. It is useful when the input is large and the view can be expressed in the
FHIRPath subset that the translator supports:

```r
file <- system.file("extdata", "caso_clinico.ndjson", package = "fhirviews")
view <- view_create("Patient", c(sex = "gender"))

patients_sql <- view_run_duckdb(file, view)
view_sql(view)  # inspect the generated query
#> SELECT f."id" AS "id", f."sex" AS "sex"
#> FROM (
#>   SELECT unnest([{'id': json_extract_string(r, '$.id'), 'sex': json_extract_string(list_extract(list_transform([flatten(list_transform([json_extract(r, '$."gender"')], lambda z1: CASE WHEN z1 IS NULL OR CAST(z1 AS VARCHAR) = 'null' THEN []::JSON[] WHEN starts_with(CAST(z1 AS VARCHAR), '[') THEN list_filter(CAST(z1 AS JSON[]), lambda z2: z2 IS NOT NULL AND CAST(z2 AS VARCHAR) <> 'null') ELSE [z1] END))], lambda z3: CASE WHEN len(z3) > 1 THEN error('Column sex returned several values for one row; use collection: true or first()') ELSE z3[1] END), 1), '$')}]) AS f
#>   FROM (SELECT json AS r FROM "resources")
#>   WHERE json_extract_string(r, '$.resourceType') = 'Patient'
#> )
```

Test the view first with `view_run()` on a representative sample.
Expressions that the translator does not support raise an error. For your own
NDJSON or Parquet files, use their paths instead of `file`.

The SQL engine needs DuckDB's `json` extension. By default it may download
the extension once per R session. To work offline, use a trusted cache that
already contains `json` for your DuckDB version and platform. Set the root
directory above the version and platform folders before opening the connection.

```r
options(fhirviews.duckdb_extensions = "~/.duckdb/extensions")
patients_sql <- view_run_duckdb(file, view)
```

With this option, fhirviews skips `INSTALL json` and disables automatic extension
installation on connections it opens. If you pass `con_db`, it keeps its own
settings and must already support `LOAD json`. Use
`options(fhirviews.duckdb_extensions = NULL)` to restore the default for new
connections. To run the SQL examples when building vignettes, set
`FHIRVIEWS_VINETAS_DUCKDB=true`.

On Linux, a `duckdb` built with `libc++` does not allow loading extensions, and
`view_run_duckdb()` stops with an error that explains it. In that case use
`view_run()`, which runs on V8 and does not need the extension.

#### DuckDB versions

The minimum is **duckdb 1.5.5**, the oldest verified version of a
supported line (1.5 is supported until March 2027; 1.4 ended on
17 November 2026). CI tests it together with the current CRAN version,
**2.0**, which is also checked on Windows, macOS and Linux. The
`DuckDB versiones` workflow fails if any engine test is skipped.

The declared minimum used to be 1.3.0, but DuckDB 1.3 lacks
`trunc(DECIMAL, n)`, which the translator uses for `lowBoundary()` and
`highBoundary()`, and the 1.4.0 R client fails when `view_duckdb()`
appends rows with list columns.

| Aspect | What changes with DuckDB 2.0 |
|---|---|
| Generated queries | Nothing: the translator uses `lambda x: ...`, the syntax 2.0 requires by default and 2.1 will keep as the only one. |
| `.duckdb` files | A database **created** with DuckDB 2.0 cannot be opened by earlier versions. If `view_duckdb()` or `table =` write to a file that machines with DuckDB 1.x also read, use the same version everywhere or share results as Parquet. Databases created with 1.x still open in 2.0. |
| NDJSON and Parquet | Input files are unaffected: any version reads them. |
| Production | DuckDB recommends waiting for the first patch release (2.0.1) and testing on a parallel system first for critical workloads. The 1.5 line remains supported meanwhile. |

To store several views evaluated with the V8 engine and query them with SQL,
use `view_duckdb()`. This function writes the tables in one transaction; it
does not use the experimental translator.

#### Choosing the SQL result

| Option | Execution and result | Typical use |
|---|---|---|
| Default | Runs the SQL and collects the result into a `data.frame` | Final tables that fit in R |
| `table = "name"` | Materialises the result in DuckDB and returns the connection | Later queries without moving the whole table |
| `lazy = TRUE` | Returns a dbplyr query bound to the connection | Filter or aggregate before `collect()` |

```mermaid
flowchart TD
    A["Validated ViewDefinition"] --> B["FHIRPath to SQL translator"]
    B --> C{"Supported expressions?"}
    C -->|"No"| X["Error: revise the view or choose V8"]
    C -->|"Yes"| D["DuckDB query over NDJSON or Parquet"]
    D --> E["data.frame in R"]
    D --> F["Table materialised in DuckDB"]
    D --> G["dbplyr lazy query"]
    G --> H["Filter, group and collect"]
```

`table` and `lazy = TRUE` are mutually exclusive. There is no automatic
fallback to V8 when translation fails. A lazy query may read the files again
when it runs, so its inputs must remain available. Close the connections you
create when you are done; lazy results depend on their connection staying open.

### From SQL to FHIR: rules and cases

`fhir_from_sql()` runs a query through an open **DBI** connection and builds
resources according to a `fhir_mapping()`. `fhir_from_table()` applies the same
mapping to a `data.frame`. Supports **Patient, Observation, Encounter, Condition,
Immunization, Specimen and DiagnosticReport from FHIR R4 4.0.1**.

```mermaid
flowchart LR
    DB["DBI SQL query / data.frame"] --> M["fhir_mapping: columns, constants and references"]
    M --> CHECK["Construct and check R4 structure"]
    CHECK --> R["Patient, Observation, Encounter, Condition,<br/>Immunization, Specimen and DiagnosticReport"]
    R --> J["JSON / NDJSON"]
    R --> V["ViewDefinition → table"]
    R --> C["Profile validation with fhir_validate"]
```

SQL on FHIR defines a tabular **projection**. Rebuilding resources needs a
separate mapping: filters, `first()`, `join()`, aggregation or omitted columns
may discard information. An arbitrary `ViewDefinition` cannot be automatically
reversed, and reconstruction of the original resource is not guaranteed.

**Since 0.5.1** (Spanish names) and **0.6.0** (English names) the seven types in
that list can be built. **0.6.0.9000** builds 143. The table
`fhir_mapping_resources()` says which ones have an SQL example validated on a
server (`verified`, 19 types) and which were checked with official HL7 examples
when there was a usable one (`general`, 124 types). `Bundle`, `Parameters` and
`Binary` are not supported.

```r
subset(fhir_mapping_resources(), level == "verified")$resource
#>  [1] "AllergyIntolerance"       "Condition"                "DiagnosticReport"
#>  [4] "Encounter"                "Immunization"             "Location"
#>  [7] "Medication"               "MedicationAdministration" "MedicationDispense"
#> [10] "MedicationRequest"        "MedicationStatement"      "Observation"
#> [13] "Organization"             "Patient"                  "Practitioner"
#> [16] "PractitionerRole"         "Procedure"                "ServiceRequest"
#> [19] "Specimen"
```

#### Complete SQL example

This uses an in-memory SQLite database and fictional data. Install `DBI` and
`RSQLite` if needed. For DuckDB, PostgreSQL or SQL Server, use the corresponding
DBI connection and adapt the query syntax.

```r
library(fhirviews)
con_db <- DBI::dbConnect(RSQLite::SQLite(), ":memory:")

DBI::dbWriteTable(con_db, "patients", data.frame(
  patient_id = c("p1", "p2"), sex = c("female", "male"),
  birth_date = c("1985-03-12", "2001-11-30"),
  family = c("Paredes", "Salazar"), given = c("Ana", "Jorge")
))
DBI::dbWriteTable(con_db, "results", data.frame(
  result_id = c("o1", "o2"), patient_id = c("p1", "p2"),
  value = c("98.00", "131.0"), unit = c("mg/dL", "mg/dL")
))

patient_mapping <- fhir_mapping("Patient", c(
  id = "patient_id", gender = "sex", birthDate = "birth_date",
  "name[0].family" = "family", "name[0].given[0]" = "given"
))
patients <- fhir_from_sql(con_db,
  "SELECT * FROM patients ORDER BY patient_id", patient_mapping)

result_mapping <- fhir_mapping("Observation", c(
  id = "result_id", "subject.reference" = "patient_id",
  "valueQuantity.value" = "value", "valueQuantity.unit" = "unit"
), constants = list(
  status = "final", "code.text" = "Glucose"
), references = c("subject.reference" = "Patient"))
observations <- fhir_from_sql(con_db,
  "SELECT * FROM results ORDER BY result_id", result_mapping)

observations[[1]]$subject$reference
#> [1] "Patient/p1"
view_fhirpath(observations, "value.ofType(Quantity).value")
#> [1]  98 131

output <- tempfile(fileext = ".ndjson")
fhir_write(c(patients, observations), output)
fhir_write(observations, tempfile(fileext = ".json"), format = "json")

# Extract fields from the generated resources again
view <- view_create("Observation", c(
  patient = "subject.getReferenceKey(Patient)",
  value = "value.ofType(Quantity).value"
))
view_run(output, view)
#>   id patient value
#> 1 o1      p1    98
#> 2 o2      p2   131

# Bind values through the driver instead of interpolating SQL strings
one <- fhir_from_sql(con_db,
  "SELECT * FROM patients WHERE patient_id = ?", patient_mapping,
  params = list("p1"))
DBI::dbDisconnect(con_db)
```

Parameter placeholders depend on the driver: SQLite/DuckDB use `?`, whereas
RPostgres uses `$1`. Joins, filters and code translations belong in the query
or preprocessing. `status = "final"` and the measurement name are explicit
choices for this example, not defaults. Supply the appropriate code systems,
codes and units for your actual data and profiles.

#### Mapping rules

| Element | Behaviour |
|---|---|
| `fields` | Named character vector: names are FHIR JSON destinations, values are source column names. |
| `constants` | Named list of fixed values. Destinations cannot overlap with `fields`. |
| `references` | `.reference` destination → target resource type; the key `p1` becomes `Patient/p1`. Supply keys, not URLs or prefixed references. |
| `name[0].family` | Zero-based indices. Repeating elements require an index. |
| `name[0].given[]` | Primitive collection from a list-column. |
| `result[].reference` | Reference collection from a list-column. Preserves order and duplicates and omits missing values; supports `references = c("result[].reference" = "Observation")`. Cannot share fields or indices under the same array. |
| Choice elements | Use concrete JSON names such as `valueQuantity.value` and `deceasedBoolean`; mappings do not evaluate FHIRPath. |
| `NA`, `NULL`, `""`, empty collections | Omitted. Empty objects and positions are compacted; indices identify construction positions, not persistent `null` gaps. |
| `id` | Must be mapped, valid and unique in the result. Safe integers are converted to text. |
| Booleans and integers | Require logical or in-range integral values. Strings such as `"false"` are not coerced and `1.7` is not truncated. |
| Dates | Accept valid partial FHIR dates and `Date`. `Date` retains date precision for `date` and `dateTime`; instants require a time. Date-times with a time require a timezone; `POSIXct`/`POSIXlt` become UTC. |
| Errors | Class `fhirviews_error_mapeo`, with `fila` and `campo` when known. |

For multiple given names, prepare one row per patient and a list-column:

```r
data <- data.frame(id = "p1")
data$given_names <- list(c("Ana", "Lucía"))
mapping <- fhir_mapping("Patient", c(id = "id", "name[0].given[]" = "given_names"))
fhir_from_table(data, mapping)
#> <fhir_resources> 1 resource
#>   Patient: 1
```

Duplicate resource IDs are rejected rather than grouped or overwritten.
Group multi-row query results before mapping them. A query with no rows
produces zero resources.

#### Decimals, validation and output

Decimal destinations accept numbers or **numeric JSON literals supplied as
text**. `"1.00"` is written as the JSON number `1.00`, without quotes. If a DBI
driver converts `DECIMAL(p,s)` to a double, trailing zeros have already been
lost: select it as text using your database's `CAST`. Also use text for BIGINT
identifiers outside the safe integer range. `NaN`, numeric infinities and
incompatible conversions are rejected.

`fhir_write()` preserves the available original JSON literals and replaces
the output file. NDJSON contains one resource per line; `format = "json"`
contains an array, not a transaction Bundle. Editing the R resource lists
discards their original source; lost decimal scale cannot be recovered from
ordinary R numbers. Conversion does not send resources to a FHIR server.

When reading resources back from a server, use the source-preserving mode.
The default read returns an ordinary R list and does not retain decimal scale:

```r
# con_fhir is a connection created with fhir_connect()
originals <- fhir_read(con_fhir, "Observation", "o1", as_resources = TRUE)
view_fhirpath(originals, "value.ofType(Quantity).value.lowBoundary()")
#> [1] 97.995
fhir_write(originals, tempfile(fileext = ".ndjson"))
```

`as_resources = TRUE` returns a `fhir_recursos` collection. The default stays
an ordinary list for compatibility. `72.00` cannot be recovered from a list
that has already converted it to `72`.

Local checks cover paths, types, cardinalities, required base elements,
incompatible choice fields, reference targets and **required** bindings that
can be fully enumerated from the R4 package. These include `Patient.gender`,
`Observation.status`, `Encounter.status`, `Immunization.status`, Condition clinical and verification
statuses, and nested fields such as `HumanName.use`. `Coding` and
`CodeableConcept` need a `system`/`code` pair from the ValueSet. Additional
translations are allowed when at least one pair matches. Required
CodeableConcepts need coding; `text` does not replace it. Extensible,
preferred and example bindings retain their flexibility; `Encounter.class`
is extensible.

The generator records the source version and SHA256 and retains bindings
and `Reference` targets. Sets containing filters, imports or external sources
are left to the terminology server; a partial list is never treated as
complete. References check declared targets, identifiable types in `Type/id`
or absolute URLs, and consistency with `Reference.type`. External identifiers
and URN references need server-side existence and resolution checks.

**These are not full FHIR validation**: use `fhir_validate(con, resource,
profile = "canonical-URL")` to check profiles, invariants and terminologies
with your selected server.

`fhir_from_sql()` collects the full query result in memory and leaves the
connection open for its caller to close; `fhir_from_sql_batches()` works in blocks.
Automatic row grouping and `StructureMap` translation are not included. An executable
example is installed at `system.file("examples", "sql-to-fhir.R", package =
"fhirviews")`.

#### Prepare, review and upload

```r
# What can be filled in, and with which codes
fhir_mapping_fields("Observation", required = TRUE)
#>    field            type min max required choice references
#> 1     id              id   0   1     TRUE   <NA>       <NA>
#> 2 status            code   1   1     TRUE   <NA>       <NA>
#> 3   code CodeableConcept   1   1     TRUE   <NA>       <NA>
#>                                               value_set  binding
#> 1                                                  <NA>     <NA>
#> 2 http://hl7.org/fhir/ValueSet/observation-status|4.0.1 required
#> 3        http://hl7.org/fhir/ValueSet/observation-codes  example
fhir_mapping_codes("Observation", "status")
#>               code                                 system
#> 1       registered http://hl7.org/fhir/observation-status
#> 2      preliminary http://hl7.org/fhir/observation-status
#> 3            final http://hl7.org/fhir/observation-status
#> 4          amended http://hl7.org/fhir/observation-status
#> 5        corrected http://hl7.org/fhir/observation-status
#> 6        cancelled http://hl7.org/fhir/observation-status
#> 7 entered-in-error http://hl7.org/fhir/observation-status
#> 8          unknown http://hl7.org/fhir/observation-status

# All the rows with problems, instead of stopping at the first one
fhir_mapping_check(data, mapping)
#> [1] row     id      field   message
#> <0 rows> (or 0-length row.names)

# One row per resource, with the answer of the server
result <- fhir_upload(con_fhir, fhir_from_table(data, mapping))
result[!result$ok, ]
#> [1] type     id       status   location ok       message
#> <0 rows> (or 0-length row.names)
```

`fhir_from_sql_batches()` does the same in parts, for queries that do not fit in
memory. It can write an NDJSON file or give each batch to a function:

```r
db <- DBI::dbConnect(RSQLite::SQLite(), ":memory:")
DBI::dbWriteTable(db, "people", data.frame(pid = sprintf("p%03d", 1:250)))
totals <- fhir_from_sql_batches(
  db, "SELECT pid FROM people ORDER BY pid", fhir_mapping("Patient", c(id = "pid")),
  file = tempfile(fileext = ".ndjson"), batch_size = 100
)
unlist(totals)
#>   batches resources
#>         3       250
DBI::dbDisconnect(db)
```

#### Encounters and diagnoses from SQL

`Encounter` requires `status` and `class`. The base `Condition` snapshot
requires `subject`; its invariants and profiles may require additional
elements. Clinical and verification statuses are CodeableConcepts and need
their system and code. Status values come from the source or from explicit
mapping constants. The `status` source column represents different vocabularies
in the two resources: for example, `finished` for Encounter and `active` for
Condition.

The complete executable example creates fictional SQLite tables, runs bound
queries, declares clinical and verification codes and Reference.type, writes
NDJSON and reconstructs a linked diagnosis table:

```r
source(system.file("examples", "encounters-conditions.R", package = "fhirviews"))
#>   id patient encounter status
#> 1 c1      p1        e1 active
```

Use one query row per encounter and one per diagnosis. Patients can be
referenced by several resources; rows of the same resource still require
unique IDs. Persist referenced resources first or use an appropriate
transaction. Check base or project profiles with `fhir_validate()` before
using the output with your server.

#### Immunizations from SQL

`Immunization` represents a recorded vaccination event. The mapper requires
an ID unique per row, plus the R4 mandatory elements:

| Element | Construction rule |
|---|---|
| `status` | Exact code: `completed`, `not-done` or `entered-in-error`. |
| `vaccineCode` | CodeableConcept describing the vaccine. The base binding is an example; project profiles can require a particular system and catalog. |
| `patient.reference` | Must target Patient; Group and other types are rejected. |
| `occurrenceDateTime` or `occurrenceString` | Exactly one variant is required. The first carries a valid FHIR date/time; the second preserves a textual description of the date. |
| `encounter.reference` | Optional; targets Encounter. |
| `protocolApplied[0].doseNumberPositiveInt` or `doseNumberString` | Each protocolApplied entry needs exactly one dose-number variant. Integers must be positive; text is not implicitly converted to integers. |
| `doseQuantity` | SimpleQuantity; comparator is prohibited. Numeric text such as `"0.50"` retains decimal scale. |
| `primarySource` | Explicit logical value. The mapper does not infer source provenance or implicitly turn 0/1 or strings into booleans. |

SimpleQuantity restrictions apply in their type context, including doseQuantity
and Range endpoints. General Quantity fields retain their allowed comparators.
Date values retain `YYYY-MM-DD` precision in occurrenceDateTime; POSIXct values
are converted to UTC. Fill only one of the two occurrence variants and one of
the two dose-number variants.

The following mapping receives the patient and encounter keys, the two date
variants and the two dose-number variants in separate columns:

```r
mi <- fhir_mapping("Immunization", c(
  id = "id", status = "status", "patient.reference" = "patient",
  "encounter.reference" = "encounter", "encounter.type" = "encounter_type",
  "vaccineCode.coding[0].system" = "vaccine_system",
  "vaccineCode.coding[0].code" = "vaccine", "vaccineCode.text" = "description",
  occurrenceDateTime = "date", occurrenceString = "date_text",
  "doseQuantity.value" = "dose", "doseQuantity.unit" = "unit",
  "doseQuantity.code" = "unit", "doseQuantity.system" = "unit_system",
  "protocolApplied[0].doseNumberPositiveInt" = "number",
  "protocolApplied[0].doseNumberString" = "number_text",
  "statusReason.text" = "reason"
), constants = list("patient.type" = "Patient", primarySource = TRUE),
references = c("patient.reference" = "Patient", "encounter.reference" = "Encounter"))

# con_db is the open DBI connection and vaccinations has one row per event.
sql <- paste(
  "SELECT *, CASE WHEN NULLIF(encounter, '') IS NOT NULL THEN 'Encounter' END AS encounter_type",
  "FROM vaccinations ORDER BY id"
)
vaccines <- fhir_from_sql(con_db, sql, mi)
```

The complete SQLite example creates Patient and Encounter, runs SQL queries,
constructs two Immunizations, writes NDJSON and returns date, textual date,
quantity and dose number as separate table columns:

```r
source(system.file("examples", "immunizations-sql.R", package = "fhirviews"))
#>   id patient encounter    status                      date    date_text dose number
#> 1 i1      p1        e1 completed 2026-01-14T10:00:00-05:00         <NA>  0.5      1
#> 2 i2      p1      <NA>  not-done                      <NA> Unknown date   NA     NA
#>   number_text
#> 1        <NA>
#> 2     unknown
```

The example declares `primarySource = TRUE` because both fictional records
come from the primary source. Status does not automatically fill or remove
dates, dose quantities or reasons. Vaccine codes are fictional and use
`https://example.org/fhir/CodeSystem/vaccines`. Actual systems, codes and units
must match the data source and project profiles.

Optional objects need consistent missing values. The example computes
`encounter.type` with SQL CASE so it is absent when the encounter is absent;
quantity value, unit and system are all absent when no quantity is supplied.
A nested constant creates that content in every row. References containing
only type are rejected; reference, identifier or display is required. If SQLite returns
boolean indicators as integers, validate that they contain only 0, 1 or NA,
explicitly convert them to logical values in R and use fhir_from_table().
Drivers returning native booleans can use them directly in fhir_from_sql().

The existing `view_template("immunizations")` catalog view is also tested.
Its date column selects the dateTime variant; the example adds date_text
using `occurrence.ofType(string)` to retain the textual variant as well.

Use fhir_validate() with
`http://hl7.org/fhir/StructureDefinition/Immunization` or the project's
canonical profile. Invariants and clinical terminology need this validation;
for example, education entries must include documentType or reference under
R4 invariant imm-1.

#### Specimens and diagnostic reports

`Specimen` supports clinical and environmental samples. In base R4, `status`
and `subject` are optional; when status is supplied its ValueSet is checked,
and the source may be Patient, Group, Device, Substance or Location. The
mapper also checks `collection.collected[x]` choices and the targets of
`parent`, `request`, `collection.collector` and additives. The constructor
contract still requires an `id`.

`DiagnosticReport` requires `status` and `code`. Its `subject` is optional
in base R4; `result` references Observation and `specimen` references
Specimen. The alternatives of `effective[x]` are mutually exclusive,
`issued` requires an instant with a timezone, and each `media` entry needs
`link`. Project profiles can require additional fields. Invariants and
external terminology require `fhir_validate()`.

Each report row can hold a variable number of references:

```r
reports <- data.frame(id = c("d1", "d2"))
reports$results <- list(c("o1", "o2"), "o3")
reports$specimens <- list("s1", c("s2", "s3"))
mapping <- fhir_mapping("DiagnosticReport", c(
  id = "id", "result[].reference" = "results", "specimen[].reference" = "specimens"
), constants = list(status = "final", "code.text" = "Fictitious report"),
references = c("result[].reference" = "Observation", "specimen[].reference" = "Specimen"))
resources <- fhir_from_table(reports, mapping)
resources[[1]]$result
#> [[1]]
#> [[1]]$reference
#> [1] "Observation/o1"
#>
#>
#> [[2]]
#> [[2]]$reference
#> [1] "Observation/o2"
```

The map creates references; linked resources are constructed separately.
Do not combine `result[].reference` with `result[0].display` or another
destination under the same array. Other repeated complex objects still
require explicit indices, such as `presentedForm[0].contentType` and
`presentedForm[0].data`. Rows are not automatically grouped, and relationships
between independent lists are not inferred. Reference collections preserve
order and duplicates and omit missing values.

The installed [laboratorio-r4.R example](https://github.com/f-slg/fhirviews/blob/main/inst/examples/laboratorio-r4.R)
creates fictitious DuckDB tables, constructs Patient, Specimen, two Observation
resources and DiagnosticReport through SQL queries, and compares three views
between V8 and DuckDB. Result and specimen lists come from SQL `list()`
aggregations:

```r
source(system.file("examples", "laboratorio-r4.R", package = "fhirviews"))
example <- laboratorio_r4()
example$tablas$resultados  # two rows, one for each referenced Observation
#>           id   paciente observacion
#> 1 demo-lab-d demo-lab-p demo-lab-o1
#> 2 demo-lab-d demo-lab-p demo-lab-o2
fhir_write(example$recursos, tempfile(fileext = ".ndjson"))
```

The HAPI integration requires base-profile validation, persistence, retrieval,
and matching references and tables. It also requires rejection of invalid
statuses, targets, required fields and `media` entries. Literals `5.00`,
`72.00` and `13.50` retain their scale in output and boundary calculations.

#### Validation with the optional Rust component

`fhir_rust_component()` is available from **0.5.0.9002**. Prebuilt ZIPs are
listed in the [HTTPS catalog](https://f-slg.github.io/fhirviews/componentes/rust/catalogo.json).
Consuming them needs no Cargo, rustc or Rtools. The ZIP contains the component;
install the R package separately. The catalog records the source commit,
protocol, size and SHA-256 for each ZIP and links an immutable manifest.

| Catalog key | Executable | Consumer test platform |
|---|---|---|
| `linux-x86_64` | Linux x86_64, static musl; no glibc dependency | Ubuntu 22.04 |
| `windows-x86_64` | Windows x64, statically linked C runtime | GitHub's Windows runner |
| `macos-intel` | macOS Intel, minimum 15.0 | macOS 15 Intel |
| `macos-apple-silicon` | macOS ARM64, minimum 15.0 | macOS 15 Apple Silicon |

Download explicitly and check integrity **before extraction or execution**.
Choose the key matching your operating system and architecture:

```r
catalog <- jsonlite::fromJSON(
  "https://f-slg.github.io/fhirviews/componentes/rust/catalogo.json",
  simplifyVector = FALSE)
platform <- "linux-x86_64" # or windows-x86_64, macos-intel, macos-apple-silicon
p <- catalog$plataformas[[platform]]
stopifnot(!is.null(p), catalog$contrato == "fhirviews-r4-validator/1")
file <- tempfile(fileext = ".zip")
utils::download.file(p$url, file, mode = "wb")
connection <- file(file, "rb")
checksum <- unclass(as.character(openssl::sha256(connection)))
close(connection)
stopifnot(identical(checksum, p$sha256))
destination <- tempfile("fhirviews-component-")
dir.create(destination)
utils::unzip(file, exdir = destination)
binary <- file.path(destination, p$directorio, p$ejecutable)
Sys.chmod(binary, "0755")
component <- fhir_rust_component(binary, fallback = FALSE)
```

This example uses a temporary directory; select a new persistent directory to
keep the executable across sessions. ZIPs include `MANIFIESTO.json`,
`SHA256SUMS`, `Cargo.lock`, licences and notices. SHA-256 checks integrity
against the catalog; executables are unsigned and not notarized. macOS
security policies still apply; no automatic Gatekeeper or quarantine changes
are made. See the [distribution and reproduction guide](https://github.com/f-slg/fhirviews/tree/main/data-raw/distribucion-rust).

Alternatively, build [the component source](https://github.com/f-slg/fhirviews/tree/main/componentes/rust)
with Cargo and rustc >= 1.75 and your platform's linker:

```sh
cargo build --release --locked --jobs 2 --manifest-path componentes/rust/Cargo.toml
cargo test --locked --jobs 2 --manifest-path componentes/rust/Cargo.toml
```

```r
component <- fhir_rust_component(
  "componentes/rust/target/release/fhirviews-rust-validator",
  fallback = FALSE, timeout = 60L) # add .exe on Windows
rust_example <- laboratorio_r4(componente = component)
stopifnot(identical(example$recursos, rust_example$recursos))
# Also: fhir_from_table(data, mapping, component = component)
#       fhir_from_sql(db, sql, mapping, params, component = component)
```

Without `component`, structural validation remains in R. Rust checks
resources already constructed and primitive-typed by R: required fields,
choices, cardinalities, enumerable bindings and reference targets. R retains
type conversion, serialization and decimal handling. The component does not
evaluate SQL on FHIR or FHIRPath, convert R4/R6 or replace profile validation.

The CLI contract `fhirviews-r4-validator/1` checks capabilities, FHIR version,
schema identity and resource counts. R prepares the plan once per session;
each Rust process reads it. For invalid data, R reproduces the first error
with its complete message, class, row and field. With `fallback = TRUE`, a
missing executable, process failure, timeout or incompatible response causes
a warning and validation in R. `FALSE` requires the component and raises
`fhirviews_error_componente` for those failures.

Communication uses local temporary files removed on completion; the
component does not use the network. DBI results and constructed resources
still reside entirely in R memory. Installing fhirviews does not download
Rust or executables. The CLI avoids linking to R's ABI. Separate consumer
jobs use the extracted executable and an installed R package with its tests,
while blocking Cargo/rustc/rustup. Publication requires all four platforms
to pass and preserves version-and-commit paths without replacing their bytes.
Native integration within the R package remains future work.

The [Helios review](https://github.com/f-slg/fhirviews/blob/main/data-raw/revision-helios-20261115.md)
identifies useful design improvements: component interfaces, fixed schemas,
incremental processing and version-specific capabilities. This development
implements the optional interface and reference collections. Chunked DBI
cursors, direct Arrow output and version adapters remain future work. The
review compares documentation and code, without benchmarking against Helios.

### Public health views and terminologies

The catalog includes eight views: patients, diagnoses, encounters,
immunisations, medications, vital signs, allergies and notifiable diseases. You can inspect
them and adapt their constants:

```r
view_catalog()[, c("name", "resource")]
#>                    name           resource
#> 1             allergies AllergyIntolerance
#> 2            conditions          Condition
#> 3            encounters          Encounter
#> 4         immunizations       Immunization
#> 5           medications  MedicationRequest
#> 6 notifiable_conditions          Condition
#> 7              patients            Patient
#> 8           vital_signs        Observation

dengue_file <- system.file(
  "extdata", "dengue_2025.ndjson.gz", package = "fhirviews"
)
cases <- view_run(dengue_file, view_template("notifiable_conditions"))
```

With a terminology server, `tx_expand()` retrieves the codes of a ValueSet,
`tx_lookup()` calls `$lookup` and `tx_validate_code()` calls
`$validate-code`. `view_with_valueset()` embeds the expanded codes in the view
so that running it later does not depend on the network.

#### R4 allergies and intolerances

The `allergies` view retains each manifestation within its reaction, with its
severity and date. Categories remain list columns. A record without reactions
retains one row; `criticality` and `reaction_severity` are separate fields and
are not filled or inferred from each other.

```r
file <- system.file("extdata", "alergias_r4.ndjson", package = "fhirviews")
allergies <- view_run(file, view_template("allergies"))
allergies[, c("id", "patient", "clinical_status", "reaction_severity", "reaction_code")]
#>   id patient clinical_status reaction_severity reaction_code
#> 1 a1      p1          active            severe            M1
#> 2 a1      p1          active            severe            M2
#> 3 a1      p1          active              mild            M3
#> 4 a2      p2            <NA>              <NA>          <NA>
#> 5 a3      p3        inactive              <NA>          <NA>
length(unique(allergies$id))  # 3 allergy records; the table contains 5 rows
#> [1] 3
```

Data are fictitious. Multiple manifestations may repeat `id`; count distinct
ids to count allergy records. Status codes are selected by canonical system.
Substance or manifestation code, system and display come from the same first
`Coding`. Inspect the definition with `view_json(view_template("allergies"))`.

#### Reproducible surveillance demo

To run a complete workflow with the bundled fictitious data:

```r
source(system.file("examples", "surveillance.R", package = "fhirviews"))
#>               metric value
#>         input_events   755
#>     confirmed_events   661
#>      excluded_events    94
#>             patients   755
#>  cantons_with_events    65
#> Output: /tmp/RtmpAWYsxx/fhirviews-surveillance-370c806d73242a
```

The script prints the output folder and checks that the summaries match the
selected events. With the bundled data set it starts from 755 events, selects
661 confirmed cases with ICD-10 codes A90/A91 and excludes 94 refuted ones. It
produces:

- Confirmed events and summaries by canton and month of onset, as CSV.
- Count checks to review the transformation.
- The view JSON files, the package version, the input checksum and `sessionInfo()`.
- A `provenance.json` file with the definition of the indicator and its unit.

These are **counts of fictitious events**, not unique patients or population
rates. Territorial codes must be read as text to keep leading zeros. To choose
another folder, set `FHIRVIEWS_DEMO_DIR` before running the script; the
folder must be new, to avoid overwriting files.

To turn cases into territorial indicators, see the
[example of rates by canton with FHIR and pobecu](https://f-slg.github.io/fhirviews/articles/tasas-pobecu.html)
(in Spanish).

<img src="man/figures/README-tasas.png" width="90%" alt="Example analysis of rates by territory with fictitious FHIR data and population from pobecu" />

## Function reference

The package exports 122 functions: 61 with an English name and the same 61 with a
Spanish name.

### Spanish names

The package was first published with Spanish names. They still work, with the same
behaviour, so existing code does not have to change. Both sets of functions can be mixed.

| English | Spanish |
|---|---|
| `view_create()`, `view_read()`, `view_run()` | `vista_crear()`, `vista_leer()`, `vista_ejecutar()` |
| `view_run_batches()`, `view_run_duckdb()` | `vista_ejecutar_lotes()`, `vista_ejecutar_duckdb()` |
| `view_catalog()`, `view_template("patients")` | `vista_catalogo()`, `vista_plantilla("pacientes")` |
| `fhir_connect()`, `fhir_search()`, `fhir_read()` | `fhir_conectar()`, `fhir_buscar()`, `fhir_leer()` |
| `fhir_export()`, `fhir_validate()` | `fhir_exportar()`, `fhir_validar()` |
| `fhir_mapping()`, `fhir_from_sql()`, `fhir_write()` | `fhir_mapa()`, `fhir_desde_sql()`, `fhir_escribir()` |
| `tx_expand()`, `tx_lookup()`, `tx_validate_code()` | `tx_expandir()`, `tx_buscar_codigo()`, `tx_validar_codigo()` |

The help page `?spanish_names` lists all of them. The Spanish functions return Spanish
column names and the English ones return English column names. Classes of objects and
errors, such as `fhirviews_error_vista`, are the same in both.

The **Since** column refers to the English name. The Spanish names exist since
0.5.1, except for the functions marked 0.6.0.9000, which are new in both
languages.

### All the functions

**Connect to a server**

| Function | Spanish name | What it does | Since |
|---|---|---|---|
| [`fhir_connect()`](#fhir_connect) | `fhir_conectar()` | Creates the connection used by the other client functions. It becomes the active connection. | 0.6.0 |
| [`fhir_available()`](#fhir_available) | `fhir_disponible()` | Checks whether a server responds, without an error. | 0.6.0 |
| [`fhir_capabilities()`](#fhir_capabilities) | `fhir_capacidades()` | Summarizes the resources and operations that the server declares. | 0.6.0 |
| [`fhir_active_connection()`](#fhir_active_connection) | `fhir_conexion_activa()` | Returns the last connection created. | 0.6.0 |
| [`fhir_disconnect()`](#fhir_disconnect) | `fhir_desconectar()` | Removes the connection from the RStudio pane and stops using it as the active one. | 0.6.0 |
| [`fhir_smart_configuration()`](#fhir_smart_configuration) | `fhir_smart_configuracion()` | Reads the SMART addresses of the authorization server. | 0.6.0 |
| [`fhir_auth_client()`](#fhir_auth_client) | `fhir_auth_cliente()` | *Client credentials* authentication with a shared secret. | 0.6.0 |
| [`fhir_auth_backend_service()`](#fhir_auth_backend_service) | `fhir_auth_backend()` | SMART Backend Services: the system identifies itself with a signed JWT. Requires `jose` and `openssl`. | 0.6.0 |
| [`fhir_auth_interactive()`](#fhir_auth_interactive) | `fhir_auth_interactiva()` | Login of a person in the browser, with PKCE. Only in interactive sessions; requires `httpuv`. | 0.6.0 |

**Search and read**

| Function | Spanish name | What it does | Since |
|---|---|---|---|
| [`fhir_search()`](#fhir_search) | `fhir_buscar()` | Searches for resources and follows the `next` links until all the pages are collected. | 0.6.0 |
| [`fhir_count()`](#fhir_count) | `fhir_contar()` | Counts the matches without downloading them. | 0.6.0.9000 |
| [`fhir_read()`](#fhir_read) | `fhir_leer()` | Reads a resource, or an earlier version of it. | 0.6.0 |
| [`fhir_get_everything()`](#fhir_get_everything) | `fhir_everything()` | Requests `$everything`: all the data of a patient. | 0.6.0 |
| [`fhir_history()`](#fhir_history) | `fhir_historial()` | Lists the versions of a resource, a type or the whole server. | 0.6.0.9000 |
| [`fhir_view()`](#fhir_view) | `fhir_vista()` | Searches for the resources of a view and runs it, in one step. | 0.6.0 |
| [`fhir_send_request()`](#fhir_send_request) | `fhir_peticion()` | Sends any request, for what the other functions do not cover. | 0.6.0 |
| [`fhir_run_text()`](#fhir_run_text) | `fhir_ejecutar_texto()` | Runs a request written as text, in the style of `.http` files. | 0.6.0 |

**Write to a server**

| Function | Spanish name | What it does | Since |
|---|---|---|---|
| [`fhir_create()`](#fhir_create) | `fhir_crear()` | Creates a resource (`POST`). The server assigns the `id`. | 0.6.0 |
| [`fhir_update()`](#fhir_update) | `fhir_actualizar()` | Replaces a complete resource (`PUT`). | 0.6.0 |
| [`fhir_patch()`](#fhir_patch) | `fhir_parchar()` | Changes only part of the resource (JSON Patch). | 0.6.0.9000 |
| [`fhir_delete()`](#fhir_delete) | `fhir_borrar()` | Deletes a resource. | 0.6.0 |
| [`fhir_validate()`](#fhir_validate) | `fhir_validar()` | Asks the server to validate a resource (`$validate`). | 0.6.0 |
| [`fhir_bundle()`](#fhir_bundle) | `fhir_crear_bundle()` | Groups resources in a Bundle, with their original decimals. | 0.6.0.9000 |
| [`fhir_upload()`](#fhir_upload) | `fhir_subir()` | Uploads many resources in groups. Referenced resources go first. | 0.6.0.9000 |

**Export a population (Bulk Data)**

| Function | Spanish name | What it does | Since |
|---|---|---|---|
| [`fhir_export()`](#fhir_export) | `fhir_exportar()` | Requests `$export` and downloads the NDJSON files. | 0.6.0 |
| [`fhir_export_status()`](#fhir_export_status) | `fhir_exportar_estado()` | Checks the job and downloads what is ready. | 0.6.0 |
| [`fhir_export_cancel()`](#fhir_export_cancel) | `fhir_exportar_cancelar()` | Cancels the job on the server. | 0.6.0 |

**Read and save resources**

| Function | Spanish name | What it does | Since |
|---|---|---|---|
| [`fhir_resources()`](#fhir_resources) | `fhir_recursos()` | Gathers resources from almost any usual form. | 0.6.0 |
| [`fhir_resources_strict()`](#fhir_resources_strict) | `fhir_recursos_estrictos()` | Reads JSON and refuses what is ambiguous: repeated names, NUL, text that is not UTF-8. | 0.6.0.9000 |
| [`fhir_table()`](#fhir_table) | `fhir_tabla()` | Quick table for a first look, without defining a view. | 0.6.0 |
| [`fhir_write()`](#fhir_write) | `fhir_escribir()` | Saves resources as NDJSON or JSON and keeps the source decimals. | 0.6.0 |

**Define views**

| Function | Spanish name | What it does | Since |
|---|---|---|---|
| [`view_create()`](#view_create) | `vista_crear()` | Creates a simple view without writing JSON. | 0.6.0 |
| [`view_read()`](#view_read) | `vista_leer()` | Reads and validates a `ViewDefinition` from a file, a text or a list. | 0.6.0 |
| [`view_validate()`](#view_validate) | `vista_validar()` | Checks the structure and the expressions. Reports all the problems together. | 0.6.0 |
| [`view_json()`](#view_json) | `vista_json()` | Converts the view to JSON to save it or share it. | 0.6.0 |
| [`view_catalog()`](#view_catalog) | `vista_catalogo()` | Lists the eight views included. | 0.6.0 |
| [`view_template()`](#view_template) | `vista_plantilla()` | Returns a view of the catalog and lets you change its constants. | 0.6.0 |
| [`view_with_valueset()`](#view_with_valueset) | `vista_con_valueset()` | Adds to a view the filter by the codes of a `ValueSet`. | 0.6.0 |

**Run views**

| Function | Spanish name | What it does | Since |
|---|---|---|---|
| [`view_run()`](#view_run) | `vista_ejecutar()` | Applies a view to the resources with the V8 engine. It is the main function. | 0.6.0 |
| [`view_run_batches()`](#view_run_batches) | `vista_ejecutar_lotes()` | Reads NDJSON in batches and gives each table to your function. | 0.6.0 |
| [`view_run_duckdb()`](#view_run_duckdb) | `vista_ejecutar_duckdb()` | Translates the view to SQL and runs it in DuckDB on the files. **Experimental.** | 0.6.0 |
| [`view_duckdb()`](#view_duckdb) | `vista_duckdb()` | Runs several views with V8 and stores each one as a table, in one transaction. | 0.6.0 |
| [`view_sql()`](#view_sql) | `vista_sql()` | Returns the DuckDB SQL of a view, without running it. **Experimental.** | 0.6.0 |
| [`view_fhirpath()`](#view_fhirpath) | `vista_fhirpath()` | Evaluates a FHIRPath expression. Use it to try one before adding it to a view. | 0.6.0 |

**Build resources from tables or SQL**

| Function | Spanish name | What it does | Since |
|---|---|---|---|
| [`fhir_mapping()`](#fhir_mapping) | `fhir_mapa()` | States which FHIR field each column goes to. | 0.6.0 |
| [`fhir_mapping_resources()`](#fhir_mapping_resources) | `fhir_mapa_recursos()` | Lists the 143 types that can be built and how much each has been tested. | 0.6.0.9000 |
| [`fhir_mapping_fields()`](#fhir_mapping_fields) | `fhir_mapa_campos()` | Lists the possible targets of a resource. | 0.6.0.9000 |
| [`fhir_mapping_codes()`](#fhir_mapping_codes) | `fhir_mapa_codigos()` | Lists the codes accepted by a field with a required value set. | 0.6.0.9000 |
| [`fhir_mapping_check()`](#fhir_mapping_check) | `fhir_mapa_revisar()` | Reviews the whole table and returns the rows with problems. | 0.6.0.9000 |
| [`fhir_from_table()`](#fhir_from_table) | `fhir_desde_tabla()` | Builds one resource per row of a `data.frame`. | 0.6.0 |
| [`fhir_from_sql()`](#fhir_from_sql) | `fhir_desde_sql()` | Runs a query through DBI and builds one resource per row. | 0.6.0 |
| [`fhir_from_sql_batches()`](#fhir_from_sql_batches) | `fhir_desde_sql_lotes()` | Does the same in batches, without holding all the resources in memory. | 0.6.0.9000 |
| [`fhir_rust_component()`](#fhir_rust_component) | `fhir_componente_rust()` | Selects the external structural validator in Rust. It is optional. | 0.6.0 |

**Terminology**

| Function | Spanish name | What it does | Since |
|---|---|---|---|
| [`tx_expand()`](#tx_expand) | `tx_expandir()` | Requests the list of codes of a `ValueSet` (`$expand`). | 0.6.0 |
| [`tx_lookup()`](#tx_lookup) | `tx_buscar_codigo()` | Looks up the name and properties of a code (`$lookup`). | 0.6.0 |
| [`tx_validate_code()`](#tx_validate_code) | `tx_validar_codigo()` | Asks whether each code belongs to a `ValueSet` (`$validate-code`). | 0.6.0 |

**Engine, conformance and RStudio**

| Function | Spanish name | What it does | Since |
|---|---|---|---|
| [`view_conformance()`](#view_conformance) | `vista_conformidad()` | Runs the official SQL on FHIR test suite. | 0.6.0 |
| [`fhirviews_engine()`](#fhirviews_engine) | `fhirviews_motor()` | Tells which FHIRPath engine is used and its versions. | 0.6.0 |
| [`fhirviews_fhirpath_version()`](#fhirviews_fhirpath_version) | `fhirviews_version_fhirpath()` | Version of the bundled fhirpath.js, without starting V8. | 0.6.0 |
| [`addin_request()`](#addin_request) | `addin_peticion()` | RStudio addin: runs the selected request. There is no need to call it from code. | 0.6.0 |
| [`addin_view()`](#addin_view) | `addin_vista()` | RStudio addin: runs the selected `ViewDefinition` on the active server. It downloads at most five pages. | 0.6.0 |

In the examples below, `con` is the connection to the simulated server of
[walkthrough 3](#walkthrough-3-query-a-server). The output was produced by running
each block with 0.6.0.9000.

### Connect to a server

#### `fhir_connect()`

Creates the connection used by the other client functions. It becomes the active connection.

**In Spanish:** `fhir_conectar()` · **Since:** 0.6.0

| Argument | What it accepts | Default |
|---|---|---|
| `url` | Base URL of the FHIR server, for example `"http://localhost:8080/fhir"`. | required |
| `token` | OAuth2 *bearer* token. It is not printed and only goes to the server itself. Not to be combined with `auth`. | `NULL` |
| `headers` | Named list of additional HTTP headers. | `list()` |
| `timeout` | Maximum number of seconds to wait for each request. | `60` |
| `verify` | If `TRUE`, reads `/metadata` to check that the server responds and to record its version. | `TRUE` |
| `pane` | If `TRUE` and you use RStudio, registers the connection in the *Connections* pane. | `TRUE` |
| `auth` | Authentication created with one of the `fhir_auth_*()` functions. | `NULL` |

**Returns:** Object of class `fhir_conexion`.

```r
con <- fhir_connect("http://localhost:8099/fhir")
con
#> <fhir_connection> http://localhost:8099/fhir
#>   Server:         Servidor simulado 1
#>   FHIR version:   4.0.1
```

#### `fhir_available()`

Checks whether a server responds, without an error.

**In Spanish:** `fhir_disponible()` · **Since:** 0.6.0

| Argument | What it accepts | Default |
|---|---|---|
| `url` | Base URL of the FHIR server, for example `"http://localhost:8080/fhir"`. | required |
| `timeout` | Maximum number of seconds to wait. | `5` |

**Returns:** `TRUE` or `FALSE`.

```r
fhir_available("http://localhost:9/fhir", timeout = 1)
#> [1] FALSE
```

#### `fhir_capabilities()`

Summarizes the resources and operations that the server declares.

**In Spanish:** `fhir_capacidades()` · **Since:** 0.6.0

| Argument | What it accepts | Default |
|---|---|---|
| `con` | Connection created with `fhir_connect()`. | required |

**Returns:** `data.frame` with `resource`, `interactions` and `search_params`.

```r
fhir_capabilities(con)[, c("resource", "search_params")]
#>       resource  search_params
#> 1      Patient gender, family
#> 2  Observation  patient, code
#> 3 Immunization        patient
```

#### `fhir_active_connection()`

Returns the last connection created.

**In Spanish:** `fhir_conexion_activa()` · **Since:** 0.6.0

It has no arguments.

**Returns:** Connection, or an error if there is none.

```r
fhir_active_connection()
#> <fhir_connection> http://localhost:8099/fhir
#>   Server:         Servidor simulado 1
#>   FHIR version:   4.0.1
```

#### `fhir_disconnect()`

Removes the connection from the RStudio pane and stops using it as the active one.

**In Spanish:** `fhir_desconectar()` · **Since:** 0.6.0

| Argument | What it accepts | Default |
|---|---|---|
| `con` | Connection created with `fhir_connect()`. | required |

**Returns:** `TRUE`, invisibly.

```r
other <- fhir_connect("http://localhost:8099/fhir")
fhir_disconnect(other)
```

#### `fhir_smart_configuration()`

Reads the SMART addresses of the authorization server.

**In Spanish:** `fhir_smart_configuracion()` · **Since:** 0.6.0

| Argument | What it accepts | Default |
|---|---|---|
| `url` | Base URL of the FHIR server, for example `"http://localhost:8080/fhir"`. | required |
| `timeout` | Maximum number of seconds to wait for each request. | `30` |

**Returns:** List with `token_endpoint`, `authorization_endpoint`, `source` and `configuration`.

```r
fhir_smart_configuration("http://localhost:8099/fhir")$token_endpoint
#> [1] "http://localhost:8099/token"
```

#### `fhir_auth_client()`

*Client credentials* authentication with a shared secret.

**In Spanish:** `fhir_auth_cliente()` · **Since:** 0.6.0

| Argument | What it accepts | Default |
|---|---|---|
| `id` | Registered client identifier (`client_id`). | required |
| `secret` | Client secret. Read it from an environment variable with `Sys.getenv()`. | required |
| `scopes` | SMART scopes, for example `"system/*.rs"`. | `"system/*.read"` |
| `token_url` | URL of the token endpoint. With `NULL` it is discovered on the server. | `NULL` |
| `secret_in` | `"header"` or `"body"`: where the secret travels. With `NULL` it depends on the server. | `NULL` |

**Returns:** `fhir_auth` object for the `auth` argument.

```r
fhir_auth_client("my-app", Sys.getenv("FHIR_SECRET", "example-secret"))
#> <fhir_auth> SMART client credentials (secret)
#>   Client:   my-app
#>   Scopes:   system/*.read
#>   Secret:   (hidden)
```

#### `fhir_auth_backend_service()`

SMART Backend Services: the system identifies itself with a signed JWT. Requires `jose` and `openssl`.

**In Spanish:** `fhir_auth_backend()` · **Since:** 0.6.0

| Argument | What it accepts | Default |
|---|---|---|
| `id` | Registered client identifier (`client_id`). | required |
| `private_key` | RSA (2048 bits or more) or EC P-384 private key: PEM path, PEM text or an openssl `key` object. | required |
| `scopes` | SMART scopes, for example `"system/*.rs"`. | `"system/*.read"` |
| `kid` | Key identifier written in the JWT. | `NULL` |
| `password` | Password of the private key, if it is encrypted. | `NULL` |
| `token_url` | URL of the token endpoint. With `NULL` it is discovered on the server. | `NULL` |

**Returns:** `fhir_auth` object.

```r
key <- openssl::rsa_keygen(2048)
fhir_auth_backend_service("dashboard", key, scopes = "system/*.rs", kid = "key-2026")
#> <fhir_auth> SMART Backend Services (JWT)
#>   Client:   dashboard
#>   Scopes:   system/*.rs
#>   Key:      (hidden, signs with RS384)
```

#### `fhir_auth_interactive()`

Login of a person in the browser, with PKCE. Only in interactive sessions; requires `httpuv`.

**In Spanish:** `fhir_auth_interactiva()` · **Since:** 0.6.0

| Argument | What it accepts | Default |
|---|---|---|
| `id` | Registered client identifier (`client_id`). | required |
| `scopes` | SMART scopes, for example `"system/*.rs"`. | `c("openid", "fhirUser", "launch/patient", "patient/*.read")` |
| `secret` | Client secret. Read it from an environment variable with `Sys.getenv()`. | `NULL` |
| `authorize_url` | Authorization URL. With `NULL` it is discovered. | `NULL` |
| `token_url` | URL of the token endpoint. With `NULL` it is discovered on the server. | `NULL` |
| `redirect_uri` | Redirect address registered for the client. | `"http://localhost:1410/"` |
| `cache_disk` | If `TRUE`, stores the token on disk, encrypted by httr2. | `FALSE` |

**Returns:** `fhir_auth` object.

```r
fhir_auth_interactive("my-app")
#> <fhir_auth> SMART authorization code + PKCE (standalone)
#>   Client:   my-app
#>   Scopes:   openid fhirUser launch/patient patient/*.read
```

### Search and read

#### `fhir_search()`

Searches for resources and follows the `next` links until all the pages are collected.

**In Spanish:** `fhir_buscar()` · **Since:** 0.6.0

| Argument | What it accepts | Default |
|---|---|---|
| `con` | Connection created with `fhir_connect()`. | required |
| `resource` | Resource type (`"Patient"`), reference (`"Patient/123"`) or, where stated, the resource itself. | required |
| `...` | Named FHIR search parameters: `gender = "female"`, `` `_count` = 100 ``. A vector repeats the parameter (AND); commas inside the text mean OR. | none |
| `params` | Named list of additional parameters. Useful for names such as `"subject:Patient"`. | `list()` |
| `max_pages` | Maximum number of pages to download. | `Inf` |
| `progress` | If `TRUE`, shows progress. | `interactive()` |

**Returns:** `fhir_recursos` resources; the `total` attribute holds the total of the server.

```r
fhir_search(con, "Patient", gender = "female", progress = FALSE)
#> <fhir_resources> 2 resources
#>   Patient: 2
```

#### `fhir_count()`

Counts the matches without downloading them.

**In Spanish:** `fhir_contar()` · **Since:** 0.6.0.9000

| Argument | What it accepts | Default |
|---|---|---|
| `con` | Connection created with `fhir_connect()`. | required |
| `resource` | Resource type (`"Patient"`), reference (`"Patient/123"`) or, where stated, the resource itself. | required |
| `...` | Named FHIR search parameters: `gender = "female"`, `` `_count` = 100 ``. A vector repeats the parameter (AND); commas inside the text mean OR. | none |
| `params` | Named list of additional parameters. Useful for names such as `"subject:Patient"`. | `list()` |

**Returns:** A number.

```r
fhir_count(con, "Observation", patient = "a1")
#> [1] 2
```

#### `fhir_read()`

Reads a resource, or an earlier version of it.

**In Spanish:** `fhir_leer()` · **Since:** 0.6.0

| Argument | What it accepts | Default |
|---|---|---|
| `con` | Connection created with `fhir_connect()`. | required |
| `resource` | Resource type (`"Patient"`), reference (`"Patient/123"`) or, where stated, the resource itself. | required |
| `id` | Id of the resource. Not needed if `resource` is already a reference. | `NULL` |
| `version` | Version of the history to read. | `NULL` |
| `as_resources` | With `TRUE` returns `fhir_resources()` and keeps the original decimals; with `FALSE`, an R list. | `FALSE` |

**Returns:** R list, or `fhir_recursos` with `as_resources = TRUE`.

```r
fhir_read(con, "Patient/a2")$birthDate
#> [1] "1985-03-12"
```

#### `fhir_get_everything()`

Requests `$everything`: all the data of a patient.

**In Spanish:** `fhir_everything()` · **Since:** 0.6.0

| Argument | What it accepts | Default |
|---|---|---|
| `con` | Connection created with `fhir_connect()`. | required |
| `resource` | Resource type (`"Patient"`), reference (`"Patient/123"`) or, where stated, the resource itself. | `"Patient"` |
| `id` | Id of the resource. | required |
| `params` | Named list of additional parameters. Useful for names such as `"subject:Patient"`. | `list()` |
| `max_pages` | Maximum number of pages to download. | `Inf` |
| `progress` | If `TRUE`, shows progress. | `interactive()` |

**Returns:** `fhir_recursos` resources.

```r
fhir_get_everything(con, "Patient", "a1", progress = FALSE)
#> <fhir_resources> 3 resources
#>   Observation: 2
#>   Patient: 1
```

#### `fhir_history()`

Lists the versions of a resource, a type or the whole server.

**In Spanish:** `fhir_historial()` · **Since:** 0.6.0.9000

| Argument | What it accepts | Default |
|---|---|---|
| `con` | Connection created with `fhir_connect()`. | required |
| `resource` | Type, reference or resource. With `NULL`, the whole server. | `NULL` |
| `id` | Id of the resource. Not needed if `resource` is already a reference. | `NULL` |
| `since` | Only what changed since that moment: `Date`, `POSIXct` or `instant` text. | `NULL` |
| `params` | Named list of additional parameters. Useful for names such as `"subject:Patient"`. | `list()` |
| `max_pages` | Maximum number of pages to download. | `Inf` |
| `progress` | If `TRUE`, shows progress. | `interactive()` |

**Returns:** `data.frame` with `type`, `id`, `version`, `updated`, `method`, `status`, `deleted` and `resource`.

```r
fhir_history(con, "Patient/a2", progress = FALSE)$version
#> [1] "1"
```

#### `fhir_view()`

Searches for the resources of a view and runs it, in one step.

**In Spanish:** `fhir_vista()` · **Since:** 0.6.0

| Argument | What it accepts | Default |
|---|---|---|
| `con` | Connection created with `fhir_connect()`. | required |
| `view` | `ViewDefinition` in any form accepted by `view_read()`. | required |
| `...` | Named FHIR search parameters: `gender = "female"`, `` `_count` = 100 ``. A vector repeats the parameter (AND); commas inside the text mean OR. | none |
| `params` | Named list of additional parameters. Useful for names such as `"subject:Patient"`. | `list()` |
| `max_pages` | Maximum number of pages to download. | `Inf` |
| `progress` | If `TRUE`, shows progress. | `interactive()` |

**Returns:** `data.frame`, like `view_run()`.

```r
fhir_view(con, view_create("Patient", c(sex = "gender")), progress = FALSE)
#>   id    sex
#> 1 a1 female
#> 2 a2   male
#> 3 a3 female
```

#### `fhir_send_request()`

Sends any request, for what the other functions do not cover.

**In Spanish:** `fhir_peticion()` · **Since:** 0.6.0

| Argument | What it accepts | Default |
|---|---|---|
| `con` | Connection created with `fhir_connect()`. | required |
| `method` | HTTP method: `"GET"`, `"POST"`, `"PUT"`, `"PATCH"` or `"DELETE"`. | `"GET"` |
| `path` | Path relative to the base, or full URL. | `""` |
| `body` | Body: R list, JSON text or path to a JSON file. | `NULL` |
| `params` | Named list of additional parameters. Useful for names such as `"subject:Patient"`. | `list()` |
| `headers` | Named list of additional HTTP headers. | `list()` |

**Returns:** `fhir_respuesta` list with the attributes `status` and `headers`.

```r
fhir_send_request(con, "GET", "Patient/a2")$gender
#> [1] "male"
```

#### `fhir_run_text()`

Runs a request written as text, in the style of `.http` files.

**In Spanish:** `fhir_ejecutar_texto()` · **Since:** 0.6.0

| Argument | What it accepts | Default |
|---|---|---|
| `text` | Request as text: method and path, optional headers, blank line and body. | required |
| `con` | Connection. By default, the active one. | `fhir_active_connection()` |

**Returns:** The response, as in `fhir_send_request()`.

```r
fhir_run_text("GET Patient/a3", con)$gender
#> [1] "female"
```

### Write to a server

#### `fhir_create()`

Creates a resource (`POST`). The server assigns the `id`.

**In Spanish:** `fhir_crear()` · **Since:** 0.6.0

| Argument | What it accepts | Default |
|---|---|---|
| `con` | Connection created with `fhir_connect()`. | required |
| `resource` | Resource as an R list, JSON text or file. A `transaction` or `batch` Bundle goes to the base. | required |
| `if_none_exist` | Search to create it only if nothing matches: list or text. Since 0.6.0.9000. | `NULL` |

**Returns:** The stored resource, or the response Bundle.

```r
new <- fhir_create(con, list(resourceType = "Patient", gender = "male"))
new$meta$versionId
#> [1] "1"
```

#### `fhir_update()`

Replaces a complete resource (`PUT`).

**In Spanish:** `fhir_actualizar()` · **Since:** 0.6.0

| Argument | What it accepts | Default |
|---|---|---|
| `con` | Connection created with `fhir_connect()`. | required |
| `resource` | Complete resource, with its `id`. | required |
| `version` | Version expected on the server (`If-Match`). `TRUE` uses the `meta.versionId` of the resource. With `NULL` it is not checked. Since 0.6.0.9000. | `NULL` |

**Returns:** The stored resource.

```r
new$gender <- "other"
new <- fhir_update(con, new, version = TRUE)
new$meta$versionId
#> [1] "2"
```

#### `fhir_patch()`

Changes only part of the resource (JSON Patch).

**In Spanish:** `fhir_parchar()` · **Since:** 0.6.0.9000

| Argument | What it accepts | Default |
|---|---|---|
| `con` | Connection created with `fhir_connect()`. | required |
| `resource` | Resource type (`"Patient"`), reference (`"Patient/123"`) or, where stated, the resource itself. | required |
| `id` | Id of the resource. Not needed if `resource` is already a reference. | `NULL` |
| `patch` | List of JSON Patch operations (`op`, `path`, `value`, `from`) or JSON text. | required |
| `version` | Version expected on the server (`If-Match`). `TRUE` uses the `meta.versionId` of the resource. With `NULL` it is not checked. Since 0.6.0.9000. | `NULL` |

**Returns:** The resource after the change.

```r
fhir_patch(con, new, patch = list(
  list(op = "replace", path = "/gender", value = "male")
))$gender
#> [1] "male"
```

#### `fhir_delete()`

Deletes a resource.

**In Spanish:** `fhir_borrar()` · **Since:** 0.6.0

| Argument | What it accepts | Default |
|---|---|---|
| `con` | Connection created with `fhir_connect()`. | required |
| `resource` | Resource type (`"Patient"`), reference (`"Patient/123"`) or, where stated, the resource itself. | required |
| `id` | Id of the resource. Not needed if `resource` is already a reference. | `NULL` |

**Returns:** `TRUE`, invisibly.

```r
fhir_delete(con, new)
```

#### `fhir_validate()`

Asks the server to validate a resource (`$validate`).

**In Spanish:** `fhir_validar()` · **Since:** 0.6.0

| Argument | What it accepts | Default |
|---|---|---|
| `con` | Connection created with `fhir_connect()`. | required |
| `resource` | Resource as an R list, JSON text or file. | required |
| `profile` | Canonical URL of the profile to validate against. | `NULL` |

**Returns:** `data.frame` of issues; the `valid` attribute is `TRUE`, `FALSE` or `NA`.

```r
fhir_validate(con, list(resourceType = "Patient", gender = "F"))
#> Not valid: 1 error and 0 warnings.
#>   severity code         location message
#> 1 error    code-invalid <NA>     Unknown code 'F' for administrative-gender
```

#### `fhir_bundle()`

Groups resources in a Bundle, with their original decimals.

**In Spanish:** `fhir_crear_bundle()` · **Since:** 0.6.0.9000

| Argument | What it accepts | Default |
|---|---|---|
| `resources` | Resources in any form accepted by `fhir_resources()`: lists, Bundle, JSON text or file paths. | required |
| `type` | Type of Bundle: all or nothing (`transaction`), one by one (`batch`) or just grouping (`collection`). | `c("transaction", "batch", "collection")` |
| `method` | `PUT` keeps each `id`; `POST` lets the server assign them. | `c("PUT", "POST")` |

**Returns:** `fhir_recursos` with a single resource, the Bundle.

```r
b <- fhir_bundle(list(resourceType = "Patient", id = "p1"))
b[[1]]$entry[[1]]$request
#> $method
#> [1] "PUT"
#>
#> $url
#> [1] "Patient/p1"
```

#### `fhir_upload()`

Uploads many resources in groups. Referenced resources go first.

**In Spanish:** `fhir_subir()` · **Since:** 0.6.0.9000

| Argument | What it accepts | Default |
|---|---|---|
| `con` | Connection created with `fhir_connect()`. | required |
| `resources` | Resources in any form accepted by `fhir_resources()`: lists, Bundle, JSON text or file paths. | required |
| `batch_size` | Maximum number of resources per request. | `100L` |
| `type` | `batch` saves each resource on its own; `transaction`, all or none in each request. | `c("batch", "transaction")` |
| `method` | `PUT` keeps each `id`; `POST` lets the server assign them. | `c("PUT", "POST")` |
| `progress` | If `TRUE`, shows progress. | `interactive()` |

**Returns:** `data.frame` with `type`, `id`, `status`, `location`, `ok` and `message`.

```r
fhir_upload(con, list(resourceType = "Patient", id = "p1"), progress = FALSE)
#>      type id status              location   ok message
#> 1 Patient p1    201 Patient/p1/_history/1 TRUE    <NA>
```

### Export a population (Bulk Data)

#### `fhir_export()`

Requests `$export` and downloads the NDJSON files.

**In Spanish:** `fhir_exportar()` · **Since:** 0.6.0

| Argument | What it accepts | Default |
|---|---|---|
| `con` | Connection created with `fhir_connect()`. | required |
| `level` | What to export: the whole server, all the patients or a group. | `c("system", "patient", "group")` |
| `group` | Id of the `Group` resource. | `NULL` |
| `types` | Resource types to export. With `NULL`, all of them. | `NULL` |
| `since` | Only what changed since that moment: `Date`, `POSIXct` or `instant` text. | `NULL` |
| `type_filters` | Search filters by type (`_typeFilter`). | `NULL` |
| `dir` | Folder where the NDJSON files are saved. | `tempfile("fhir_export_")` |
| `wait` | If `TRUE`, waits until it finishes and downloads. | `TRUE` |
| `interval` | Seconds between checks. With `NULL`, `Retry-After` is used. | `NULL` |
| `max_wait` | Maximum number of seconds to wait. | `3600` |
| `progress` | If `TRUE`, shows progress. | `interactive()` |

**Returns:** `fhir_export` object with `status`, `files`, `errors`, `manifest` and `dir`.

```r
job <- fhir_export(con, "patient", wait = FALSE)
job$status
#> [1] "in_progress"
```

#### `fhir_export_status()`

Checks the job and downloads what is ready.

**In Spanish:** `fhir_exportar_estado()` · **Since:** 0.6.0

| Argument | What it accepts | Default |
|---|---|---|
| `x` | Export returned by `fhir_export()`. | required |
| `wait` | If `TRUE`, waits until it finishes and downloads. | `FALSE` |
| `download` | If `TRUE`, downloads the files when they are ready. | `TRUE` |
| `interval` | Seconds between checks. With `NULL`, `Retry-After` is used. | `NULL` |
| `max_wait` | Maximum number of seconds to wait. | `3600` |
| `progress` | If `TRUE`, shows progress. | `interactive()` |

**Returns:** The updated export. Store it again.

```r
job <- fhir_export_status(job, wait = TRUE, progress = FALSE)
names(job$files)
#> [1] "Patient"     "Observation"
```

#### `fhir_export_cancel()`

Cancels the job on the server.

**In Spanish:** `fhir_exportar_cancelar()` · **Since:** 0.6.0

| Argument | What it accepts | Default |
|---|---|---|
| `x` | Export returned by `fhir_export()`. | required |

**Returns:** The export, with cancelled status, invisibly.

```r
another <- fhir_export(con, wait = FALSE)
fhir_export_cancel(another)$status
#> [1] "cancelled"
```

### Read and save resources

#### `fhir_resources()`

Gathers resources from almost any usual form.

**In Spanish:** `fhir_recursos()` · **Since:** 0.6.0

| Argument | What it accepts | Default |
|---|---|---|
| `x` | Resource, Bundle, list, JSON or NDJSON text, or `.json`, `.ndjson` and `.ndjson.gz` paths. | required |

**Returns:** List of class `fhir_recursos`.

```r
fhir_resources('{"resourceType":"Patient","id":"p1"}')
#> <fhir_resources> 1 resource
#>   Patient: 1
```

#### `fhir_resources_strict()`

Reads JSON and refuses what is ambiguous: repeated names, NUL, text that is not UTF-8.

**In Spanish:** `fhir_recursos_estrictos()` · **Since:** 0.6.0.9000

| Argument | What it accepts | Default |
|---|---|---|
| `x` | UTF-8 text, bytes or local paths, depending on `source`. | required |
| `source` | `"text"` or `"file"`. Files are only opened if you ask for it. | `c("text", "file")` |
| `max_bytes` | Total byte limit. At most 64 MiB. | `16777216L` |
| `max_depth` | Nesting limit. At most 128. | `64L` |

**Returns:** `fhir_recursos`. Errors have the class `fhirviews_error_json_strict`.

```r
fhir_resources_strict('{"resourceType":"Patient","id":"p1"}')
#> <fhir_resources> 1 resource
#>   Patient: 1
```

#### `fhir_table()`

Quick table for a first look, without defining a view.

**In Spanish:** `fhir_tabla()` · **Since:** 0.6.0

| Argument | What it accepts | Default |
|---|---|---|
| `resources` | Resources in any form accepted by `fhir_resources()`: lists, Bundle, JSON text or file paths. | required |
| `type` | Keeps only that resource type. | `NULL` |
| `max_chars` | Maximum length of the text in each complex cell. | `200L` |

**Returns:** `data.frame` with one column per first-level element.

```r
fhir_table(list(resourceType = "Patient", id = "p1", gender = "male"))
#>   resourceType id gender
#> 1      Patient p1   male
```

#### `fhir_write()`

Saves resources as NDJSON or JSON and keeps the source decimals.

**In Spanish:** `fhir_escribir()` · **Since:** 0.6.0

| Argument | What it accepts | Default |
|---|---|---|
| `resources` | Resources in any form accepted by `fhir_resources()`: lists, Bundle, JSON text or file paths. | required |
| `file` | Output path. Its content is replaced. | required |
| `format` | `ndjson`, one resource per line, or `json`, an array. | `c("ndjson", "json")` |

**Returns:** The path, invisibly.

```r
path <- fhir_write(list(resourceType = "Patient", id = "p1"), tempfile(fileext = ".ndjson"))
readLines(path)
#> [1] "{\"resourceType\":\"Patient\",\"id\":\"p1\"}"
```

### Define views

#### `view_create()`

Creates a simple view without writing JSON.

**In Spanish:** `vista_crear()` · **Since:** 0.6.0

| Argument | What it accepts | Default |
|---|---|---|
| `resource` | FHIR resource type, for example `"Patient"`. | required |
| `columns` | Named vector: each name is a column and each value a FHIRPath expression. | required |
| `for_each` | Expression that returns a collection: there is one row per element. | `NULL` |
| `keep_empty` | With `for_each`, keeps one row with `NA` if there are no elements. | `FALSE` |
| `resource_columns` | Columns evaluated on the resource and not on each element. | `c(id = "getResourceKey()")` |
| `where` | FHIRPath conditions. Resources that meet all of them are kept. | `NULL` |
| `constants` | Named list of constants, used as `%name`. | `NULL` |
| `name` | Name of the view. | `NULL` |

**Returns:** View of class `fhir_vista`.

```r
view <- view_create("Patient", c(sex = "gender"))
view
#> <ViewDefinition>
#>   Resource: Patient
#>   Columns (2): id, sex
```

#### `view_read()`

Reads and validates a `ViewDefinition` from a file, a text or a list.

**In Spanish:** `vista_leer()` · **Since:** 0.6.0

| Argument | What it accepts | Default |
|---|---|---|
| `x` | JSON text, path to a `.json` file or R list. | required |
| `validate` | If `TRUE`, validates the view before using it. | `TRUE` |

**Returns:** View of class `fhir_vista`.

```r
view_read('{"resource":"Patient","select":[{"column":[{"name":"id","path":"id"}]}]}')
#> <ViewDefinition>
#>   Resource: Patient
#>   Columns (1): id
```

#### `view_validate()`

Checks the structure and the expressions. Reports all the problems together.

**In Spanish:** `vista_validar()` · **Since:** 0.6.0

| Argument | What it accepts | Default |
|---|---|---|
| `view` | `ViewDefinition` in any form accepted by `view_read()`. | required |

**Returns:** The view, invisibly, or a `fhirviews_error_vista` error.

```r
view_validate(view)
```

#### `view_json()`

Converts the view to JSON to save it or share it.

**In Spanish:** `vista_json()` · **Since:** 0.6.0

| Argument | What it accepts | Default |
|---|---|---|
| `view` | `ViewDefinition` in any form accepted by `view_read()`. | required |
| `pretty` | If `TRUE`, the JSON is indented. | `TRUE` |

**Returns:** JSON text.

```r
view_json(view, pretty = FALSE)
#> {"resourceType":"ViewDefinition","status":"active","resource":"Patient","select":[{"column":[{"name":"id","path":"getResourceKey()"},{"name":"sex","path":"gender"}]}]}
```

#### `view_catalog()`

Lists the eight views included.

**In Spanish:** `vista_catalogo()` · **Since:** 0.6.0

It has no arguments.

**Returns:** `data.frame` with `name`, `resource`, `title` and `description`.

```r
view_catalog()[, c("name", "resource")]
#>                    name           resource
#> 1             allergies AllergyIntolerance
#> 2            conditions          Condition
#> 3            encounters          Encounter
#> 4         immunizations       Immunization
#> 5           medications  MedicationRequest
#> 6 notifiable_conditions          Condition
#> 7              patients            Patient
#> 8           vital_signs        Observation
```

#### `view_template()`

Returns a view of the catalog and lets you change its constants.

**In Spanish:** `vista_plantilla()` · **Since:** 0.6.0

| Argument | What it accepts | Default |
|---|---|---|
| `name` | Name of the view in `view_catalog()`. | required |
| `constants` | List with new values for constants that the view already has. | `NULL` |

**Returns:** View of class `fhir_vista`.

```r
view_template("notifiable_conditions", constants = list(codes = "A90,A91"))
#> <ViewDefinition> notifiable_conditions
#>   Resource: Condition
#>   Columns (9): id, patient, icd10, category, description, onset_date, recorded_date, verification_status, icd10_source
#>   Conditions: code.coding.where(system = %icd10_system and %codes.contains(code.substring(0, 3))).exists() or code.coding.where((',' & %icd10_national_systems & ',').contains(',' & system & ',') and %codes.contains(code.substring(0, 3))).exists()
```

#### `view_with_valueset()`

Adds to a view the filter by the codes of a `ValueSet`.

**In Spanish:** `vista_con_valueset()` · **Since:** 0.6.0

| Argument | What it accepts | Default |
|---|---|---|
| `view` | `ViewDefinition` in any form accepted by `view_read()`. | required |
| `expansion` | `data.frame` with `system` and `code`, like that of `tx_expand()`. | required |
| `path` | FHIRPath expression that leads to the `Coding` to compare. | `"code.coding"` |
| `name` | Prefix of the constants that are added. | `"vs"` |
| `column` | With `NULL` it filters; with a name, it adds a logical column instead of filtering. | `NULL` |

**Returns:** The modified view.

```r
codes <- data.frame(system = "http://hl7.org/fhir/sid/icd-10", code = c("A90", "A91"))
view_with_valueset(view_create("Condition", c(text = "code.text")), codes)
#> <ViewDefinition>
#>   Resource: Condition
#>   Columns (2): id, text
#>   Conditions: code.coding.where(system = %vs_system and %vs_codes.contains('|' & code & '|')).exists()
```

### Run views

#### `view_run()`

Applies a view to the resources with the V8 engine. It is the main function.

**In Spanish:** `vista_ejecutar()` · **Since:** 0.6.0

| Argument | What it accepts | Default |
|---|---|---|
| `resources` | Resources in any form accepted by `fhir_resources()`: lists, Bundle, JSON text or file paths. | required |
| `view` | `ViewDefinition` in any form accepted by `view_read()`. | required |
| `validate` | If `TRUE`, validates the view before using it. | `TRUE` |
| `server` | Address of the server the data came from. It avoids mixing up patients of different servers. Since 0.6.0.9000. | `NULL` |

**Returns:** `data.frame` with one column per `column` of the view.

```r
case <- system.file("extdata", "caso_clinico.ndjson", package = "fhirviews")
view_run(case, view)
#>        id  sex
#> 1 patient male
```

#### `view_run_batches()`

Reads NDJSON in batches and gives each table to your function.

**In Spanish:** `vista_ejecutar_lotes()` · **Since:** 0.6.0

| Argument | What it accepts | Default |
|---|---|---|
| `files` | NDJSON paths, including `.ndjson.gz`. | required |
| `view` | `ViewDefinition` in any form accepted by `view_read()`. | required |
| `callback` | Function `function(table, batch)`. Its result is discarded. | required |
| `batch_size` | Maximum number of lines per batch. | `10000L` |
| `strict` | Requires `type` in every column and validates each value before delivering the batch. | `FALSE` |
| `server` | Address of the server the data came from. It avoids mixing up patients of different servers. Since 0.6.0.9000. | `NULL` |

**Returns:** Invisible list with `batches`, `resources` and `rows`.

```r
t <- view_run_batches(case, view, function(table, batch) NULL, batch_size = 30)
unlist(t)
#>   batches resources      rows
#>         2        60         1
```

#### `view_run_duckdb()`

Translates the view to SQL and runs it in DuckDB on the files. **Experimental.**

**In Spanish:** `vista_ejecutar_duckdb()` · **Since:** 0.6.0

| Argument | What it accepts | Default |
|---|---|---|
| `files` | NDJSON or Parquet paths (wildcards allowed), a table of `con_db` with a `json` column, or resources. | required |
| `view` | `ViewDefinition` in any form accepted by `view_read()`. | required |
| `con_db` | DuckDB connection. With `NULL`, an in-memory one is used. | `NULL` |
| `table` | Name of the DuckDB table that stores the result, instead of bringing it to R. | `NULL` |
| `lazy` | If `TRUE`, returns a lazy dbplyr query. | `FALSE` |
| `server` | Address of the server the data came from. It avoids mixing up patients of different servers. Since 0.6.0.9000. | `NULL` |

**Returns:** `data.frame`, connection (with `table`) or lazy table (with `lazy`).

```r
view_run_duckdb(case, view)
#>        id  sex
#> 1 patient male
```

#### `view_duckdb()`

Runs several views with V8 and stores each one as a table, in one transaction.

**In Spanish:** `vista_duckdb()` · **Since:** 0.6.0

| Argument | What it accepts | Default |
|---|---|---|
| `resources` | Resources in any form accepted by `fhir_resources()`: lists, Bundle, JSON text or file paths. | required |
| `views` | A view or a named list. Each name is a table. | required |
| `con_db` | DBI connection. With `NULL`, an in-memory DuckDB database is created. | `NULL` |
| `overwrite` | `TRUE` replaces the tables; `FALSE` appends rows. | `TRUE` |
| `server` | Address of the server the data came from. It avoids mixing up patients of different servers. Since 0.6.0.9000. | `NULL` |

**Returns:** The DBI connection, invisibly. Close it when you finish.

```r
db <- view_duckdb(case, list(patients = view))
DBI::dbGetQuery(db, "SELECT count(*) AS n FROM patients")
#>   n
#> 1 1
DBI::dbDisconnect(db)
```

#### `view_sql()`

Returns the DuckDB SQL of a view, without running it. **Experimental.**

**In Spanish:** `vista_sql()` · **Since:** 0.6.0

| Argument | What it accepts | Default |
|---|---|---|
| `view` | `ViewDefinition` in any form accepted by `view_read()`. | required |
| `from` | Files, or name of a table with a `json` column. | `"resources"` |
| `server` | Address of the server the data came from. It avoids mixing up patients of different servers. Since 0.6.0.9000. | `NULL` |

**Returns:** Text of class `fhir_sql`.

```r
nchar(view_sql(view)) > 0
#> [1] TRUE
```

#### `view_fhirpath()`

Evaluates a FHIRPath expression. Use it to try one before adding it to a view.

**In Spanish:** `vista_fhirpath()` · **Since:** 0.6.0

| Argument | What it accepts | Default |
|---|---|---|
| `resources` | Resources in any form accepted by `fhir_resources()`: lists, Bundle, JSON text or file paths. | required |
| `expression` | Text with the FHIRPath expression. | required |
| `variables` | Named list of variables, used as `%name`. | `list()` |
| `simplify` | If `TRUE` and there is one simple value per resource, returns a vector. | `TRUE` |
| `server` | Address of the server the data came from. It avoids mixing up patients of different servers. Since 0.6.0.9000. | `NULL` |

**Returns:** Vector, or list with one element per resource.

```r
view_fhirpath(list(resourceType = "Patient", gender = "male"), "gender")
#> [1] "male"
```

### Build resources from tables or SQL

#### `fhir_mapping()`

States which FHIR field each column goes to.

**In Spanish:** `fhir_mapa()` · **Since:** 0.6.0

| Argument | What it accepts | Default |
|---|---|---|
| `resource` | One of the types in `fhir_mapping_resources()`. | required |
| `fields` | Named vector: FHIR target = source column. | `character()` |
| `constants` | Named list: FHIR target = fixed value for every row. | `list()` |
| `references` | Named vector: `.reference` target = type it points to. | `character()` |

**Returns:** Mapping of class `fhir_mapa`.

```r
mapping <- fhir_mapping("Patient", c(id = "pid", gender = "sex"))
class(mapping)
#> [1] "fhir_mapa"
```

#### `fhir_mapping_resources()`

Lists the 143 types that can be built and how much each has been tested.

**In Spanish:** `fhir_mapa_recursos()` · **Since:** 0.6.0.9000

It has no arguments.

**Returns:** `data.frame` with `resource` and `level`.

```r
table(fhir_mapping_resources()$level)
#>
#>  general verified
#>      124       19
```

#### `fhir_mapping_fields()`

Lists the possible targets of a resource.

**In Spanish:** `fhir_mapa_campos()` · **Since:** 0.6.0.9000

| Argument | What it accepts | Default |
|---|---|---|
| `resource` | One of the types in `fhir_mapping_resources()`. | required |
| `depth` | How many objects are opened to reach a field, from 0 to 5. | `2` |
| `required` | If `TRUE`, returns only what is required. | `FALSE` |

**Returns:** `data.frame` with the field, type, cardinality, references and value set.

```r
fhir_mapping_fields("Encounter", required = TRUE)[, 1:4]
#>    field   type min max
#> 1     id     id   0   1
#> 2 status   code   1   1
#> 3  class Coding   1   1
```

#### `fhir_mapping_codes()`

Lists the codes accepted by a field with a required value set.

**In Spanish:** `fhir_mapa_codigos()` · **Since:** 0.6.0.9000

| Argument | What it accepts | Default |
|---|---|---|
| `resource` | One of the types in `fhir_mapping_resources()`. | required |
| `field` | Target or object, for example `"status"`. | required |

**Returns:** `data.frame` with the code and its system.

```r
fhir_mapping_codes("Patient", "gender")
#>      code                                    system
#> 1    male http://hl7.org/fhir/administrative-gender
#> 2  female http://hl7.org/fhir/administrative-gender
#> 3   other http://hl7.org/fhir/administrative-gender
#> 4 unknown http://hl7.org/fhir/administrative-gender
```

#### `fhir_mapping_check()`

Reviews the whole table and returns the rows with problems.

**In Spanish:** `fhir_mapa_revisar()` · **Since:** 0.6.0.9000

| Argument | What it accepts | Default |
|---|---|---|
| `data` | `data.frame` with one row per resource. | required |
| `mapping` | Mapping created with `fhir_mapping()`. | required |
| `max_errors` | Maximum number of problems to return. `Inf` returns all of them. | `100` |

**Returns:** `data.frame` with `row`, `id`, `field` and `message`. No rows means that all is well.

```r
fhir_mapping_check(data.frame(pid = c("p1", "p2"), sex = c("male", "M")), mapping)
#>   row id  field
#> 1   2 p2 gender
#>                                                                                                                             message
#> 1 The code or system/code pair does not belong to the required ValueSet "http://hl7.org/fhir/ValueSet/administrative-gender|4.0.1".
```

#### `fhir_from_table()`

Builds one resource per row of a `data.frame`.

**In Spanish:** `fhir_desde_tabla()` · **Since:** 0.6.0

| Argument | What it accepts | Default |
|---|---|---|
| `data` | `data.frame` with one row per resource. | required |
| `mapping` | Mapping created with `fhir_mapping()`. | required |
| `component` | Component created with `fhir_rust_component()`. With `NULL` the checks run in R. | `NULL` |

**Returns:** `fhir_recursos` resources.

```r
fhir_from_table(data.frame(pid = "p1", sex = "male"), mapping)
#> <fhir_resources> 1 resource
#>   Patient: 1
```

#### `fhir_from_sql()`

Runs a query through DBI and builds one resource per row.

**In Spanish:** `fhir_desde_sql()` · **Since:** 0.6.0

| Argument | What it accepts | Default |
|---|---|---|
| `con_db` | Open DBI connection. | required |
| `sql` | Query that gives one row per resource. | required |
| `mapping` | Mapping created with `fhir_mapping()`. | required |
| `params` | List of parameters bound by the DBI driver. | `NULL` |
| `component` | Component created with `fhir_rust_component()`. With `NULL` the checks run in R. | `NULL` |

**Returns:** `fhir_recursos` resources.

```r
db <- DBI::dbConnect(RSQLite::SQLite(), ":memory:")
fhir_from_sql(db, "SELECT ? AS pid, 'male' AS sex", mapping, params = list("p1"))
#> <fhir_resources> 1 resource
#>   Patient: 1
```

#### `fhir_from_sql_batches()`

Does the same in batches, without holding all the resources in memory.

**In Spanish:** `fhir_desde_sql_lotes()` · **Since:** 0.6.0.9000

| Argument | What it accepts | Default |
|---|---|---|
| `con_db` | Open DBI connection. | required |
| `sql` | Query that gives one row per resource. | required |
| `mapping` | Mapping created with `fhir_mapping()`. | required |
| `callback` | Function `function(resources, batch)`. Use this or `file`, not both. | `NULL` |
| `file` | Output NDJSON. It is replaced only if the whole query ends well. | `NULL` |
| `batch_size` | Maximum number of rows per batch. | `10000L` |
| `params` | List of parameters bound by the DBI driver. | `NULL` |
| `component` | Component created with `fhir_rust_component()`. With `NULL` the checks run in R. | `NULL` |

**Returns:** Invisible list with `batches` and `resources`.

```r
sql <- "SELECT 'p1' AS pid, 'male' AS sex UNION ALL SELECT 'p2', 'female'"
unlist(fhir_from_sql_batches(db, sql, mapping, file = tempfile(), batch_size = 1))
#>   batches resources
#>         2         2
DBI::dbDisconnect(db)
```

#### `fhir_rust_component()`

Selects the external structural validator in Rust. It is optional.

**In Spanish:** `fhir_componente_rust()` · **Since:** 0.6.0

| Argument | What it accepts | Default |
|---|---|---|
| `binary` | Path to the compiled executable. | required |
| `fallback` | If `TRUE`, warns and checks with R when the component fails. | `TRUE` |
| `timeout` | Limit in seconds of each process, from 1 to 3600. | `60L` |

**Returns:** `fhir_componente_rust` object. It does not run until resources are built.

```r
component <- fhir_rust_component("path/fhirviews-rust-validator", fallback = FALSE)
```

### Terminology

#### `tx_expand()`

Requests the list of codes of a `ValueSet` (`$expand`).

**In Spanish:** `tx_expandir()` · **Since:** 0.6.0

| Argument | What it accepts | Default |
|---|---|---|
| `con` | Connection created with `fhir_connect()`. | required |
| `valueset` | Canonical URL of the `ValueSet`, or the resource as a list, JSON or file. | required |
| `filter` | Text to filter the codes by name. | `NULL` |
| `max` | Maximum number of codes to download. | `Inf` |
| `page_size` | Codes per request. | `1000L` |
| `params` | Named list of additional parameters. Useful for names such as `"subject:Patient"`. | `list()` |

**Returns:** `data.frame` with `system`, `code` and `display`.

```r
tx_expand(con, "https://example.org/fhir/ValueSet/dengue")[, c("code", "display")]
#>   code                         display
#> 1  A90 Dengue fever [classical dengue]
#> 2  A91       Dengue haemorrhagic fever
```

#### `tx_lookup()`

Looks up the name and properties of a code (`$lookup`).

**In Spanish:** `tx_buscar_codigo()` · **Since:** 0.6.0

| Argument | What it accepts | Default |
|---|---|---|
| `con` | Connection created with `fhir_connect()`. | required |
| `system` | URL of the code system, for example `"http://loinc.org"`. | required |
| `code` | The code to look up. | required |
| `version` | Version of the code system. | `NULL` |
| `properties` | Properties to ask for. | `NULL` |

**Returns:** List with `display`, `designations`, `properties` and other data.

```r
tx_lookup(con, "http://hl7.org/fhir/sid/icd-10", "A90")$display
#> [1] "Dengue fever [classical dengue]"
```

#### `tx_validate_code()`

Asks whether each code belongs to a `ValueSet` (`$validate-code`).

**In Spanish:** `tx_validar_codigo()` · **Since:** 0.6.0

| Argument | What it accepts | Default |
|---|---|---|
| `con` | Connection created with `fhir_connect()`. | required |
| `valueset` | Canonical URL of the `ValueSet`, or the resource as a list, JSON or file. | required |
| `system` | URL of the code system, for example `"http://loinc.org"`. | required |
| `code` | Vector of codes. | required |
| `display` | Names that the server also checks. | `NULL` |
| `batch` | If `TRUE`, sends up to 100 codes per request when possible. | `TRUE` |

**Returns:** `data.frame` with `system`, `code`, `valid`, `display` and `message`.

```r
tx_validate_code(con, "https://example.org/fhir/ValueSet/dengue",
                 "http://hl7.org/fhir/sid/icd-10", c("A90", "J00"),
                 batch = FALSE)[, c("code", "valid")]
#>   code valid
#> 1  A90  TRUE
#> 2  J00 FALSE
```

### Engine, conformance and RStudio

#### `view_conformance()`

Runs the official SQL on FHIR test suite.

**In Spanish:** `vista_conformidad()` · **Since:** 0.6.0

| Argument | What it accepts | Default |
|---|---|---|
| `files` | Test files, for example `"basic.json"`. With `NULL`, all of them. | `NULL` |
| `download` | If `TRUE`, downloads the suite from GitHub. | `FALSE` |
| `ref` | Branch, tag or commit to download. | `"main"` |
| `dir` | Folder with your own copy of the suite. | `NULL` |
| `report` | Path of a JSON file where the report is saved. | `NULL` |
| `engine` | Engine that runs the views. | `c("v8", "duckdb")` |

**Returns:** `data.frame` with one row per test.

```r
view_conformance("basic.json")
#> SQL on FHIR test suite (FHIR/sql-on-fhir.js@6677c20, 2026-07-09)
#> fhirviews 0.6.0.9000 · fhirpath.js 5.2.2
#>
#>   shareable       11 of  11 passed
#>   total           11 of  11 passed
```

#### `fhirviews_engine()`

Tells which FHIRPath engine is used and its versions.

**In Spanish:** `fhirviews_motor()` · **Since:** 0.6.0

It has no arguments.

**Returns:** List with the engine and the versions.

```r
fhirviews_engine()
#> FHIRPath engine:   v8
#> fhirpath.js:       5.2.2
#> V8:                12.4.254.21
```

#### `fhirviews_fhirpath_version()`

Version of the bundled fhirpath.js, without starting V8.

**In Spanish:** `fhirviews_version_fhirpath()` · **Since:** 0.6.0

It has no arguments.

**Returns:** Text.

```r
fhirviews_fhirpath_version()
#> [1] "5.2.2"
```

#### `addin_request()`

RStudio addin: runs the selected request. There is no need to call it from code.

**In Spanish:** `addin_peticion()` · **Since:** 0.6.0

It has no arguments.

**Returns:** `NULL`, invisibly.

#### `addin_view()`

RStudio addin: runs the selected `ViewDefinition` on the active server. It downloads at most five pages.

**In Spanish:** `addin_vista()` · **Since:** 0.6.0

It has no arguments.

**Returns:** `NULL`, invisibly.

### Global options

| Option | What it does | Default |
|---|---|---|
| `fhirviews.language` or `fhirviews.idioma` | Language of the messages: `"en"` or `"es"` | That of R |
| `fhirviews.show_details` or `fhirviews.mostrar_detalles` | Shows in the errors what the server answered | `FALSE` |
| `fhirviews.show_query` or `fhirviews.mostrar_consulta` | Shows the values of the query in the errors | `FALSE` |
| `fhirviews.addin_pages` or `fhirviews.addin_paginas` | Pages downloaded by the view addin | `5` |
| `fhirviews.duckdb_extensions` or `fhirviews.extensiones_duckdb` | Local folder of DuckDB extensions, to [work offline](#working-with-duckdb). Since 0.6.0.9000 | `NULL` |
| `fhirviews.sql_depth` or `fhirviews.sql_profundidad` | Levels of `repeat` translated to SQL | `12` |

## Input and output formats

| Format | Input | Output |
|---|---|---|
| R list with `resourceType` | `fhir_resources()` and every function that takes resources | `fhir_read()` |
| JSON: a resource, a Bundle or an array | `fhir_resources()`, text or `.json` file | `fhir_write(format = "json")`, an array |
| NDJSON and `.ndjson.gz` | `fhir_resources()`, `view_run_batches()`, `view_run_duckdb()` | `fhir_write()`; `fhir_export()` downloads NDJSON |
| Parquet | `view_run_duckdb()` | DuckDB, with your own `COPY` |
| `data.frame` or DBI query | `fhir_from_table()`, `fhir_from_sql()` | `view_run()`, `view_duckdb()` |
| `ViewDefinition` as JSON | `view_read()` | `view_json()` |
| XML | Not supported | Not supported |

NDJSON is one resource per line, with no commas between lines:

```r
data <- data.frame(id = c("o1", "o2"), patient = c("p1", "p2"), value = c("98.00", "131.0"))
mapping <- fhir_mapping("Observation", c(
  id = "id", "subject.reference" = "patient", "valueQuantity.value" = "value"
), constants = list(status = "final", "code.text" = "Glucose"),
references = c("subject.reference" = "Patient"))
path <- tempfile(fileext = ".ndjson")
fhir_write(fhir_from_table(data, mapping), path)
writeLines(readLines(path))
#> {"resourceType":"Observation","id":"o1","subject":{"reference":"Patient/p1"},"valueQuantity":{"value":98.00},"status":"final","code":{"text":"Glucose"}}
#> {"resourceType":"Observation","id":"o2","subject":{"reference":"Patient/p2"},"valueQuantity":{"value":131.0},"status":"final","code":{"text":"Glucose"}}
```

Look at `98.00`: the value came in as text and keeps its two decimals. A saved
view looks like this:

```r
cat(view_json(view_create("Observation", c(value = "value.ofType(Quantity).value"))))
#> {
#>   "resourceType": "ViewDefinition",
#>   "status": "active",
#>   "resource": "Observation",
#>   "select": [
#>     {
#>       "column": [
#>         {
#>           "name": "id",
#>           "path": "getResourceKey()"
#>         },
#>         {
#>           "name": "value",
#>           "path": "value.ofType(Quantity).value"
#>         }
#>       ]
#>     }
#>   ]
#> }
```

**R types in the table.** `boolean` becomes logical; `integer`, `positiveInt` and
`unsignedInt`, integer; `decimal`, numeric; the rest stays as text. Dates stay as
ISO 8601 text. A column with `collection: true` is a list.

## Frequent errors

Each block really causes the error, with 0.6.0.9000. In earlier versions some
texts may differ.

### The most common ones

#### Wrong file path

```r
view_run("my-data.ndjson", view_template("patients"))
#> Error:
#> ! Could not find file 'my-data.ndjson'.
#> ℹ Working directory: '/tmp/RtmpAWYsxx/k370c804a8db2af'.
```

**Cause and solution:** R looks in the working directory. See `getwd()` or use the full path.

#### A column returns several values

```r
case <- system.file("extdata", "caso_clinico.ndjson", package = "fhirviews")
view_run(case, view_create("Patient", c(given = "name.given")))
#> Error:
#> ! Column given returned several values for one row.
#> ✖ `name.given` gave `["Luis","Alberto"]`.
#> ℹ Use `"collection": true` to keep all the values, or an expression that returns only
#>   one (for example with `first()`).
```

**Cause and solution:** A cell holds one value. Use `first()`, `join(' ')`, `for_each` or `collection: true`.

#### The column name is not valid

```r
view_run(case, view_create("Patient", c("birth date" = "birthDate")))
#> Error:
#> ! The ViewDefinition is not valid.
#> ✖ Column name "birth date" (select[1].column[2]) is not valid: it must start with a
#>   letter and use only letters, digits and _.
```

**Cause and solution:** Start with a letter and use letters, digits and `_`. No spaces or accents.

#### The path is misspelled (warning)

```r
view_validate(view_create("Patient", c(born = "birthDat")))
#> Warning: The ViewDefinition uses elements that do not exist in FHIR R4.
#> ! select[1].column[2].path: birthDat is not an element of <Patient> (`birthDat`).
#> ℹ Those paths return no values: check the spelling.
#> The ViewDefinition uses elements that do not exist in FHIR R4.
#> ! select[1].column[2].path: birthDat is not an element of <Patient> (`birthDat`).
#> ℹ Those paths return no values: check the spelling.
```

**Cause and solution:** It is not an error: the column would be empty. Correct the path. The warning appears once when the view is created and again when it is validated.

#### The view is not in the catalog

```r
view_template("patient")
#> Error in `view_template()`:
#> ! There is no view named "patient" in the catalog.
#> ℹ Available views: "allergies", "conditions", "encounters", "immunizations",
#>   "medications", "notifiable_conditions", "patients", and "vital_signs".
```

**Cause and solution:** Use a name from `view_catalog()`.

#### A column of the mapping is missing

```r
mapping <- fhir_mapping("Patient", c(id = "id", gender = "sex", birthDate = "born"))
fhir_from_table(data.frame(id = "p1", sex = "female"), mapping)
#> Error:
#> ! Columns required by the mapping are missing: "born".
```

**Cause and solution:** The value of each element of `fields` is the exact name of a column.

#### The code is not in the value set

```r
fhir_from_table(data.frame(id = "p1", sex = "F", born = "1990-05-01"), mapping)
#> Error:
#> ! The code or system/code pair does not belong to the required ValueSet
#>   "http://hl7.org/fhir/ValueSet/administrative-gender|4.0.1".
#> Row 1.
#> Target "gender".
```

**Cause and solution:** FHIR requires `female`, not `F`. See `fhir_mapping_codes()` and recode the column.

#### The id is repeated

```r
fhir_from_table(data.frame(
  id = c("p1", "p1"), sex = "female", born = "1990-05-01"
), mapping)
#> Error:
#> ! Each row must produce a unique, non-empty id.
#> Row 2.
#> Target "id".
```

**Cause and solution:** Each row is a resource. Group the query first and use list columns for what repeats.

#### The date is not in FHIR format

```r
fhir_from_table(data.frame(id = "p1", sex = "female", born = "30/07/2001"), mapping)
#> Error:
#> ! Invalid FHIR date or time.
#> Row 1.
#> Target "birthDate".
```

**Cause and solution:** Use `2001-07-30` or a `Date` object. If there is a time, add the time zone, such as `-05:00`.

#### The target does not exist

```r
fhir_mapping("Patient", c(id = "id", sex = "sex"))
#> Error:
#> ! The target does not exist in FHIR R4.
#> Target "sex".
```

**Cause and solution:** Targets use the JSON names of FHIR. Find them with `fhir_mapping_fields()`.

#### A required field is missing

```r
obs_mapping <- fhir_mapping("Observation", c(id = "id"), constants = list(status = "final"))
fhir_from_table(data.frame(id = "o1"), obs_mapping)
#> Error:
#> ! A required field is missing or there are incompatible choice types.
#> Row 1.
#> Target "code".
```

**Cause and solution:** `Observation` requires `code`. Add, for example, `code.text` as a constant or a column.

#### The reference already has the type

```r
ref_mapping <- fhir_mapping("Observation", c(id = "id", "subject.reference" = "person"),
  constants = list(status = "final", "code.text" = "Glucose"),
  references = c("subject.reference" = "Patient"))
fhir_from_table(data.frame(id = "o1", person = "Patient/p1"), ref_mapping)
#> Error:
#> ! The reference needs a valid FHIR key.
#> Row 1.
#> Target "subject.reference".
```

**Cause and solution:** `references` adds `Patient/`. Give only the key: `p1`.

#### The text is not in UTF-8

```r
name_mapping <- fhir_mapping("Patient", c(id = "id", "name[0].family" = "family"))
fhir_from_table(data.frame(id = "p1", family = "Mu\xf1oz"), name_mapping)
#> Error:
#> ! The text is not in UTF-8.
#> ℹ Convert the column with `iconv()` or set the encoding when connecting to the
#>   database.
#> Row 1.
#> Target "name[0].family".
```

**Cause and solution:** Convert the column: `iconv(x, "latin1", "UTF-8")`.

#### Strict mode asks for the type

```r
view_run_batches(case, view_create("Patient", c(sex = "gender")),
                 function(table, batch) NULL, strict = TRUE)
#> Error:
#> ! Could not complete block 0 in phase "schema". Column id. Declare type for this
#>   column.
```

**Cause and solution:** `view_create()` does not declare types. Write the view with `type` in every column and read it with `view_read()`.

#### DuckDB does not translate the expression

```r
view_run_duckdb(case, view_create("Patient", c(x = "name.repeat(given)")))
#> Error:
#> ! Cannot translate `name.repeat(given)` to SQL.
#> ✖ Function `repeat()` is not in the FHIRPath subset that is translated to SQL.
#> ℹ Use `view_run()`, which evaluates full FHIRPath with fhirpath.js.
```

**Cause and solution:** That engine covers a part of FHIRPath. Use `view_run()`.

#### The JSON repeats a name

```r
fhir_resources_strict('{"resourceType":"Patient","id":"a","id":"b"}')
#> Error:
#> ! Strict JSON input rejected: duplicate_member.
```

**Cause and solution:** The file is ambiguous: correct it at the source. `fhir_resources()` does not detect it.

#### The data come from two servers (warning)

```r
two <- c(
  '{"resourceType":"Observation","subject":{"reference":"https://a.example/fhir/Patient/p"}}',
  '{"resourceType":"Observation","subject":{"reference":"https://b.example/fhir/Patient/p"}}'
)
view_run(two, view_create("Observation", c(patient = "subject.getReferenceKey(Patient)")))$patient
#> Warning: There are references to 2 servers: <https://a.example/fhir> and
#> <https://b.example/fhir>.
#> ! The same id on two servers gives the same key.
#> ℹ Give the one of your data with `server`.
#> [1] "p" "p"
```

**Cause and solution:** The two `p` may be different people. Process each server separately with `server`.

#### The server does not respond

```r
fhir_connect("http://localhost:9/fhir", timeout = 2)
#> Error:
#> ! Could not connect to the FHIR server.
#> ✖ GET http://localhost:9/fhir/metadata
#> ℹ Failed to perform HTTP request. Caused by error in `curl::curl_fetch_memory()`: !
#>   Could not connect to server [localhost]: Failed to connect to localhost port 9 after
#>   0 ms: Could not connect to server
```

**Cause and solution:** Check the address, the network, the VPN or the proxy. The base URL does not include `/metadata`.

#### The resource does not exist

```r
fhir_read(con, "Patient/does-not-exist")
#> Error:
#> ! The server responded 404 Not Found.
#> ✖ GET http://localhost:8099/fhir/Patient/does-not-exist
```

**Cause and solution:** Check the type and the `id`. With 401 or 403 you lack permission; with 405 or 501 the server does not support the operation.

### Other problems

| What happens | What to do |
|---|---|
| `could not find function "fhir_upload"` | The function belongs to 0.6.0.9000 and you have 0.5.1 or 0.6.0. See the **Since** column of the [reference](#function-reference). |
| `could not find function "view_run"` | You have 0.5.1, which only has the Spanish names: `vista_ejecutar()`. |
| `7.10` becomes `7.1` | R stores numbers without trailing zeros. Bring the value as text with a `CAST` in the query. |
| There are more rows than resources | You opened a list with `for_each`, or two lists at once. Count distinct `id`s. |
| A column is all `NA` | Try the path with `view_fhirpath()`. Choice elements are written `value.ofType(Quantity)`, not `valueQuantity`. |
| The server rejects a reference | The target resource does not exist yet. Upload both in the same call to `fhir_upload()`. |
| `fhir_search()` behaves differently | The fhircrackr package exports a function with that name. Write `fhirviews::fhir_search()`. |
| DuckDB does not load the `json` extension | Without internet, set a [local cache](#working-with-duckdb). A duckdb built with `libc++` cannot load it: use `view_run()`. |

### Catching errors in a program

All of them inherit from `fhirviews_error`. The names of the classes and of their
fields are in Spanish in both languages.

| Class | When it appears |
|---|---|
| `fhirviews_error_vista` | The view is not valid or a column gives several values. |
| `fhirviews_error_mapeo` | A value does not fit the mapping. It has `fila` (row) and `campo` (field) when known. |
| `fhirviews_error_sql` | The view cannot be translated to DuckDB. |
| `fhirviews_error_conexion` | The server does not respond. |
| `fhirviews_error_http`, `fhirviews_error_http_404` | The server responded with an error. `outcome` holds the detail. |
| `fhirviews_error_version` | The resource changed since you read it. |
| `fhirviews_error_lotes`, `fhirviews_error_esquema` | A batch failed in strict mode. |
| `fhirviews_error_json_strict` | The strict reader refused the input. |
| `fhirviews_error_codificacion` | A file is not in UTF-8. |
| `fhirviews_error_componente` | The Rust component failed with `fallback = FALSE`. |

```r
bad <- data.frame(id = c("p1", "p2"), sex = c("male", "M"))
tryCatch(
  fhir_from_table(bad, fhir_mapping("Patient", c(id = "id", gender = "sex"))),
  fhirviews_error_mapeo = function(e) c(row = e$fila, field = e$campo)
)
#>      row    field
#>      "2" "gender"
```

## Frequently asked questions

**Do I need to know FHIR to start?** No. Use a view of `view_catalog()` on your
file and look at the table. Then change a column.

**Do I need a server?** No. Everything that reads files works offline. The server
is only needed for the functions that take `con`.

**Do I use the English or the Spanish names?** Whichever you prefer, if you have
0.6.0 or later. CRAN 0.5.1 only has the Spanish names.

**Will my 0.5.1 code keep working?** The Spanish names are kept in 0.6.0 and in the
development version. Read [what's new](https://github.com/f-slg/fhirviews/blob/3a61359b9fabc496bf7598023e542409aec85cf7/NEWS.md)
before you update: some views of the catalog have new columns.

**V8 or DuckDB?** Start with V8, `view_run()`. Move to DuckDB when the file is large
and you have checked on a sample that it gives the same table.

**Can I turn a view into a mapping to go back to FHIR?** No. A view loses data: it
filters, joins and chooses. The way back needs its own mapping.

**Are `fhir_validate()` and the local checks the same?** No. The package reviews the
base structure of R4. Profiles, invariants and terminology are reviewed by the
server.

**Does it work for R5?** Compatibility with R5 or R6 is not claimed.

**Can messages be in Spanish?** Yes, if R is in Spanish. To choose it:
`options(fhirviews.language = "es")`.

**Does it remove personal data?** No. fhirviews copies to the table what you ask
for. You decide which columns to include and who can see the result.

## Security, privacy and limitations

### Before using real data

- The package does not anonymise, does not encrypt files and does not control who
  reads them.
- Tables, NDJSON files and upload records may hold patient data. Keep them in a
  place with controlled access.
- Do not write tokens or secrets in the code. Use environment variables.
- `message`, in the result of `fhir_upload()`, may repeat data of the resource.
- Try first with fictitious data and on a test server.

### Bug in 0.5.1: the original data can return to the file

**It affects 0.5.1 on CRAN and the GitHub revisions from before 31 December
2026.** Those installed by this README are already fixed. With the bug, if you change resources with `rapply(how = "replace")` or
`purrr::modify()`, R shows the new value, but `fhir_write()` and `view_run()`
use the JSON read at the beginning. There is no warning. If you hide names this
way, **the real names go into the file**.

```r
library(fhirviews)
r <- fhir_resources('{"resourceType":"Patient","id":"demo-1","gender":"female"}')
changed <- rapply(r, function(x) if (x == "female") "unknown" else x,
                  classes = "character", how = "replace")
file <- tempfile(fileext = ".ndjson")

fhir_write(changed, file)                 # with the bug, "female" is written

safe <- fhir_resources(lapply(changed, identity))     # drops the original JSON
fhir_write(safe, file)
cat(readLines(file))
#> {"resourceType":"Patient","id":"demo-1","gender":"unknown"}
```

If you use 0.5.1, pass the resources through
`fhir_resources(lapply(x, identity))` after changing them, and **read the
written file** before sharing it. That step does not keep decimals such as
`72.00`. Changing a resource with `[[<-` does not have this bug. In the fixed
versions too, the R object keeps the original text as an attribute: share the file, not an `.rds`.

### Validation and privacy

`view_validate()` checks a view definition. `fhir_validate()` asks the
**server** to validate a resource with `$validate`; the scope of that validation
depends on the server's profiles and capabilities.

Since 0.5.0, the `valido` attribute distinguishes three outcomes:

| Value | Meaning |
|---|---|
| `TRUE` | The server returns a complete OperationOutcome with no errors or fatal issues, in a successful HTTP response |
| `FALSE` | The OperationOutcome contains errors or fatal issues, in a successful HTTP response |
| `NA` | The operation fails at the HTTP level, or the response does not allow validity to be determined |

```r
# Requires a connection and a server that supports $validate
result <- fhir_validate(con, list(resourceType = "Patient", gender = "female"))
if (!isTRUE(attr(result, "valid"))) {
  stop("The server did not confirm that the resource is valid.")
}
```

The HTTP status is available in `attr(result, "status")`. A positive
validation does not certify the clinical quality of the data.

By default, HTTP errors omit the server's response body, which may contain
patient information. Sensitive query values, including `_id`, are also hidden.
For controlled debugging:

```r
options(fhirviews.show_details = TRUE)  # server content in errors
options(fhirviews.show_query = TRUE) # full query values

# Back to the default behaviour
options(fhirviews.show_details = FALSE, fhirviews.show_query = FALSE)
```

Messages are in Spanish if R runs in Spanish and in English otherwise. To
choose the language without changing the one R uses:

```r
options(fhirviews.language = "en")  # or "es"
```

Structured details remain available in `error$outcome` when you catch an HTTP
error. These options do not anonymise resources, URL paths or output files:
access to and storage of clinical data are the responsibility of the
environment running the analysis. Tokens are kept in memory unless disk caching
is explicitly requested with `cache_disk = TRUE`.

### Known limitations

- **FHIR R4 and JSON.** The bundled model is R4; compatibility with R5 or with
  XML resources is not claimed.
- **FHIRPath.** Evaluation happens in V8. Remote resolution with `resolve()` is
  disabled; terminology lookups are done with the `tx_*` functions before the
  view runs.
- **Precision and dates.** Evaluation and JSON/NDJSON output preserve decimal
  literals from the original source. Ordinary R numeric columns do not retain
  their scale; editing resources with `[[<-` discards their original JSON source (see the [bug in 0.5.1](#bug-in-051-the-original-data-can-return-to-the-file)). Dates
  stay as ISO 8601 text to allow partial values such as `2025` or `2025-03`.
- **Memory and schema.** `view_run()` collects the result in memory;
  block-wise processing requires your function to handle the output. Type
  conversion warnings should be reviewed before persisting data.
- **Experimental DuckDB.** The SQL translator covers a subset of FHIRPath.
  Check your views against V8 before running them at scale.
- **Server capabilities.** SMART, `$validate`, terminology and `$export` depend
  on the configuration and permissions of the connected server.

Proposals and their tracking are in
[GitHub Issues](https://github.com/f-slg/fhirviews/issues).

## Place in the family of seven packages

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

The exact combinations that were tested together are in the
[evidence](https://github.com/f-slg/fhirviews/blob/main/documentacion/EVIDENCE.md#companion-packages-and-their-boundaries).

## Status, conformance and evidence

Summary. The detail is in
**[documentacion/EVIDENCE.md](https://github.com/f-slg/fhirviews/blob/main/documentacion/EVIDENCE.md)**,
with every link, checksum and result.

| Topic | Where we are | Detail |
|---|---|---|
| Versions | 0.5.1 on CRAN since 23 December 2026. 0.6.0 prepared and not submitted; its deadline is before 14 January 2027. 0.6.0.9000 in development. | [Versions](https://github.com/f-slg/fhirviews/blob/main/documentacion/EVIDENCE.md#status-and-versions) |
| Preparation of 0.6.0 | Frozen source, tarball and checks in five configurations. It does not establish acceptance by CRAN. | [Preparation](https://github.com/f-slg/fhirviews/blob/main/documentacion/EVIDENCE.md#release-readiness-and-independent-validation) |
| R4 construction | 143 types with local tests. The official HL7 validator accepted 59 of 146 examples without errors; HAPI, 145 of 146. They are different methods. | [R4 breadth](https://github.com/f-slg/fhirviews/blob/main/documentacion/EVIDENCE.md#experimental-r4-breadth-distinguish-assembly-parsing-and-validation) |
| Performance | Historical measurements of V8, DuckDB, Rust and fhircrackr on one computer. They are not a guarantee. | [Performance](https://github.com/f-slg/fhirviews/blob/main/documentacion/EVIDENCE.md#performance) |
| External pilot | **Pending.** Nobody outside the development has closed the evaluation. | [Pilot](https://github.com/f-slg/fhirviews/blob/main/documentacion/EVIDENCE.md#pilot-and-local-documentation) |
| Remaining work | Pilot, stable release, federation between servers and R4/R6 adapters. | [Remaining work](https://github.com/f-slg/fhirviews/blob/main/documentacion/EVIDENCE.md#remaining-work-and-priorities) |

### Conformance and tests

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

You can repeat it on your computer. The V8 engine needs no connection:

```r
view_conformance()
#> SQL on FHIR test suite (FHIR/sql-on-fhir.js@6677c20, 2026-07-09)
#> fhirviews 0.6.0.9000 · fhirpath.js 5.2.2
#>
#>   experimental    11 of  11 passed
#>   shareable      133 of 133 passed
#>   total          144 of 144 passed
```

```r
view_conformance(engine = "duckdb")   # requires DuckDB and its json extension
view_conformance(download = TRUE)  # compare with the current suite on GitHub
view_conformance(report = "sof-test-results.json") # format of the public matrix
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

## Guides and reference

The source code is available in the public repository. Help and vignettes can
also be read locally, as described at the end of this section, without depending
on the website being available. Installed package guides are in English;
the external pilot kit includes equivalent English and Spanish guides.

| Guide | Content |
|---|---|
| [Getting started](https://f-slg.github.io/fhirviews/articles/fhirviews.html) | Client, resources and first views with the clinical case |
| [ViewDefinition in detail](https://f-slg.github.io/fhirviews/articles/views.html) | Columns, collections, filters, types and SQL |
| [Servers and large volumes](https://f-slg.github.io/fhirviews/articles/servers-and-volume.html) | SMART, bulk export and DuckDB |
| [From an SQL table to a FHIR server](https://github.com/f-slg/fhirviews/blob/3a61359b9fabc496bf7598023e542409aec85cf7/vignettes/sql-to-fhir.Rmd) | Vaccinations and laboratory results from a database: review, build and upload |
| [Rates by canton](https://f-slg.github.io/fhirviews/articles/tasas-pobecu.html) | Indicators with FHIR and Ecuador's population |
| [Architecture](https://f-slg.github.io/fhirviews/articles/arquitectura.html) | Engines, batch evaluation and security |
| [Function reference](https://f-slg.github.io/fhirviews/reference/) | Signatures, arguments and API examples |

Related projects:
[pobecu](https://f-slg.github.io/pobecu/) provides INEC population projections
and rate calculations; [geoecu](https://f-slg.github.io/geoecu/) provides
CONALI territorial boundaries for mapping them. The [rates by canton
article](https://f-slg.github.io/fhirviews/articles/tasas-pobecu.html) shows
the full path from FHIR data to rates and a map. [aprende-fhir](https://github.com/f-slg/aprende-fhir)
provides teaching material with a fictitious clinical case.

Help and vignettes are available in the installation:

```r
help(package = "fhirviews")
help("view_run_batches", package = "fhirviews")
browseVignettes("fhirviews")
```

## Development and tests

With the repository cloned and the test dependencies installed:

```r
testthat::test_local()            # package tests, with simulated HTTP
```

```sh
R CMD build .
R CMD check --no-manual fhirviews_*.tar.gz
```

The tests against a HAPI server, PostgreSQL and SQL Server use local containers.
Their requirements and results are in the
[evidence](https://github.com/f-slg/fhirviews/blob/main/documentacion/EVIDENCE.md#sql--fhir-validation-against-r4-profiles).

## Contributing

For usage questions, join the [Discussions](https://github.com/f-slg/fhirviews/discussions).
For bugs or proposals, open an [issue](https://github.com/f-slg/fhirviews/issues/new/choose)
with a minimal reproducible example and fictitious data. Issues and discussions
in English are welcome. See the
[contributing guide](https://github.com/f-slg/fhirviews/blob/main/.github/CONTRIBUTING.md) and the
[code of conduct](https://github.com/f-slg/fhirviews/blob/main/.github/CODE_OF_CONDUCT.md).

## Citing the package

**Author and maintainer:** Ronald Fabricio Salas Guerrero,
[ORCID 0000-0001-5077-1522](https://orcid.org/0000-0001-5077-1522).

```r
citation("fhirviews")
#> To cite package 'fhirviews' in publications use:
#>
#>   Salas Guerrero, R. F. (2026). fhirviews: HL7 FHIR Client and SQL on FHIR
#>   View Engine. R package version 0.6.0.9000.
#>   https://doi.org/10.5281/zenodo.24238725
#>
#> A BibTeX entry for LaTeX users is
#>
#>   @Manual{fhirviews,
#>     title = {fhirviews: HL7 FHIR Client and SQL on FHIR View Engine},
#>     author = {Ronald Fabricio {Salas Guerrero}},
#>     year = {2026},
#>     note = {R package version 0.6.0.9000},
#>     doi = {10.5281/zenodo.24238725},
#>     url = {https://github.com/f-slg/fhirviews},
#>   }
toBibtex(citation("fhirviews"))
#> @Manual{fhirviews,
#>   title = {fhirviews: HL7 FHIR Client and SQL on FHIR View Engine},
#>   author = {Ronald Fabricio {Salas Guerrero}},
#>   year = {2026},
#>   note = {R package version 0.6.0.9000},
#>   doi = {10.5281/zenodo.24238725},
#>   url = {https://github.com/f-slg/fhirviews},
#> }
```

| What you used | How to identify it |
|---|---|
| CRAN version | Cite the installed version, shown by `packageVersion("fhirviews")`. Version 0.5.1 has DOI [10.5281/zenodo.25581998](https://doi.org/10.5281/zenodo.25581998); each new version gets its own when it is released on GitHub. |
| GitHub version | Cite the installed version and keep the commit SHA. |
| Archived `0.5.0.9000` | [DOI 10.5281/zenodo.24238726](https://doi.org/10.5281/zenodo.24238726), for source archived from `565243e`. |
| The project and its versions | [Concept DOI 10.5281/zenodo.24238725](https://doi.org/10.5281/zenodo.24238725). Also identify the specific version for reproducibility. |

ORCID identifies the author; Zenodo preserves a citable archive. Neither is a
CRAN requirement. R's citation uses the concept DOI and states the installed
version.
Metadata is recorded in
[CITATION.cff](https://github.com/f-slg/fhirviews/blob/main/CITATION.cff) and
[.zenodo.json](https://github.com/f-slg/fhirviews/blob/main/.zenodo.json).

The [Zenodo guide](https://github.com/f-slg/fhirviews/blob/main/data-raw/zenodo/README.md)
describes authorship, archives, hashes and later versions. The
[publication receipt](https://github.com/f-slg/fhirviews/blob/main/data-raw/zenodo/publicacion-0.5.0.9000.json)
identifies the actual preserved ZIP; the supplementary GitHub R package has a
different hash and separate evidence. New changes do not modify the archive
identified by the earlier DOI.

## License

[MIT](https://github.com/f-slg/fhirviews/blob/main/LICENSE.md) license. The licenses and attributions of the bundled code and
data are detailed in [`inst/COPYRIGHTS`](https://github.com/f-slg/fhirviews/blob/main/inst/COPYRIGHTS).

fhirviews is an independent project. FHIR® and HL7® are registered trademarks of
Health Level Seven International; their use does not imply institutional
endorsement. See the [official HL7 FHIR R4 license and trademark section](https://hl7.org/fhir/R4/license.html). Written permission for product-name branding is a separate release gate; it is not established by this README, prior publication, or tests. All bundled example data are fictitious.
