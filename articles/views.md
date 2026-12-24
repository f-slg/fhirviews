# ViewDefinition in detail

A `ViewDefinition` describes, in a portable way, how to go from FHIR
resources (JSON trees) to a table. It is the core of the [SQL on
FHIR](https://sql-on-fhir.org/) specification: the same view works in
fhirviews, Pathling, Aidbox or any other implementation. This vignette
goes through all its elements with the clinical case of the
[aprende-fhir](https://github.com/f-slg/aprende-fhir) workshop, whose
texts are in Spanish.

``` r

library(fhirviews)
case <- fhir_resources(system.file("extdata", "caso_clinico.ndjson",
                                   package = "fhirviews"))
```

In R it is convenient to write the JSON between `r"-(` and `)-"` (raw
strings): the double quotes of JSON and the single quotes of FHIRPath
then need no escaping.

## Structure

``` json
{
  "resourceType": "ViewDefinition",
  "name": "...",          // name of the table
  "resource": "Patient",  // resource type
  "constant": [...],      // constants (%name)
  "select": [...],        // columns and nesting
  "where": [...]          // filters
}
```

Each element of `select` can have:

| Element | What it does |
|----|----|
| `column` | columns: `name`, `path` (FHIRPath), `type`, `collection` |
| `select` | nested selections, whose rows are combined with those of the parent |
| `forEach` | one row per element of the expression |
| `forEachOrNull` | the same, but with a row of `NA` if there are no elements |
| `repeat` | goes through a recursive structure at any depth |
| `unionAll` | joins the rows of several selections with the same columns |

## Columns, types and collections

`type` sets the type of the column in R. If an expression can return
several values, choose one (`first()`) or declare `"collection": true`,
which gives a list column:

``` r

view_run(case, r"-({
  "resource": "Patient",
  "select": [{"column": [
    {"name": "id", "path": "getResourceKey()"},
    {"name": "given", "path": "name.where(use = 'official').given", "collection": true},
    {"name": "active", "path": "active", "type": "boolean"},
    {"name": "birth_date", "path": "birthDate", "type": "date"}
  ]}]
})-")
#>        id         given active birth_date
#> 1 patient Luis, Alberto   TRUE 1979-03-12
```

Without `collection`, an expression with several values gives an error
that explains what to do:

``` r

view_run(case, view_create("Patient", c(given = "name.given")))
#> Error:
#> ! Column given returned several values for one row.
#> ✖ `name.given` gave `["Luis","Alberto"]`.
#> ℹ Use `"collection": true` to keep all the values, or an expression that
#>   returns only one (for example with `first()`).
```

## forEach, forEachOrNull and `%rowIndex`

`forEach` gives one row per element; `%rowIndex` gives its position
(from 0). These are the encounters of the case and who took part in each
one:

``` r

view_run(case, r"-({
  "resource": "Encounter",
  "select": [
    {"column": [
      {"name": "encounter", "path": "getResourceKey()"},
      {"name": "type", "path": "serviceType.text"},
      {"name": "start", "path": "period.start"}
    ]},
    {"forEachOrNull": "participant", "column": [
      {"name": "position", "path": "%rowIndex"},
      {"name": "practitioner", "path": "individual.display"}
    ]}
  ]
})-")
#>               encounter             type                     start position
#> 1             encounter Medicina general 2025-03-20T07:15:00-05:00        0
#> 2 vaccination-encounter             <NA> 2025-03-28T10:00:00-05:00        0
#> 3      nodule-encounter Medicina general 2025-04-22T08:00:00-05:00        0
#>                        practitioner
#> 1  Dra. Andrea Lucía Salazar Moreno
#> 2 Lcda. Rosa Elena Quishpe Tenesaca
#> 3   Dra. Salazar · Medicina general
```

With `forEach` instead of `forEachOrNull`, encounters without
participants would not appear.

## repeat: nested structures

Questionnaires (`QuestionnaireResponse`) nest questions inside
questions. `repeat` goes through all of them, depth first, without
knowing in advance how many levels there are:

``` r

view_run(case, r"-({
  "resource": "QuestionnaireResponse",
  "select": [
    {"column": [
      {"name": "response", "path": "getResourceKey()"},
      {"name": "date", "path": "authored"}
    ]},
    {"repeat": ["item"], "column": [
      {"name": "question", "path": "linkId"},
      {"name": "value", "path": "answer.value.first().toString()"}
    ]}
  ]
})-")
#>                             response                      date    question
#> 1  16b-questionnaireresponse-octubre 2025-10-28T09:30:00-05:00       dolor
#> 2  16b-questionnaireresponse-octubre 2025-10-28T09:30:00-05:00        ecog
#> 3  16b-questionnaireresponse-octubre 2025-10-28T09:30:00-05:00     sofocos
#> 4  16b-questionnaireresponse-octubre 2025-10-28T09:30:00-05:00   articular
#> 5  16b-questionnaireresponse-octubre 2025-10-28T09:30:00-05:00 comentarios
#> 6                   response-january 2026-01-27T09:30:00-05:00       dolor
#> 7                   response-january 2026-01-27T09:30:00-05:00        ecog
#> 8                   response-january 2026-01-27T09:30:00-05:00     sofocos
#> 9                   response-january 2026-01-27T09:30:00-05:00   articular
#> 10                  response-january 2026-01-27T09:30:00-05:00 comentarios
#>                                                                     value
#> 1                                                                       2
#> 2                                0 · Hago mi vida normal sin limitaciones
#> 3                                                                   false
#> 4                                                                   false
#> 5                                    Me siento bien, ya volví al trabajo.
#> 6                                                                       6
#> 7                          1 · Tengo síntomas, pero hago trabajos ligeros
#> 8                                                                    true
#> 9                                                                    true
#> 10 Los bochornos no me dejan dormir y me duelen las rodillas y las manos.
```

## unionAll: several forms in one column

The value of an observation can be a number, a string, a code, a boolean
or a ratio. With `unionAll` and a `forEach` on each type we get a single
text column:

``` r

values <- view_read(r"-({
  "name": "observed_values",
  "resource": "Observation",
  "select": [
    {"column": [
      {"name": "id", "path": "getResourceKey()"},
      {"name": "encounter", "path": "encounter.getReferenceKey(Encounter)"},
      {"name": "measure", "path": "code.text"}
    ]},
    {"unionAll": [
      {"forEach": "value.ofType(Quantity)", "column": [
        {"name": "type", "path": "'Quantity'"},
        {"name": "value", "path": "value.toString() + ' ' + unit"}]},
      {"forEach": "value.ofType(string)", "column": [
        {"name": "type", "path": "'string'"},
        {"name": "value", "path": "$this"}]},
      {"forEach": "value.ofType(CodeableConcept)", "column": [
        {"name": "type", "path": "'CodeableConcept'"},
        {"name": "value", "path": "text"}]},
      {"forEach": "value.ofType(boolean)", "column": [
        {"name": "type", "path": "'boolean'"},
        {"name": "value", "path": "iif($this, 'yes', 'no')"}]},
      {"forEach": "value.ofType(Ratio)", "column": [
        {"name": "type", "path": "'Ratio'"},
        {"name": "value", "path": "numerator.value.toString() + ':' + denominator.value.toString()"}]}
    ]}
  ]
})-")
view_run(case, values)[, c("measure", "type", "value")]
#>                                              measure            type
#> 1                               Temperatura corporal        Quantity
#> 2                            Frecuencia respiratoria        Quantity
#> 3                                Frecuencia cardíaca        Quantity
#> 4                                             Fiebre         boolean
#> 5                                 Motivo de consulta          string
#> 6                             Sangre oculta en heces CodeableConcept
#> 7  Salmonella typhi O, anticuerpos (título) en suero           Ratio
#> 8                                   Tamaño del tumor        Quantity
#> 9                              Receptor de estrógeno CodeableConcept
#> 10                               Superficie corporal        Quantity
#>                                                                    value
#> 1                                                                38.4 °C
#> 2                                                   20 respiraciones/min
#> 3                                                        102 latidos/min
#> 4                                                                    yes
#> 5  Dolor abdominal tipo cólico desde hace 3 días, con náuseas y diarrea.
#> 6                                                               Positivo
#> 7                                                                  1:160
#> 8                                                                 3.5 cm
#> 9                                                               Positivo
#> 10                                                               1.77 m2
```

The branches of a `unionAll` must have the same columns in the same
order; otherwise the view is not valid. Columns appear in this order:
those of the `column` of the selection, those of its nested `select`
and, at the end, those of the `unionAll`.

## Constants and filters

`constant` defines values used in the expressions as `%name`; `where`
keeps only the resources that meet all the conditions. Dates are
compared as dates:

``` r

view_run(case, r"-({
  "resource": "MedicationRequest",
  "constant": [
    {"name": "since", "valueDate": "2025-08-01"},
    {"name": "snomed", "valueUri": "http://snomed.info/sct"}
  ],
  "where": [{"path": "authoredOn >= %since"}],
  "select": [{"column": [
    {"name": "medication", "path": "medication.ofType(CodeableConcept).text"},
    {"name": "snomed", "path": "medication.ofType(CodeableConcept).coding.where(system = %snomed).code.first()"},
    {"name": "status", "path": "status"},
    {"name": "date", "path": "authoredOn", "type": "date"}
  ]}]
})-")
#>   medication    snomed  status       date
#> 1 Tamoxifeno 373345002 stopped 2025-10-15
```

## References between resources

`getResourceKey()` gives the key of each resource and
`getReferenceKey(Type)` that of the resource a reference points to
(empty if it points to another type). With them, views are joined as
tables, for example with [`merge()`](https://rdrr.io/r/base/merge.html):

``` r

conditions <- view_run(case, view_create("Condition", c(
  patient = "subject.getReferenceKey(Patient)",
  diagnosis = "code.text",
  icd10 = "code.coding.where(system = 'http://hl7.org/fhir/sid/icd-10').code.first()",
  onset = "onset.ofType(dateTime)"
)))
patients <- view_run(case, view_create("Patient", c(
  name = "name.where(use = 'official').text", sex = "gender"
)))
merge(patients, conditions, by.x = "id", by.y = "patient",
      suffixes = c("_patient", "_condition"))
#>        id                          name  sex     id_condition
#> 1 patient Luis Alberto Paredes Cevallos male  condition-intox
#> 2 patient Luis Alberto Paredes Cevallos male condition-cancer
#>                                              diagnosis icd10      onset
#> 1 Intoxicación alimentaria bacteriana, no especificada A05.9 2025-03-17
#> 2       Carcinoma ductal infiltrante de mama izquierda C50.4 2025-05-13
```

## Validation

[`view_read()`](https://f-slg.github.io/fhirviews/reference/view_read.md)
and
[`view_run()`](https://f-slg.github.io/fhirviews/reference/view_run.md)
validate the view: structure, column names (letters, digits and `_`),
repeated columns, branches of `unionAll`, constants, and that each
FHIRPath expression can be compiled. All the problems are reported at
once:

``` r

view_validate(list(
  resource = "Patient",
  select = list(list(column = list(
    list(name = "1id", path = "id"),
    list(name = "sex", path = "gender.("),
    list(name = "sex", path = "gender")
  )))
))
#> Error:
#> ! The ViewDefinition is not valid.
#> ✖ Column name "1id" (select[1].column[1]) is not valid: it must start with a
#>   letter and use only letters, digits and _.
#> ✖ Several columns have the same name: sex.
#> ✖ The expression in select[1].column[2].path is not valid: `gender.(`.
```

## SQL with DuckDB

[`view_duckdb()`](https://f-slg.github.io/fhirviews/reference/view_duckdb.md)
runs several views and stores each one as a table in a
[DuckDB](https://duckdb.org/) database (in memory, unless you give
another connection), ready to be queried with SQL:

``` r

db <- view_duckdb(case, list(
  patient = view_create("Patient", c(name = "name.where(use = 'official').text")),
  encounter = view_create("Encounter", c(
    patient = "subject.getReferenceKey(Patient)",
    type = "serviceType.text", start = "period.start")),
  observed = values
))
DBI::dbGetQuery(db, '
  SELECT p.name, e.type AS visit, left(e."start", 10) AS date,
         o.measure, o.value
  FROM observed o
  JOIN encounter e ON o.encounter = e.id
  JOIN patient p ON e.patient = p.id
  ORDER BY o.measure')
#>                            name            visit       date
#> 1 Luis Alberto Paredes Cevallos Medicina general 2025-03-20
#> 2 Luis Alberto Paredes Cevallos Medicina general 2025-03-20
#> 3 Luis Alberto Paredes Cevallos Medicina general 2025-03-20
#> 4 Luis Alberto Paredes Cevallos Medicina general 2025-03-20
#> 5 Luis Alberto Paredes Cevallos Medicina general 2025-03-20
#> 6 Luis Alberto Paredes Cevallos Medicina general 2025-03-20
#> 7 Luis Alberto Paredes Cevallos Medicina general 2025-03-20
#>                                             measure
#> 1                                            Fiebre
#> 2                               Frecuencia cardíaca
#> 3                           Frecuencia respiratoria
#> 4                                Motivo de consulta
#> 5 Salmonella typhi O, anticuerpos (título) en suero
#> 6                            Sangre oculta en heces
#> 7                              Temperatura corporal
#>                                                                   value
#> 1                                                                   yes
#> 2                                                       102 latidos/min
#> 3                                                  20 respiraciones/min
#> 4 Dolor abdominal tipo cólico desde hace 3 días, con náuseas y diarrea.
#> 5                                                                 1:160
#> 6                                                              Positivo
#> 7                                                               38.4 °C
DBI::dbDisconnect(db)
```

## Conformance with the specification

fhirviews includes the official SQL on FHIR test suite and passes all
the tests of the *shareable* profile, the one that every implementation
must pass.
[`view_conformance()`](https://f-slg.github.io/fhirviews/reference/view_conformance.md)
runs them and summarizes the result; with `report = "file.json"` it
writes the report in the official format.

``` r

view_conformance(c("basic.json", "foreach.json", "union.json"))
#> SQL on FHIR test suite (FHIR/sql-on-fhir.js@6677c20, 2026-07-09) 
#> fhirviews 0.6.0 · fhirpath.js 5.2.2
#> 
#>   shareable       34 of  34 passed
#>   total           34 of  34 passed
```
