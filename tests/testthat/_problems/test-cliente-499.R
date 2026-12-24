# Extracted from test-cliente.R:499

# setup ------------------------------------------------------------------------
library(testthat)
test_env <- simulate_test_env(package = "fhirviews", path = "..")
attach(test_env, warn.conflicts = FALSE)

# test -------------------------------------------------------------------------
p <- simular(function(req, ruta) respuesta_fhir(paciente("p1")))
con <- con_simulada()
r <- list(resourceType = "Composition", identifier = list(value = "77"))
expect_error(fhir_borrar(con, r), "id", class = "fhirviews_error")
expect_error(fhir_actualizar(con, r), "id", class = "fhirviews_error")
for (id in list("../Group/1", "1?_x=delete", "", "1#a", "..", NA, 1.5e300, "a b")) {
    r$id <- id
    expect_error(fhir_actualizar(con, r), class = "fhirviews_error")
    expect_error(fhir_borrar(con, r), class = "fhirviews_error")
    expect_error(fhir_borrar(con, "Composition", id), class = "fhirviews_error")
  }
expect_error(fhir_borrar(con, "Patient/1?_x=delete"), class = "fhirviews_error")
expect_length(p$lista, 0L)
