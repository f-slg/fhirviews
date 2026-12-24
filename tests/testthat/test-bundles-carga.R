obs_carga <- function(id, paciente = "Patient/p1", ...) {
  list(resourceType = "Observation", id = id, status = "final",
       subject = list(reference = paciente), ...)
}
texto_bundle <- function(b) attr(b, "fuente")
rutas_bundle <- function(b) {
  vapply(b$entry, function(e) e$request$url, "")
}

# Servidor que guarda todo, salvo los recursos de `fallan` (Tipo/id)
servidor_carga <- function(fallan = character(), envir = parent.frame()) {
  simular(function(req, ruta) {
    b <- jsonlite::fromJSON(cuerpo_req(req), simplifyVector = FALSE)
    malas <- vapply(b$entry, function(e) e$request$url %in% fallan, NA)
    if (b$type == "transaction" && any(malas)) {
      return(respuesta_fhir(oo("Referencia invalida"), 422L))
    }
    respuesta_fhir(list(
      resourceType = "Bundle", type = paste0(b$type, "-response"),
      entry = lapply(seq_along(b$entry), function(i) {
        if (malas[[i]]) {
          return(list(response = list(status = "422 Unprocessable Entity",
                                      outcome = oo("Codigo desconocido"))))
        }
        url <- b$entry[[i]]$request$url
        if (!grepl("/", url)) url <- paste0(url, "/nuevo", i)
        list(response = list(status = "201 Created",
                             location = paste0(url, "/_history/1"),
                             outcome = oo("Creado", "information")))
      })))
  }, envir = envir)
}
enviados <- function(peticiones) {
  lapply(peticiones$lista, function(r) {
    jsonlite::fromJSON(cuerpo_req(r), simplifyVector = FALSE)
  })
}

test_that("PUT conserva ids, referencias y el literal de los decimales", {
  texto <- paste0(
    '{"resourceType":"Observation","id":"o1","status":"final",',
    '"subject":{"reference":"Patient/p1"},',
    '"valueQuantity":{"value":91.50}}')
  b <- fhir_crear_bundle(texto)
  expect_s3_class(b, "fhir_recursos")
  expect_length(b, 1L)
  expect_identical(b[[1]]$type, "transaction")
  e <- b[[1]]$entry[[1]]
  expect_identical(e$request, list(method = "PUT", url = "Observation/o1"))
  expect_identical(e$resource$subject$reference, "Patient/p1")
  expect_match(e$fullUrl, "^urn:uuid:")
  expect_match(texto_bundle(b), '"value":91.50}', fixed = TRUE)
})

test_that("POST usa urn:uuid, quita el id y reescribe las referencias anidadas", {
  recursos <- list(
    paciente("p1"),
    obs_carga("o1", contained = list(list(
      resourceType = "Specimen", id = "s", subject = list(reference = "Patient/p1"))),
      specimen = list(reference = "#s"),
      performer = list(list(reference = "https://x.test/Practitioner/p1"),
                       list(reference = "Practitioner/p1"),
                       list(reference = "Practitioner?identifier=1")),
      derivedFrom = list(list(reference = "Patient/p1/_history/3"))))
  b <- fhir_crear_bundle(recursos, metodo = "POST")[[1]]
  urn <- vapply(b$entry, function(e) e$fullUrl, "")
  expect_match(urn, "^urn:uuid:[0-9a-f]{8}-[0-9a-f]{4}-8[0-9a-f]{3}-a[0-9a-f]{3}-[0-9a-f]{12}$")
  expect_false(anyDuplicated(urn) > 0L)
  expect_identical(rutas_bundle(b), c("Patient", "Observation"))
  expect_null(b$entry[[1]]$resource$id)
  o <- b$entry[[2]]$resource
  expect_null(o$id)
  expect_identical(o$subject$reference, urn[[1]])
  expect_identical(o$contained[[1]]$subject$reference, urn[[1]])
  expect_identical(o$contained[[1]]$id, "s")
  expect_identical(o$derivedFrom[[1]]$reference, urn[[1]])
  expect_identical(o$specimen$reference, "#s")
  expect_identical(vapply(o$performer, `[[`, "", "reference"),
                   c("https://x.test/Practitioner/p1", "Practitioner/p1",
                     "Practitioner?identifier=1"))
  # Dos recursos iguales tienen fullUrl distinto; no se toca la semilla
  set.seed(1); antes <- .Random.seed
  b <- fhir_crear_bundle(list(list(resourceType = "Patient"),
                              list(resourceType = "Patient")), metodo = "POST")[[1]]
  expect_false(b$entry[[1]]$fullUrl == b$entry[[2]]$fullUrl)
  expect_identical(.Random.seed, antes)
})

test_that("una coleccion no lleva request y no cambia los recursos", {
  recursos <- list(paciente("p1"), obs_carga("o1"))
  b <- fhir_crear_bundle(recursos, "collection", "POST")[[1]]
  expect_identical(lapply(b$entry, `[[`, "resource"), recursos)
  expect_true(all(vapply(b$entry, function(e) is.null(e$request), NA)))
  expect_match(vapply(b$entry, `[[`, "", "fullUrl"), "^urn:uuid:")
  expect_null(fhir_crear_bundle(list())[[1]]$entry)
})

test_that("se rechazan los Bundles que no cumplen la norma", {
  falla <- function(...) expect_error(fhir_crear_bundle(...), class = "fhirviews_error")
  e <- falla(list(paciente("p1"), list(resourceType = "Patient")))
  expect_match(conditionMessage(e), "Posici\u00f3n: 2")
  falla(list(paciente("a b")))
  falla(list(paciente("p1"), paciente("p1")))
  falla(list(list(id = "x")))
  falla(list(paciente("p1"), obs_carga("o1")), "batch", "POST")
  falla(list(paciente("p1"), paciente("p1"), obs_carga("o1")), metodo = "POST")
  falla(list(obs_carga("o1", "urn:uuid:00000000-0000-4000-8000-000000000000")))
  expect_length(fhir_crear_bundle(list(paciente("p1"), paciente("p1")),
                                  metodo = "POST")[[1]]$entry, 2L)
})

test_that("el Bundle se escribe, se vuelve a leer y se crea entero", {
  b <- fhir_crear_bundle('{"resourceType":"Patient","id":"p1","x":1.0}')
  archivo <- tempfile(fileext = ".ndjson")
  on.exit(unlink(archivo))
  for (x in list(b, b[1], c(b))) {
    fhir_escribir(x, archivo)
    lineas <- readLines(archivo)
    expect_length(lineas, 1L)
    expect_match(lineas, '"type":"transaction"', fixed = TRUE)
    expect_match(lineas, '"x":1.0', fixed = TRUE)
  }
  expect_identical(fhir_recursos(archivo)[[1]]$id, "p1")
  # Al volver a armarlo se usan sus recursos
  expect_identical(texto_bundle(fhir_crear_bundle(b)), texto_bundle(b))
  expect_identical(vista_ejecutar(b, vista_crear("Bundle", c(t = "type")))$t,
                   "transaction")

  p <- servidor_carga()
  r <- fhir_crear(con_simulada(), b)
  expect_identical(r$type, "transaction-response")
  expect_identical(cuerpo_req(p$lista[[1]]), texto_bundle(b))
  expect_error(fhir_crear(con_simulada(), fhir_recursos(list(paciente("a"), paciente("b")))),
               "fhir_subir", class = "fhirviews_error")
})

test_that("un Bundle guardado como recurso se envia entero", {
  dentro <- paste0(
    '{"resourceType":"Bundle","type":"searchset","entry":[{"resource":',
    '{"resourceType":"Bundle","id":"doc","type":"document","entry":[',
    '{"resource":{"resourceType":"Patient","id":"p1"}}]}}]}')
  r <- fhir_recursos(dentro)
  e <- fhir_crear_bundle(r)[[1]]$entry
  expect_identical(e[[1]]$request$url, "Bundle/doc")
  mezcla <- c(r[1], fhir_crear_bundle(list(paciente("p2"))))
  expect_identical(rutas_bundle(fhir_crear_bundle(mezcla)[[1]]),
                   c("Bundle/doc", "Patient/p2"))
})

test_that("la carga ordena por referencias y responde en el orden de entrada", {
  recursos <- list(
    obs_carga("o1", hasMember = list(list(reference = "Observation/o2"))),
    obs_carga("o2"), obs_carga("o3", "Patient/p2"),
    paciente("p1"), paciente("p2"),
    list(resourceType = "Organization", id = "g",
         partOf = list(reference = "Organization/g")))
  p <- servidor_carga(fallan = "Observation/o3")
  expect_warning(
    res <- fhir_subir(con_simulada(), recursos, tamano_lote = 2, progreso = FALSE),
    "1 de 6", class = "fhirviews_aviso")
  expect_identical(lapply(enviados(p), rutas_bundle), list(
    c("Patient/p1", "Patient/p2"), "Organization/g",
    c("Observation/o2", "Observation/o3"), "Observation/o1"))
  expect_identical(names(res), c("tipo", "id", "estado", "ubicacion", "ok", "mensaje"))
  expect_identical(res$id, c("o1", "o2", "o3", "p1", "p2", "g"))
  expect_identical(res$ok, c(TRUE, TRUE, FALSE, TRUE, TRUE, TRUE))
  expect_identical(res$estado, c(201L, 201L, 422L, 201L, 201L, 201L))
  expect_identical(res$mensaje[c(1, 3)], c(NA, "Codigo desconocido"))
  expect_identical(res$ubicacion[c(3, 4)], c(NA, "Patient/p1/_history/1"))
})

test_that("los ciclos van juntos y no impiden ordenar el resto", {
  enlace <- function(id, otro) {
    list(resourceType = "Patient", id = id,
         link = list(list(other = list(reference = paste0("Patient/", otro)))))
  }
  recursos <- list(obs_carga("o1", "Patient/a"), enlace("a", "b"), paciente("z"),
                   enlace("b", "a"))
  p <- servidor_carga()
  res <- fhir_subir(con_simulada(), recursos, 2, "transaction", progreso = FALSE)
  expect_true(all(res$ok))
  expect_identical(lapply(enviados(p), rutas_bundle), list(
    c("Patient/a", "Patient/b"), c("Patient/z", "Observation/o1")))
  # Un ciclo mayor que el lote se reparte
  expect_identical(nrow(fhir_subir(con_simulada(), recursos, 1, progreso = FALSE)), 4L)
  # Una cadena larga no agota la pila
  n <- 3000L
  cadena <- lapply(seq_len(n), function(i) {
    list(resourceType = "Location", id = paste0("l", i),
         partOf = list(reference = paste0("Location/l", i + 1L)))
  })
  g <- grafo_carga(textos_carga(fhir_recursos(cadena)), "PUT")
  expect_identical(g$nivel, rev(seq_len(n)))
  expect_length(partir_carga(g, 1000, "transaction", "PUT"), 3L)
})

test_that("una transaccion fallida marca sus filas y la carga sigue", {
  p <- servidor_carga(fallan = "Patient/p2")
  expect_warning(res <- fhir_subir(con_simulada(), lapply(paste0("p", 1:5), paciente),
                                   2, "transaction", progreso = FALSE), "2 de 5")
  expect_length(p$lista, 3L)
  expect_identical(res$ok, c(FALSE, FALSE, TRUE, TRUE, TRUE))
  expect_identical(res$estado[1:2], c(422L, 422L))
  expect_identical(res$mensaje[1:2], rep("Referencia invalida", 2))
})

test_that("con POST los recursos enlazados comparten transaccion", {
  recursos <- list(paciente("p1"), paciente("p2"), obs_carga("o1"),
                   obs_carga("o2", "Patient/p2"))
  p <- servidor_carga()
  res <- fhir_subir(con_simulada(), recursos, 2, "transaction", "POST",
                    progreso = FALSE)
  b <- enviados(p)
  expect_length(b, 2L)
  for (x in b) {
    expect_identical(rutas_bundle(x), c("Patient", "Observation"))
    expect_identical(x$entry[[2]]$resource$subject$reference, x$entry[[1]]$fullUrl)
  }
  expect_identical(res$id, c("p1", "p2", "o1", "o2"))
  expect_identical(res$ubicacion[[4]], "Observation/nuevo2/_history/1")
  p$lista <- list()
  expect_error(fhir_subir(con_simulada(), recursos, 1, "transaction", "POST"),
               "grupo mayor tiene 2", class = "fhirviews_error")
  expect_error(fhir_subir(con_simulada(), recursos, 10, "batch", "POST"),
               class = "fhirviews_error")
  expect_length(p$lista, 0L)
})

test_that("la respuesta debe tener una entrada por recurso", {
  respuesta <- NULL
  n <- 0L
  buena <- list(resourceType = "Bundle", type = "batch-response",
                entry = list(list(response = list(status = "200 OK"))))
  p <- simular(function(req, ruta) {
    n <<- n + 1L
    respuesta_fhir(if (n == 1L && !is.null(respuesta)) buena else respuesta)
  })
  subir <- function(x) {
    n <<- 0L
    respuesta <<- x
    fhir_subir(con_simulada(), lapply(c("a", "b", "c"), paciente), 1, progreso = FALSE)
  }
  corta <- buena
  corta$entry <- list()
  for (mala in list(corta, paciente("a"), utils::modifyList(buena, list(type = "searchset")))) {
    p$lista <- list()
    expect_warning(res <- subir(mala), "2 de 3")
    expect_length(p$lista, 2L)
    expect_identical(res$ok, c(TRUE, FALSE, FALSE))
    expect_match(res$mensaje[[2]], "no corresponde")
    expect_match(res$mensaje[[3]], "No se envi\u00f3")
  }
  # En el primer envio, un error
  n <- 5L
  expect_error(fhir_subir(con_simulada(), list(paciente("a"), paciente("b"))),
               class = "fhirviews_error_respuesta")
  # Sin estado no se da por guardado
  expect_warning(res <- subir(list(resourceType = "Bundle", type = "batch-response",
                                   entry = list(list(response = list(location = "x"))))))
  expect_identical(res$ok, c(TRUE, FALSE, FALSE))
  expect_identical(res$estado, c(200L, NA, NA))
})

test_that("un POST solo se repite con 429; un PUT, tambien con 503", {
  # Con respuestas simuladas httr2 no reintenta: se comprueba lo que se le pide
  original <- enviar_peticion
  pedidos <- list()
  local_mocked_bindings(enviar_peticion = function(..., reintentar) {
    pedidos[[length(pedidos) + 1L]] <<- reintentar
    original(..., reintentar = reintentar)
  })
  servidor_carga()
  uno <- list(paciente("a"))
  fhir_subir(con_simulada(), uno, metodo = "POST", progreso = FALSE)
  fhir_subir(con_simulada(), uno, progreso = FALSE)
  expect_identical(pedidos, list(429L, c(429L, 503L)))
})

test_that("sin permiso la carga se detiene y no muestra el token", {
  secreto <- "secreto-muy-largo"
  n <- 0L
  p <- simular(function(req, ruta) {
    n <<- n + 1L
    if (n == 1L) {
      return(respuesta_fhir(list(
        resourceType = "Bundle", type = "batch-response",
        entry = list(list(response = list(
          status = "403", outcome = oo(paste("Bearer otro-token-1234", secreto))))))))
    }
    respuesta_fhir(oo(paste("token", secreto)), 401L)
  })
  con <- con_simulada(token = secreto)
  tres <- lapply(c("a", "b", "c"), paciente)
  expect_warning(res <- fhir_subir(con, tres, 1, progreso = FALSE), "3 de 3")
  expect_length(p$lista, 2L)
  expect_identical(res$estado, c(403L, 401L, NA))
  expect_identical(res$mensaje[1:2], c("Bearer *** ***", "token ***"))
  e <- expect_error(fhir_subir(con, tres, 1, progreso = FALSE),
                    class = "fhirviews_error_http_401")
  expect_no_match(conditionMessage(e), secreto, fixed = TRUE)
})

test_that("se cargan archivos NDJSON con sus decimales y una lista vacia", {
  archivo <- tempfile(fileext = ".ndjson")
  on.exit(unlink(archivo))
  writeLines(c('{"resourceType":"Observation","id":"o1","valueQuantity":{"value":91.50}}',
               '{"resourceType":"Patient","id":"p1"}'), archivo)
  p <- servidor_carga()
  res <- fhir_subir(con_simulada(), archivo, progreso = FALSE)
  expect_identical(res$id, c("o1", "p1"))
  expect_match(cuerpo_req(p$lista[[1]]), "91.50", fixed = TRUE)
  vacia <- fhir_subir(con_simulada(), list())
  expect_identical(dim(vacia), c(0L, 6L))
  expect_length(p$lista, 1L)
  for (mal in list(0, 1.5, NA, "a", c(1, 2))) {
    expect_error(fhir_subir(con_simulada(), archivo, mal), class = "fhirviews_error")
  }
})

test_that("the English functions give English columns and messages", {
  before <- options(fhirviews.idioma = NULL, fhirviews.language = "en")
  on.exit(options(before))
  servidor_carga(fallan = "Patient/p2")
  con <- fhir_connect(base, verify = FALSE)
  expect_warning(
    res <- fhir_upload(con, list(paciente("p1"), paciente("p2")), progress = FALSE),
    "did not confirm 1 of 2 resources")
  expect_named(res, c("type", "id", "status", "location", "ok", "message"))
  e <- expect_error(fhir_bundle(list(list(resourceType = "Patient"))))
  expect_match(conditionMessage(e), "method = \"POST\"")
  expect_error(fhir_create(con, fhir_resources(list(paciente("a"), paciente("b")))),
               "fhir_upload")
  expect_identical(attr(fhir_bundle(list(paciente("p1"))), "fuente"),
                   attr(fhir_crear_bundle(list(paciente("p1"))), "fuente"))
})
