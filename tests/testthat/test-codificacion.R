latin1 <- function(x) iconv(x, "UTF-8", "latin1", toRaw = TRUE)[[1]]
paciente <- function(id) {
  sprintf('{"resourceType":"Patient","id":"%s","name":[{"family":"Mu\u00f1oz"}]}', id)
}

test_that("un archivo que no esta en UTF-8 da un error con su linea", {
  nd <- withr_tempfile(".ndjson")
  writeBin(c(charToRaw('{"resourceType":"Patient","id":"a"}\n'), latin1(paciente("b"))), nd)
  vista <- vista_crear("Patient", c(apellido = "name.family.first()"))
  e <- expect_error(fhir_recursos(nd), class = "fhirviews_error_codificacion")
  expect_match(conditionMessage(e), "2", fixed = TRUE)
  expect_error(vista_ejecutar(nd, vista), class = "fhirviews_error_codificacion")
  # La linea cuenta desde el inicio del archivo y no desde el bloque
  e <- expect_error(vista_ejecutar_lotes(nd, vista, function(x, i) NULL, tamano_lote = 1),
                    class = "fhirviews_error_codificacion")
  expect_match(conditionMessage(e), "2", fixed = TRUE)
  expect_error(vista_ejecutar_lotes(nd, vista, function(x, i) NULL, estricto = TRUE),
               class = "fhirviews_error_lotes")

  js <- withr_tempfile(".json")
  writeBin(latin1(paciente("b")), js)
  expect_error(fhir_recursos(js), class = "fhirviews_error_codificacion")
  writeBin(iconv(paciente("b"), "UTF-8", "UTF-16LE", toRaw = TRUE)[[1]], js)
  expect_error(fhir_recursos(js), class = "fhirviews_error_codificacion")
})

test_that("UTF-8 con BOM, comprimido o vacio se sigue leyendo", {
  js <- withr_tempfile(".json")
  writeBin(c(as.raw(c(0xef, 0xbb, 0xbf)), charToRaw(enc2utf8(paciente("a")))), js)
  expect_identical(fhir_recursos(js)[[1]]$name[[1]]$family, "Mu\u00f1oz")
  nd <- withr_tempfile(".ndjson")
  file.copy(js, nd)
  vista <- vista_crear("Patient", c(apellido = "name.family.first()"))
  expect_identical(vista_ejecutar(nd, vista)$apellido, "Mu\u00f1oz")
  vista <- vista_leer(list(resource = "Patient", select = list(list(column = list(
    list(name = "apellido", path = "name.family.first()", type = "string"))))))
  apellidos <- NULL
  vista_ejecutar_lotes(nd, vista, function(x, i) apellidos <<- x$apellido, estricto = TRUE)
  expect_identical(apellidos, "Mu\u00f1oz")
  gz <- withr_tempfile(".ndjson.gz")
  con <- gzfile(gz, "wb")
  writeBin(charToRaw(enc2utf8(paciente("a"))), con)
  close(con)
  expect_identical(fhir_recursos(gz)[[1]]$name[[1]]$family, "Mu\u00f1oz")
  file.create(js)
  expect_length(fhir_recursos(js), 0L)
})

test_that("una tabla con Latin-1 sin declarar no danha las tildes", {
  mapa <- fhir_mapa("Patient", c(id = "id", "name[0].family" = "f", "name[0].given[]" = "g"))
  mala <- rawToChar(latin1("Mu\u00f1oz"))
  skip_if(validEnc(mala), "R cannot detect the encoding in this locale")
  tabla <- function(f, g) {
    d <- data.frame(id = c("a", "b"), f = f)
    d$g <- g
    d
  }
  e <- expect_error(fhir_desde_tabla(tabla(c("x", mala), list("y", "y")), mapa),
                    class = "fhirviews_error_mapeo")
  expect_identical(e$fila, 2L)
  expect_identical(e$campo, "name[0].family")
  expect_error(fhir_desde_tabla(tabla(c("x", "x"), list("y", c("y", mala))), mapa),
               class = "fhirviews_error_mapeo")
  expect_identical(fhir_mapa_revisar(tabla(c("x", mala), list("y", "y")), mapa)$fila, 2L)
  # Declarado como latin1, R lo convierte
  declarada <- iconv("Mu\u00f1oz", "UTF-8", "latin1")
  r <- fhir_desde_tabla(tabla(c("x", declarada), list("y", "y")), mapa)
  expect_true(grepl("Mu\u00f1oz", attr(r, "fuente")[2], fixed = TRUE))
})

test_that("los enteros grandes se escriben exactos o dan un error", {
  mapa <- fhir_mapa("Observation", c(id = "id", "valueQuantity.value" = "v"),
                    constantes = list(status = "final", "code.text" = "x"))
  texto <- function(v) attr(fhir_desde_tabla(data.frame(id = "a", v = v), mapa), "fuente")
  expect_match(texto(1234567890123456), '"value":1234567890123456}', fixed = TRUE)
  expect_match(texto(-9007199254740991), '"value":-9007199254740991}', fixed = TRUE)
  expect_match(texto(0.1 + 0.2), '"value":0.3}', fixed = TRUE)
  expect_match(texto("123456789012345678901.50"), "123456789012345678901.50", fixed = TRUE)
  expect_error(texto(123456789012345678901), class = "fhirviews_error_mapeo")
})

test_that("un texto libre que empieza por # no enlaza un contained", {
  mapa <- fhir_mapa("MedicationRequest", c(
    id = "id", "medicationReference.reference" = "ref", "note[0].text" = "nota",
    "contained[0].id" = "c", "instantiatesUri[0]" = "u"),
    constantes = list("contained[0].resourceType" = "Medication", status = "active",
                      intent = "order", "subject.display" = "Ficticio"))
  crear <- function(ref, nota = "z", u = NA_character_) {
    fhir_desde_tabla(data.frame(id = "a", ref = ref, nota = nota, c = "m", u = u), mapa)
  }
  expect_error(crear("Medication/9", nota = "#m"), class = "fhirviews_error_mapeo")
  expect_length(crear("#m"), 1L)
  expect_length(crear("Medication/9", u = "#m"), 1L)
})

test_that("una lista vacia de parametros equivale a no darla", {
  skip_if_not_installed("DBI")
  skip_if_not_installed("RSQLite")
  con <- DBI::dbConnect(RSQLite::SQLite(), ":memory:")
  on.exit(DBI::dbDisconnect(con))
  mapa <- fhir_mapa("Patient", c(id = "id"))
  expect_length(fhir_desde_sql(con, "SELECT 'a' AS id", mapa, parametros = list()), 1L)
  n <- fhir_desde_sql_lotes(con, "SELECT 'a' AS id", mapa, function(x, i) NULL,
                            parametros = list())
  expect_equal(n$recursos, 1)
})
