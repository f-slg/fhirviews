# Store views in DuckDB

Runs one or more `ViewDefinition` with
[`view_run()`](https://f-slg.github.io/fhirviews/reference/view_run.md)
and stores each result as a table in a [DuckDB](https://duckdb.org/)
database, to query and join them with SQL. It is the original idea of
SQL on FHIR: tabular views of FHIR resources ready for any SQL engine.

## Usage

``` r
view_duckdb(resources, views, con_db = NULL, overwrite = TRUE)
```

## Arguments

- resources:

  FHIR resources in any form accepted by
  [`fhir_resources()`](https://f-slg.github.io/fhirviews/reference/fhir_resources.md).

- views:

  A `ViewDefinition` (in any form accepted by
  [`view_read()`](https://f-slg.github.io/fhirviews/reference/view_read.md))
  or a list of them. Tables are named after each element of the list or,
  if it has no name, after the `name` element of the view.

- con_db:

  DBI connection where the tables are stored. If `NULL` (default), an
  in-memory DuckDB database is created.

- overwrite:

  If `TRUE` (default), replaces the tables that already exist; if
  `FALSE`, appends the rows.

## Value

The DBI connection, invisibly, to query it with
[`DBI::dbGetQuery()`](https://dbi.r-dbi.org/reference/dbGetQuery.html).
Close it with `DBI::dbDisconnect(con_db)` when you finish.

## Details

Columns with `collection: true` are stored as DuckDB lists (for example
`VARCHAR[]`), which can be queried with `unnest()` or `len()`. Complex
elements (FHIR objects) are stored as JSON text. Dates are kept as ISO
8601 text; to convert them, use `CAST(column AS DATE)` in the query when
they are full dates.

Requires the 'DBI' and 'duckdb' packages. It also works with another DBI
connection (SQLite, PostgreSQL...) as long as it supports the column
types.

All the views are stored in one transaction: if any of them fails, the
writes of this call are rolled back.

If `con_db` is a database in a file, note that a file created with
DuckDB 2.0 or later cannot be opened with earlier versions of DuckDB. To
share results with teams that use DuckDB 1.x, export the tables to
Parquet.

## Examples

``` r
patients <- list(
  list(resourceType = "Patient", id = "p1", gender = "female",
       birthDate = "1985-03-12",
       name = list(list(family = "Paredes Cevallos",
                        given = list("Ana", "Luc\u00eda")))),
  list(resourceType = "Patient", id = "p2", gender = "male",
       birthDate = "2001-11-30",
       name = list(list(family = "Salazar Moreno", given = list("Jorge"))))
)
observations <- list(
  list(resourceType = "Observation", id = "o1", status = "final",
       code = list(text = "Glucose"), subject = list(reference = "Patient/p1"),
       valueQuantity = list(value = 98, unit = "mg/dL")),
  list(resourceType = "Observation", id = "o2", status = "final",
       code = list(text = "Glucose"), subject = list(reference = "Patient/p2"),
       valueQuantity = list(value = 131, unit = "mg/dL"))
)

db <- view_duckdb(
  c(fhir_resources(patients), observations),
  list(
    patient = view_create("Patient", c(sex = "gender",
                                       given = "name.given.join(' ')")),
    glucose = view_create("Observation", c(
      patient = "subject.getReferenceKey(Patient)",
      value = "value.ofType(Quantity).value"))
  )
)
DBI::dbGetQuery(db, "
  SELECT p.given, p.sex, g.value
  FROM glucose g JOIN patient p ON g.patient = p.id
  ORDER BY g.value DESC")
#>       given    sex value
#> 1     Jorge   male   131
#> 2 Ana Lucía female    98
DBI::dbDisconnect(db)
```
