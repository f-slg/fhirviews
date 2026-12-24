# Get a view of the catalog

Returns one of the `ViewDefinition` of
[`view_catalog()`](https://f-slg.github.io/fhirviews/reference/view_catalog.md)
ready for
[`view_run()`](https://f-slg.github.io/fhirviews/reference/view_run.md),
[`view_run_duckdb()`](https://f-slg.github.io/fhirviews/reference/view_run_duckdb.md),
[`view_duckdb()`](https://f-slg.github.io/fhirviews/reference/view_duckdb.md)
or
[`view_sql()`](https://f-slg.github.io/fhirviews/reference/view_sql.md).
It is also a starting point for your own view:
[`view_json()`](https://f-slg.github.io/fhirviews/reference/view_json.md)
shows its JSON to copy and modify it.

## Usage

``` r
view_template(name, constants = NULL)
```

## Arguments

- name:

  Name of the view, one of those in the `name` column of
  [`view_catalog()`](https://f-slg.github.io/fhirviews/reference/view_catalog.md).

- constants:

  Optional named list to change the value of constants of the view, for
  example `list(codes = "A90,A91,A92")`. Only constants that the view
  already has can be changed.

## Value

A list of class `fhir_vista` (see
[`view_read()`](https://f-slg.github.io/fhirviews/reference/view_read.md)).

## Details

Some views have constants that can be changed with `constants`. For
example, `notifiable_conditions` filters the conditions with the
constant `codes`, a list of ICD-10 categories (three characters)
separated by commas, and `conditions` uses the constants `icd10_system`
and `snomed_system` with the URI of each code system.

## See also

[`view_catalog()`](https://f-slg.github.io/fhirviews/reference/view_catalog.md)
for the list of views.

## Examples

``` r
case <- system.file("extdata", "caso_clinico.ndjson", package = "fhirviews")
head(view_run(case, view_template("vital_signs")))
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

allergies <- system.file("extdata", "alergias_r4.ndjson", package = "fhirviews")
view_run(allergies, view_template("allergies"))[, c("id", "patient", "reaction")]
#>   id patient                 reaction
#> 1 a1      p1 Manifestación ficticia 1
#> 2 a1      p1 Manifestación ficticia 2
#> 3 a1      p1 Manifestación ficticia 3
#> 4 a2      p2                     <NA>
#> 5 a3      p3                     <NA>

# Only the cases of dengue haemorrhagic fever (A91)
dengue <- system.file("extdata", "dengue_2025.ndjson.gz", package = "fhirviews")
notifiable <- view_template("notifiable_conditions",
                            constants = list(codes = "A91"))
head(view_run(dengue, notifiable))
#>          id   patient icd10 category  description onset_date recorded_date
#> 1 den-c0010 den-p0010   A91      A91 Dengue grave 2025-04-05    2025-04-08
#> 2 den-c0019 den-p0019   A91      A91 Dengue grave 2025-03-17    2025-03-19
#> 3 den-c0023 den-p0023   A91      A91 Dengue grave 2025-07-23    2025-07-25
#> 4 den-c0038 den-p0038   A91      A91 Dengue grave 2025-07-29    2025-08-01
#> 5 den-c0039 den-p0039   A91      A91 Dengue grave 2025-02-23    2025-02-25
#> 6 den-c0060 den-p0060   A91      A91 Dengue grave 2025-02-16    2025-02-19
#>   verification_status
#> 1           confirmed
#> 2           confirmed
#> 3           confirmed
#> 4           confirmed
#> 5           confirmed
#> 6           confirmed
```
