# Build FHIR R4 resources from tables or SQL queries

Defines an explicit mapping from columns to FHIR targets and builds one
resource per row. Supports `Patient`, `Observation`, `Encounter`,
`Condition`, `Immunization`, `Specimen` and `DiagnosticReport`. It does
not try to invert a `ViewDefinition`, which may have lost data.

## Usage

``` r
fhir_mapping(
  resource,
  fields = character(),
  constants = list(),
  references = character()
)

fhir_from_table(data, mapping, component = NULL)

fhir_from_sql(con_db, sql, mapping, params = NULL, component = NULL)
```

## Arguments

- resource:

  FHIR type: `"Patient"`, `"Observation"`, `"Encounter"`, `"Condition"`,
  `"Immunization"`, `"Specimen"` or `"DiagnosticReport"`.

- fields:

  Character vector with FHIR targets as names and source columns as
  values.

- constants:

  Named list of fixed values, with FHIR targets as names. They are
  applied to every row.

- references:

  Named vector: target ending in `.reference` and resource type it
  points to. Converts the source key into a relative reference, for
  example `Patient/p1`. A reference needs `reference`, `identifier` or
  `display`; `type` alone does not identify a target.

- data:

  A `data.frame`; each row represents one resource.

- mapping:

  Mapping created with `fhir_mapping()`.

- component:

  Optional component created with
  [`fhir_rust_component()`](https://f-slg.github.io/fhirviews/reference/fhir_rust_component.md).
  `NULL` keeps the structural validation in R. Type conversion,
  construction and serialization are the same in both cases.

- con_db:

  Open DBI connection (DuckDB, PostgreSQL, SQLite, SQL Server, etc.,
  through its DBI driver).

- sql:

  Query that gives one row per resource. The query runs as it is
  received; using parameters for values is recommended.

- params:

  Optional list of parameters bound by the DBI driver, without
  interpolating them in the SQL.

## Value

`fhir_mapping()` returns a mapping (class `fhir_mapa`). The other
functions return
[`fhir_resources()`](https://f-slg.github.io/fhirviews/reference/fhir_resources.md),
without sending resources to a FHIR server or creating tables. The SQL
query runs as it is received. `fhir_from_sql()` brings the full result
to memory. Use
[`fhir_write()`](https://f-slg.github.io/fhirviews/reference/fhir_write.md)
to save JSON or NDJSON keeping the decimals.

## Details

Targets use the JSON names of FHIR, dots and zero-based indices:
`name[0].family`, `code.coding[0].code`, `valueQuantity.value`. A target
ending in `[]`, such as `name[0].given[]`, takes a list column of
primitive values. A collection of references such as
`result[].reference` is also supported: each key of the list produces
one reference. That collection cannot share targets with other fields or
indices of the same array. Other repeated objects use explicit indices;
neither FHIRPath nor R code is evaluated in the mapping.

`NA`, `NULL`, empty strings and empty lists are dropped. Indices without
content are compacted; empty objects and `null` are never written. Each
row must give a non-empty and unique `id`. To group rows of the same
resource, first prepare one row per resource in SQL or in R, with list
columns for the collections.

Types and cardinalities are checked with base metadata of FHIR R4 4.0.1:
required fields, choice elements, dates, identifiers, primitive types,
reference targets and required bindings that can be enumerated with the
included R4 terminology. For `Coding` and `CodeableConcept` the
`system`/`code` pair is checked. `code` values only allow single inner
spaces; `uri`, `url` and `canonical` do not allow spaces or other
separators. These lexical checks do not verify that a URL exists. The
restriction of `SimpleQuantity` is kept: it does not allow `comparator`,
for example in `Immunization.doseQuantity`. A general `Quantity` may
allow it. The status, the vaccine, the patient and a variant of
`occurrence[x]` are required in `Immunization`; if `protocolApplied` is
built, each entry requires a variant of `doseNumber[x]`. This does not
replace the validation of invariants, terminologies and profiles with
[`fhir_validate()`](https://f-slg.github.io/fhirviews/reference/fhir_validate.md).
Codes, units and statuses are never made up. In base R4,
`Specimen.status` and `Specimen.subject` are optional; the subject may
also be an environmental source. `DiagnosticReport` requires `status`
and `code`, supports multiple `result` references to `Observation` and
`specimen` references to `Specimen`, and requires `link` in each
`media`.

Decimal targets accept numbers or JSON numeric text. Text keeps the
scale (`"1.00"` is written as the JSON number `1.00`). To keep a
`DECIMAL(p,s)` of SQL, extract it as text in the query; once it is
converted to an R number its zeros cannot be recovered. `Date` is
accepted as `date` or `dateTime`, keeping the date precision;
`POSIXct`/`POSIXlt` are converted to UTC. Identifiers also accept safe
integers, converted to text; for BIGINT use a CAST to text in SQL. Other
text targets do not accept implicit conversions.

## Examples

``` r
mapping <- fhir_mapping("Patient", c(
  id = "patient_id", gender = "sex",
  "name[0].family" = "family", "name[0].given[0]" = "given"))
data <- data.frame(patient_id = "p1", sex = "female",
                   family = "Paredes", given = "Ana")
resources <- fhir_from_table(data, mapping)
view_fhirpath(resources, "name.given")
#> [1] "Ana"
```
