in_english <- function(code) {
  before <- options(fhirviews.idioma = NULL, fhirviews.language = "en")
  on.exit(options(before), add = TRUE)
  force(code)
}

english_error <- function(code) {
  in_english(tryCatch({
    force(code)
    NULL
  }, error = function(e) e))
}

patients <- list(
  list(resourceType = "Patient", id = "p1", gender = "female",
       birthDate = "1985-03-12",
       name = list(list(family = "Paredes", given = list("Ana", "Eva")))),
  list(resourceType = "Patient", id = "p2", gender = "male")
)

test_that("every Spanish function has an English one with the same arguments", {
  space <- asNamespace("fhirviews")
  exported <- getNamespaceExports("fhirviews")
  expect_setequal(exported, c(names(function_names), function_names))
  for (spanish in names(function_names)) {
    es <- formals(get(spanish, space))
    en <- formals(get(function_names[[spanish]], space))
    expected <- names(es)
    known <- expected %in% names(argument_names)
    expected[known] <- argument_names[expected[known]]
    if (spanish %in% c("fhir_exportar", "fhir_historial")) expected[names(es) == "desde"] <- "since"
    expect_identical(as.character(names(en)), as.character(expected),
                     info = spanish)
    # Same defaults, except for the values that are translated
    defaults <- setdiff(seq_along(es), which(names(es) %in% c("nivel", "desde",
                                                              "con")))
    expect_identical(unname(as.list(en)[defaults]), unname(as.list(es)[defaults]),
                     info = spanish)
  }
})

test_that("views give the same result with both names", {
  columns <- c(sex = "gender", birth_date = "birthDate")
  view <- view_create("Patient", columns, name = "demo")
  expect_identical(view, vista_crear("Patient", columns, nombre = "demo"))
  expect_identical(view_run(patients, view), vista_ejecutar(patients, view))
  expect_identical(view_read(view_json(view)), vista_leer(vista_json(view)))
  expect_identical(view_validate(view), vista_validar(view))
  expect_identical(
    view_run(patients, view_create("Patient", c(family = "family"),
                                   for_each = "name", keep_empty = TRUE)),
    vista_ejecutar(patients, vista_crear("Patient", c(family = "family"),
                                         por_cada = "name",
                                         incluir_vacios = TRUE)))
  expect_identical(view_fhirpath(patients, "name.given", simplify = FALSE),
                   vista_fhirpath(patients, "name.given", simplificar = FALSE))
  expect_identical(fhir_table(patients, type = "Patient", max_chars = 10),
                   fhir_tabla(patients, tipo = "Patient", max_caracteres = 10))
  expect_identical(fhir_resources(patients), fhir_recursos(patients))
  expect_identical(view_sql(view, "x.ndjson"), vista_sql(view, "x.ndjson"))
})

test_that("batches use English totals", {
  file <- tempfile(fileext = ".ndjson")
  on.exit(unlink(file))
  fhir_write(patients, file)
  expect_length(readLines(file), 2L)
  rows <- 0L
  totals <- view_run_batches(file, view_create("Patient", c(sex = "gender")),
                             function(table, batch) rows <<- rows + nrow(table),
                             batch_size = 1)
  expect_identical(rows, 2L)
  expect_named(totals, c("batches", "resources", "rows"))
})

test_that("the English catalog mirrors the Spanish one", {
  en <- view_catalog()
  es <- vista_catalogo()
  expect_named(en, c("name", "resource", "title", "description"))
  expect_setequal(en$resource, es$recurso)
  pairs <- c(alergias = "allergies", diagnosticos = "conditions",
             encuentros = "encounters", inmunizaciones = "immunizations",
             medicamentos = "medications",
             notificacion_obligatoria = "notifiable_conditions",
             pacientes = "patients", signos_vitales = "vital_signs")
  expect_setequal(names(pairs), es$nombre)
  expect_setequal(pairs, en$name)
  path <- function(f) system.file("extdata", f, package = "fhirviews")
  files <- c(path("caso_clinico.ndjson"), path("dengue_2025.ndjson.gz"),
             path("alergias_r4.ndjson"))
  resources <- fhir_resources(files)
  for (spanish in names(pairs)) {
    a <- vista_ejecutar(resources, vista_plantilla(spanish))
    b <- view_run(resources, view_template(pairs[[spanish]]))
    expect_identical(unname(as.list(b)), unname(as.list(a)), info = spanish)
    expect_gt(nrow(b), 0L)
  }
  a91 <- view_template("notifiable_conditions", constants = list(codes = "A91"))
  expect_identical(unique(view_run(resources, a91)$category), "A91")
  e <- english_error(view_template("pacientes"))
  expect_match(conditionMessage(e), "patients")
})

test_that("value sets are added with English constants", {
  codes <- data.frame(system = "http://hl7.org/fhir/sid/icd-10", code = "E11")
  view <- view_with_valueset(
    view_create("Condition", c(patient = "subject.reference")), codes,
    name = "dm")
  expect_identical(vapply(view$constant, function(k) k$name, ""),
                   c("dm_system", "dm_codes"))
  condition <- list(resourceType = "Condition", id = "c1",
                    code = list(coding = list(list(
                      system = codes$system, code = "E11"))))
  expect_identical(view_run(condition, view)$id, "c1")
})

test_that("mappings build the same resources", {
  data <- data.frame(id = c("a", "b"), sex = c("male", "female"))
  fields <- c(id = "id", gender = "sex")
  expect_identical(
    fhir_from_table(data, fhir_mapping("Patient", fields)),
    fhir_desde_tabla(data, fhir_mapa("Patient", fields)))
})

test_that("errors name the English function and arguments", {
  e <- english_error(view_run(patients, 1))
  expect_s3_class(e, "fhirviews_error")
  e <- english_error(view_create("", c(a = "b")))
  expect_match(conditionMessage(e), "`resource` must be a non-empty string")
  e <- english_error(view_create("Patient", "gender"))
  expect_match(conditionMessage(e), "`columns` must be a named")
  e <- english_error(fhir_connect("http://localhost", auth = 1, verify = FALSE))
  expect_match(conditionMessage(e), "`auth` must be created with", fixed = TRUE)
  expect_match(conditionMessage(e), "fhir_auth_client()", fixed = TRUE)
  expect_identical(as.character(conditionCall(e)[[1]]), "fhir_connect")
  e <- english_error(fhir_read(1, "Patient", "1"))
  expect_match(conditionMessage(e), "fhir_connect()", fixed = TRUE)
  e <- english_error(view_sql(view_create("Patient", c(a = "id")), from = 1))
  expect_match(conditionMessage(e), "`from`", fixed = TRUE)
  e <- english_error(fhir_mapping("Patient", "x"))
  expect_match(conditionMessage(e), "`fields`", fixed = TRUE)
  e <- english_error(fhir_from_table(patients, 1))
  expect_no_match(conditionMessage(e), "mapa|datos")
  # The Spanish functions keep their names, also after an English error
  e <- english_error(vista_crear("", c(a = "b")))
  expect_match(conditionMessage(e), "`recurso`", fixed = TRUE)
})

test_that("messages never leave Spanish names in the English functions", {
  before <- .fhirviews$api
  .fhirviews$api <- environment()
  on.exit(.fhirviews$api <- before)
  text <- in_english(vapply(mensajes_en[, 1L], tr, "", USE.NAMES = FALSE))
  spanish <- paste0("\\b(", paste(names(function_names), collapse = "|"), ")\\b")
  expect_identical(grep(spanish, text, value = TRUE, perl = TRUE), character())
  arguments <- unlist(regmatches(
    text, gregexpr("(?<=\\{\\.arg )[a-z_]+(?=\\})", text, perl = TRUE)))
  expect_identical(intersect(arguments, names(argument_names)), character())
  expect_identical(grep("\\{\\.code [^}]*[a-z_]+ = ", text, value = TRUE) |>
                     grep(pattern = paste0("\\b(", paste(names(argument_names),
                                                         collapse = "|"), ") = "),
                          value = TRUE), character())
})

test_that("conformance and engine use English fields", {
  res <- view_conformance("basic.json")
  expect_named(res, c("file", "test", "profile", "passed", "detail"))
  expect_true(all(res$passed))
  expect_output(in_english(print(res)), "passed")
  expect_named(fhirviews_engine(), c("engine", "fhirpath_js", "v8"))
  expect_output(in_english(print(fhirviews_engine())), "V8")
  expect_identical(fhirviews_fhirpath_version(), fhirviews_version_fhirpath())
})

test_that("options accept English and Spanish names", {
  before <- options(fhirviews.language = NULL, fhirviews.idioma = "es")
  on.exit(options(before))
  expect_identical(idioma_mensajes(), "es")
  options(fhirviews.language = "en")
  expect_identical(idioma_mensajes(), "en")
})

test_that("the export object is translated both ways", {
  x <- structure(list(estado = "en_curso", nivel = "paciente",
                      url_estado = "http://localhost/s", carpeta = "d",
                      progreso = "10 %", manifiesto = NULL, archivos = list(),
                      errores = character(), con = 1),
                 class = "fhir_exportacion")
  y <- export_en(x)
  expect_identical(y$status, "in_progress")
  expect_identical(y$level, "patient")
  expect_identical(export_es(y), x)
  expect_output(in_english(print(y)), "<fhir_export> in progress (level patient)",
                fixed = TRUE)
  e <- english_error(fhir_export_status(1))
  expect_match(conditionMessage(e), "fhir_export()", fixed = TRUE)
})
