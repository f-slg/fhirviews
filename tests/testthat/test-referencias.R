# Referencias a varios servidores: el mismo id en otro servidor es otro recurso

observaciones <- function(referencias) {
  lapply(seq_along(referencias), function(i) {
    list(resourceType = "Observation", id = paste0("o", i), status = "final",
         code = list(text = "x"), subject = list(reference = referencias[i]))
  })
}
vista_clave <- function(...) {
  vista_crear("Observation", c(paciente = "subject.getReferenceKey(Patient)",
                               sin_tipo = "subject.getReferenceKey()", ...))
}
sin_avisos <- function(x) {
  suppressWarnings(x, classes = "fhirviews_aviso_servidores")
}

casos <- c(
  "Patient/1" = "1",
  "Patient/1/_history/2" = "1",
  "https://a.org/fhir/Patient/1" = "1",
  "https://a.org/fhir/Patient/1/_history/2" = "1",
  "HTTPS://A.org/fhir/Patient/1" = "1",
  "https://b.org/fhir/Patient/1" = NA,
  "https://a.org/otro/Patient/1" = NA,
  "https://a.org/fhir2/Patient/1" = NA,
  "https://a.org/FHIR/Patient/1" = NA,
  "urn:uuid:0c3151bd-1cbf-4d64-b04d-cd9187a4c6e0" = NA,
  "#p1" = NA,
  "Patient?identifier=http://hosp.org/id/123" = NA,
  "https://a.org/fhir/Patient?identifier=http://hosp.org/id|9" = NA,
  "https://a.org/Patient" = NA,
  "Patient/1#x" = NA,
  "Patient/1/" = NA,
  "//b.org/fhir/Patient/1" = NA,
  "/Patient/1" = NA,
  "../Patient/1" = NA,
  "other/Patient/1" = NA,
  "https://user:secret@b.org/fhir/Patient/1" = NA,
  "Patient/1 2" = NA,
  "Patient/1_2" = NA,
  "Patient/p.1-a/_history/v.2" = "p.1-a",
  "Patient/1/_history" = NA,
  "Patient/1/_history/" = NA,
  "Patient/1/_historyExtra" = NA,
  "Patient/1/_history/2/extra" = NA,
  "Patient/1/_history/2#x" = NA,
  "https://a.org/fhir/Patient/1/_history/2?x" = NA,
  "Patient" = NA
)
# Solo cambian con `servidor`
de_otro <- c(6:9)

test_that("con servidor, las referencias a otros no tienen clave", {
  x <- observaciones(names(casos))
  for (servidor in c("https://a.org/fhir", "https://A.org/fhir/")) {
    expect_warning(res <- vista_ejecutar(x, vista_clave(), servidor = servidor),
                   class = "fhirviews_aviso_servidores")
    expect_identical(res$paciente, unname(casos))
    expect_identical(res$sin_tipo, unname(casos))
  }
  expect_identical(
    sin_avisos(vista_fhirpath(x, "subject.getReferenceKey(Patient)",
                              servidor = "https://a.org/fhir")),
    unname(casos))
})

test_that("sin servidor las claves no cambian y se avisa si hay varios", {
  x <- observaciones(names(casos))
  esperado <- unname(casos)
  esperado[de_otro] <- "1"
  expect_warning(res <- vista_ejecutar(x, vista_clave()),
                 class = "fhirviews_aviso_servidores")
  expect_identical(res$paciente, esperado)
  expect_no_warning(vista_ejecutar(x[1:5], vista_clave()))
  expect_no_warning(vista_ejecutar(x[c(1, 6)], vista_clave()))
})

test_that("el aviso cuenta cada recurso una vez y dice los servidores", {
  x <- observaciones(c("Patient/1", "https://b.org/fhir/Patient/1",
                       "https://B.org/fhir/Patient/1", "https://b.org/fhir/Patient/2",
                       "https://c.org/Patient/1", "https://c.org/Group/7"))
  # vista_clave() evalua dos veces cada referencia
  aviso <- expect_warning(vista_ejecutar(x, vista_clave(),
                                         servidor = "https://a.org/fhir"),
                          class = "fhirviews_aviso_servidores")
  expect_equal(aviso$n, 4)
  expect_identical(aviso$servidores, c("https://b.org/fhir", "https://c.org"))
  # Con el tipo no cuentan las referencias a otros tipos
  vista <- vista_crear("Observation", c(p = "subject.getReferenceKey(Patient)"))
  aviso <- expect_warning(vista_ejecutar(x, vista, servidor = "https://a.org/fhir"),
                          class = "fhirviews_aviso_servidores")
  expect_equal(aviso$n, 3)
  # Varias direcciones del mismo servidor
  expect_no_warning(res <- vista_ejecutar(
    x, vista, servidor = c("https://b.org/fhir", "https://c.org")))
  expect_identical(res$p, c("1", "1", "1", "2", "1", NA))
})

test_that("el servidor no queda puesto para la siguiente vista", {
  x <- observaciones("https://b.org/fhir/Patient/1")
  expect_true(is.na(sin_avisos(vista_ejecutar(
    x, vista_clave(), servidor = "https://a.org/fhir"))$paciente))
  expect_identical(vista_ejecutar(x, vista_clave())$paciente, "1")
  # Tampoco despues de un error
  mala <- vista_crear("Observation", c(p = "subject.getReferenceKey(Patient)",
                                       q = "status.toInteger().foo(1)"))
  expect_error(vista_ejecutar(x, mala, validar = FALSE,
                              servidor = "https://a.org/fhir"))
  expect_identical(vista_ejecutar(x, vista_clave())$paciente, "1")
})

test_that("servidor debe ser una direccion", {
  for (malo in list("a.org", "", NA_character_, character(), 1, "ftp://a.org",
                    "https://a.org/fhir?x=1", "https://", "https://user:secret@a.org")) {
    expect_error(vista_ejecutar(list(), vista_clave(), servidor = malo),
                 class = "fhirviews_error")
    expect_error(vista_sql(vista_clave(), servidor = malo),
                 class = "fhirviews_error")
  }
})

test_that("la clave requiere un id y una version de longitud valida", {
  id <- strrep("z", 64L)
  x <- observaciones(paste0("Patient/", c(id, paste0(id, "a"),
    paste0("a/_history/", id), paste0("a/_history/", id, "b"))))
  expect_identical(view_run(x, vista_clave())$paciente, c(id, NA, "a", NA))
})

test_that("por lotes hay un solo aviso, al final, tambien en modo estricto", {
  archivo <- tempfile(fileext = ".ndjson")
  on.exit(unlink(archivo))
  fhir_escribir(observaciones(c("https://a.org/fhir/Patient/1",
                                "https://b.org/fhir/Patient/1",
                                "https://b.org/fhir/Patient/1")), archivo)
  vista <- list(resource = "Observation", select = list(list(column = list(
    list(name = "p", path = "subject.getReferenceKey(Patient)", type = "string")))))
  for (estricto in c(FALSE, TRUE)) {
    for (servidor in list(NULL, "https://a.org/fhir")) {
      claves <- character()
      avisos <- list()
      totales <- withCallingHandlers(
        vista_ejecutar_lotes(archivo, vista, function(tabla, bloque) {
          claves <<- c(claves, tabla$p)
          # Una vista dentro de `procesar` no cambia el servidor de los lotes
          vista_ejecutar(observaciones("Patient/1"), vista)
        }, tamano_lote = 1, estricto = estricto, servidor = servidor),
        warning = function(w) {
          avisos[[length(avisos) + 1L]] <<- w
          invokeRestart("muffleWarning")
        })
      expect_equal(totales$filas, 3)
      expect_length(avisos, 1L)
      expect_s3_class(avisos[[1L]], "fhirviews_aviso_servidores")
      expect_identical(claves, if (is.null(servidor)) c("1", "1", "1") else
        c("1", NA, NA))
      if (!is.null(servidor)) expect_equal(avisos[[1L]]$n, 1)
    }
  }
})

test_that("la expresion regular es la misma en R y en JavaScript", {
  js <- readLines(system.file("js", "fhirviews.js", package = "fhirviews"))
  linea <- grep("var patronReferencia = /", js, value = TRUE)
  expect_length(linea, 1L)
  patron <- sub("/;$", "", sub("^.*patronReferencia = /", "", linea))
  expect_identical(gsub("\\/", "/", patron, fixed = TRUE), patron_referencia)
  linea <- grep("var patronTipoReferencia = /", js, value = TRUE)
  patron <- sub("/;$", "", sub("^.*patronTipoReferencia = /", "", linea))
  expect_identical(gsub("\\/", "/", patron, fixed = TRUE), patron_tipo_referencia)
})

test_that("los avisos salen en ingles con los nombres en ingles", {
  antes <- options(fhirviews.idioma = NULL, fhirviews.language = "en")
  on.exit(options(antes))
  x <- observaciones(c("https://a.org/fhir/Patient/1", "https://b.org/fhir/Patient/1"))
  aviso <- expect_warning(view_run(x, vista_clave()),
                          class = "fhirviews_aviso_servidores")
  expect_match(conditionMessage(aviso), "references to 2 servers")
  expect_match(conditionMessage(aviso), "`server`", fixed = TRUE)
  aviso <- expect_warning(view_run(x, vista_clave(), server = "https://a.org/fhir"),
                          class = "fhirviews_aviso_servidores")
  expect_match(conditionMessage(aviso), "1 resource on other servers")
})

test_that("vista_duckdb usa el servidor en todas las vistas", {
  skip_if_not_installed("duckdb")
  x <- observaciones(c("https://a.org/fhir/Patient/1", "https://b.org/fhir/Patient/1"))
  aviso <- expect_warning(
    db <- vista_duckdb(x, list(uno = vista_clave(), dos = vista_clave()),
                       servidor = "https://a.org/fhir"),
    class = "fhirviews_aviso_servidores")
  on.exit(DBI::dbDisconnect(db))
  expect_equal(aviso$n, 1)
  for (tabla in c("uno", "dos")) {
    expect_identical(DBI::dbReadTable(db, tabla)$paciente, c("1", NA))
  }
})

# --- Motor DuckDB ------------------------------------------------------------

con_json <- function() {
  skip_sin_json_duckdb()
  conectar_duckdb()
}
con_aviso <- function(expr) {
  aviso <- NULL
  valor <- withCallingHandlers(expr, fhirviews_aviso_servidores = function(w) {
    aviso <<- w
    invokeRestart("muffleWarning")
  })
  list(valor = valor, n = aviso$n, servidores = aviso$servidores)
}

test_that("un tipo declarado contradictorio no da clave ni cuenta como referencia externa", {
  x <- observaciones(c(rep("Patient/p", 6L), "https://b.org/fhir/Patient/p"))
  tipos <- c("Patient", "Group", "http://hl7.org/fhir/StructureDefinition/Patient",
             "http://hl7.org/fhir/StructureDefinition/Device",
             "https://hl7.org/fhir/StructureDefinition/Patient",
             "https://hl7.org/fhir/StructureDefinition/Group", "Group")
  for (i in seq_along(x)) x[[i]]$subject$type <- tipos[i]
  esperado <- c("p", NA, "p", NA, "p", NA, NA)
  js <- con_aviso(view_run(x, vista_clave(), server = "https://a.org/fhir"))
  expect_identical(js$valor$paciente, esperado)
  expect_identical(js$valor$sin_tipo, esperado)
  expect_null(js$servidores)
  con <- con_json()
  on.exit(DBI::dbDisconnect(con))
  sql <- con_aviso(view_run_duckdb(x, vista_clave(), con, server = "https://a.org/fhir"))
  expect_equal(sql, js)
})

test_that("DuckDB usa la expresion completa al contar claves entre parentesis", {
  con <- con_json()
  on.exit(DBI::dbDisconnect(con))
  servidor <- "https://a.org/_history-api"
  x <- observaciones(c("https://a.org/_history-api/Patient/1/_history/2",
                       "https://b.org/fhir/Patient/1/_history/2",
                       "https://b.org/fhir/Patient/1/_history/invalida#x",
                       "https://user:secret@b.org/fhir/Patient/1"))
  vista <- vista_crear("Observation", c(p = "((subject.getReferenceKey(Patient)))"))
  js <- con_aviso(view_run(x, vista, server = servidor))
  sql <- con_aviso(view_run_duckdb(x, vista, con, server = servidor))
  expect_identical(js$valor$p, c("1", NA, NA, NA))
  expect_equal(js$n, 1)
  expect_identical(js$servidores, "https://b.org/fhir")
  expect_equal(sql, js)
})

test_that("DuckDB respeta el servidor en el filtro y el tipo en cada rama", {
  con <- con_json()
  on.exit(DBI::dbDisconnect(con))
  servidor <- "https://a.org/fhir"
  x <- observaciones(c("Patient/1", "https://a.org/fhir/Patient/2"))
  x[[1]]$performer <- list(list(reference = "https://b.org/fhir/Patient/3"))
  x[[2]]$performer <- list(list(reference = "https://c.org/fhir/Group/4"))
  rama <- function(tipo) list(column = list(
    list(name = "p", path = sprintf("(performer.getReferenceKey(%s))", tipo))))
  vista <- list(resource = "Observation",
    where = list(list(path = "subject.getReferenceKey(Patient).exists()")),
    select = list(list(unionAll = list(rama("Patient"), rama("Group")))))
  js <- con_aviso(view_run(x, vista, server = servidor))
  sql <- con_aviso(view_run_duckdb(x, vista, con, server = servidor))
  expect_equal(js$n, 2)
  expect_equal(sql, js)
})

test_that("DuckDB da las mismas claves y el mismo aviso", {
  con <- con_json()
  on.exit(DBI::dbDisconnect(con))
  x <- observaciones(names(casos))
  x[[1]]$performer <- list(list(reference = "https://b.org/fhir/Patient/8"),
                           list(reference = "https://d.org/Patient/9"),
                           list(reference = "Patient/3"))
  filas <- list(resource = "Observation", select = list(
    list(column = list(list(name = "id", path = "getResourceKey()"))),
    list(forEachOrNull = "performer", column = list(
      list(name = "autor", path = "getReferenceKey(Patient)")))))
  union <- list(resource = "Observation",
    where = list(list(path = "status = 'final'")),
    select = list(list(unionAll = list(
      list(column = list(list(name = "p", path = "subject.getReferenceKey(Patient)"))),
      list(forEach = "performer",
           column = list(list(name = "p", path = "getReferenceKey()")))))))
  coleccion <- list(resource = "Observation", select = list(list(column = list(
    list(name = "p", path = "performer.getReferenceKey(Patient)", collection = TRUE)))))
  sin_clave <- vista_crear("Observation", c(estado = "status"))
  for (vista in list(vista_clave(), filas, union, coleccion, sin_clave)) {
    for (servidor in list(NULL, "https://a.org/fhir",
                          c("https://b.org/fhir", "https://a.org/fhir"))) {
      js <- con_aviso(vista_ejecutar(x, vista, servidor = servidor))
      sql <- con_aviso(vista_ejecutar_duckdb(x, vista, con_db = con,
                                             servidor = servidor))
      expect_equal(sql, js)
    }
  }
})

test_that("DuckDB guarda la tabla con el servidor y diferido no avisa", {
  con <- con_json()
  on.exit(DBI::dbDisconnect(con))
  x <- observaciones(c("https://a.org/fhir/Patient/1", "https://b.org/fhir/Patient/1"))
  expect_warning(vista_ejecutar_duckdb(x, vista_clave(), con_db = con, tabla = "t",
                                       servidor = "https://a.org/fhir"),
                 class = "fhirviews_aviso_servidores")
  expect_identical(DBI::dbReadTable(con, "t")$paciente, c("1", NA))
  skip_if_not_installed("dbplyr")
  expect_no_warning(d <- vista_ejecutar_duckdb(
    x, vista_clave(), con_db = con, diferido = TRUE, servidor = "https://a.org/fhir"))
  expect_identical(dplyr::collect(d)$paciente, c("1", NA))
})
