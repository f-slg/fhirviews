# SQL -> Patient, Encounter and Condition -> NDJSON -> tables. Fictitious data.
# Requires DBI and RSQLite. Statuses and codes are choices of the example.
library(fhirviews)
db <- DBI::dbConnect(RSQLite::SQLite(), ":memory:")
DBI::dbWriteTable(db, "patients", data.frame(id = "p1", sex = "female"))
DBI::dbWriteTable(db, "encounters", data.frame(id = "e1", patient = "p1",
  status = "finished", class = "AMB", start = "2026-01-14T10:00:00-05:00"))
DBI::dbWriteTable(db, "conditions", data.frame(id = "c1", patient = "p1",
  encounter = "e1", status = "active", verification = "confirmed",
  description = "Fictitious diagnosis", onset = "2026-01-14"))
mp <- fhir_mapping("Patient", c(id = "id", gender = "sex"))
me <- fhir_mapping("Encounter", c(id = "id", status = "status", "class.code" = "class",
  "subject.reference" = "patient", "period.start" = "start"),
  constants = list("class.system" = "http://terminology.hl7.org/CodeSystem/v3-ActCode",
    "subject.type" = "Patient"), references = c("subject.reference" = "Patient"))
mc <- fhir_mapping("Condition", c(id = "id", "subject.reference" = "patient",
  "encounter.reference" = "encounter", "clinicalStatus.coding[0].code" = "status",
  "verificationStatus.coding[0].code" = "verification", "code.text" = "description",
  onsetDateTime = "onset"), constants = list(
    "clinicalStatus.coding[0].system" = "http://terminology.hl7.org/CodeSystem/condition-clinical",
    "verificationStatus.coding[0].system" = "http://terminology.hl7.org/CodeSystem/condition-ver-status",
    "subject.type" = "Patient", "encounter.type" = "Encounter"),
  references = c("subject.reference" = "Patient", "encounter.reference" = "Encounter"))
patients <- fhir_from_sql(db, "SELECT * FROM patients", mp)
encounters <- fhir_from_sql(db, "SELECT * FROM encounters WHERE id = ?", me, list("e1"))
conditions <- fhir_from_sql(db, "SELECT * FROM conditions WHERE id = ?", mc, list("c1"))
DBI::dbDisconnect(db)

output <- tempfile(fileext = ".ndjson")
fhir_write(c(patients, encounters, conditions), output)
view <- view_create("Condition", c(patient = "subject.getReferenceKey(Patient)",
  encounter = "encounter.getReferenceKey(Encounter)", status = "clinicalStatus.coding.code"))
table <- view_run(output, view)
print(table)
#   id patient encounter status
# 1 c1      p1        e1 active
stopifnot(identical(table, data.frame(id = "c1", patient = "p1", encounter = "e1", status = "active")))
# Validate the profiles of your project before using the output with your server:
# fhir_validate(con_fhir, encounters[[1]], profile = "canonical-URL-of-the-profile")
# fhir_validate(con_fhir, conditions[[1]], profile = "canonical-URL-of-the-profile")
