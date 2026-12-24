# Diferencias vistas en Microsoft FHIR Server y Blaze respecto a HAPI

test_that("se aceptan direcciones completas del propio servidor", {
  p <- simular(function(req, ruta) respuesta_fhir(paciente("p1")))
  con <- con_simulada()
  fhir_leer(con, "https://fhir.test/fhir/Patient/p1/_history/3")
  expect_match(p$lista[[1]]$url, "/fhir/Patient/p1/_history/3$")
  fhir_borrar(con, "https://fhir.test/fhir/Patient/p1")
  expect_identical(p$lista[[2]]$method, "DELETE")
  expect_match(p$lista[[2]]$url, "/fhir/Patient/p1$")
  n <- length(p$lista)
  for (x in c("https://otro.test/fhir/Patient/p1", "https://fhir.test/fhir2/Patient/p1",
              "https://fhir.test/fhir/Patient/p1?_x=1", "https://fhir.test/fhir/Patient")) {
    expect_error(fhir_leer(con, x), class = "fhirviews_error")
    expect_error(fhir_borrar(con, x), class = "fhirviews_error")
    expect_error(fhir_parchar(con, x, parche = list(list(op = "remove", path = "/gender"))),
                 class = "fhirviews_error")
  }
  expect_length(p$lista, n)
})

test_that("los avisos de una busqueda no se mezclan con los resultados", {
  aviso <- function(severidad) list(
    search = list(mode = "outcome"),
    resource = list(resourceType = "OperationOutcome", issue = list(list(
      severity = severidad, code = "not-supported", diagnostics = "inventado {x}"))))
  resultado <- list(search = list(mode = "match"), resource = paciente("p1"))
  severidad <- "information"
  simular(function(req, ruta) respuesta_fhir(list(
    resourceType = "Bundle", type = "searchset",
    entry = list(aviso(severidad), resultado))))
  con <- con_simulada()
  expect_no_warning(r <- fhir_buscar(con, "Patient", progreso = FALSE))
  expect_identical(vapply(r, `[[`, "", "id"), "p1")
  expect_length(fuente_por_recurso(r), 1L)
  severidad <- "warning"
  expect_warning(r <- fhir_buscar(con, "Patient", progreso = FALSE),
                 class = "fhirviews_aviso")
  expect_length(r, 1L)
  # Una entrada mal formada no impide leer el resultado
  resultado$search <- "x"
  severidad <- "information"
  expect_length(fhir_buscar(con, "Patient", progreso = FALSE), 1L)
})

test_that("un borrado con contenido queda vacio en el historial", {
  entrada <- function(metodo, version) list(
    resource = list(resourceType = "Patient", id = "p1", meta = list(versionId = version)),
    request = list(method = metodo, url = "Patient/p1"),
    response = list(status = if (metodo == "DELETE") "204 NoContent" else "201 Created"))
  simular(function(req, ruta) respuesta_fhir(list(
    resourceType = "Bundle", type = "history",
    entry = list(entrada("DELETE", "2"), entrada("PUT", "1")))))
  h <- fhir_historial(con_simulada(), "Patient", "p1", progreso = FALSE)
  expect_identical(h$borrado, c(TRUE, FALSE))
  expect_identical(h$version, c("2", "1"))
  expect_null(h$recurso[[1]])
  expect_length(attr(h, "recursos"), 1L)
})

test_that("la ubicacion de una carga no incluye la direccion del servidor", {
  simular(function(req, ruta) respuesta_fhir(list(
    resourceType = "Bundle", type = "batch-response", entry = list(list(response = list(
      status = "201", location = "https://fhir.test/fhir/Patient/p1/_history/9"))))))
  r <- fhir_subir(con_simulada(), list(paciente("p1")), progreso = FALSE)
  expect_identical(r$ubicacion, "Patient/p1/_history/9")
})

test_that("un 405 sugiere consultar lo que admite el servidor", {
  simular(function(req, ruta) respuesta_fhir(NULL, 405L))
  expect_error(fhir_validar(con_simulada(), paciente("p1")), "fhir_capacidades",
               class = "fhirviews_error_http_405")
})

test_that("unir recursos creados en R conserva los decimales de los leidos", {
  leido <- fhir_recursos('{"resourceType":"Observation","id":"o1","valueQuantity":{"value":91.50}}')
  r <- c(leido, fhir_recursos(list(paciente("p1"))))
  expect_length(r, 2L)
  archivo <- withr_tempfile(".ndjson")
  fhir_escribir(r, archivo)
  expect_match(readLines(archivo)[1], "91.50", fixed = TRUE)
  expect_match(readLines(archivo)[2], '"id":"p1"', fixed = TRUE)
  expect_length(c(fhir_recursos(list(paciente("p1"))), leido), 2L)
})
