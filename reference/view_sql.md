# Translate a ViewDefinition to DuckDB SQL (experimental)

**Experimental**, like
[`view_run_duckdb()`](https://f-slg.github.io/fhirviews/reference/view_run_duckdb.md).
Translates a `ViewDefinition` to a [DuckDB](https://duckdb.org/) SQL
query that reads the FHIR resources as JSON and returns the table of the
view. It is the engine used by
[`view_run_duckdb()`](https://f-slg.github.io/fhirviews/reference/view_run_duckdb.md);
this function only builds the text, to review it or run it in another
tool (for example the DuckDB command line).

## Usage

``` r
view_sql(view, from = "resources")
```

## Arguments

- view:

  A `ViewDefinition` in any form accepted by
  [`view_read()`](https://f-slg.github.io/fhirviews/reference/view_read.md).

- from:

  Source of the resources: paths of NDJSON (also gzip compressed) or
  Parquet files, or the name of a DuckDB table or view with a `json`
  column (one FHIR resource per row).

## Value

The text of the query (class `fhir_sql`).

## Details

The translator covers the full structure of a `ViewDefinition` (nested
`select`, `column`, `forEach`, `forEachOrNull`, `repeat`, `unionAll`,
`where`, `constant` and `%rowIndex`) and a large part of FHIRPath:
navigation (choice elements such as `value` or `effective` look for
their variants `valueQuantity`, `valueString`...), indices (`name[0]`),
`where()`, `select()`, [`exists()`](https://rdrr.io/r/base/exists.html),
`empty()`, [`all()`](https://rdrr.io/r/base/all.html), `allTrue()` and
similar, `count()`, `first()`, `last()`,
[`tail()`](https://rdrr.io/r/utils/head.html), `skip()`, `take()`,
[`single()`](https://rdrr.io/r/base/double.html), `distinct()`,
`isDistinct()`, [`union()`](https://rdrr.io/r/base/sets.html)/`|`,
`combine()`, [`intersect()`](https://rdrr.io/r/base/sets.html),
`exclude()`, `subsetOf()`, `supersetOf()`, `in`, `contains`, `not()`,
`iif()`, [`trace()`](https://rdrr.io/r/base/trace.html), `is`, `as`,
`ofType()`, `extension(url)`, `getResourceKey()`, `getReferenceKey()`,
string functions (`join()`,
[`startsWith()`](https://rdrr.io/r/base/startsWith.html),
[`endsWith()`](https://rdrr.io/r/base/startsWith.html), `contains()`,
`indexOf()`, [`substring()`](https://rdrr.io/r/base/substr.html),
`upper()`, `lower()`, `trim()`,
[`length()`](https://rdrr.io/r/base/length.html),
[`replace()`](https://rdrr.io/r/base/replace.html), `matches()`,
`replaceMatches()`, [`split()`](https://rdrr.io/r/base/split.html),
`toChars()`), conversions
([`toString()`](https://rdrr.io/r/base/toString.html), `toInteger()`,
`toDecimal()`, `toBoolean()` and their `convertsTo...()`), arithmetic,
[`abs()`](https://rdrr.io/r/base/MathFun.html),
[`ceiling()`](https://rdrr.io/r/base/Round.html),
[`floor()`](https://rdrr.io/r/base/Round.html),
[`round()`](https://rdrr.io/r/base/Round.html),
[`truncate()`](https://rdrr.io/r/base/seek.html),
[`sqrt()`](https://rdrr.io/r/base/MathFun.html), exact
[`power()`](https://rdrr.io/r/stats/power.html), comparisons of dates
and times with their precision, and `lowBoundary()`/`highBoundary()` of
dates, times and decimals. Decimal boundaries keep the JSON literal.
They support unsigned numeric literals or paths from the resource with
explicit indices (for example
`component[0].value.ofType(Quantity).value.lowBoundary()`), scales from
-18 to 8 and values that fit in `DECIMAL(38,18)`. The scale is not
inferred after operations, filters or iterations; those expressions are
rejected. The optional precision argument is not supported in SQL. With
Parquet files or tables that were normalized before, the available
precision is that of their current JSON.

The translation reproduces the result of `fhirpath.js`
([`view_run()`](https://f-slg.github.io/fhirviews/reference/view_run.md)).
If an expression uses something that cannot be translated with
certainty, an error of class `fhirviews_error_sql` suggests using
[`view_run()`](https://f-slg.github.io/fhirviews/reference/view_run.md).
What can only be decided with the data (for example, comparing a date
without time with a date and time, which depends on the time zone of the
computer, or text with characters that DuckDB and JavaScript convert to
upper case differently) gives an error when the query runs, never a
different result.

`repeat` elements are translated up to a fixed depth (12 levels by
default; the option `fhirviews.sql_depth` changes it); if the data have
more levels, the query gives an error instead of dropping rows.

Column types come from the `type` of each column, from the type of the
expression or, otherwise, from the FHIR R4 model. Columns whose type
cannot be inferred are left as `JSON`;
[`view_run_duckdb()`](https://f-slg.github.io/fhirviews/reference/view_run_duckdb.md)
converts them later according to their values.

## See also

[`view_run_duckdb()`](https://f-slg.github.io/fhirviews/reference/view_run_duckdb.md)
to run it.

## Examples

``` r
view <- view_create("Patient", c(sex = "gender",
                                 family = "name.first().family"))
view_sql(view, "patients.ndjson")
#> SELECT f."id" AS "id", f."sex" AS "sex", f."family" AS "family"
#> FROM (
#>   SELECT unnest([{'id': json_extract_string(r, '$.id'), 'sex': json_extract_string(list_extract(list_transform([flatten(list_transform([json_extract(r, '$."gender"')], lambda z1: CASE WHEN z1 IS NULL OR CAST(z1 AS VARCHAR) = 'null' THEN []::JSON[] WHEN starts_with(CAST(z1 AS VARCHAR), '[') THEN list_filter(CAST(z1 AS JSON[]), lambda z2: z2 IS NOT NULL AND CAST(z2 AS VARCHAR) <> 'null') ELSE [z1] END))], lambda z3: CASE WHEN len(z3) > 1 THEN error('Column sex returned several values for one row; use collection: true or first()') ELSE z3[1] END), 1), '$'), 'family': json_extract_string(list_extract(list_transform([flatten(list_transform([json_extract(list_extract(flatten(list_transform([json_extract(r, '$."name"')], lambda z4: CASE WHEN z4 IS NULL OR CAST(z4 AS VARCHAR) = 'null' THEN []::JSON[] WHEN starts_with(CAST(z4 AS VARCHAR), '[') THEN list_filter(CAST(z4 AS JSON[]), lambda z5: z5 IS NOT NULL AND CAST(z5 AS VARCHAR) <> 'null') ELSE [z4] END)), 1), '$."family"')], lambda z6: CASE WHEN z6 IS NULL OR CAST(z6 AS VARCHAR) = 'null' THEN []::JSON[] WHEN starts_with(CAST(z6 AS VARCHAR), '[') THEN list_filter(CAST(z6 AS JSON[]), lambda z7: z7 IS NOT NULL AND CAST(z7 AS VARCHAR) <> 'null') ELSE [z6] END))], lambda z8: CASE WHEN len(z8) > 1 THEN error('Column family returned several values for one row; use collection: true or first()') ELSE z8[1] END), 1), '$')}]) AS f
#>   FROM (SELECT json AS r FROM read_json_objects(['patients.ndjson'], format = 'newline_delimited'))
#>   WHERE json_extract_string(r, '$.resourceType') = 'Patient'
#> )
```
