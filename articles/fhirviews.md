# Getting started with fhirviews

fhirviews has three parts that can be combined:

1.  a **FHIR client** (`fhir_*`) to talk to an HL7 FHIR R4 server from
    R, as you would with Postman;
2.  a **view engine** (`view_*`) that converts FHIR resources into
    tables with the [SQL on FHIR](https://sql-on-fhir.org/) standard
    (`ViewDefinition`);
3.  a **resource builder** that converts R tables or SQL queries into
    Patient, Observation, Encounter, Condition, Immunization, Specimen
    and DiagnosticReport resources with
    [`fhir_mapping()`](https://f-slg.github.io/fhirviews/reference/fhir_mapping.md),
    [`fhir_from_table()`](https://f-slg.github.io/fhirviews/reference/fhir_mapping.md)
    and
    [`fhir_from_sql()`](https://f-slg.github.io/fhirviews/reference/fhir_mapping.md),
    and writes them as JSON or NDJSON with
    [`fhir_write()`](https://f-slg.github.io/fhirviews/reference/fhir_write.md).

This vignette goes through the client and the views with the fictitious
clinical case of the
[aprende-fhir](https://github.com/f-slg/aprende-fhir) workshop: Luis
Alberto Paredes Cevallos, born in Riobamba and living in Quito, who
seeks care for food poisoning and is later diagnosed with and treated
for breast cancer. The data come from Ecuador, so their texts are in
Spanish.

The path SQL → FHIR → table is shown in the installed example
`system.file("examples", "sql-to-fhir.R", package = "fhirviews")` and in
the help of
[`fhir_mapping()`](https://f-slg.github.io/fhirviews/reference/fhir_mapping.md)
and
[`fhir_write()`](https://f-slg.github.io/fhirviews/reference/fhir_write.md).
It is not an automatic inversion of a `ViewDefinition`: you must declare
the fields to build. The example
`system.file("examples", "encounters-conditions.R", package = "fhirviews")`
adds the path patient → encounter → condition with explicit codes,
statuses and references, and
`system.file("examples", "immunizations-sql.R", package = "fhirviews")`
adds vaccinations, with known or textual dates and dose numbers.

Every function also has a Spanish name (for example
[`vista_ejecutar()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
for
[`view_run()`](https://f-slg.github.io/fhirviews/reference/view_run.md));
see
[`?spanish_names`](https://f-slg.github.io/fhirviews/reference/spanish_names.md).

``` r

library(fhirviews)
```

## 1. Connect to a server

The examples that need a server are not run when this vignette is built.
You can try them with the public HAPI server or with a local one (for
example the one of the workshop, started with Podman or Docker at
`http://localhost:8080/fhir`).

``` r

con <- fhir_connect("https://hapi.fhir.org/baseR4")
con
#> <fhir_connection> https://hapi.fhir.org/baseR4
#>   Server:       HAPI FHIR Server 8.x
#>   FHIR version: 4.0.1

# Search: follows the "next" links of each page
patients <- fhir_search(con, "Patient", family = "Paredes", `_count` = 50)

# Read, create, update, delete
patient <- fhir_read(con, "Patient", "123")
new <- fhir_create(con, "patient.json")
new$telecom <- list(list(system = "phone", value = "0990000000"))
new <- fhir_update(con, new)
fhir_delete(con, new)

# Operations
everything <- fhir_get_everything(con, "Patient", "123")
fhir_validate(con, "patient.json")

# Any other request, as in Postman
fhir_send_request(con, "GET", "Patient/123/_history")
fhir_run_text("GET Observation?code=http://loinc.org|85354-9&_count=5")
```

If the server responds with an error, the message shows its
`OperationOutcome`. In RStudio,
[`fhir_connect()`](https://f-slg.github.io/fhirviews/reference/fhir_connect.md)
also adds the server to the *Connections* pane, and the *Addins* menu
has *Run FHIR request* and *Run ViewDefinition* to run the selected text
with one click.

## 2. The data of the clinical case

The package includes the case of the workshop (60 resources) as NDJSON,
one resource per line, as exported by the `$export` operation of FHIR.
[`fhir_resources()`](https://f-slg.github.io/fhirviews/reference/fhir_resources.md)
reads it in the same way as a Bundle, a JSON file or the result of
[`fhir_search()`](https://f-slg.github.io/fhirviews/reference/fhir_search.md):

``` r

case <- fhir_resources(system.file("extdata", "caso_clinico.ndjson",
                                   package = "fhirviews"))
case
#> <fhir_resources> 60 resources
#>   AllergyIntolerance: 1
#>   Appointment: 2
#>   AppointmentResponse: 1
#>   BodyStructure: 1
#>   CarePlan: 1
#>   CareTeam: 1
#>   Condition: 2
#>   Consent: 1
#>   DiagnosticReport: 2
#>   Encounter: 3
#>   FamilyMemberHistory: 2
#>   Goal: 2
#>   Immunization: 3
#>   Location: 2
#>   MedicationAdministration: 2
#>   MedicationRequest: 2
#>   MedicationStatement: 1
#>   Observation: 12
#>   Organization: 2
#>   Patient: 1
#>   Practitioner: 3
#>   PractitionerRole: 2
#>   Procedure: 1
#>   Questionnaire: 1
#>   QuestionnaireResponse: 2
#>   Schedule: 1
#>   ServiceRequest: 3
#>   Slot: 2
#>   Specimen: 1
```

[`fhir_table()`](https://f-slg.github.io/fhirviews/reference/fhir_table.md)
gives a quick first look, with one column per element:

``` r

fhir_table(case, type = "Patient")[, c("id", "active", "gender", "birthDate")]
#>        id active gender  birthDate
#> 1 patient   TRUE   male 1979-03-12
```

## 3. Try FHIRPath expressions

The columns of a view are [FHIRPath](https://hl7.org/fhirpath/)
expressions. Use
[`view_fhirpath()`](https://f-slg.github.io/fhirviews/reference/view_fhirpath.md)
to try them first:

``` r

patient <- case[1]
view_fhirpath(patient, "name.where(use = 'official').text")
#> [1] "Luis Alberto Paredes Cevallos"
view_fhirpath(patient, "telecom.where(system = 'email').value")
#> [1] "luis.paredes@correo.invalid"
view_fhirpath(patient, "identifier.where(type.text = 'Cédula de identidad').value")
#> [1] "9900000017"
view_fhirpath(patient, "name.family.extension('http://hl7.org/fhir/StructureDefinition/humanname-mothers-family').value")
#> [1] "Cevallos"
```

## 4. A simple view

[`view_create()`](https://f-slg.github.io/fhirviews/reference/view_create.md)
builds a `ViewDefinition` from a named vector: each name is a column and
each value is its expression. By default it adds the key of the resource
in the column `id`.

``` r

v_patient <- view_create("Patient", c(
  name = "name.where(use = 'official').text",
  sex = "gender",
  birth_date = "birthDate",
  city = "address.where(use = 'home').city"
))
v_patient
#> <ViewDefinition> 
#>   Resource: Patient
#>   Columns (5): id, name, sex, birth_date, city
view_run(case, v_patient)
#>        id                          name  sex birth_date  city
#> 1 patient Luis Alberto Paredes Cevallos male 1979-03-12 Quito
```

With `for_each` (the `forEach` of SQL on FHIR) you get one row per
element of a list, for example the contact points:

``` r

view_run(case, view_create(
  "Patient", c(system = "system", value = "value", use = "use"),
  for_each = "telecom"
))
#>        id system                       value    use
#> 1 patient  phone            +593 99 000 0000 mobile
#> 2 patient  email luis.paredes@correo.invalid   home
```

## 5. Vital signs with a ViewDefinition in JSON

For richer views, write the `ViewDefinition` in JSON, as in any other
implementation of SQL on FHIR. This view takes the observations with a
numeric value and, thanks to `unionAll`, also the components of the
blood pressure (systolic and diastolic):

``` r

signs <- view_read(r"-({
  "resourceType": "ViewDefinition",
  "name": "vital_signs",
  "resource": "Observation",
  "select": [
    {"column": [
      {"name": "id", "path": "getResourceKey()"},
      {"name": "patient", "path": "subject.getReferenceKey(Patient)"},
      {"name": "encounter", "path": "encounter.getReferenceKey(Encounter)"},
      {"name": "date", "path": "effective.ofType(dateTime)", "type": "dateTime"}
    ]},
    {"unionAll": [
      {"column": [
        {"name": "measure", "path": "code.text"},
        {"name": "loinc", "path": "code.coding.where(system = 'http://loinc.org').code.first()"},
        {"name": "value", "path": "value.ofType(Quantity).value", "type": "decimal"},
        {"name": "unit", "path": "value.ofType(Quantity).unit"}
      ]},
      {"forEach": "component", "column": [
        {"name": "measure", "path": "code.text"},
        {"name": "loinc", "path": "code.coding.where(system = 'http://loinc.org').code.first()"},
        {"name": "value", "path": "value.ofType(Quantity).value", "type": "decimal"},
        {"name": "unit", "path": "value.ofType(Quantity).unit"}
      ]}
    ]}
  ],
  "where": [{"path": "category.coding.where(code = 'vital-signs').exists()"}]
})-")
vs <- view_run(case, signs)
vs[!is.na(vs$value), c("measure", "loinc", "value", "unit", "date")]
#>                   measure  loinc  value              unit
#> 2       Presión sistólica 8480-6 128.00              mmHg
#> 3      Presión diastólica 8462-4  84.00              mmHg
#> 4    Temperatura corporal 8310-5  38.40                °C
#> 5 Frecuencia respiratoria 9279-1  20.00 respiraciones/min
#> 6     Frecuencia cardíaca 8867-4 102.00       latidos/min
#> 7     Superficie corporal 8277-6   1.77                m2
#>                        date
#> 2 2025-03-20T07:30:00-05:00
#> 3 2025-03-20T07:30:00-05:00
#> 4 2025-03-20T07:30:00-05:00
#> 5 2025-03-20T07:30:00-05:00
#> 6 2025-03-20T07:30:00-05:00
#> 7                2025-07-01
```

## 6. Treatments and vaccines

``` r

view_run(case, view_create("MedicationRequest", c(
  medication = "medication.ofType(CodeableConcept).text",
  status = "status",
  date = "authoredOn",
  reason = "reasonReference.display.first()"
)))
#>              id    medication  status       date
#> 1  med-req-doxo Doxorrubicina  active 2025-07-01
#> 2 med-req-tamox    Tamoxifeno stopped 2025-10-15
#>                                           reason
#> 1 Carcinoma ductal infiltrante de mama izquierda
#> 2 Carcinoma ductal infiltrante de mama izquierda

view_run(case, view_create("Immunization", c(
  vaccine = "vaccineCode.text",
  status = "status",
  date = "occurrence.ofType(dateTime)",
  not_given_reason = "statusReason.text"
)))
#>                          id                          vaccine    status
#> 1 08a-immunization-diferida             Influenza estacional  not-done
#> 2          flu-immunization             Influenza estacional completed
#> 3       08e-immunization-td dT (tétanos y difteria, adultos) completed
#>                        date                               not_given_reason
#> 1 2025-03-20T08:00:00-05:00 Precaución médica: enfermedad aguda con fiebre
#> 2 2025-03-28T10:10:00-05:00                                           <NA>
#> 3 2025-03-28T10:10:00-05:00                                           <NA>
```

## 7. Ready-to-use views

There is no need to write every view from scratch: the package has a
catalog of `ViewDefinition` for the most common tables in surveillance
and public health. All of them use `getResourceKey()` in the column `id`
and `getReferenceKey()` in the keys of other resources (`patient`,
`encounter`…), so the tables can be joined, and they give the same
result with
[`view_run()`](https://f-slg.github.io/fhirviews/reference/view_run.md)
and with the DuckDB engine.

``` r

view_catalog()[, c("name", "resource", "title")]
#>                    name           resource
#> 1             allergies AllergyIntolerance
#> 2            conditions          Condition
#> 3            encounters          Encounter
#> 4         immunizations       Immunization
#> 5           medications  MedicationRequest
#> 6 notifiable_conditions          Condition
#> 7              patients            Patient
#> 8           vital_signs        Observation
#>                                         title
#> 1 Allergies and intolerances by manifestation
#> 2                                  Conditions
#> 3                                  Encounters
#> 4                               Immunizations
#> 5                         Medication requests
#> 6  Notifiable conditions (example of Ecuador)
#> 7                                    Patients
#> 8                                 Vital signs
```

[`view_template()`](https://f-slg.github.io/fhirviews/reference/view_template.md)
returns one of them, ready to run:

``` r

view_run(case, view_template("vital_signs"))[
  , c("id", "code", "description", "value", "unit")]
#>         id   code             description  value              unit
#> 1   obs-pa 8480-6       Presión sistólica 128.00              mmHg
#> 2   obs-pa 8462-4      Presión diastólica  84.00              mmHg
#> 3 obs-temp 8310-5    Temperatura corporal  38.40                °C
#> 4   obs-fr 9279-1 Frecuencia respiratoria  20.00 respiraciones/min
#> 5   obs-fc 8867-4     Frecuencia cardíaca 102.00       latidos/min
#> 6  obs-bsa 8277-6     Superficie corporal   1.77                m2
```

Blood pressure is recorded as a panel with two components; the
`vital_signs` view splits them with `unionAll` into one row for the
systolic pressure (8480-6) and another for the diastolic pressure
(8462-4).

The `notifiable_conditions` view filters the conditions with a list of
ICD-10 categories stored in the constant `codes` (by default dengue,
malaria and tuberculosis, as an example of the notifiable diseases of
Ecuador). With the 755 simulated dengue cases of 2025 and the `patients`
view, which has the canton and province of residence, we get the table
of cases by province:

``` r

dengue <- system.file("extdata", "dengue_2025.ndjson.gz",
                      package = "fhirviews")
cases <- view_run(dengue, view_template("notifiable_conditions"))
patients <- view_run(dengue, view_template("patients"))
cases <- merge(cases, patients, by.x = "patient", by.y = "id")
sort(table(cases$province), decreasing = TRUE)
#> 
#>   Guayas   Manabí Los Ríos   El Oro 
#>      371      159      130       95
```

For other diseases, change the constant.
[`view_json()`](https://f-slg.github.io/fhirviews/reference/view_json.md)
shows the JSON of any view, to copy and adapt it:

``` r

only_a91 <- view_template("notifiable_conditions",
                          constants = list(codes = "A91"))
nrow(view_run(dengue, only_a91))
#> [1] 54
```

## 8. From the server to the table in one step

With a server,
[`fhir_view()`](https://f-slg.github.io/fhirviews/reference/fhir_view.md)
searches for the resources of the type of the view and applies it; the
search parameters filter on the server:

``` r

fhir_view(con, signs, subject = "Patient/123", category = "vital-signs")
```

[`view_duckdb()`](https://f-slg.github.io/fhirviews/reference/view_duckdb.md)
stores several views in DuckDB to join them with SQL; it is explained in
the vignette *ViewDefinition in detail*.

## 9. Bulk export for population analysis

For a whole population (epidemiological surveillance, indicators),
searching page by page is slow. Servers that implement [FHIR Bulk
Data](https://hl7.org/fhir/uv/bulkdata/) offer the `$export` operation:
they prepare one NDJSON file per resource type in the background, and
[`fhir_export()`](https://f-slg.github.io/fhirviews/reference/fhir_export.md)
waits for them (respecting `Retry-After` and showing the progress) and
downloads them to a folder. NDJSON is the format that
[`view_run()`](https://f-slg.github.io/fhirviews/reference/view_run.md)
processes fastest:

``` r

# SMART reference server, with synthetic data
bulk <- fhir_connect("https://bulk-data.smarthealthit.org/fhir")
exp <- fhir_export(bulk, "patient", types = c("Patient", "Condition"),
                   since = as.Date("2024-01-01"))
exp
#> <fhir_export> completed (level patient)
#>   Folder:  /tmp/RtmpkBV5Xn/fhir_export_17a757190dee2
#>   Condition                1 file, 639 resources
#>   Patient                  1 file, 100 resources

conditions <- view_run(exp$files$Condition, view_create(
  "Condition",
  c(patient = "subject.getReferenceKey(Patient)",
    code = "code.coding.first().code")
))
```

`level` chooses what to export: the whole server (`"system"`), all the
patients (`"patient"`) or those of a `Group` (`group = "id"`);
`type_filters` passes searches by type (`_typeFilter`). If the export
takes long, start it without waiting and come back later:

``` r

job <- fhir_export(bulk, group = "dengue-outbreak", wait = FALSE)
job <- fhir_export_status(job)               # checks once
job <- fhir_export_status(job, wait = TRUE)
fhir_export_cancel(job)                      # or cancel it
```

## 10. Upload the case to a server

The resources can be loaded into your own server (not the public one) to
practice. Since the ids are fixed,
[`fhir_update()`](https://f-slg.github.io/fhirviews/reference/fhir_create.md)
creates them with that id on a HAPI server:

``` r

local <- fhir_connect("http://localhost:8080/fhir")
for (r in case) fhir_update(local, r)
fhir_get_everything(local, "Patient", "patient")
```
