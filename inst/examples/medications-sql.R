# SQL -> FHIR: medication, prescription, dispense, administration and statement,
# with fictitious data. Requires DBI and RSQLite.
library(fhirviews)
con_db <- DBI::dbConnect(RSQLite::SQLite(), ":memory:")

DBI::dbWriteTable(con_db, "patients", data.frame(
  patient_id = "demo-rx-pat", sex = "male", family = "Salazar"))
DBI::dbWriteTable(con_db, "drugs", data.frame(
  drug_id = "demo-med", atc = "J01CA04", drug = "Amoxicillin 500 mg capsules"))
DBI::dbWriteTable(con_db, "prescriptions", data.frame(
  rx_id = c("demo-rx1", "demo-rx2"), patient_id = "demo-rx-pat",
  drug_id = c("demo-med", NA), compounded = c(NA, "Zinc oxide 10 % ointment"),
  written_on = "2026-01-14", directions = c("1 capsule every 8 hours", "Apply twice a day"),
  quantity = c("21.0", NA), dose = c("500.0", NA)))

patient_mapping <- fhir_mapping("Patient", c(
  id = "patient_id", gender = "sex", "name[0].family" = "family"))
drug_mapping <- fhir_mapping("Medication", c(
  id = "drug_id", "code.coding[0].code" = "atc", "code.text" = "drug"
), constants = list(status = "active",
                    "code.coding[0].system" = "http://www.whocc.no/atc"))
subject <- c("subject.reference" = "Patient")
drug <- c("medicationReference.reference" = "Medication")

prescription_mapping <- fhir_mapping("MedicationRequest", c(
  id = "rx_id", "subject.reference" = "patient_id", authoredOn = "written_on",
  "medicationReference.reference" = "drug_ref",
  "dosageInstruction[0].text" = "directions",
  # A compounded drug has no record of its own: it goes inside the prescription
  "contained[0].id" = "contained_id", "contained[0].code.text" = "compounded"
), constants = list(status = "active", intent = "order",
                    "contained[0].resourceType" = "Medication"),
references = subject)
dispense_mapping <- fhir_mapping("MedicationDispense", c(
  id = "dispense_id", "subject.reference" = "patient_id",
  "medicationReference.reference" = "drug_id", "quantity.value" = "quantity",
  "authorizingPrescription[0].reference" = "rx_id", whenHandedOver = "written_on"
), constants = list(status = "completed", "quantity.unit" = "capsule"),
references = c(subject, drug,
               "authorizingPrescription[0].reference" = "MedicationRequest"))
administration_mapping <- fhir_mapping("MedicationAdministration", c(
  id = "administration_id", "subject.reference" = "patient_id",
  "medicationReference.reference" = "drug_id", effectiveDateTime = "written_on",
  "request.reference" = "rx_id", "dosage.dose.value" = "dose"
), constants = list(status = "completed", "dosage.dose.unit" = "mg",
                    "dosage.dose.system" = "http://unitsofmeasure.org",
                    "dosage.dose.code" = "mg"),
references = c(subject, drug, "request.reference" = "MedicationRequest"))
statement_mapping <- fhir_mapping("MedicationStatement", c(
  id = "statement_id", "subject.reference" = "patient_id",
  "medicationReference.reference" = "drug_id", "effectivePeriod.start" = "written_on"
), constants = list(status = "active"), references = c(subject, drug))

resources <- c(
  fhir_from_sql(con_db, "SELECT * FROM patients", patient_mapping),
  fhir_from_sql(con_db, "SELECT * FROM drugs", drug_mapping),
  fhir_from_sql(con_db, "SELECT *,
      CASE WHEN drug_id IS NULL THEN '#compounded' ELSE 'Medication/' || drug_id END
        AS drug_ref,
      CASE WHEN drug_id IS NULL THEN 'compounded' END AS contained_id
    FROM prescriptions ORDER BY rx_id", prescription_mapping),
  fhir_from_sql(con_db, "SELECT *, rx_id || '-disp' AS dispense_id
    FROM prescriptions WHERE quantity IS NOT NULL", dispense_mapping),
  fhir_from_sql(con_db, "SELECT *, rx_id || '-adm' AS administration_id
    FROM prescriptions WHERE dose IS NOT NULL", administration_mapping),
  fhir_from_sql(con_db, "SELECT *, rx_id || '-stat' AS statement_id
    FROM prescriptions WHERE drug_id IS NOT NULL", statement_mapping))
DBI::dbDisconnect(con_db)

view_run(resources, view_create("MedicationRequest", c(
  drug = "medication.ofType(Reference).reference",
  directions = "dosageInstruction.text.first()",
  compounded = "contained.ofType(Medication).code.text")))
stopifnot(length(resources) == 7L)
