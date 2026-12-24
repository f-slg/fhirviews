# fhirviews <img src="man/figures/logo.png" align="right" height="120" alt="fhirviews logo" />

**From FHIR resources to reproducible tables in R, and from SQL to FHIR through explicit mappings.**

[Español](README.md) · **English**

<!-- badges: start -->
[![CRAN](https://www.r-pkg.org/badges/version/fhirviews)](https://CRAN.R-project.org/package=fhirviews)
[![R-CMD-check](https://github.com/f-slg/fhirviews/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/f-slg/fhirviews/actions/workflows/R-CMD-check.yaml)
[![Documentation](https://github.com/f-slg/fhirviews/actions/workflows/pkgdown.yaml/badge.svg)](https://f-slg.github.io/fhirviews/)
[![SQL on FHIR: 144/144](https://img.shields.io/badge/SQL%20on%20FHIR-144%2F144-2a78d6.svg)](https://f-slg.github.io/fhirviews/articles/en-conformance-performance.html)
[![FHIR R4](https://img.shields.io/badge/FHIR-R4-0F2233.svg)](https://hl7.org/fhir/R4/)
[![MIT license](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE.md)
[![DOI](https://zenodo.org/badge/DOI/10.5281/zenodo.24238725.svg)](https://doi.org/10.5281/zenodo.24238725)
<!-- badges: end -->

> **About the language.** Function names, arguments, messages, the reference and
> the vignettes are in Spanish. See the [glossary](#glossary-of-function-names).
> The guides marked *English* below are translated.

**fhirviews** queries **HL7 FHIR R4** servers and turns their resources into
`data.frame`s using **SQL on FHIR** and **FHIRPath**. Define a view once, save it
as a `ViewDefinition` and reuse it on files, server responses or bulk exports.

It also builds FHIR resources from a table or a SQL query, with an explicit
mapping and without losing decimals. It is designed for clinical analysis,
research, epidemiological surveillance and teaching. It needs neither Java nor
Spark.

[Documentation](https://f-slg.github.io/fhirviews/) ·
[Reference](https://f-slg.github.io/fhirviews/reference/) ·
[What's new](https://f-slg.github.io/fhirviews/news/) ·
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
    subgraph CONSTRUCTION["Tables → FHIR R4"]
        direction LR
        ROWS["Rows<br/>R or DBI SQL"] --> MAP["Explicit<br/>mapping"]
        MAP --> BUILD["Type conversion and<br/>construction in R"]
        BUILD --> CHECK["Structural checks<br/>R or optional Rust component"]
        CHECK --> R4["Resources<br/>FHIR R4"]
        R4 --> OUT["JSON / NDJSON"]
        R4 --> PROFILE["Server profile<br/>validation"]
    end
```

## Installation

The client and the V8 engine require **R ≥ 4.1.0**. Install the released
version from CRAN:

```r
install.packages("fhirviews")
```

To try the development version, install from GitHub:

```r
install.packages("pak")  # once
pak::pak("f-slg/fhirviews")
```

The main branch keeps receiving changes. To reproduce an analysis, install a
specific commit and keep `sessionInfo()` together with the view and the data:

```r
pak::pak("f-slg/fhirviews@<commit-SHA>")
```

FHIRPath is evaluated with [fhirpath.js](https://github.com/HL7/fhirpath.js),
bundled with the package, through [V8](https://cran.r-project.org/package=V8).
On systems with binaries available, installing V8 needs no extra steps. If you
build from source, see its
[installation instructions](https://github.com/jeroen/V8#installation).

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

## Quick start: from FHIR to a table

This example uses **fictitious data bundled with the package**. Once installed,
it works offline and needs no optional dependencies.

```r
library(fhirviews)

archivo <- system.file("extdata", "caso_clinico.ndjson", package = "fhirviews")

signos <- vista_crear(
  "Observation",
  c(fecha  = "effective.ofType(dateTime)",
    medida = "code.text",
    valor  = "value.ofType(Quantity).value",
    unidad = "value.ofType(Quantity).unit"),
  where = "value.ofType(Quantity).exists()"
)

tabla <- vista_ejecutar(archivo, signos)
tabla[, c("id", "medida", "valor", "unidad")]
#>          id                  medida  valor            unidad
#> 1  obs-temp    Temperatura corporal  38.40                °C
#> 2    obs-fr Frecuencia respiratoria  20.00 respiraciones/min
#> 3    obs-fc     Frecuencia cardíaca 102.00       latidos/min
#> 4 obs-tumor        Tamaño del tumor   3.50                cm
#> 5   obs-bsa     Superficie corporal   1.77                m2
```

The view selects `Observation`, keeps those with a `valueQuantity` and extracts
four columns (date, measure, value and unit). `vista_crear()` adds the resource
key in `id`. You can also start from a view in the catalogue:

```r
tabla_catalogo <- vista_ejecutar(archivo, vista_plantilla("signos_vitales"))
head(tabla_catalogo)

# Save the definition as JSON to version or share it
json_vista <- vista_json(signos)
writeLines(json_vista, "signos-vitales.json")
vista_reutilizable <- vista_leer("signos-vitales.json")
```

## From a SQL query to FHIR

```r
db <- DBI::dbConnect(RSQLite::SQLite(), ":memory:")
DBI::dbWriteTable(db, "resultados", data.frame(
  id = c("o1", "o2"), paciente = c("p1", "p2"), valor = c("98.00", "131.0")))

mapa <- fhir_mapa("Observation",
  c(id = "id", "subject.reference" = "paciente", "valueQuantity.value" = "valor"),
  constantes = list(status = "final", "code.text" = "Glucose"),
  referencias = c("subject.reference" = "Patient"))

observaciones <- fhir_desde_sql(db, "SELECT * FROM resultados ORDER BY id", mapa)
fhir_escribir(observaciones, "observaciones.ndjson")  # keeps 98.00
DBI::dbDisconnect(db)
```

It supports Patient, Observation, Encounter, Condition, Immunization, Specimen
and DiagnosticReport. The rules and an example per resource are in
[From SQL to FHIR R4](https://f-slg.github.io/fhirviews/articles/en-sql-to-fhir.html).

## What you can do

| Need | Tools |
|---|---|
| Turn JSON, Bundles or R resources into tables | `vista_crear()`, `vista_ejecutar()` |
| Query FHIR with automatic paging | `fhir_conectar()`, `fhir_buscar()`, `fhir_leer()` |
| Access protected servers | `fhir_auth_cliente()`, `fhir_auth_backend()`, `fhir_auth_interactiva()` |
| Download a population with Bulk Data | `fhir_exportar()`, `fhir_exportar_estado()` |
| Read NDJSON and gzip without holding the whole output in memory | `vista_ejecutar_lotes()` |
| Run a SQL-translatable view on NDJSON or Parquet | `vista_ejecutar_duckdb()` — experimental |
| Query several tables with SQL | `vista_duckdb()` — views evaluated with V8 and stored in one transaction |
| Build seven R4 resource types from SQL queries or tables | `fhir_mapa()`, `fhir_desde_tabla()`, `fhir_desde_sql()`, `fhir_desde_sql_lotes()` |
| Select the optional external Rust structural validator | `fhir_componente_rust()` and the `componente` argument |
| Save resources preserving original JSON decimals | `fhir_escribir()` — JSON or NDJSON |
| Start from public health views | `vista_catalogo()`, `vista_plantilla()` |
| Define cohorts with the codes of a ValueSet | `tx_expandir()`, `vista_con_valueset()` |
| Write and validate resources without overwriting changes or duplicating | `fhir_crear()`, `fhir_actualizar()`, `fhir_borrar()`, `fhir_validar()` |

A `ViewDefinition` describes the columns, filters and collections to extract,
using FHIRPath expressions. Keeping that definition next to the analysis makes
the transformation decisions explicit and easier to review.

## Glossary of function names

| Spanish | English | Examples |
|---|---|---|
| `vista` | view (`ViewDefinition`) | `vista_crear()` create, `vista_ejecutar()` run, `vista_leer()` read, `vista_validar()` validate |
| `lotes` | blocks / batches | `vista_ejecutar_lotes()` run a view block by block, `fhir_desde_sql_lotes()` build resources block by block |
| `catalogo`, `plantilla` | catalogue, template | `vista_catalogo()`, `vista_plantilla()` |
| `conformidad` | conformance | `vista_conformidad()` runs the official test suite |
| `conectar`, `buscar`, `leer` | connect, search, read | `fhir_conectar()`, `fhir_buscar()`, `fhir_leer()` |
| `crear`, `actualizar`, `borrar` | create, update, delete | `fhir_crear()`, `fhir_actualizar()`, `fhir_borrar()` |
| `exportar`, `estado` | export, status | `fhir_exportar()`, `fhir_exportar_estado()` |
| `autenticacion` | authentication | `fhir_auth_backend()`, `fhir_auth_cliente()`, `fhir_auth_interactiva()` |
| `expandir`, `validar_codigo` | expand, validate code | `tx_expandir()`, `tx_validar_codigo()` |
| `recursos`, `tabla` | resources, table | `fhir_recursos()`, `fhir_tabla()` |
| `mapa`, `desde_sql`, `desde_tabla`, `escribir` | mapping, from SQL, from table, write | `fhir_mapa()`, `fhir_desde_sql()`, `fhir_desde_tabla()`, `fhir_escribir()` |
| `procesar`, `bloque`, `tamano_lote` | process, block, block size | arguments of `vista_ejecutar_lotes()` |
| `diferido`, `estricto` | lazy, strict | arguments of `vista_ejecutar_duckdb()` and `vista_ejecutar_lotes()` |

## Scope and limitations

- **FHIR R4 in JSON only.** Compatibility with R5 or XML is not claimed.
- **DuckDB is experimental.** It translates part of FHIRPath: check your views
  against the V8 engine before running them at scale. It does not work when
  `duckdb` was built with `libc++` on Linux, which blocks extensions.
- **R numeric columns do not keep decimal scale.** The original JSON does, as
  long as you do not modify the resources.
- **SMART, `$validate`, terminology and `$export`** depend on the server.
- **Local validation is structural.** Profiles and external terminology are
  checked on a server with `fhir_validar()`.

Version 0.5.1 has been on [CRAN](https://CRAN.R-project.org/package=fhirviews) since 23 December 2026. The
[status of each version](https://f-slg.github.io/fhirviews/articles/en-status-pilot.html) and the remaining work are in
the documentation.

## Guides

| Guide | Content |
|---|---|
| [Views, FHIR servers and DuckDB](https://f-slg.github.io/fhirviews/articles/en-views-servers-duckdb.html) — *English* | Semantics, authentication, blocks, catalogue and privacy |
| [From SQL to FHIR R4](https://f-slg.github.io/fhirviews/articles/en-sql-to-fhir.html) — *English* | Mapping, decimals, seven resources and the optional Rust validator |
| [Conformance, tests and performance](https://f-slg.github.io/fhirviews/articles/en-conformance-performance.html) — *English* | Official test suite, real servers and measurements |
| [Status, scope and pilot](https://f-slg.github.io/fhirviews/articles/en-status-pilot.html) — *English* | Versions, limitations, remaining work and pilot protocol |
| [Getting started](https://f-slg.github.io/fhirviews/articles/fhirviews.html) | Client, resources and first views with a clinical case |
| [ViewDefinition in detail](https://f-slg.github.io/fhirviews/articles/vistas.html) | Columns, collections, filters, types and SQL |
| [Servers and large volumes](https://f-slg.github.io/fhirviews/articles/servidores-y-volumen.html) | SMART, bulk export and DuckDB step by step |
| [Rates by canton](https://f-slg.github.io/fhirviews/articles/tasas-pobecu.html) | From FHIR data to rates and a map of Ecuador |
| [Architecture](https://f-slg.github.io/fhirviews/articles/arquitectura.html) | Engines, batch evaluation and security |

Related projects: [pobecu](https://f-slg.github.io/pobecu/) (population of
Ecuador and rates), [geoecu](https://f-slg.github.io/geoecu/) (territorial
boundaries) and [aprende-fhir](https://github.com/f-slg/aprende-fhir) (teaching
material with a fictitious case).

## Citing the package

Author and maintainer: Ronald Fabricio Salas Guerrero,
[ORCID 0000-0001-5077-1522](https://orcid.org/0000-0001-5077-1522).
Use `citation("fhirviews")` and state the installed version.
[DOI 10.5281/zenodo.24238725](https://doi.org/10.5281/zenodo.24238725) identifies
the project; the DOI of each archive is in
[Citing the package](https://f-slg.github.io/fhirviews/articles/en-status-pilot.html#citing-the-package).

## Contributing

For usage questions, join the [Discussions](https://github.com/f-slg/fhirviews/discussions).
For bugs or proposals, open an [issue](https://github.com/f-slg/fhirviews/issues/new/choose)
with a minimal reproducible example and fictitious data. Issues and discussions
in English are welcome. See the
[contributing guide](.github/CONTRIBUTING.md) and the
[code of conduct](.github/CODE_OF_CONDUCT.md).

## License

[MIT](LICENSE.md) license. The licenses and attributions of the bundled code and
data are detailed in [`inst/COPYRIGHTS`](https://github.com/f-slg/fhirviews/blob/main/inst/COPYRIGHTS).

fhirviews is an independent project. FHIR® and HL7® are registered trademarks of
Health Level Seven International; their use does not imply institutional
endorsement. All bundled example data are fictitious.
