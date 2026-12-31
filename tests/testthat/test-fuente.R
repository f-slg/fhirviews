# Los atributos sobreviven a rapply(): el texto original no debe volver a salir.

paciente_original <- function() {
  fhir_recursos(c(
    '{"resourceType":"Patient","id":"p1","name":[{"family":"PEREZ"}]}',
    '{"resourceType":"Patient","id":"p2","name":[{"family":"GOMEZ"}]}'))
}
ocultar <- function(x) {
  rapply(x, function(v) if (v %in% c("PEREZ", "GOMEZ")) "OCULTO" else v,
         classes = "character", how = "replace")
}
vista_apellido <- list(resource = "Patient", select = list(list(column = list(
  list(name = "apellido", path = "name.family")))))
escrito <- function(x, ...) {
  f <- tempfile()
  on.exit(unlink(f))
  fhir_escribir(x, f, ...)
  paste(readLines(f), collapse = "")
}

test_that("un recurso modificado con rapply() no recupera sus datos originales", {
  r <- ocultar(paciente_original())
  expect_s3_class(r, "fhir_recursos")
  for (formato in c("ndjson", "json")) {
    expect_no_match(escrito(r, formato = formato), "PEREZ|GOMEZ")
    expect_match(escrito(r, formato = formato), "OCULTO")
  }
  expect_identical(vista_ejecutar(r, vista_apellido)$apellido, rep("OCULTO", 2))
  expect_no_match(escrito(r[1]), "PEREZ|GOMEZ")
  expect_no_match(escrito(c(r, fhir_recursos('{"resourceType":"Patient","id":"p3"}'))),
                  "PEREZ|GOMEZ")
  expect_null(attr(fhir_recursos(r), "fuente"))
  expect_no_match(paste(readLines(escribir_ndjson_temporal(r)), collapse = ""),
                  "PEREZ|GOMEZ")
})

test_that("tampoco si los recursos venian de un Bundle", {
  b <- paste0('{"resourceType":"Bundle","type":"collection","entry":[{"resource":',
              '{"resourceType":"Patient","id":"p1","name":[{"family":"PEREZ"}]}}]}')
  r <- fhir_recursos(b)
  r[1] # en la version de desarrollo, separa y guarda los textos del Bundle
  r <- ocultar(r)
  expect_no_match(escrito(r), "PEREZ")
  expect_no_match(escrito(r[1]), "PEREZ")
})

test_that("una respuesta del servidor modificada no recupera su texto", {
  json <- '{"resourceType":"Patient","id":"p1","name":[{"family":"PEREZ"}]}'
  resp <- nueva_respuesta(list(datos = parsear_json(json), estado = 200L,
                               cabeceras = list(), texto = json))
  expect_identical(attr(fhir_recursos(resp), "fuente"), json)
  expect_no_match(escrito(ocultar(resp)), "PEREZ")
  resp$name[[1]]$family <- "OCULTO"
  expect_no_match(escrito(resp), "PEREZ")
})

test_that("sin cambios se conservan el texto y los decimales originales", {
  json <- paste0('{"resourceType":"Observation","id":"o1","status":"final",',
                 '"valueQuantity":{"value":72.00}}')
  r <- fhir_recursos(json)
  expect_match(escrito(r), "72.00", fixed = TRUE)
  igual <- rapply(r, identity, how = "replace")
  expect_match(escrito(igual), "72.00", fixed = TRUE)
  f <- tempfile()
  on.exit(unlink(f))
  saveRDS(r, f)
  expect_match(escrito(readRDS(f)), "72.00", fixed = TRUE)
  expect_identical(fhir_recursos(json), fhir_recursos(json))
})

test_that("Bundles y envios al servidor usan los datos modificados", {
  r <- ocultar(paciente_original())
  expect_no_match(attr(fhir_bundle(r), "fuente"), "PEREZ|GOMEZ")
  expect_no_match(escrito(fhir_bundle(r)), "PEREZ|GOMEZ")
  uno <- ocultar(paciente_original()[1])
  expect_no_match(leer_recurso(uno)$json, "PEREZ")
  expect_match(leer_recurso(uno)$json, "OCULTO")
})
