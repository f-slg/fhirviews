# Todos los recursos R4, con ejemplos oficiales de HL7 (data-raw/ejemplos_r4.py)

ejemplo_oficial <- function(linea) {
  e <- jsonlite::fromJSON(linea, simplifyVector = FALSE)
  destinos <- unlist(e$destinos)
  es_tipo <- grepl("^contained\\[[0-9]+\\]\\.resourceType$", destinos)
  columnas <- paste0("c", seq_along(destinos))
  e$datos <- as.data.frame(stats::setNames(e$valores, columnas))
  e$mapa <- fhir_mapa(e$recurso,
    stats::setNames(columnas[!es_tipo], destinos[!es_tipo]),
    constantes = stats::setNames(e$valores[es_tipo], destinos[es_tipo]))
  e
}

test_that("los ejemplos oficiales de HL7 se reconstruyen igual", {
  lineas <- readLines(gzfile(test_path("ejemplos-r4.ndjson.gz")), encoding = "UTF-8")
  # En CRAN, solo algunos: la bateria completa se ejecuta en desarrollo
  if (!identical(Sys.getenv("NOT_CRAN"), "true")) {
    lineas <- lineas[seq(1L, length(lineas), by = 10L)]
  }
  recursos <- character()
  for (linea in lineas) {
    e <- ejemplo_oficial(linea)
    archivo <- withr_tempfile(".ndjson")
    fhir_escribir(fhir_desde_tabla(e$datos, e$mapa), archivo)
    expect_identical(readLines(archivo, encoding = "UTF-8"), e$json, info = e$archivo)
    recursos <- c(recursos, e$recurso)
  }
  skip_on_cran()
  # HL7 no publica un ejemplo de estos recursos o los que hay se rechazan
  # (data-raw/ejemplos-r4-rechazados.txt)
  sin_ejemplo <- c("DeviceMetric", "DeviceUseStatement", "GuidanceResponse",
                   "SubstanceNucleicAcid", "SubstancePolymer", "SubstanceProtein",
                   "SubstanceReferenceInformation", "SubstanceSourceMaterial")
  expect_setequal(setdiff(fhir_mapa_recursos()$recurso, recursos), sin_ejemplo)
})

test_that("la lista de recursos distingue los verificados", {
  es <- fhir_mapa_recursos()
  en <- fhir_mapping_resources()
  expect_named(es, c("recurso", "nivel"))
  expect_named(en, c("resource", "level"))
  expect_identical(nrow(es), 143L)
  expect_identical(sum(es$nivel == "verificado"), 19L)
  expect_identical(es$nivel == "verificado", en$level == "verified")
  expect_false(any(c("Bundle", "Parameters", "Binary", "Resource",
                     "DomainResource") %in% es$recurso))
  # Todos admiten un mapa minimo
  for (r in es$recurso) expect_s3_class(fhir_mapa(r, c(id = "id")), "fhir_mapa")
  e <- tryCatch(fhir_mapping("Bundle", c(id = "id")), error = identity)
  expect_match(conditionMessage(e), "fhir_mapping_resources()", fixed = TRUE)
})

test_that("un recurso contained se declara con su tipo y se enlaza", {
  mapa <- fhir_mapa("MedicationRequest", c(id = "id", "subject.reference" = "paciente",
    "contained[0].id" = "id_med", "contained[0].code.text" = "med",
    "medicationReference.reference" = "ref", "medicationCodeableConcept.text" = "texto"),
    constantes = list(status = "active", intent = "order",
                      "contained[0].resourceType" = "Medication"),
    referencias = c("subject.reference" = "Patient"))
  d <- data.frame(id = c("r1", "r2"), paciente = "p1", id_med = c("m1", NA),
                  med = c("Amoxicilina", NA), ref = c("#m1", NA), texto = c(NA, "Ibuprofeno"))
  r <- fhir_desde_tabla(d, mapa)
  expect_identical(r[[1]]$contained, list(list(resourceType = "Medication", id = "m1",
                                               code = list(text = "Amoxicilina"))))
  expect_identical(r[[1]]$medicationReference$reference, "#m1")
  # Sin datos, el contained se omite
  expect_null(r[[2]]$contained)

  malo <- function(cambios, patron) {
    x <- d[1, ]
    x[names(cambios)] <- cambios
    e <- tryCatch(fhir_desde_tabla(x, mapa), error = identity)
    expect_s3_class(e, "fhirviews_error_mapeo")
    expect_match(conditionMessage(e), patron)
    expect_identical(e$fila, 1L)
  }
  malo(list(ref = NA, texto = "x"), "ninguna referencia")
  malo(list(id_med = NA), "id unico")
  malo(list(ref = "#"), "ninguna referencia")
  # Un enlace local sin su recurso contained
  malo(list(id_med = NA, med = NA, ref = "#m1"), "no corresponde a un recurso contained")
})

test_that("un contained respeta los tipos y las reglas de su recurso", {
  mapa <- function(tipo, ...) fhir_mapa("Condition", c(id = "id",
    "subject.reference" = "paciente", "contained[0].id" = "c"),
    constantes = c(list("contained[0].resourceType" = tipo), list(...)))
  d <- data.frame(id = "c1", paciente = "#p", c = "p")
  expect_identical(fhir_desde_tabla(d, mapa("Patient"))[[1]]$subject$reference, "#p")
  # subject de Condition admite Patient o Group, no Organization
  expect_error(fhir_desde_tabla(d, mapa("Organization")), "Organization",
               class = "fhirviews_error_mapeo")
  # Vocabulario y campos obligatorios del recurso contained
  expect_error(fhir_desde_tabla(d, mapa("Patient", "contained[0].gender" = "mujer")),
               "ValueSet", class = "fhirviews_error_mapeo")
  mapa_encuentro <- fhir_mapa("Condition", c(id = "id", "encounter.reference" = "paciente",
    "contained[0].id" = "c"), constantes = list("subject.display" = "Ficticio",
    "contained[0].resourceType" = "Encounter"))
  e <- tryCatch(fhir_desde_tabla(d, mapa_encuentro), error = identity)
  expect_match(e$campo, "contained[0].", fixed = TRUE)
  # Sin tipo declarado, con tipo inexistente o anidado
  malo <- function(...) expect_error(fhir_mapa("Condition", ...), class = "fhirviews_error_mapeo")
  malo(c(id = "id", "contained[0].id" = "c"))
  malo(c(id = "id"), constantes = list("contained[0].resourceType" = "Bundle"))
  malo(c(id = "id", "contained[0].contained[0].id" = "c"),
       constantes = list("contained[0].resourceType" = "Patient"))
  malo(c(id = "id", "contained[1].id" = "c"),
       constantes = list("contained[0].resourceType" = "Patient"))
})

test_that("un contained puede referirse al recurso que lo contiene", {
  mapa <- fhir_mapa("Patient", c(id = "id"), constantes = list(
    "contained[0].resourceType" = "Provenance", "contained[0].id" = "pr",
    "contained[0].target[0].reference" = "#",
    "contained[0].recorded" = "2026-01-14T10:00:00Z",
    "contained[0].agent[0].who.display" = "Registro"))
  r <- fhir_desde_tabla(data.frame(id = "p1"), mapa)
  expect_identical(r[[1]]$contained[[1]]$target[[1]]$reference, "#")
})

test_that("el campo resourceType de ExampleScenario se comprueba", {
  mapa <- function(tipo) fhir_mapa("ExampleScenario", c(id = "id"), constantes = list(
    status = "draft", "instance[0].resourceId" = "i1", "instance[0].resourceType" = tipo))
  d <- data.frame(id = "e1")
  expect_identical(fhir_desde_tabla(d, mapa("Patient"))[[1]]$instance[[1]]$resourceType, "Patient")
  expect_error(fhir_desde_tabla(d, mapa("Paciente")), "ValueSet",
               class = "fhirviews_error_mapeo")
})

test_that("los ejemplos SQL construyen los doce recursos verificados nuevos", {
  skip_if_not_installed("DBI")
  skip_if_not_installed("RSQLite")
  tipos <- character()
  for (ejemplo in ejemplos_sql_r4) {
    recursos <- ejecutar_ejemplo_sql(ejemplo)
    tipos <- c(tipos, vapply(recursos, `[[`, "", "resourceType"))
  }
  expect_true(all(c("Medication", "MedicationRequest", "MedicationDispense",
    "MedicationAdministration", "MedicationStatement", "AllergyIntolerance",
    "Procedure", "ServiceRequest", "Practitioner", "PractitionerRole",
    "Organization", "Location") %in% tipos))
})

test_that("el componente Rust acepta los mismos ejemplos oficiales", {
  componente <- componente_rust_pruebas()
  for (linea in readLines(gzfile(test_path("ejemplos-r4.ndjson.gz")), encoding = "UTF-8")) {
    e <- ejemplo_oficial(linea)
    archivo <- withr_tempfile(".ndjson")
    fhir_escribir(fhir_desde_tabla(e$datos, e$mapa, componente = componente), archivo)
    expect_identical(readLines(archivo, encoding = "UTF-8"), e$json, info = e$archivo)
  }
})

test_that("'#' solo designa al recurso principal desde un contained", {
  base <- list(status = "final", code.text = "x",
               "contained[0].resourceType" = "Patient", "contained[0].id" = "p",
               "subject.reference" = "#p")
  mapa <- fhir_mapa("Observation", c(id = "i"),
                    constantes = c(base, list("focus[0].reference" = "#")))
  expect_error(fhir_desde_tabla(data.frame(i = "a"), mapa), "contained",
               class = "fhirviews_error_mapeo")
})
