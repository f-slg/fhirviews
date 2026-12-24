paciente <- list(resourceType = "Patient", id = "p1")
observacion <- list(resourceType = "Observation", id = "o1", status = "final")

test_that("concatenar acumuladores vacios conserva los literales decimales", {
  texto <- '{"resourceType":"Observation","id":"o1","status":"final","code":{"text":"Ficticio"},"valueQuantity":{"value":72.00}}'
  r <- fhir_recursos(texto)
  unido <- c(fhir_recursos(NULL), r, fhir_recursos(NULL))
  expect_identical(attr(unido, "fuente"), attr(r, "fuente"))
  expect_equal(vista_fhirpath(unido, "valueQuantity.value.lowBoundary()"), 71.995)
  archivo <- withr_tempfile()
  fhir_escribir(unido, archivo)
  expect_match(readLines(archivo), '"value":72.00', fixed = TRUE)
  expect_identical(c(fhir_recursos(NULL), fhir_recursos(NULL)), fhir_recursos(NULL))
})

test_that("acepta un recurso, una lista y un Bundle", {
  r <- fhir_recursos(paciente)
  expect_s3_class(r, "fhir_recursos")
  expect_length(r, 1L)

  expect_length(fhir_recursos(list(paciente, observacion)), 2L)

  bundle <- list(resourceType = "Bundle", type = "searchset",
                 entry = list(list(resource = paciente),
                              list(fullUrl = "sin-recurso"),
                              list(resource = observacion)))
  r <- fhir_recursos(bundle)
  expect_length(r, 2L)
  expect_identical(r[[2]]$id, "o1")

  # Una lista que mezcla Bundles y recursos
  expect_length(fhir_recursos(list(bundle, paciente)), 3L)
})

test_that("acepta JSON, NDJSON y archivos", {
  json <- '{"resourceType": "Patient", "id": "p1"}'
  expect_identical(fhir_recursos(json)[[1]]$id, "p1")

  arreglo <- '[{"resourceType": "Patient", "id": "p1"},
               {"resourceType": "Patient", "id": "p2"}]'
  expect_length(fhir_recursos(arreglo), 2L)

  ndjson <- paste('{"resourceType": "Patient", "id": "p1"}',
                  '{"resourceType": "Patient", "id": "p2"}', "", sep = "\n")
  expect_length(fhir_recursos(ndjson), 2L)

  vector <- c('{"resourceType": "Patient", "id": "p1"}',
              '{"resourceType": "Patient", "id": "p2"}')
  expect_length(fhir_recursos(vector), 2L)

  archivo <- withr_tempfile(".ndjson")
  writeLines(vector, archivo)
  expect_length(fhir_recursos(archivo), 2L)

  archivo_json <- withr_tempfile(".json")
  writeLines(arreglo, archivo_json)
  expect_length(fhir_recursos(archivo_json), 2L)
})

test_that("combina y subdivide conservando la clase", {
  r <- c(fhir_recursos(paciente), observacion)
  expect_s3_class(r, "fhir_recursos")
  expect_length(r, 2L)
  expect_s3_class(r[2], "fhir_recursos")
  expect_output(print(r), "2 recursos")
})

test_that("da errores claros", {
  expect_error(fhir_recursos(1:3), class = "fhirviews_error")
  expect_error(fhir_recursos(list(id = "x")), class = "fhirviews_error")
  expect_error(fhir_recursos("{no es json"), class = "fhirviews_error")
  expect_error(fhir_recursos("[1, 2, 3]"), "No se reconoce un recurso",
               class = "fhirviews_error")
  expect_error(fhir_recursos(list(42)), "No se reconoce un recurso",
               class = "fhirviews_error")
})

test_that("la fuente alineada marca un texto por recurso", {
  b1 <- paste0('{"resourceType":"Bundle","type":"searchset","entry":',
               '[{"resource":{"resourceType":"Patient","id":"p1"}}]}')
  r <- fhir_recursos(b1)
  expect_length(r, 1L)
  expect_false(is.null(attr(r, "fuente")))
  expect_null(fuente_alineada(r))
  expect_length(fuente_alineada(fhir_recursos(
    '{"resourceType":"Patient","id":"p1"}')), 1L)
  nd <- c('{"resourceType":"Patient","id":"a"}', b1)
  expect_null(fuente_alineada(fhir_recursos(nd)))
  expect_length(fuente_alineada(fhir_recursos(nd[1])), 1L)
  expect_null(fuente_alineada(c(fhir_recursos(nd[1]), fhir_recursos(b1))))
  expect_length(fuente_alineada(c(fhir_recursos(nd[1]), fhir_recursos(nd[1]))),
                2L)
  expect_length(fuente_alineada(fhir_recursos(nd[1])[1]), 1L)
})

test_that("un subconjunto conserva el texto original y sus decimales", {
  obs <- sprintf(paste0('{"resourceType":"Observation","id":"o%d",',
                        '"valueQuantity":{"value":%d.50}}'), 1:3, 1:3)
  r <- fhir_recursos(obs)
  s <- r[c(3, 1)]
  expect_identical(attr(s, "fuente"), obs[c(3, 1)])
  archivo <- tempfile(fileext = ".ndjson")
  on.exit(unlink(archivo))
  fhir_escribir(s, archivo)
  expect_match(readLines(archivo), "\"value\":[31]\\.50")
  expect_identical(attr(r[c(TRUE, FALSE, TRUE)], "fuente"), obs[c(1, 3)])
  expect_identical(attr(r[-1], "fuente"), obs[-1])
  expect_length(r[0], 0L)
  # Fuera de rango no hay texto
  expect_null(attr(r[3:4], "fuente"))
})

test_that("un subconjunto de Bundles o arreglos conserva los decimales", {
  obs <- sprintf(paste0('{"resourceType":"Observation","id":"o%d",',
                        '"valueQuantity":{"value":%d.50}}'), 1:4, 1:4)
  bundle <- sprintf(paste0(
    '{"resourceType":"Bundle","entry":[{"resource":%s},{"resource":null},',
    '{"fullUrl":"x"},{"resource":%s}]}'), obs[1], obs[2])
  arreglo <- sprintf("[%s,%s]", obs[3], obs[4])
  r <- fhir_recursos(c(bundle, arreglo))
  completa <- attr(r, "fuente")
  expect_identical(attr(r[c(4, 1)], "fuente"), obs[c(4, 1)])
  expect_identical(vapply(r[c(4, 1)], `[[`, "", "id"), c("o4", "o1"))
  expect_identical(attr(r, "fuente"), completa)
  expect_null(attr(r[4:5], "fuente"))

  # Los Bundles se separan una sola vez, tambien entre copias
  m <- motor_actual()
  original <- m$recursos_json
  llamadas <- 0L
  m$recursos_json <- function(...) {
    llamadas <<- llamadas + 1L
    original(...)
  }
  .fhirviews$motores$v8 <- m
  on.exit(.fhirviews$motores$v8$recursos_json <- original, add = TRUE)
  x <- fhir_recursos(c(bundle, arreglo))
  copia <- x
  for (i in seq_along(x)) expect_identical(attr(x[i], "fuente"), obs[i])
  expect_identical(attr(copia[2], "fuente"), obs[2])
  expect_identical(llamadas, 1L)

  # Al modificar la lista se descarta el texto; c() lo combina
  copia[[1]] <- list(resourceType = "Patient", id = "p")
  expect_null(attr(copia[1], "fuente"))
  expect_identical(attr(x[1], "fuente"), obs[1])
  unidos <- c(x, fhir_recursos(obs[1]))
  expect_identical(attr(unidos[c(5, 2)], "fuente"), obs[c(1, 2)])
})
