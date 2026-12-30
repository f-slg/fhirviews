# Uso en cualquier pais: versiones nacionales de la CIE-10, direcciones y
# extensiones de campos primitivos

internacional <- "http://hl7.org/fhir/sid/icd-10"
nacionales <- c(
  us = "http://hl7.org/fhir/sid/icd-10-cm", ca = "http://hl7.org/fhir/sid/icd-10-ca",
  nl = "http://hl7.org/fhir/sid/icd-10-nl", de = "http://fhir.de/CodeSystem/bfarm/icd-10-gm",
  de0 = "http://fhir.de/CodeSystem/dimdi/icd-10-gm",
  br = "http://www.saude.gov.br/fhir/r4/CodeSystem/BRCID10",
  kr = "http://www.hl7korea.or.kr/CodeSystem/kostat-kcd-8",
  jp = "http://jpfhir.jp/fhir/core/mhlw/CodeSystem/ICD10-2013-full")

diagnostico <- function(id, ...) {
  codigos <- list(...)
  list(resourceType = "Condition", id = id, subject = list(reference = "Patient/p"),
       code = list(coding = lapply(codigos, function(x) list(system = x[1], code = x[2]))))
}
diagnosticos_paises <- c(
  lapply(names(nacionales), function(p) diagnostico(p, c(nacionales[[p]], "A90"))),
  list(diagnostico("oms", c(internacional, "A91")),
       diagnostico("dos", c(nacionales[["us"]], "A90"), c(internacional, "A91")),
       diagnostico("mixto", c(internacional, "J10"), c(nacionales[["de"]], "A90")),
       diagnostico("fuera", c(nacionales[["br"]], "J10")),
       diagnostico("otro", c("http://ejemplo.org/icd-10", "A90")),
       # Parte del nombre de un sistema de la lista
       diagnostico("parte", c("http://hl7.org/fhir/sid/icd-10-c", "A90"))))

test_that("las vistas de diagnosticos reconocen las versiones nacionales de la CIE-10", {
  d <- vista_ejecutar(diagnosticos_paises, vista_plantilla("diagnosticos"))
  rownames(d) <- d$id
  expect_identical(d[names(nacionales), "cie10"], rep("A90", length(nacionales)))
  expect_identical(d[names(nacionales), "origen_cie10"], unname(nacionales))
  expect_identical(d[c("oms", "dos", "mixto"), "cie10"], c("A91", "A91", "J10"))
  expect_identical(d[c("dos", "otro"), "origen_cie10"], c(internacional, NA))
  expect_identical(d[c("otro", "parte"), "cie10"], c(NA_character_, NA))

  n <- vista_ejecutar(diagnosticos_paises, vista_plantilla("notificacion_obligatoria"))
  expect_identical(n$id, c(names(nacionales), "oms", "dos", "mixto"))
  expect_identical(n$categoria, c(rep("A90", length(nacionales)), "A91", "A91", "A90"))
  expect_identical(n$origen_cie10[n$id == "mixto"], nacionales[["de"]])
})

test_that("la lista de versiones nacionales se puede cambiar o vaciar", {
  n <- vista_ejecutar(diagnosticos_paises, vista_plantilla("notificacion_obligatoria",
    constantes = list(sistemas_cie10_nacionales = "")))
  expect_identical(n$id, c("oms", "dos"))
  n <- vista_ejecutar(diagnosticos_paises, vista_plantilla("notificacion_obligatoria",
    constantes = list(sistemas_cie10_nacionales = "http://ejemplo.org/icd-10")))
  expect_identical(n$id, c("oms", "dos", "otro"))
})

test_that("pacientes da distrito y estado sin quitar canton y provincia", {
  p <- list(list(resourceType = "Patient", id = "p", address = list(
    list(use = "home", city = "Campinas", district = "Centro", state = "SP", country = "BR"))))
  x <- vista_ejecutar(p, vista_plantilla("pacientes"))
  expect_identical(c(x$distrito, x$estado), c("Centro", "SP"))
  expect_identical(c(x$canton, x$provincia), c("Centro", "SP"))
  en <- view_run(p, view_template("patients"))
  expect_identical(c(en$district, en$state, en$province), c("Centro", "SP", "SP"))
})

test_that("las vistas en ingles y en espanol dan los mismos diagnosticos", {
  for (v in list(c("conditions", "diagnosticos"),
                 c("notifiable_conditions", "notificacion_obligatoria"))) {
    expect_identical(unname(as.list(view_run(diagnosticos_paises, view_template(v[1])))),
                     unname(as.list(vista_ejecutar(diagnosticos_paises, vista_plantilla(v[2])))))
  }
})

genero <- "http://fhir.de/StructureDefinition/gender-amtlich-de"
mapa_genero <- function(...) {
  fhir_mapa("Patient",
    campos = c(id = "id", gender = "sexo", "_gender.extension[0].valueCoding.code" = "oficial", ...),
    constantes = list("_gender.extension[0].url" = genero,
      "_gender.extension[0].valueCoding.system" = "http://fhir.de/CodeSystem/gender-amtlich-de"))
}

test_that("un campo primitivo admite extensiones", {
  datos <- data.frame(id = c("a", "b"), sexo = c("other", "male"), oficial = c("D", NA))
  r <- fhir_desde_tabla(datos, mapa_genero())
  expect_identical(attr(r, "fuente")[1], paste0(
    '{"resourceType":"Patient","id":"a","gender":"other","_gender":{"extension":[{"valueCoding":',
    '{"code":"D","system":"http://fhir.de/CodeSystem/gender-amtlich-de"},"url":"', genero, '"}]}}'))
  # Sin dato en la fila no queda una extension con solo sus constantes
  expect_identical(attr(r, "fuente")[2], '{"resourceType":"Patient","id":"b","gender":"male"}')
  v <- vista_crear("Patient", c(
    oficial = sprintf("gender.extension('%s').value.ofType(Coding).code", genero)))
  expect_identical(vista_ejecutar(r, v)$oficial, c("D", NA))
  expect_identical(nrow(fhir_mapa_revisar(datos, mapa_genero())), 0L)
})

test_that("valores y extensiones de una lista conservan su posicion", {
  mapa <- fhir_mapa("Patient",
    campos = c(id = "id", "name[0].prefix[0]" = "p0", "name[0].prefix[1]" = "p1",
               "name[0]._prefix[1].extension[0].valueCode" = "q1"),
    constantes = list("name[0]._prefix[1].extension[0].url" =
      "http://hl7.org/fhir/StructureDefinition/iso21090-EN-qualifier"))
  datos <- data.frame(id = c("a", "b", "c", "d"), p0 = c("Sra.", NA, NA, NA),
                      p1 = c("Dra.", "Dra.", "Dra.", NA), q1 = c("AC", "AC", NA, "AC"))
  n <- lapply(attr(fhir_desde_tabla(datos, mapa), "fuente"), function(x)
    jsonlite::fromJSON(x, simplifyVector = FALSE)$name[[1]])
  expect_identical(n[[1]]$prefix, list("Sra.", "Dra."))
  expect_null(n[[1]][["_prefix"]][[1]])
  expect_identical(n[[1]][["_prefix"]][[2]]$extension[[1]]$valueCode, "AC")
  expect_identical(n[[2]]$prefix, list("Dra."))
  expect_length(n[[2]][["_prefix"]], 1L)
  expect_identical(n[[3]], list(prefix = list("Dra.")))
  expect_identical(names(n[[4]]), "_prefix")
})

test_that("las extensiones conviven con decimales y recursos contained", {
  mapa <- fhir_mapa("MedicationRequest",
    campos = c(id = "id", "contained[0].amount.numerator.value" = "n",
               "_authoredOn.extension[0].valueDecimal" = "n"),
    constantes = list(status = "active", intent = "order", "subject.reference" = "Patient/p",
      "contained[0].resourceType" = "Medication", "contained[0].id" = "m",
      "medicationReference.reference" = "#m", "_authoredOn.extension[0].url" = "http://e.org/x"))
  r <- attr(fhir_desde_tabla(data.frame(id = "a", n = "1.50"), mapa), "fuente")
  expect_match(r, '"numerator":{"value":1.50}', fixed = TRUE)
  expect_match(r, '"_authoredOn":{"extension":[{"valueDecimal":1.50,', fixed = TRUE)
})

test_that("una extension puede explicar la falta de un valor obligatorio", {
  ausente <- list("_status.extension[0].url" =
    "http://hl7.org/fhir/StructureDefinition/data-absent-reason",
    "_status.extension[0].valueCode" = "unknown", "code.text" = "Peso")
  r <- fhir_desde_tabla(data.frame(id = "o"), fhir_mapa("Observation", c(id = "id"), ausente))
  expect_match(attr(r, "fuente"), '"_status":{"extension":[{', fixed = TRUE)
  expect_error(fhir_desde_tabla(data.frame(id = "o"),
    fhir_mapa("Observation", c(id = "id"), ausente["code.text"])), class = "fhirviews_error_mapeo")
})

test_that("se rechazan extensiones de primitivos mal formadas", {
  malo <- function(destino, ...) expect_error(
    fhir_mapa("Patient", c(id = "id", stats::setNames("x", destino), ...)),
    class = "fhirviews_error_mapeo")
  malo("_name[0].extension[0].valueString")
  malo("_id.extension[0].valueString")
  malo("_inexistente.extension[0].valueString")
  malo("__gender.extension[0].valueString")
  malo("_gender")
  malo("_gender.valueString")
  malo("text._div.extension[0].valueString")
  malo("extension[0]._url.extension[0].valueString")
  malo("name[0]._given[0].extension[0].valueString", "name[0].given[]" = "y")
  # Las extensiones se validan como las demas
  expect_error(fhir_desde_tabla(data.frame(id = "a", o = "D"),
    fhir_mapa("Patient", c(id = "id", "_gender.extension[0].valueCode" = "o"))),
    class = "fhirviews_error_mapeo")
})

test_that("una extension sin dato en la fila no se escribe", {
  datos <- data.frame(id = c("a", "b", "c"), x = c("uno", NA, ""), y = c("dos", "tres", NA))
  una <- fhir_from_table(datos, fhir_mapping("Patient",
    fields = c(id = "id", "extension[0].valueString" = "x"),
    constants = list("extension[0].url" = "http://e.org/x")))
  expect_identical(una[[1]]$extension[[1]]$valueString, "uno")
  expect_null(una[[2]][["extension"]])
  expect_null(una[[3]][["extension"]])
  # Anidadas: cada parte se omite por separado, y el conjunto si no queda ninguna
  dos <- fhir_from_table(datos, fhir_mapping("Patient",
    fields = c(id = "id", "extension[0].extension[0].valueString" = "x",
               "extension[0].extension[1].valueString" = "y"),
    constants = list("extension[0].url" = "http://e.org/x",
                     "extension[0].extension[0].url" = "uno",
                     "extension[0].extension[1].url" = "dos")))
  urls <- function(r) vapply(r$extension[[1]]$extension, `[[`, "", "url")
  expect_identical(urls(dos[[1]]), c("uno", "dos"))
  expect_identical(urls(dos[[2]]), "dos")
  expect_null(dos[[3]][["extension"]])
  # Una extension formada solo por constantes va en todas las filas
  fija <- fhir_from_table(datos, fhir_mapping("Patient", fields = c(id = "id"),
    constants = list("extension[0].url" = "http://e.org/x", "extension[0].valueCode" = "z")))
  expect_true(all(vapply(fija, function(r) r$extension[[1]]$valueCode == "z", TRUE)))
})

skip_on_cran()
skip_if_not_installed("DBI")
skip_if_not_installed("duckdb", "1.5.5")
skip_if_not(tryCatch({
  con <- conectar_duckdb()
  cargar_json_duckdb(con)
  DBI::dbDisconnect(con)
  TRUE
}, error = function(e) FALSE), "the DuckDB json extension is not available")

test_that("V8 y DuckDB dan los mismos diagnosticos de cada pais", {
  for (k in list(NULL, list(sistemas_cie10_nacionales = ""))) {
    for (n in c("diagnosticos", "notificacion_obligatoria")) {
      v <- vista_plantilla(n, constantes = k)
      expect_identical(as.list(vista_ejecutar_duckdb(diagnosticos_paises, v)),
                       as.list(vista_ejecutar(diagnosticos_paises, v)))
    }
  }
})
