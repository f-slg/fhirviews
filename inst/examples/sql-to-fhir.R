# SQL -> FHIR -> table, with fictitious data. Requires DBI and RSQLite.
library(fhirviews)
con_db <- DBI::dbConnect(RSQLite::SQLite(), ":memory:")

DBI::dbWriteTable(con_db, "patients", data.frame(
  patient_id = c("p1", "p2"), sex = c("female", "male"),
  birth_date = c("1985-03-12", "2001-11-30"),
  family = c("Paredes", "Salazar"), given = c("Ana", "Jorge")
))
DBI::dbWriteTable(con_db, "results", data.frame(
  result_id = c("o1", "o2"), patient_id = c("p1", "p2"),
  value = c("98.00", "131.0"), unit = c("mg/dL", "mg/dL")
))

patient_mapping <- fhir_mapping("Patient", c(
  id = "patient_id", gender = "sex", birthDate = "birth_date",
  "name[0].family" = "family", "name[0].given[0]" = "given"
))
patients <- fhir_from_sql(con_db,
  "SELECT * FROM patients ORDER BY patient_id", patient_mapping)

result_mapping <- fhir_mapping("Observation", c(
  id = "result_id", "subject.reference" = "patient_id",
  "valueQuantity.value" = "value", "valueQuantity.unit" = "unit"
), constants = list(
  status = "final", "code.text" = "Glucose"
), references = c("subject.reference" = "Patient"))
observations <- fhir_from_sql(con_db,
  "SELECT * FROM results ORDER BY result_id", result_mapping)

observations[[1]]$subject$reference  # "Patient/p1"
view_fhirpath(observations, "value.ofType(Quantity).value")  # 98, 131

output <- tempfile(fileext = ".ndjson")
fhir_write(c(patients, observations), output)
fhir_write(observations, tempfile(fileext = ".json"), format = "json")

# Check the fields extracted from the resources
view <- view_create("Observation", c(
  patient = "subject.getReferenceKey(Patient)",
  value = "value.ofType(Quantity).value"
))
view_run(output, view)
#   id patient value
# 1 o1      p1    98
# 2 o2      p2   131

# Parameters bound by the driver, without interpolating values
one <- fhir_from_sql(con_db,
  "SELECT * FROM patients WHERE patient_id = ?", patient_mapping,
  params = list("p1"))
DBI::dbDisconnect(con_db)
stopifnot(length(patients) == 2L, length(observations) == 2L,
          length(one) == 1L, nrow(view_run(output, view)) == 2L)
