# English client functions against simulated servers (no network)

english <- function(envir = parent.frame()) {
  before <- options(fhirviews.idioma = NULL, fhirviews.language = "en")
  do.call(on.exit, list(substitute(options(x), list(x = before)), add = TRUE),
          envir = envir)
}

server <- function(envir = parent.frame()) {
  simular(function(req, ruta) {
    if (ruta == "metadata") return(respuesta_fhir(capacidad))
    if (grepl("validate", ruta)) return(respuesta_fhir(oo("Bad gender")))
    if (grepl("^missing", ruta)) return(respuesta_fhir(oo("Unknown"), 404L))
    if (grepl("everything|^Patient[?]", ruta)) {
      return(respuesta_fhir(list(
        resourceType = "Bundle", type = "searchset", total = 2,
        entry = list(list(resource = c(paciente("p1"), gender = "female")),
                     list(resource = c(paciente("p2"), gender = "male"))))))
    }
    respuesta_fhir(paciente("p1"))
  }, envir = envir)
}

test_that("the English client sends the same requests", {
  english()
  p <- server()
  con <- fhir_connect(base, headers = list(`X-Test` = "1"), timeout = 5,
                      pane = FALSE)
  expect_s3_class(con, "fhir_conexion")
  expect_output(print(con), "<fhir_connection>")
  expect_identical(fhir_active_connection()$url, base)
  expect_true(fhir_available(base))

  found <- fhir_search(con, "Patient", family = "Paredes",
                       params = list(active = "true"), max_pages = 1,
                       progress = FALSE)
  expect_length(found, 2L)
  url <- p$lista[[length(p$lista)]]$url
  expect_match(url, "family=Paredes")
  expect_match(url, "active=true")
  expect_length(fhir_get_everything(con, id = "p1", progress = FALSE), 2L)
  expect_identical(
    fhir_view(con, view_create("Patient", c(sex = "gender")), family = "x",
              progress = FALSE)$sex, c("female", "male"))

  expect_identical(fhir_read(con, "Patient", "p1")$id, "p1")
  expect_s3_class(fhir_read(con, "Patient", "p1", as_resources = TRUE),
                  "fhir_recursos")
  expect_identical(fhir_create(con, paciente("p1"))$id, "p1")
  expect_identical(p$lista[[length(p$lista)]]$method, "POST")
  expect_identical(fhir_update(con, paciente("p1"))$id, "p1")
  expect_identical(p$lista[[length(p$lista)]]$method, "PUT")
  expect_true(fhir_delete(con, "Patient", "p1"))
  expect_identical(p$lista[[length(p$lista)]]$method, "DELETE")

  r <- fhir_send_request(con, "GET", "Patient/p1",
                         params = list(`_summary` = "true"))
  expect_identical(attr(r, "status"), 200L)
  expect_false(is.null(attr(r, "headers")))
  expect_output(print(r), "<fhir_response> 200")
  expect_identical(attr(fhir_run_text("GET Patient/p1"), "status"), 200L)

  capabilities <- fhir_capabilities(con)
  expect_named(capabilities, c("resource", "interactions", "search_params"))
  expect_identical(capabilities$search_params, "family")

  e <- tryCatch(fhir_read(con, "missing", "x"), error = identity)
  expect_s3_class(e, "fhirviews_error_http_404")
  expect_match(conditionMessage(e), "The server responded")

  fhir_disconnect(con)
  e <- tryCatch(fhir_active_connection(), error = identity)
  expect_match(conditionMessage(e), "fhir_connect(", fixed = TRUE)
})

test_that("fhir_validate returns English columns and prints them", {
  english()
  server()
  x <- fhir_validate(con_simulada(), paciente("p1"), profile = "http://x/p")
  expect_s3_class(x, "fhir_validation")
  expect_named(x, c("severity", "code", "message", "location"))
  expect_identical(x$severity, "error")
  expect_false(attr(x, "valid"))
  expect_identical(attr(x, "status"), 200L)
  expect_output(print(x), "Not valid: 1 error")
  expect_output(print(x), "location")
})

test_that("bulk export works with the English names", {
  english()
  local_mocked_bindings(dormir = function(s) NULL)
  ndjson <- charToRaw("{\"resourceType\":\"Patient\",\"id\":\"p1\"}\n")
  polls <- 0L
  p <- simular(function(req, ruta) {
    if (grepl("\\$export", ruta)) {
      return(respuesta_fhir(NULL, 202L, list(
        `Content-Location` = paste0(base, "/status/1"))))
    }
    if (ruta == "status/1") {
      if (req$method == "DELETE") return(respuesta_fhir(NULL, 202L))
      polls <<- polls + 1L
      if (polls == 1L) return(respuesta_fhir(NULL, 202L))
      return(respuesta_fhir(list(
        transactionTime = "2026-01-01T00:00:00Z", request = base,
        requiresAccessToken = FALSE, error = list(), output = list(
          list(type = "Patient", url = paste0(base, "/files/p.ndjson"),
               count = 1)))))
    }
    httr2::response(200L, headers = list(
      `Content-Type` = "application/fhir+ndjson"), body = ndjson)
  })
  con <- con_simulada()
  dir <- withr_tempfile()
  job <- fhir_export(con, "patient", types = "Patient",
                     since = as.Date("2025-01-01"),
                     type_filters = "Patient?active=true", dir = dir,
                     wait = FALSE, progress = FALSE)
  expect_s3_class(job, "fhir_export")
  expect_identical(job$status, "in_progress")
  expect_match(p$lista[[1]]$url, "/Patient/.*_since=2025-01-01")
  job <- fhir_export_status(job, wait = TRUE, progress = FALSE)
  expect_identical(job$status, "completed")
  expect_true(file.exists(job$files$Patient))
  expect_output(print(job), "<fhir_export> completed (level patient)",
                fixed = TRUE)
  expect_identical(view_run(job$files$Patient,
                            view_create("Patient", c(x = "id")))$x, "p1")

  polls <- 0L
  group <- fhir_export(con, group = "g1", wait = FALSE, dir = dir)
  expect_identical(group$level, "group")
  expect_match(p$lista[[length(p$lista)]]$url, "Group/g1")
  cancelled <- fhir_export_cancel(group)
  expect_identical(cancelled$status, "cancelled")
  expect_error(fhir_export_status(cancelled), "cancelled",
               class = "fhirviews_error_exportacion")
  e <- tryCatch(fhir_export(con, "group"), error = identity)
  expect_match(conditionMessage(e), 'level = "group"', fixed = TRUE)
  expect_match(conditionMessage(e), "`group`", fixed = TRUE)
  e <- tryCatch(fhir_export(con, type_filters = 1), error = identity)
  expect_match(conditionMessage(e), "`type_filters`", fixed = TRUE)
})

test_that("terminology functions return English columns", {
  english()
  simular(function(req, ruta) {
    if (grepl("expand", ruta)) {
      return(respuesta_fhir(list(
        resourceType = "ValueSet", expansion = list(total = 1, contains = list(
          list(system = "http://s", code = "E11"))))))
    }
    if (grepl("lookup", ruta)) {
      return(respuesta_fhir(list(
        resourceType = "Parameters", parameter = list(
          list(name = "name", valueString = "LOINC"),
          list(name = "display", valueString = "Glucose"),
          list(name = "designation", part = list(
            list(name = "language", valueCode = "es"),
            list(name = "value", valueString = "Glucosa"))),
          list(name = "property", part = list(
            list(name = "code", valueCode = "parent"),
            list(name = "value", valueCode = "LP1")))))))
    }
    respuesta_fhir(list(resourceType = "Parameters", parameter = list(
      list(name = "result", valueBoolean = TRUE),
      list(name = "display", valueString = "Type 2"))))
  })
  tx <- con_simulada()
  expect_identical(tx_expand(tx, "http://vs", filter = "x", max = 5,
                             page_size = 5)$code, "E11")
  x <- tx_lookup(tx, "http://loinc.org", "2345-7", properties = "parent")
  expect_named(x, c("system", "code", "name", "version", "display",
                    "designations", "properties"))
  expect_named(x$designations, c("language", "use", "value"))
  expect_named(x$properties, c("property", "value", "description"))
  expect_identical(x$name, "LOINC")
  expect_identical(attr(x, "response")$resourceType, "Parameters")
  y <- tx_validate_code(tx, "http://vs", "http://s", "E11", batch = FALSE)
  expect_named(y, c("system", "code", "valid", "display", "message"))
  expect_true(y$valid)
})

test_that("authentication settings are the same with both names", {
  english()
  a <- fhir_auth_client("id", "s", scopes = "system/*.rs", secret_in = "body",
                        token_url = "https://x/token")
  expect_identical(a, fhir_auth_cliente("id", "s", alcances = "system/*.rs",
                                        envio = "cuerpo",
                                        url_token = "https://x/token"))
  expect_error(fhir_auth_client("id", "s", secret_in = "cuerpo"), "header")
  e <- tryCatch(fhir_auth_client("id", "s", scopes = 1), error = identity)
  expect_match(conditionMessage(e), "`scopes`", fixed = TRUE)
  skip_if_not_installed("openssl")
  skip_if_not_installed("jose")
  key <- openssl::rsa_keygen(2048)
  expect_s3_class(fhir_auth_backend_service("id", key, kid = "k"), "fhir_auth")
})

test_that("interactive login settings are the same with both names", {
  skip_if_not_installed("httpuv")
  english()
  expect_identical(fhir_auth_interactive("id", redirect_uri = "http://localhost:1/"),
                   fhir_auth_interactiva("id", redireccion = "http://localhost:1/"))
})

test_that("RStudio code uses the English names", {
  english()
  con <- fhir_connect(base, verify = FALSE, pane = FALSE, auth =
    fhir_auth_client("id", "s", token_url = "https://x/token"))
  code <- codigo_conexion(con)
  expect_match(code, "con <- fhir_connect(", fixed = TRUE)
  expect_match(code, "auth = fhir_auth_client(", fixed = TRUE)
  expect_match(code, "scopes = ", fixed = TRUE)
  expect_silent(parse(text = code))
  expect_match(codigo_addin_peticion("GET Patient")[1], "fhir_run_text(",
               fixed = TRUE)
  expect_match(codigo_addin_vista("v.json")[1], "max_pages = 5", fixed = TRUE)
  addins <- read.dcf(system.file("rstudio", "addins.dcf", package = "fhirviews"))
  expect_true(all(addins[, "Binding"] %in% getNamespaceExports("fhirviews")))
})

test_that("the DuckDB engine works with the English names", {
  english()
  skip_if_not_installed("RSQLite")
  view <- view_create("Patient", c(sex = "gender"), name = "people")
  db <- DBI::dbConnect(RSQLite::SQLite(), ":memory:")
  on.exit(DBI::dbDisconnect(db), add = TRUE)
  people <- list(c(paciente("p1"), gender = "female"))
  view_duckdb(people, view, con_db = db)
  view_duckdb(people, view, con_db = db, overwrite = FALSE)
  expect_identical(DBI::dbReadTable(db, "people")$sex, c("female", "female"))
  skip_sin_json_duckdb()
  expect_identical(view_run_duckdb(people, view)$sex, "female")
  duck <- DBI::dbConnect(duckdb::duckdb())
  on.exit(DBI::dbDisconnect(duck), add = TRUE)
  e <- tryCatch(view_run_duckdb(people, view, table = "t", lazy = TRUE),
                error = identity)
  expect_match(conditionMessage(e), "`table`", fixed = TRUE)
  view_run_duckdb(people, view, con_db = duck, table = "t")
  expect_identical(DBI::dbReadTable(duck, "t")$sex, "female")
})
