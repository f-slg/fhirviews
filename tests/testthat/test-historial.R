# Historial, conteo y parches contra un servidor simulado

entrada <- function(id, version, metodo = "PUT", estado = "200 OK") {
  list(fullUrl = paste0(base, "/Patient/", id),
       resource = c(paciente(id), list(meta = list(
         versionId = version, lastUpdated = paste0("2025-06-0", version, "T10:00:00Z")))),
       request = list(method = metodo, url = paste0("Patient/", id)),
       response = list(status = estado, etag = paste0("W/\"", version, "\"")))
}

borrada <- list(
  request = list(method = "DELETE", url = "Patient/p1/_history/3"),
  response = list(status = "204", etag = "W/\"3\"",
                  lastModified = "2025-06-03T10:00:00Z"))

historial <- function(..., siguiente = NULL) {
  c(list(resourceType = "Bundle", type = "history", total = 3L),
    if (!is.null(siguiente)) {
      list(link = list(list(relation = "next", url = siguiente)))
    },
    list(entry = list(...)))
}

ultima <- function(p) p$lista[[length(p$lista)]]

test_that("el historial sigue las paginas y conserva los borrados", {
  p <- simular(function(req, ruta) {
    if (grepl("pagina=2", ruta)) {
      return(respuesta_fhir(historial(entrada("p1", "1", "POST", "201 Created"))))
    }
    respuesta_fhir(historial(borrada, entrada("p1", "2"),
                             siguiente = paste0(base, "?pagina=2")))
  })
  con <- con_simulada(token = "secreto")
  h <- fhir_historial(con, "Patient", "p1", progreso = FALSE)
  expect_match(p$lista[[1]]$url, "/Patient/p1/_history$")
  expect_length(p$lista, 2L)
  expect_s3_class(h, c("fhir_historial", "data.frame"), exact = TRUE)
  expect_named(h, c("tipo", "id", "version", "actualizado", "metodo", "estado",
                    "borrado", "recurso"))
  expect_identical(h$tipo, rep("Patient", 3))
  expect_identical(h$id, rep("p1", 3))
  expect_identical(h$version, c("3", "2", "1"))
  expect_identical(h$actualizado, paste0("2025-06-0", 3:1, "T10:00:00Z"))
  expect_identical(h$metodo, c("DELETE", "PUT", "POST"))
  expect_identical(h$estado, c(204L, 200L, 201L))
  expect_identical(h$borrado, c(TRUE, FALSE, FALSE))
  expect_null(h$recurso[[1]])
  expect_identical(h$recurso[[3]]$meta$versionId, "1")
  expect_identical(attr(h, "total"), 3L)
  recursos <- attr(h, "recursos")
  expect_s3_class(recursos, "fhir_recursos")
  expect_length(recursos, 2L)
  expect_null(attr(recursos, "entradas"))
  expect_identical(
    vista_ejecutar(recursos, vista_crear("Patient", c(v = "meta.versionId")))$v,
    c("2", "1"))
  expect_identical(nrow(fhir_historial(con, "Patient", "p1", max_paginas = 1,
                                       progreso = FALSE)), 2L)
})

test_that("el token no sale del servidor al paginar el historial", {
  p <- simular(function(req, ruta) {
    if (grepl("otro.test", req$url)) return(respuesta_fhir(historial(borrada)))
    respuesta_fhir(historial(entrada("p1", "1"),
                             siguiente = "https://otro.test/fhir?pagina=2"))
  })
  fhir_historial(con_simulada(token = "secreto"), progreso = FALSE)
  expect_false(is.null(p$lista[[1]]$headers$Authorization))
  expect_null(p$lista[[2]]$headers$Authorization)
})

test_that("hay historial de una instancia, de un tipo y del servidor", {
  p <- simular(function(req, ruta) respuesta_fhir(historial(borrada)))
  con <- con_simulada()
  ruta <- function(...) {
    fhir_historial(con, ..., progreso = FALSE)
    utils::URLdecode(sub(base, "", ultima(p)$url, fixed = TRUE))
  }
  expect_identical(ruta(), "/_history")
  expect_identical(ruta("Patient"), "/Patient/_history")
  expect_identical(ruta("Patient/p1"), "/Patient/p1/_history")
  expect_identical(ruta("Patient", 100000), "/Patient/100000/_history")
  expect_identical(ruta(paciente("p1")), "/Patient/p1/_history")
  expect_identical(
    ruta("Patient", desde = as.Date("2025-06-01"), parametros = list(`_count` = 5)),
    "/Patient/_history?_count=5&_since=2025-06-01T00:00:00Z")
  expect_identical(
    ruta(desde = as.POSIXct("2025-06-01 10:00:00", tz = "America/Guayaquil")),
    "/_history?_since=2025-06-01T15:00:00Z")
  n <- length(p$lista)
  expect_error(fhir_historial(con, id = "p1"), "recurso", class = "fhirviews_error")
  for (malo in list("Patient/", "Patient/p1/_history/2", "Patient?name=x", "")) {
    expect_error(fhir_historial(con, malo), class = "fhirviews_error")
  }
  expect_error(fhir_historial(con, list(resourceType = "Patient")), "id",
               class = "fhirviews_error")
  expect_error(fhir_historial(con, "Patient", "p1/x"), class = "fhirviews_error")
  expect_error(fhir_historial(con, "Patient", desde = 5), "desde",
               class = "fhirviews_error")
  expect_length(p$lista, n)
})

test_that("un historial vacio o incompleto tambien es una tabla", {
  respuesta <- list(resourceType = "Bundle", type = "history")
  simular(function(req, ruta) respuesta_fhir(respuesta))
  con <- con_simulada()
  h <- fhir_historial(con, progreso = FALSE)
  expect_identical(dim(h), c(0L, 8L))
  expect_identical(unname(vapply(h, typeof, "")),
                   c(rep("character", 5), "integer", "logical", "list"))
  expect_output(print(h), "0 rows")
  expect_length(attr(h, "recursos"), 0L)

  # Sin request ni etag: lo que se sabe sale de las URL
  respuesta <- historial(
    list(fullUrl = paste0(base, "/Observation/o1")),
    list(response = list(status = "204",
                         location = paste0(base, "/Patient/p9/_history/7"))),
    list(fullUrl = "urn:uuid:1", resource = paciente("p2")))
  h <- fhir_historial(con, progreso = FALSE)
  expect_identical(h$tipo, c("Observation", "Patient", "Patient"))
  expect_identical(h$id, c("o1", "p9", "p2"))
  expect_identical(h$version, c(NA, "7", NA))
  expect_identical(h$metodo, rep(NA_character_, 3))
  expect_identical(h$borrado, c(TRUE, TRUE, FALSE))
  expect_output(print(h), "columna `recurso`")
  expect_false(any(grepl("resourceType", capture.output(print(h)))))

  respuesta <- paciente("p1")
  expect_error(fhir_historial(con, progreso = FALSE), "Bundle",
               class = "fhirviews_error")
})

test_that("fhir_contar pide solo el total", {
  respuesta <- list(resourceType = "Bundle", type = "searchset", total = 0L)
  p <- simular(function(req, ruta) respuesta_fhir(respuesta))
  con <- con_simulada()
  expect_identical(fhir_contar(con, "Patient"), 0L)
  expect_match(ultima(p)$url, "/Patient\\?_summary=count$")
  respuesta$total <- 3000000000
  expect_equal(fhir_contar(con, "Patient", family = "x", `_count` = 5,
                           parametros = list(`_include:iterate` = "Patient:link",
                                             `_summary` = "true", `_sort` = "name",
                                             `_lastUpdated` = as.Date("2025-06-01"))),
               3e9)
  expect_match(ultima(p)$url,
               "\\?family=x&_lastUpdated=2025-06-01&_summary=count$")
  expect_error(fhir_contar(con, "Patient", list(a = 1)), "nombre",
               class = "fhirviews_error")
  respuesta$total <- NULL
  expect_error(fhir_contar(con, "Patient"), "Bundle.total",
               class = "fhirviews_error")
  respuesta <- paciente("p1")
  expect_error(fhir_contar(con, "Patient"), "Bundle", class = "fhirviews_error")
})

test_that("fhir_parchar envia JSON Patch", {
  skip_if_not_installed("httpuv")
  p <- simular(function(req, ruta) respuesta_fhir(paciente("p1")))
  con <- con_simulada()
  r <- fhir_parchar(con, "Patient", "p1", list(
    list(op = "add", path = "/name/0/given", value = list("Ana")),
    list(op = "replace", path = "/gender", value = "female"),
    list(op = "add", path = "/telecom/-",
         value = list(system = "phone", value = "099")),
    list(op = "test", path = "/multipleBirthInteger", value = 100000),
    list(op = "test", path = "/active", value = NULL),
    list(op = "test", path = "/photo", value = list()),
    list(op = "add", path = "/a~1b~0c", value = 72.55),
    list(op = "move", from = "/name/1", path = "/name/0"),
    list(op = "remove", path = "/deceasedBoolean")))
  expect_identical(r$id, "p1")
  q <- ultima(p)
  expect_identical(q$method, "PATCH")
  expect_match(q$url, "/Patient/p1$")
  expect_identical(httr2::req_dry_run(q, quiet = TRUE)$headers$`content-type`,
                   "application/json-patch+json")
  expect_identical(q$headers$Prefer, "return=representation")
  expect_null(q$headers$`If-Match`)
  expect_identical(cuerpo_req(q), paste0(
    '[{"op":"add","path":"/name/0/given","value":["Ana"]},',
    '{"op":"replace","path":"/gender","value":"female"},',
    '{"op":"add","path":"/telecom/-","value":{"system":"phone","value":"099"}},',
    '{"op":"test","path":"/multipleBirthInteger","value":100000},',
    '{"op":"test","path":"/active","value":null},',
    '{"op":"test","path":"/photo","value":[]},',
    '{"op":"add","path":"/a~1b~0c","value":72.55},',
    '{"op":"move","from":"/name/1","path":"/name/0"},',
    '{"op":"remove","path":"/deceasedBoolean"}]'))

  # El texto se envía sin cambios
  texto <- '[ {"op":"replace","path":"/valueQuantity/value","value":72.00} ]'
  fhir_parchar(con, "Observation/o1", parche = texto)
  expect_identical(cuerpo_req(ultima(p)), texto)
  # Una sola operación se envía dentro de un arreglo
  fhir_parchar(con, "Patient/p1", parche = '{"op":"remove","path":"/name"}')
  expect_identical(cuerpo_req(ultima(p)), '[{"op":"remove","path":"/name"}]')
  fhir_parchar(con, "Patient/p1", parche = list(op = "remove", path = "/name"))
  expect_identical(cuerpo_req(ultima(p)), '[{"op":"remove","path":"/name"}]')
  # Los nombres de la lista de operaciones no cuentan
  fhir_parchar(con, "Patient/p1",
               parche = list(uno = list(op = "remove", path = "/name")))
  expect_identical(cuerpo_req(ultima(p)), '[{"op":"remove","path":"/name"}]')
  # Las demás escrituras no cambian de tipo de contenido
  fhir_actualizar(con, paciente("p1"))
  expect_identical(
    httr2::req_dry_run(ultima(p), quiet = TRUE)$headers$`content-type`,
    "application/fhir+json; charset=utf-8")
})

test_that("un parche mal formado no se envia", {
  p <- simular(function(req, ruta) respuesta_fhir(paciente("p1")))
  con <- con_simulada()
  op <- function(...) list(list(op = "remove", path = "/name"), list(...))
  malos <- list(
    list(list(), "al menos una"), list("[]", "al menos una"),
    list("https://example.org/parche.json", "JSON"), list(5, "JSON"),
    list("[{", "JSON"), list(NULL, "JSON"),
    list(op(op = "borrar", path = "/a"), "2.*op"),
    list(op(path = "/a"), "2.*op"), list(list("remove"), "op"),
    list(op(op = "remove"), "path"),
    list(op(op = "remove", path = "Patient.name"), "path"),
    list(op(op = "remove", path = "/a~2"), "path"),
    list(op(op = "remove", pathology = "/a"), "path"),
    list(op(op = "add", path = "/a"), "falta value"),
    list('[{"op":"test","path":"/a"}]', "falta value"),
    list(op(op = "copy", path = "/a"), "from"),
    list(op(op = "move", path = "/a", from = "b"), "from"),
    list(op(op = "move", path = "/a/0", from = "/a"), "mismo")
  )
  for (m in malos) {
    expect_error(fhir_parchar(con, "Patient", "p1", m[[1]]), m[[2]],
                 class = "fhirviews_error")
  }
  # El mensaje no repite los valores
  e <- expect_error(fhir_parchar(con, "Patient/p1", parche = list(
    list(op = "replace", path = "gender", value = "0102030405"))))
  expect_no_match(conditionMessage(e), "0102030405")
  bien <- list(op = "remove", path = "/name")
  expect_error(fhir_parchar(con, "Patient", parche = bien), "concreto",
               class = "fhirviews_error")
  expect_error(fhir_parchar(con, "Patient?identifier=1", parche = bien),
               class = "fhirviews_error")
  expect_error(fhir_parchar(con, list(resourceType = "Patient"), parche = bien),
               "id", class = "fhirviews_error")
  expect_error(fhir_parchar(con, "Patient/p1", parche = bien, version = TRUE),
               "versionId", class = "fhirviews_error")
  expect_length(p$lista, 0L)
})

test_that("fhir_parchar comprueba la version como fhir_actualizar", {
  estado <- 200L
  p <- simular(function(req, ruta) {
    respuesta_fhir(if (estado == 200L) paciente("p1") else oo("conflicto"), estado)
  })
  con <- con_simulada()
  x <- c(paciente("p1"), list(meta = list(versionId = "7")))
  bien <- list(op = "remove", path = "/name")
  fhir_parchar(con, x, parche = bien, version = TRUE)
  expect_identical(ultima(p)$headers$`If-Match`, "W/\"7\"")
  fhir_parchar(con, "Patient/p1", parche = bien, version = 3)
  expect_identical(ultima(p)$headers$`If-Match`, "W/\"3\"")
  for (estado in c(409L, 412L)) {
    e <- expect_error(fhir_parchar(con, x, parche = bien, version = TRUE),
                      class = "fhirviews_error_version")
    expect_s3_class(e, paste0("fhirviews_error_http_", estado))
    e <- expect_error(fhir_parchar(con, x, parche = bien),
                      class = "fhirviews_error_http")
    expect_false(inherits(e, "fhirviews_error_version"))
  }
})

test_that("the English functions return English names", {
  before <- options(fhirviews.idioma = NULL, fhirviews.language = "en")
  on.exit(options(before))
  p <- simular(function(req, ruta) {
    if (grepl("_history/2", ruta)) return(respuesta_fhir(paciente("v2")))
    if (grepl("summary", ruta)) {
      return(respuesta_fhir(list(resourceType = "Bundle", total = 4L)))
    }
    if (req$method == "PATCH") return(respuesta_fhir(paciente("p1")))
    respuesta_fhir(historial(borrada, entrada("p1", "2")))
  })
  con <- con_simulada()
  h <- fhir_history(con, "Patient", "p1", since = "2025-06-01T00:00:00Z",
                    params = list(`_count` = 2), progress = FALSE)
  expect_s3_class(h, c("fhir_history", "data.frame"), exact = TRUE)
  expect_named(h, c("type", "id", "version", "updated", "method", "status",
                    "deleted", "resource"))
  expect_length(attr(h, "resources"), 1L)
  expect_null(attr(h, "recursos"))
  expect_output(print(h), "in the column `resource`")
  expect_identical(fhir_count(con, "Patient", gender = "female"), 4L)
  expect_identical(fhir_read(con, "Patient", "p1", version = 2)$id, "v2")
  expect_identical(fhir_patch(con, "Patient", "p1",
                              list(op = "remove", path = "/name"))$id, "p1")
  expect_error(fhir_patch(con, "Patient", "p1", list()), "`patch` must be")
  expect_error(fhir_history(con, id = "p1"), "`resource` must also be given")
  expect_error(fhir_history(con, since = 5), "`since`")
})
