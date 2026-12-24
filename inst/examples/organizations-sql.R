# SQL -> FHIR: organization, location, practitioner and role, with fictitious
# data. Requires DBI and RSQLite.
library(fhirviews)
con_db <- DBI::dbConnect(RSQLite::SQLite(), ":memory:")

DBI::dbWriteTable(con_db, "facilities", data.frame(
  facility_id = "demo-org", name = "Centro de Salud Ficticio",
  city = "Loja", phone = "+593 7 000 0000", latitude = "-3.99313"))
DBI::dbWriteTable(con_db, "staff", data.frame(
  staff_id = "demo-doc", facility_id = "demo-org",
  family = "Cueva", given = "Marta", specialty = "Family medicine"))

organization_mapping <- fhir_mapping("Organization", c(
  id = "facility_id", name = "name", "telecom[0].value" = "phone",
  "address[0].city" = "city"
), constants = list(active = TRUE, "telecom[0].system" = "phone",
                    "address[0].country" = "EC"))
location_mapping <- fhir_mapping("Location", c(
  id = "location_id", name = "name", "managingOrganization.reference" = "facility_id",
  "position.latitude" = "latitude", "position.longitude" = "longitude"
), constants = list(status = "active", mode = "instance"),
references = c("managingOrganization.reference" = "Organization"))
practitioner_mapping <- fhir_mapping("Practitioner", c(
  id = "staff_id", "name[0].family" = "family", "name[0].given[0]" = "given"
), constants = list(active = TRUE))
role_mapping <- fhir_mapping("PractitionerRole", c(
  id = "role_id", "practitioner.reference" = "staff_id",
  "organization.reference" = "facility_id", "specialty[0].text" = "specialty"
), constants = list(active = TRUE),
references = c("practitioner.reference" = "Practitioner",
               "organization.reference" = "Organization"))

resources <- c(
  fhir_from_sql(con_db, "SELECT * FROM facilities", organization_mapping),
  # Decimals travel as text to keep their scale
  fhir_from_sql(con_db, "SELECT facility_id, facility_id || '-loc' AS location_id,
    name, latitude, '-79.20422' AS longitude FROM facilities", location_mapping),
  fhir_from_sql(con_db, "SELECT * FROM staff", practitioner_mapping),
  fhir_from_sql(con_db, "SELECT *, staff_id || '-role' AS role_id FROM staff",
                role_mapping))
DBI::dbDisconnect(con_db)

view_run(resources, view_create("PractitionerRole", c(
  practitioner = "practitioner.getReferenceKey(Practitioner)",
  organization = "organization.getReferenceKey(Organization)",
  specialty = "specialty.text.first()")))
stopifnot(length(resources) == 4L)
