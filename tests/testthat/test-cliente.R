# Pruebas del cliente con respuestas simuladas (sin red)

test_that("fhir_conectar verifica el servidor y oculta el token", {
  simular(function(req, ruta) respuesta_fhir(capacidad))
  con <- fhir_conectar(paste0(base, "/"), token = "secreto")
  expect_s3_class(con, "fhir_conexion")
  expect_identical(con$url, base)
  expect_identical(con$version_fhir, "4.0.1")
  expect_match(con$servidor, "Servidor de prueba")
  salida <- capture.output(print(con))
  expect_false(any(grepl("secreto", salida)))
  expect_true(any(grepl("oculto", salida)))
  expect_error(fhir_conectar("fhir.test"), class = "fhirviews_error")
  expect_error(fhir_buscar(list(), "Patient"), class = "fhirviews_error")
})

test_that("las peticiones llevan las cabeceras FHIR y el token", {
  p <- simular(function(req, ruta) respuesta_fhir(paciente("p1")))
  con <- con_simulada(token = "abc", cabeceras = list(`X-Prueba` = "1"))
  fhir_leer(con, "Patient", "p1")
  req <- p$lista[[1]]
  expect_identical(req$headers$Accept, "application/fhir+json")
  expect_identical(req$headers$`X-Prueba`, "1")
  expect_match(httr2::req_get_headers(req, "reveal")$Authorization,
               "Bearer abc")
  expect_match(req$options$useragent, "^fhirviews/")
})

test_that("fhir_buscar sigue los enlaces next", {
  p <- simular(function(req, ruta) {
    if (grepl("pagina=2", ruta)) {
      respuesta_fhir(list(resourceType = "Bundle", type = "searchset",
                          entry = list(list(resource = paciente("p3")))))
    } else {
      respuesta_fhir(list(
        resourceType = "Bundle", type = "searchset", total = 3,
        link = list(list(relation = "self", url = paste0(base, "/Patient")),
                    list(relation = "next",
                         url = paste0(base, "?_getpages=x&pagina=2"))),
        entry = list(list(resource = paciente("p1")),
                     list(resource = paciente("p2")))))
    }
  })
  con <- con_simulada()
  r <- fhir_buscar(con, "Patient", family = "Paredes",
                   code = c("a", "b"), birthdate = as.Date("2000-01-02"),
                   active = TRUE, parametros = list(`subject:Patient` = "p9"),
                   progreso = FALSE)
  expect_s3_class(r, "fhir_recursos")
  expect_identical(vapply(r, `[[`, "", "id"), c("p1", "p2", "p3"))
  expect_identical(attr(r, "total"), 3L)
  expect_length(attr(r, "fuente"), 2L)
  url <- p$lista[[1]]$url
  expect_match(url, "Patient\\?family=Paredes&code=a&code=b")
  expect_match(url, "birthdate=2000-01-02&active=true")
  expect_match(url, "subject%3APatient=p9")

  # El texto original sirve para ejecutar vistas
  df <- vista_ejecutar(r, vista_crear("Patient", c(n = "1")))
  expect_identical(df$id, c("p1", "p2", "p3"))

  r1 <- fhir_buscar(con, "Patient", max_paginas = 1, progreso = FALSE)
  expect_length(r1, 2L)
  expect_error(fhir_buscar(con, "Patient", "sin-nombre"),
               class = "fhirviews_error")
})

test_that("fhir_buscar exige un Bundle", {
  simular(function(req, ruta) respuesta_fhir(paciente("p1")))
  expect_error(fhir_buscar(con_simulada(), "Patient", progreso = FALSE),
               class = "fhirviews_error")
})

test_that("fhir_leer y fhir_everything arman la ruta", {
  p <- simular(function(req, ruta) {
    if (grepl("everything", ruta)) {
      respuesta_fhir(list(resourceType = "Bundle", type = "searchset",
                          entry = list(list(resource = paciente("p1")))))
    } else {
      respuesta_fhir(paciente("p1"))
    }
  })
  con <- con_simulada()
  expect_identical(fhir_leer(con, "Patient/p1")$id, "p1")
  fhir_leer(con, "Patient", "p1", version = "2")
  expect_match(p$lista[[2]]$url, "Patient/p1/_history/2$")
  expect_error(fhir_leer(con, "Patient"), class = "fhirviews_error")
  todo <- fhir_everything(con, "Patient", "p1", progreso = FALSE)
  expect_length(todo, 1L)
  expect_match(p$lista[[3]]$url, "Patient/p1/\\$everything$")
})

test_that("los errores muestran el OperationOutcome al habilitar detalles", {
  anterior <- options(fhirviews.mostrar_detalles = TRUE)
  on.exit(options(anterior), add = TRUE)
  simular(function(req, ruta) {
    respuesta_fhir(oo("No existe {Patient/x}"), estado = 404L)
  })
  e <- tryCatch(fhir_leer(con_simulada(), "Patient", "x"),
                error = function(e) e)
  expect_s3_class(e, "fhirviews_error_http_404")
  expect_s3_class(e, "fhirviews_error_http")
  expect_identical(e$estado, 404L)
  expect_identical(e$outcome$resourceType, "OperationOutcome")
  mensaje <- cli::ansi_strip(conditionMessage(e))
  expect_match(mensaje, "404")
  expect_match(mensaje, "No existe {Patient/x}", fixed = TRUE)
  expect_match(mensaje, "Patient.gender", fixed = TRUE)
})

test_that("errores sin OperationOutcome y respuestas que no son JSON", {
  simular(function(req, ruta) {
    if (grepl("html", ruta)) {
      httr2::response(200L, headers = list(`Content-Type` = "text/html"),
                      body = charToRaw("<html>hola</html>"))
    } else {
      httr2::response(500L, headers = list(`Content-Type` = "text/plain"),
                      body = charToRaw("fallo interno"))
    }
  })
  con <- con_simulada()
  expect_error(fhir_leer(con, "Patient", "x"), "500",
               class = "fhirviews_error_http_500")
  expect_error(fhir_peticion(con, "GET", "html"), class = "fhirviews_error")
})

test_that("crear, actualizar y borrar", {
  p <- simular(function(req, ruta) {
    metodo <- req$method %||% "GET"
    if (metodo == "POST" && ruta == "Patient") {
      cuerpo <- jsonlite::fromJSON(cuerpo_req(req))
      respuesta_fhir(c(cuerpo, list(id = "nuevo")), estado = 201L)
    } else if (metodo == "PUT") {
      respuesta_fhir(NULL, estado = 200L,
                     cabeceras = list(Location = paste0(base,
                                                        "/Patient/p1/_history/2")))
    } else if (metodo == "DELETE") {
      respuesta_fhir(NULL, estado = 204L)
    } else {
      respuesta_fhir(c(paciente("p1"), list(meta = list(versionId = "2"))))
    }
  })
  con <- con_simulada()
  creado <- fhir_crear(con, list(resourceType = "Patient", gender = "female"))
  expect_identical(creado$id, "nuevo")
  req <- p$lista[[1]]
  expect_identical(req$method, "POST")
  expect_match(req$body$content_type, "application/fhir\\+json")
  expect_identical(req$headers$Prefer, "return=representation")

  json <- '{"resourceType": "Patient", "gender": "male"}'
  expect_identical(fhir_crear(con, json)$id, "nuevo")

  actualizado <- fhir_actualizar(con, paciente("p1"))
  expect_identical(actualizado$meta$versionId, "2")
  expect_match(p$lista[[3]]$url, "Patient/p1$")
  expect_error(fhir_actualizar(con, list(resourceType = "Patient")),
               class = "fhirviews_error")
  expect_error(fhir_crear(con, list(id = "x")), class = "fhirviews_error")

  expect_true(fhir_borrar(con, "Patient", "p1"))
  expect_true(fhir_borrar(con, paciente("p2")))
  expect_identical(p$lista[[length(p$lista)]]$method, "DELETE")
  expect_match(p$lista[[length(p$lista)]]$url, "Patient/p2$")
})

test_that("fhir_validar acepta las respuestas de error de $validate", {
  simular(function(req, ruta) {
    cuerpo <- cuerpo_req(req)
    if (grepl("mujer", cuerpo)) {
      respuesta_fhir(oo("C\u00f3digo desconocido 'mujer'"), estado = 412L)
    } else {
      respuesta_fhir(oo("Sin problemas", "information"))
    }
  })
  con <- con_simulada()
  v <- fhir_validar(con, list(resourceType = "Patient", gender = "mujer"),
                    perfil = "http://example.org/perfil")
  expect_s3_class(v, "fhir_validacion")
  expect_identical(attr(v, "valido"), NA)
  expect_identical(v$severidad, "error")
  expect_identical(v$ubicacion, "Patient.gender")
  expect_output(print(v), "No se pudo determinar")
  v <- fhir_validar(con, list(resourceType = "Patient", gender = "female"))
  expect_true(attr(v, "valido"))
  expect_output(print(v), "V.+lido")
})

test_that("fhir_capacidades y fhir_peticion", {
  simular(function(req, ruta) {
    if (ruta == "metadata") respuesta_fhir(capacidad) else
      respuesta_fhir(list(resourceType = "Bundle", total = 7))
  })
  con <- con_simulada()
  cap <- fhir_capacidades(con)
  expect_identical(cap$recurso, "Patient")
  expect_identical(cap$interacciones, "read, search-type")
  expect_identical(attr(cap, "capability")$fhirVersion, "4.0.1")
  r <- fhir_peticion(con, "get", "Patient",
                     parametros = list(`_summary` = "count"))
  expect_identical(r$total, 7L)
  expect_identical(attr(r, "estado"), 200L)
})

test_that("un servidor inalcanzable da un error de conexion", {
  expect_false(fhir_disponible("http://127.0.0.1:9", tiempo = 2))
  expect_error(fhir_conectar("http://127.0.0.1:9", tiempo = 2),
               class = "fhirviews_error_conexion")
})

test_that("las operaciones se envian con `$` sin codificar", {
  # Con req_url_query() y algunas versiones de libcurl el `$` llegaba como
  # %24 y servidores como tx.fhir.org respondian 404 (Unknown operation)
  expect_identical(
    agregar_consulta("https://x.org/r4/ValueSet/$expand",
                     list(url = "http://a.org/vs b", count = 1000,
                          activo = TRUE, nada = NULL, code = c("a|b", "\u00f1"))),
    paste0("https://x.org/r4/ValueSet/$expand?url=http%3A%2F%2Fa.org%2Fvs%20b",
           "&count=1000&activo=true&code=a%7Cb&code=%C3%B1"))
  expect_identical(agregar_consulta("https://x.org/r4/Patient?_count=5",
                                    list(family = "Le\u00f3n")),
                   "https://x.org/r4/Patient?_count=5&family=Le%C3%B3n")
  expect_identical(agregar_consulta("https://x.org/r4/metadata", list()),
                   "https://x.org/r4/metadata")

  p <- simular(function(req, ruta) respuesta_fhir(list(
    resourceType = "Bundle", type = "searchset", entry = list())))
  con <- con_simulada()
  fhir_everything(con, "Patient", "p1")
  expect_match(p$lista[[1]]$url, "/Patient/p1/$everything", fixed = TRUE)
})

test_that("resuelve enlaces de paginacion sin duplicar la base", {
  con <- con_simulada()
  expect_identical(url_completa(con, "/fhir/Patient?page=2"),
                   paste0(base, "/Patient?page=2"))
  expect_identical(url_completa(con, "?page=2"), paste0(base, "?page=2"))
  expect_identical(url_completa(con, "//otro.test/fhir"), "https://otro.test/fhir")
  p <- simular(function(req, ruta) {
    if (grepl("page=2", req$url)) return(respuesta_fhir(list(
      resourceType = "Bundle", entry = list(list(resource = paciente("2"))))))
    respuesta_fhir(list(resourceType = "Bundle", link = list(list(
      relation = "next", url = "/fhir/Patient?page=2")),
      entry = list(list(resource = paciente("1")))))
  })
  expect_length(fhir_buscar(con, "Patient", progreso = FALSE), 2L)
  expect_identical(p$lista[[2]]$url, paste0(base, "/Patient?page=2"))
})

test_that("no comparte cabeceras de conexion con enlaces externos", {
  p <- simular(function(req, ruta) respuesta_fhir(paciente("1")))
  con <- con_simulada(cabeceras = list(Authorization = "Bearer privado",
                                      `X-API-Key` = "clave"))
  peticion_json(con, "GET", "https://otro.test/Patient")
  expect_null(p$lista[[1]]$headers$Authorization)
  expect_null(p$lista[[1]]$headers$`X-API-Key`)
  fhir_leer(con, "Patient", "1")
  expect_identical(p$lista[[2]]$headers$`X-API-Key`, "clave")
})

test_that("los errores no muestran los valores de la busqueda", {
  expect_identical(
    url_mensaje(paste0(base, "/Patient?identifier=0102030405&_count=5")),
    paste0(base, "/Patient?identifier=***&_count=5"))
  expect_identical(url_mensaje(paste0(base, "/metadata")),
                   paste0(base, "/metadata"))
  simular(function(req, ruta) respuesta_fhir(list(
    resourceType = "OperationOutcome",
    issue = list(list(severity = "error", code = "processing",
                      diagnostics = "Fallo")))
  , estado = 500L))
  e <- tryCatch(fhir_peticion(con_simulada(), "GET",
                              "Patient?identifier=0102030405&_count=5"),
                fhirviews_error_http = function(e) e)
  expect_false(grepl("0102030405", conditionMessage(e)))
  expect_match(conditionMessage(e), "identifier=***", fixed = TRUE)
  anterior <- options(fhirviews.mostrar_consulta = TRUE)
  on.exit(options(anterior), add = TRUE)
  e <- tryCatch(fhir_peticion(con_simulada(), "GET",
                              "Patient?identifier=0102030405&_count=5"),
                fhirviews_error_http = function(e) e)
  expect_match(conditionMessage(e), "0102030405")
})

test_that("los parametros numericos no usan notacion cientifica", {
  expect_identical(parametros_busqueda(list(`_count` = 100000, v = 0.1)),
                   list(`_count` = "100000", v = "0.1"))
  expect_identical(texto_parametro(c(1e6, 2.5)), c("1000000", "2.5"))
  expect_identical(texto_parametro(as.POSIXct("2024-05-01 10:00:00",
                                              tz = "America/Guayaquil")),
                   "2024-05-01T15:00:00Z")
  expect_identical(agregar_consulta("https://x.org/r4/Patient",
                                    list(`_count` = 1e5)),
                   "https://x.org/r4/Patient?_count=100000")
})


test_that("validar nunca acepta respuestas incompletas o fallos HTTP", {
  for (estado in c(200L, 400L, 412L, 422L)) {
    for (cuerpo in list(NULL, list(), list(resourceType = "Patient"),
                       list(resourceType = "OperationOutcome"),
                       list(resourceType = "OperationOutcome", issue = list(1)),
                       list(resourceType = "OperationOutcome", issue = list(
                         list(severity = "information"))))) {
      simular(function(req, ruta) respuesta_fhir(cuerpo, estado))
      v <- fhir_validar(con_simulada(), paciente("p"))
      expect_identical(attr(v, "valido"), NA)
      expect_identical(attr(v, "estado"), estado)
    }
  }
  simular(function(req, ruta) respuesta_fhir(oo("Error")))
  expect_false(attr(fhir_validar(con_simulada(), paciente("p")), "valido"))
  simular(function(req, ruta) respuesta_fhir(oo("Informacion", "information"), 422L))
  expect_identical(attr(fhir_validar(con_simulada(), paciente("p")), "valido"), NA)
})

test_that("los errores omiten datos del servidor salvo depuracion explicita", {
  anterior <- options(fhirviews.mostrar_detalles = FALSE)
  on.exit(options(anterior), add = TRUE)
  simular(function(req, ruta) respuesta_fhir(oo("Paciente Ana documento 123456"), 422L))
  e <- tryCatch(fhir_leer(con_simulada(), "Patient", "p"), error = identity)
  expect_false(grepl("Ana|123456", conditionMessage(e)))
  expect_match(e$outcome$issue[[1]]$diagnostics, "Ana")
  expect_match(url_mensaje(paste0(base, "/Patient?_id=123456")), "_id=***", fixed = TRUE)
  options(fhirviews.mostrar_detalles = TRUE)
  expect_error(fhir_leer(con_simulada(), "Patient", "p"), "Ana")
  options(fhirviews.mostrar_detalles = FALSE)
  simular(function(req, ruta) httr2::response(200L, body = charToRaw("<html>Ana 123456</html>")))
  e <- tryCatch(fhir_leer(con_simulada(), "Patient", "p"), error = identity)
  expect_false(grepl("Ana|123456", conditionMessage(e)))
})
test_that("leer conserva opcionalmente el JSON original y la escala decimal", {
  texto <- '{"resourceType":"Observation","id":"o1","valueQuantity":{"value":72.00}}'
  simular(function(req, ruta) httr2::response(status_code = 200L,
    headers = list(`Content-Type` = "application/fhir+json"), body = charToRaw(texto)))
  con <- con_simulada()
  lista <- fhir_leer(con, "Observation", "o1")
  expect_identical(class(lista), "list")
  expect_equal(lista$valueQuantity$value, 72)
  recursos <- fhir_leer(con, "Observation", "o1", como_recursos = TRUE)
  expect_s3_class(recursos, "fhir_recursos")
  expect_identical(attr(recursos, "fuente"), texto)
  expect_equal(vista_fhirpath(recursos, "value.ofType(Quantity).value.lowBoundary()"), 71.995)
  recursos[[1]]$valueQuantity$value <- 80
  expect_null(attr(recursos, "fuente"))
  expect_equal(vista_fhirpath(recursos, "value.ofType(Quantity).value"), 80)
  expect_error(fhir_leer(con, "Observation", "o1", como_recursos = NA), class = "fhirviews_error")
})

test_that("fhir_actualizar envia If-Match solo si se pide", {
  p <- simular(function(req, ruta) respuesta_fhir(paciente("p1")))
  con <- con_simulada()
  x <- paciente("p1")
  x$meta <- list(versionId = "7")
  fhir_actualizar(con, x)
  fhir_actualizar(con, x, version = TRUE)
  fhir_actualizar(con, x, version = "3")
  fhir_actualizar(con, x, version = 100000)
  cab <- lapply(p$lista, function(r) httr2::req_get_headers(r, "reveal")[["If-Match"]])
  expect_null(cab[[1]])
  expect_identical(unlist(cab[2:4]), c("W/\"7\"", "W/\"3\"", "W/\"100000\""))
  expect_error(fhir_actualizar(con, paciente("p1"), version = TRUE), "versionId",
               class = "fhirviews_error")
  for (malo in list(FALSE, NA, "", "W/\"3\"", "3\r\nX: 1", "3\n", c("1", "2"), list(1))) {
    expect_error(fhir_actualizar(con, x, version = malo), class = "fhirviews_error")
  }
  expect_length(p$lista, 4L)
})

test_that("un conflicto de version tiene clase propia y conserva las http", {
  estado <- 412L
  simular(function(req, ruta) respuesta_fhir(oo("Paredes 0102030405"), estado))
  con <- con_simulada()
  for (estado in c(409L, 412L)) {
    e <- expect_error(fhir_actualizar(con, paciente("p1"), version = "3"),
                      class = "fhirviews_error_version")
    expect_s3_class(e, paste0("fhirviews_error_http_", estado))
    expect_s3_class(e, "fhirviews_error_http")
    expect_identical(e$estado, estado)
    expect_identical(e$outcome$resourceType, "OperationOutcome")
    expect_match(conditionMessage(e), "otra persona")
    expect_no_match(conditionMessage(e), "0102030405")
    # Sin `version` el error es el de siempre
    e <- expect_error(fhir_actualizar(con, paciente("p1")),
                      class = paste0("fhirviews_error_http_", estado))
    expect_false(inherits(e, "fhirviews_error_version"))
  }
  estado <- 422L
  e <- expect_error(fhir_actualizar(con, paciente("p1"), version = "3"),
                    class = "fhirviews_error_http_422")
  expect_false(inherits(e, "fhirviews_error_version"))
})

test_that("fhir_crear con si_no_existe envia If-None-Exist codificado", {
  estado <- 201L
  p <- simular(function(req, ruta) respuesta_fhir(paciente("p1"), estado))
  con <- con_simulada()
  nuevo <- list(resourceType = "Patient")
  r <- fhir_crear(con, nuevo, si_no_existe = list(
    identifier = "http://ej.org/ci|01", family = "Nu\u00f1ez & R\u00edo"))
  expect_true(attr(r, "creado"))
  estado <- 200L
  r <- fhir_crear(con, nuevo, si_no_existe = "?identifier=a%7C1&active=true")
  expect_false(attr(r, "creado"))
  expect_identical(r$id, "p1")
  sin <- fhir_crear(con, nuevo)
  expect_null(attr(sin, "creado"))
  cab <- lapply(p$lista, function(r) {
    httr2::req_get_headers(r, "reveal")[["If-None-Exist"]]
  })
  expect_identical(cab[[1]], paste0("identifier=http%3A%2F%2Fej.org%2Fci%7C01",
                                    "&family=Nu%C3%B1ez%20%26%20R%C3%ADo"))
  expect_identical(cab[[2]], "identifier=a%7C1&active=true")
  expect_null(cab[[3]])
  # El atributo no viaja al reenviar el recurso
  fhir_actualizar(con, r)
  expect_no_match(cuerpo_req(p$lista[[4]]), "creado")
})

test_that("si el recurso ya existia y no viene en el cuerpo, se lee", {
  p <- simular(function(req, ruta) {
    if (req$method == "POST") {
      return(respuesta_fhir(NULL, 200L, list(
        Location = paste0(base, "/Patient/p9/_history/2"))))
    }
    respuesta_fhir(paciente("p9"))
  })
  r <- fhir_crear(con_simulada(), list(resourceType = "Patient"),
                  si_no_existe = list(identifier = "a|1"))
  expect_identical(r$id, "p9")
  expect_false(attr(r, "creado"))
  expect_match(p$lista[[2]]$url, "Patient/p9$")
})

test_that("si_no_existe rechaza condiciones invalidas sin repetir su valor", {
  p <- simular(function(req, ruta) respuesta_fhir(oo("0102030405"), 412L))
  con <- con_simulada()
  nuevo <- list(resourceType = "Patient")
  for (malo in list(list(), list("a"), list(identifier = character()),
                    list(identifier = NA), list(identifier = ""), "", "?",
                    "identifier", "identifier=", "a=1&&b=2",
                    "Patient?identifier=1", "family=A B", "a=1\r\nX: 1",
                    c("a=1", "b=2"), NA_character_, 1)) {
    expect_error(fhir_crear(con, nuevo, si_no_existe = malo),
                 class = "fhirviews_error")
  }
  e <- expect_error(fhir_crear(con, nuevo, si_no_existe = "family=Paredes B"))
  expect_no_match(conditionMessage(e), "Paredes")
  for (tipo in c("transaction", "batch")) {
    expect_error(fhir_crear(con, list(resourceType = "Bundle", type = tipo),
                            si_no_existe = list(identifier = "a|1")),
                 "ifNoneExist", class = "fhirviews_error")
  }
  expect_length(p$lista, 0L)
  e <- expect_error(fhir_crear(con, nuevo,
                               si_no_existe = list(identifier = "a|0102030405")),
                    class = "fhirviews_error_condicion")
  expect_s3_class(e, "fhirviews_error_http_412")
  expect_no_match(conditionMessage(e), "0102030405")
  e <- expect_error(fhir_crear(con, nuevo), class = "fhirviews_error_http_412")
  expect_false(inherits(e, "fhirviews_error_condicion"))
})

test_that("los id y versiones numericos grandes no usan notacion cientifica", {
  p <- simular(function(req, ruta) respuesta_fhir(paciente("100000")))
  fhir_leer(con_simulada(), "Patient", 100000, version = 200000)
  expect_match(p$lista[[1]]$url, "/Patient/100000/_history/200000$")
})

test_that("un texto que es una URL no se descarga como si fuera JSON", {
  p <- simular(function(req, ruta) respuesta_fhir(paciente("p1")))
  testthat::local_mocked_bindings(fromJSON = function(...) stop("descarga"),
                                  .package = "jsonlite")
  expect_error(fhir_actualizar(con_simulada(), "http://127.0.0.1:9/x.json"),
               "JSON", class = "fhirviews_error")
  expect_length(p$lista, 0L)
})

test_that("un 503 no repite las peticiones que crean o parchan recursos", {
  expect_identical(estados_reintento("POST"), 429L)
  expect_identical(estados_reintento("PATCH"), 429L)
  expect_identical(estados_reintento("PUT"), c(429L, 503L))
  expect_identical(estados_reintento("GET"), c(429L, 503L))
})

test_that("una escritura sin id valido nunca llega a otro recurso", {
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
})

test_that("la version y la condicion de escritura se comprueban", {
  p <- simular(function(req, ruta) respuesta_fhir(paciente("p1")))
  con <- con_simulada()
  for (v in list(Inf, -1, 1.5)) {
    expect_error(fhir_actualizar(con, paciente("p1"), version = v),
                 "version", class = "fhirviews_error")
  }
  for (b in list(list("_count" = 1), "_count=1", "a=1#x", "a=%zz")) {
    expect_error(fhir_crear(con, paciente("p1"), si_no_existe = b),
                 class = "fhirviews_error")
  }
  expect_length(p$lista, 0L)
  fhir_actualizar(con, c(paciente("p1"), list(meta = list(versionId = 3L))),
                  version = TRUE)
  expect_match(p$lista[[1]]$headers[["If-Match"]], "3", fixed = TRUE)
  fhir_crear(con, paciente("p1"), si_no_existe = "identifier=a%7C1")
  expect_length(p$lista, 2L)
})
