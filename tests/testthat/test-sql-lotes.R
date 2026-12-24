# Construccion de recursos desde SQL por bloques

mapa_lotes <- function() {
  fhir_mapa("Observation", c(id = "id", "subject.reference" = "pac",
                             "valueQuantity.value" = "valor",
                             effectiveDateTime = "fecha"),
            constantes = list(status = "final", "code.text" = "Prueba"),
            referencias = c("subject.reference" = "Patient"))
}

datos_lotes <- function(n = 7L) {
  data.frame(orden = seq_len(n), id = paste0("o", rev(seq_len(n))),
             pac = paste0("p", seq_len(n)),
             # Las primeras filas sin fecha: el primer bloque es todo NA
             valor = sprintf("%d.%s", seq_len(n), rep_len(c("50", "00", "1"), n)),
             fecha = ifelse(seq_len(n) <= 3L, NA, "2026-01-02"))
}

consulta_lotes <- "SELECT id, pac, valor, fecha FROM obs ORDER BY orden"

base_lotes <- function(tipo, datos = datos_lotes(), envir = parent.frame()) {
  skip_if_not_installed("DBI")
  skip_if_not_installed(tipo)
  db <- if (tipo == "duckdb") conectar_duckdb() else
    DBI::dbConnect(RSQLite::SQLite(), ":memory:")
  do.call(on.exit, list(bquote(DBI::dbDisconnect(.(db))), add = TRUE,
                        after = FALSE), envir = envir)
  DBI::dbWriteTable(db, "obs", datos)
  db
}

carpeta_lotes <- function(envir = parent.frame()) {
  carpeta <- tempfile("lotes-")
  dir.create(carpeta)
  do.call(on.exit, list(bquote(unlink(.(carpeta), recursive = TRUE)),
                        add = TRUE), envir = envir)
  carpeta
}

for (tipo in c("RSQLite", "duckdb")) local({
  tipo <- tipo
  test_that(paste("los bloques dan los mismos recursos que la consulta entera:", tipo), {
    db <- base_lotes(tipo)
    carpeta <- carpeta_lotes()
    m <- mapa_lotes()
    entera <- fhir_desde_sql(db, consulta_lotes, m)
    referencia <- file.path(carpeta, "entera.ndjson")
    fhir_escribir(entera, referencia)
    for (tamano in c(1, 3, 7, 100)) {
      partes <- list()
      numeros <- numeric()
      total <- fhir_desde_sql_lotes(db, consulta_lotes, m, function(r, bloque) {
        expect_s3_class(r, "fhir_recursos")
        partes[[length(partes) + 1L]] <<- r
        numeros <<- c(numeros, bloque)
      }, tamano_lote = tamano)
      expect_equal(total, list(bloques = ceiling(7 / tamano), recursos = 7))
      expect_equal(numeros, seq_len(ceiling(7 / tamano)))
      expect_identical(do.call(c, partes), entera)
      archivo <- file.path(carpeta, "lotes.ndjson")
      expect_equal(fhir_desde_sql_lotes(db, consulta_lotes, m, archivo = archivo,
                                        tamano_lote = tamano), total)
      expect_identical(unname(tools::md5sum(archivo)),
                       unname(tools::md5sum(referencia)))
    }
    expect_match(readLines(referencia)[2], "\"value\":2.00", fixed = TRUE)
  })

  test_that(paste("admite parametros enlazados:", tipo), {
    db <- base_lotes(tipo)
    sql <- "SELECT id, pac, valor, fecha FROM obs WHERE orden > ? ORDER BY orden"
    ids <- character()
    fhir_desde_sql_lotes(db, sql, mapa_lotes(), function(r, b) {
      ids <<- c(ids, vapply(r, function(x) x$id, ""))
    }, tamano_lote = 2, parametros = list(4L))
    expect_identical(ids, c("o3", "o2", "o1"))
  })

  test_that(paste("una consulta vacia comprueba columnas y no llama a procesar:", tipo), {
    db <- base_lotes(tipo)
    carpeta <- carpeta_lotes()
    vacia <- "SELECT id, pac, valor, fecha FROM obs WHERE orden < 0"
    cero <- list(bloques = 0, recursos = 0)
    expect_equal(fhir_desde_sql_lotes(db, vacia, mapa_lotes(),
                                      function(...) stop("no debe llamarse")), cero)
    archivo <- file.path(carpeta, "vacio.ndjson")
    expect_equal(fhir_desde_sql_lotes(db, vacia, mapa_lotes(), archivo = archivo),
                 cero)
    expect_identical(file.size(archivo), 0)
    expect_error(fhir_desde_sql_lotes(db, "SELECT id FROM obs WHERE orden < 0",
                                      mapa_lotes(), function(...) NULL),
                 "Faltan columnas", class = "fhirviews_error_mapeo")
  })

  test_that(paste("los errores dan la fila global y no tocan el archivo previo:", tipo), {
    d <- datos_lotes()
    d$valor[6] <- "no-es-numero"
    db <- base_lotes(tipo, d)
    carpeta <- carpeta_lotes()
    archivo <- file.path(carpeta, "salida.ndjson")
    writeLines("previo", archivo)
    e <- expect_error(fhir_desde_sql_lotes(db, consulta_lotes, mapa_lotes(),
                                           archivo = archivo, tamano_lote = 2),
                      class = "fhirviews_error_mapeo")
    entero <- expect_error(fhir_desde_sql(db, consulta_lotes, mapa_lotes()),
                           class = "fhirviews_error_mapeo")
    expect_equal(e$fila, 6)
    expect_equal(e$bloque, 3)
    expect_identical(e$campo, entero$campo)
    expect_identical(conditionMessage(e), conditionMessage(entero))
    expect_identical(readLines(archivo), "previo")
    expect_identical(list.files(carpeta, all.files = TRUE, no.. = TRUE),
                     "salida.ndjson")
    # El resultado quedo liberado: la conexion se puede volver a usar
    expect_no_warning(
      expect_equal(DBI::dbGetQuery(db, "SELECT count(*) AS n FROM obs")$n, 7))
  })

  test_that(paste("detecta id repetidos entre bloques:", tipo), {
    d <- datos_lotes()
    d$id[7] <- d$id[2]
    db <- base_lotes(tipo, d)
    llamadas <- 0L
    e <- expect_error(
      fhir_desde_sql_lotes(db, consulta_lotes, mapa_lotes(),
                           function(...) llamadas <<- llamadas + 1L,
                           tamano_lote = 3),
      "unico", class = "fhirviews_error_mapeo")
    expect_equal(e$fila, 7)
    expect_equal(e$bloque, 3)
    expect_match(conditionMessage(e), "Fila 7.", fixed = TRUE)
    expect_identical(llamadas, 2L)
    # Dentro de un mismo bloque, como en fhir_desde_sql()
    expect_error(fhir_desde_sql_lotes(db, consulta_lotes, mapa_lotes(),
                                      function(...) NULL), "unico",
                 class = "fhirviews_error_mapeo")
  })
})

test_that("un error de procesar llega intacto y libera la consulta", {
  db <- base_lotes("RSQLite")
  expect_error(
    fhir_desde_sql_lotes(db, consulta_lotes, mapa_lotes(), function(r, b) {
      if (b == 2) rlang::abort("destino lleno", class = "mi_error", fila = 1L)
    }, tamano_lote = 2), "destino lleno", class = "mi_error")
  # RSQLite avisa si queda un resultado abierto al lanzar otra consulta
  expect_no_warning(DBI::dbGetQuery(db, "SELECT 1"))
  expect_error(fhir_desde_sql_lotes(db, "SELECT * FROM no_existe", mapa_lotes(),
                                    function(...) NULL))
  expect_error(fhir_desde_sql_lotes(db, paste(consulta_lotes, "LIMIT ?"),
                                    mapa_lotes(), function(...) NULL,
                                    parametros = list(1, 2)))
  expect_no_warning(DBI::dbGetQuery(db, "SELECT 1"))
})

test_that("la fila global no usa notacion cientifica", {
  e <- rlang::catch_cnd(error_mapeo("Mal.", fila = 1L, campo = "id"))
  g <- error_fila_global(e, 99999, 11)
  expect_equal(g$fila, 1e5)
  expect_match(conditionMessage(g), "Fila 100000.", fixed = TRUE)
})

test_that("reemplaza el destino de un enlace simbolico y conserva el enlace", {
  skip_on_os("windows")
  db <- base_lotes("RSQLite")
  carpeta <- carpeta_lotes()
  real <- file.path(carpeta, "real.ndjson")
  enlace <- file.path(carpeta, "enlace.ndjson")
  writeLines("previo", real)
  file.symlink(real, enlace)
  fhir_desde_sql_lotes(db, consulta_lotes, mapa_lotes(), archivo = enlace)
  expect_true(nzchar(Sys.readlink(enlace)))
  expect_length(readLines(real), 7L)
})

test_that("comprueba los argumentos antes de consultar", {
  db <- base_lotes("RSQLite")
  f <- function(...) fhir_desde_sql_lotes(db, consulta_lotes, mapa_lotes(), ...)
  nada <- function(...) NULL
  expect_error(f(), class = "fhirviews_error_mapeo")
  expect_error(f(nada, archivo = "x.ndjson"), class = "fhirviews_error_mapeo")
  expect_error(f("no"), class = "fhirviews_error_mapeo")
  for (n in list(0, 1.5, NA, Inf, "2", c(1, 2))) {
    expect_error(f(nada, tamano_lote = n), class = "fhirviews_error_mapeo")
  }
  expect_error(f(archivo = file.path(tempdir(), "no-existe", "x.ndjson")),
               "carpeta", class = "fhirviews_error_mapeo")
  expect_error(f(archivo = tempdir()), "carpeta", class = "fhirviews_error_mapeo")
  expect_error(fhir_desde_sql_lotes(db, "", mapa_lotes(), nada),
               class = "fhirviews_error_mapeo")
})

test_that("pasa el componente a cada bloque", {
  db <- base_lotes("RSQLite")
  usado <- 0L
  local_mocked_bindings(
    comprobar_componente_rust = function(...) invisible(NULL),
    validar_con_componente = function(recursos, textos, componente, validar_r) {
      usado <<- usado + 1L
      validar_r(seq_along(recursos))
    })
  total <- fhir_desde_sql_lotes(db, consulta_lotes, mapa_lotes(),
                                function(...) NULL, tamano_lote = 3,
                                componente = list())
  expect_equal(total$recursos, 7)
  expect_identical(usado, 3L)
})

test_that("el archivo conserva sus permisos y un enlace roto se rechaza", {
  skip_on_os("windows")
  skip_if_not_installed("RSQLite")
  db <- DBI::dbConnect(RSQLite::SQLite(), ":memory:")
  on.exit(DBI::dbDisconnect(db))
  mapa <- fhir_mapa("Patient", c(id = "id"))
  f <- tempfile(fileext = ".ndjson")
  file.create(f)
  Sys.chmod(f, "600")
  fhir_desde_sql_lotes(db, "SELECT 'a' AS id", mapa, archivo = f)
  expect_identical(format(file.mode(f)), "600")
  expect_length(readLines(f), 1L)
  enlace <- tempfile()
  file.symlink(tempfile(), enlace)
  expect_error(fhir_desde_sql_lotes(db, "SELECT 'a' AS id", mapa, archivo = enlace),
               "enlace", class = "fhirviews_error_mapeo")
  unlink(c(f, enlace))
})
