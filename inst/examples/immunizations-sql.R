# SQL -> Patient, Encounter and Immunization -> NDJSON -> tables.
# Fictitious data. Requires DBI and RSQLite. It is not a vaccination recommendation.
library(fhirviews)
db <- DBI::dbConnect(RSQLite::SQLite(), ":memory:")
DBI::dbWriteTable(db, "patients", data.frame(id = "p1"))
DBI::dbWriteTable(db, "encounters", data.frame(id = "e1", patient = "p1"))
DBI::dbWriteTable(db, "vaccinations", data.frame(
  id = c("i1", "i2"), patient = "p1", encounter = c("e1", NA),
  status = c("completed", "not-done"), vaccine = "VAC-FICT-01", description = "Fictitious vaccine",
  vaccine_system = "https://example.org/fhir/CodeSystem/vaccines",
  date = c("2026-01-14T10:00:00-05:00", NA), date_text = c(NA, "Unknown date"),
  dose = c("0.50", NA), unit = c("mL", NA), unit_system = c("http://unitsofmeasure.org", NA),
  number = c(1L, NA_integer_), number_text = c(NA, "unknown"),
  reason = c(NA, "Fictitious record: not given")))
mp <- fhir_mapping("Patient", c(id = "id"))
me <- fhir_mapping("Encounter", c(id = "id", "subject.reference" = "patient"),
  constants = list(status = "finished", "class.system" = "http://terminology.hl7.org/CodeSystem/v3-ActCode",
    "class.code" = "AMB", "subject.type" = "Patient"), references = c("subject.reference" = "Patient"))
mi <- fhir_mapping("Immunization", c(id = "id", status = "status", "patient.reference" = "patient",
  "encounter.reference" = "encounter", "encounter.type" = "encounter_type",
  "vaccineCode.coding[0].system" = "vaccine_system", "vaccineCode.coding[0].code" = "vaccine",
  "vaccineCode.text" = "description", occurrenceDateTime = "date", occurrenceString = "date_text",
  "doseQuantity.value" = "dose", "doseQuantity.unit" = "unit", "doseQuantity.code" = "unit",
  "doseQuantity.system" = "unit_system", "protocolApplied[0].doseNumberPositiveInt" = "number",
  "protocolApplied[0].doseNumberString" = "number_text", "statusReason.text" = "reason"),
  # In this example both rows come from the primary source.
  constants = list("patient.type" = "Patient", primarySource = TRUE),
  references = c("patient.reference" = "Patient", "encounter.reference" = "Encounter"))
patients <- fhir_from_sql(db, "SELECT * FROM patients", mp)
encounters <- fhir_from_sql(db, "SELECT * FROM encounters", me)
# The optional type is dropped together with the reference when there is no encounter.
sql <- paste("SELECT *, CASE WHEN NULLIF(encounter, '') IS NOT NULL THEN 'Encounter' END AS encounter_type",
             "FROM vaccinations ORDER BY id")
vaccines <- fhir_from_sql(db, sql, mi)
DBI::dbDisconnect(db)
file <- tempfile(fileext = ".ndjson")
fhir_write(c(patients, encounters, vaccines), file)
view <- view_create("Immunization", c(patient = "patient.getReferenceKey(Patient)",
  encounter = "encounter.getReferenceKey(Encounter)", status = "status",
  date = "occurrence.ofType(dateTime)", date_text = "occurrence.ofType(string)",
  dose = "doseQuantity.value", number = "protocolApplied.doseNumber.ofType(positiveInt).first()",
  number_text = "protocolApplied.doseNumber.ofType(string).first()"))
table <- view_run(file, view)
print(table)
stopifnot(identical(table$id, c("i1", "i2")), identical(table$status, c("completed", "not-done")),
  is.na(table$encounter[2]), identical(table$date_text[2], "Unknown date"),
  isTRUE(all.equal(table$dose, c(0.5, NA_real_))), is.null(vaccines[[2]]$doseQuantity))
# For a server: first create Patient and Encounter, and validate Immunization
# with fhir_validate(con_fhir, vaccines[[1]], profile = "canonical-URL-of-the-profile").
