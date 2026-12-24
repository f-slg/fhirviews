con_idioma <- function(idioma, codigo) {
  anterior <- options(fhirviews.idioma = idioma)
  on.exit(options(anterior), add = TRUE)
  force(codigo)
}

# Textos que recibe el primer argumento de las funciones que traducen
textos_mensajes <- function() {
  espacio <- asNamespace("fhirviews")
  textos <- character()
  constantes <- function(x) {
    if (is.character(x)) return(x)
    if (!is.call(x) || identical(x[[1]], quote(getOption)) ||
        identical(x[[1]], quote(sub))) return(character())
    # Una llamada anidada que traduce se revisa por su cuenta
    unlist(lapply(as.list(x)[-1], function(y) {
      if (missing(y)) character() else constantes(y)
    }), use.names = FALSE)
  }
  recorrer <- function(x, traducen) {
    if (is.call(x)) {
      if (is.name(x[[1]]) && as.character(x[[1]]) %in% traducen &&
          length(x) > 1L) {
        textos <<- c(textos, constantes(x[[2]]))
      }
      for (i in seq_along(x)) {
        y <- x[[i]]
        if (!missing(y)) recorrer(y, traducen)
      }
    } else if (is.pairlist(x)) {
      for (i in seq_along(x)) {
        y <- x[[i]]
        if (!missing(y)) recorrer(y, traducen)
      }
    }
  }
  for (nombre in ls(espacio, all.names = TRUE)) {
    f <- get(nombre, espacio)
    if (!is.function(f)) next
    propias <- switch(nombre, fp_tokens = , fp_analizar = "error",
                      problemas_vista = "agregar")
    recorrer(body(f), c("abortar", "advertir", "tr", "trf", "no_traducible",
                        "error_sql", "error_mapeo", propias))
  }
  unique(gsub("(?<=\\S)[ ]*\n[ ]+(?=\\S)", " ", textos, perl = TRUE))
}

test_that("todos los mensajes tienen traduccion al ingles", {
  textos <- textos_mensajes()
  expect_gt(length(textos), 300L)
  # Lo que queda fuera de las llaves de cli debe tener alguna palabra
  sin_codigo <- textos
  repeat {
    nuevo <- gsub("\\{[^{}]*\\}", "", sin_codigo)
    if (identical(nuevo, sin_codigo)) break
    sin_codigo <- nuevo
  }
  con_palabras <- grepl("[a-z]{2,}", sin_codigo) & grepl("[ .]", textos)
  expect_identical(setdiff(textos[con_palabras], mensajes_en[, 1L]),
                   character())
})

test_that("el catalogo de mensajes es coherente", {
  expect_identical(ncol(mensajes_en), 2L)
  expect_false(anyNA(mensajes_en))
  expect_false(anyDuplicated(mensajes_en[, 1L]) > 0L)
  # Una traduccion no puede traducirse otra vez
  expect_false(any(mensajes_en[, 2L] %in% mensajes_en[, 1L]))
  # Las dos versiones usan los mismos valores
  partes <- function(x, patron) lapply(regmatches(x, gregexpr(patron, x)), sort)
  expect_identical(partes(mensajes_en[, 1L], "%([0-9][$])?-?[0-9]*[sd]"),
                   partes(mensajes_en[, 2L], "%([0-9][$])?-?[0-9]*[sd]"))
  llaves <- function(x) {
    x <- gsub("'[^']*'", "''", gsub("\\{\\?[^}]*\\}", "", x))
    partes(x, "\\{[^{} ]*")
  }
  expect_identical(llaves(mensajes_en[, 1L]), llaves(mensajes_en[, 2L]))
})

test_that("se elige el idioma con la opcion y con la lista de LANGUAGE", {
  expect_identical(con_idioma("es", idioma_mensajes()), "es")
  expect_identical(con_idioma("en", idioma_mensajes()), "en")
  expect_identical(elegir_idioma("es_EC.UTF-8"), "es")
  expect_identical(elegir_idioma("es"), "es")
  expect_identical(elegir_idioma("Spanish_Ecuador.utf8"), "es")
  expect_identical(elegir_idioma("fr:es_EC:en"), "es")
  expect_identical(elegir_idioma("en_US:es"), "en")
  expect_identical(elegir_idioma("Estonian_Estonia.1257"), "en")
  expect_identical(elegir_idioma("de_DE.UTF-8"), "en")
  expect_identical(elegir_idioma(""), "en")
})

test_that("sin la opcion se usa el idioma de R", {
  skip_on_os("windows")
  anterior <- Sys.getlocale("LC_MESSAGES")
  lenguas <- Sys.getenv("LANGUAGE", NA)
  on.exit({
    Sys.setlocale("LC_MESSAGES", anterior)
    if (is.na(lenguas)) Sys.unsetenv("LANGUAGE") else
      Sys.setenv(LANGUAGE = lenguas)
  }, add = TRUE)
  Sys.setlocale("LC_MESSAGES", "C")
  Sys.setenv(LANGUAGE = "es")
  expect_identical(con_idioma(NULL, idioma_mensajes()), "en")
  regional <- ""
  for (l in c("en_US.UTF-8", "en_US.utf8", "es_EC.UTF-8", "es_ES.UTF-8")) {
    regional <- suppressWarnings(Sys.setlocale("LC_MESSAGES", l))
    if (nzchar(regional)) break
  }
  skip_if(!nzchar(regional), "no hay otra configuracion regional")
  expect_identical(con_idioma(NULL, idioma_mensajes()), "es")
  Sys.setenv(LANGUAGE = "en")
  expect_identical(con_idioma(NULL, idioma_mensajes()), "en")
})

test_that("los errores, avisos y salidas salen en ingles", {
  mensaje <- function(codigo) {
    con_idioma("en", cli::ansi_strip(conditionMessage(
      tryCatch(codigo, condition = function(e) e))))
  }
  expect_match(mensaje(vista_leer(1)), "must be JSON text")
  expect_match(mensaje(fhir_conectar("ftp://x")), "must start with")
  expect_match(mensaje(vista_fhirpath(list(resourceType = "Patient"), "id.(")),
               "Error while evaluating the FHIRPath expression")
  expect_match(mensaje(fhir_mapa("Patient", c(nada = "x"))), "mapping must include id")
  problemas <- mensaje(vista_validar(list(
    resource = "Patient",
    select = list(list(column = list(list(name = "1id", path = "id"),
                                     list(name = "a", path = "id.(")))))))
  expect_match(problemas, "The ViewDefinition is not valid")
  expect_match(problemas, "must\\s+start\\s+with\\s+a\\s+letter")
  expect_match(problemas, "The expression in")
  vista <- vista_crear("Patient", c(sexo = "gender"))
  expect_output(con_idioma("en", print(vista)), "Columns \\(2\\): id, sexo")
  expect_output(con_idioma("es", print(vista)), "Columnas \\(2\\): id, sexo")
})

test_that("los textos partidos en varias lineas salen en una", {
  texto <- "{.field %s} solo puede tener uno de forEach, forEachOrNull y\n   repeat."
  expect_false(grepl("\n", con_idioma("es", tr(texto))))
  expect_match(con_idioma("en", tr(texto)), "can only have one of")
  # Un texto que no es del paquete no cambia
  expect_identical(con_idioma("en", tr(c(a = "otro\n  texto"))),
                   c(a = "otro\n  texto"))
})

test_that("los avisos no muestran la llamada interna", {
  aviso <- tryCatch(advertir("Motivo"), warning = function(w) w)
  expect_null(conditionCall(aviso))
})
