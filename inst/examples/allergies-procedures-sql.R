# SQL -> FHIR: allergy, service request and procedure, with fictitious data.
# Requires DBI and RSQLite.
library(fhirviews)
con_db <- DBI::dbConnect(RSQLite::SQLite(), ":memory:")

DBI::dbWriteTable(con_db, "patients", data.frame(
  patient_id = "demo-pat", sex = "female", family = "Paredes"))
DBI::dbWriteTable(con_db, "allergies", data.frame(
  allergy_id = "demo-alg", patient_id = "demo-pat", substance = "Penicillin",
  status = "active", criticality = "high", reaction = "Urticaria", severity = "moderate"))
DBI::dbWriteTable(con_db, "orders", data.frame(
  order_id = "demo-ord", patient_id = "demo-pat", study = "Chest X-ray",
  ordered_at = "2026-01-14T09:00:00-05:00", done_at = "2026-01-14T10:30:00-05:00"))

patient_mapping <- fhir_mapping("Patient", c(
  id = "patient_id", gender = "sex", "name[0].family" = "family"))
allergy_mapping <- fhir_mapping("AllergyIntolerance", c(
  id = "allergy_id", "patient.reference" = "patient_id", "code.text" = "substance",
  "clinicalStatus.coding[0].code" = "status", criticality = "criticality",
  "reaction[0].manifestation[0].text" = "reaction", "reaction[0].severity" = "severity"
), constants = list(
  "clinicalStatus.coding[0].system" =
    "http://terminology.hl7.org/CodeSystem/allergyintolerance-clinical",
  "verificationStatus.coding[0].system" =
    "http://terminology.hl7.org/CodeSystem/allergyintolerance-verification",
  "verificationStatus.coding[0].code" = "confirmed"
), references = c("patient.reference" = "Patient"))
request_mapping <- fhir_mapping("ServiceRequest", c(
  id = "order_id", "subject.reference" = "patient_id", "code.text" = "study",
  authoredOn = "ordered_at"
), constants = list(status = "completed", intent = "order"),
references = c("subject.reference" = "Patient"))
procedure_mapping <- fhir_mapping("Procedure", c(
  id = "procedure_id", "subject.reference" = "patient_id", "code.text" = "study",
  "basedOn[0].reference" = "order_id", performedDateTime = "done_at"
), constants = list(status = "completed"),
references = c("subject.reference" = "Patient",
               "basedOn[0].reference" = "ServiceRequest"))

resources <- c(
  fhir_from_sql(con_db, "SELECT * FROM patients", patient_mapping),
  fhir_from_sql(con_db, "SELECT * FROM allergies", allergy_mapping),
  fhir_from_sql(con_db, "SELECT * FROM orders", request_mapping),
  fhir_from_sql(con_db, "SELECT *, order_id || '-proc' AS procedure_id FROM orders
    WHERE done_at IS NOT NULL", procedure_mapping))
DBI::dbDisconnect(con_db)

view_run(resources, view_template("allergies"))
stopifnot(length(resources) == 4L)
