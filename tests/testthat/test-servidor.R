# Pruebas contra servidores reales. No se ejecutan en CRAN.
#
# * Lectura: el servidor público https://hapi.fhir.org/baseR4.
# * Escritura: solo si la variable de entorno FHIRVIEWS_SERVIDOR_ESCRITURA
#   apunta a un servidor de pruebas propio.
# * Integracion automatizada aislada: bash data-raw/probar-hapi.sh
#   (imagen fijada por digest, Docker o Podman, limpieza al terminar).

publico <- "https://hapi.fhir.org/baseR4"

test_that("lectura y paginacion en el servidor publico", {
  skip_on_cran()
  skip_if(identical(Sys.getenv("FHIRVIEWS_SOLO_SERVIDOR_PROPIO"), "true"),
          "Servidor publico excluido de la integracion aislada")
  skip_if_not(fhir_disponible(publico, tiempo = 10), "the public HAPI server does not respond")
  con <- fhir_conectar(publico)
  expect_identical(con$version_fhir, "4.0.1")
  r <- fhir_buscar(con, "Patient", `_count` = 5, max_paginas = 2,
                   progreso = FALSE)
  expect_gt(length(r), 5L)
  expect_lte(length(r), 10L)
  df <- vista_ejecutar(r, vista_crear("Patient", c(sexo = "gender")))
  expect_identical(nrow(df), length(r))
  expect_identical(fhir_leer(con, "Patient", r[[1]]$id)$id, r[[1]]$id)
  expect_error(fhir_leer(con, "Patient", "fhirviews-no-existe-0"),
               class = "fhirviews_error_http")
})

# URL del servidor de escritura, o se omite la prueba
servidor_escritura <- function() {
  skip_on_cran()
  url <- Sys.getenv("FHIRVIEWS_SERVIDOR_ESCRITURA")
  skip_if(!nzchar(url), "FHIRVIEWS_SERVIDOR_ESCRITURA is not set")
  skip_if_not(fhir_disponible(url), "the test server does not respond")
  url
}

# Texto único por ejecución, para no mezclar datos de ejecuciones anteriores
marca_prueba <- function() {
  gsub("[^A-Za-z0-9]", "",
       paste0("fv", format(Sys.time(), "%Y%m%d%H%M%OS3"),
              sample.int(1e6, 1)))
}

sis_prueba <- "https://f-slg.github.io/fhirviews/prueba"

test_that("Candidato R4 con cinco recursos y perfiles base", {
  con <- fhir_conectar(servidor_escritura(), panel = FALSE)
  skip_if_not_installed("DBI")
  skip_if_not_installed("duckdb", "1.5.5")
  salida <- tempfile("candidato-r4-")
  on.exit(unlink(salida, recursive = TRUE), add = TRUE)
  anterior <- Sys.getenv(c("FHIRVIEWS_R4_SALIDA", "FHIRVIEWS_R4_SQL"), unset = NA_character_)
  on.exit(for (nombre in names(anterior)) {
    if (is.na(anterior[[nombre]])) Sys.unsetenv(nombre) else
      do.call(Sys.setenv, stats::setNames(list(anterior[[nombre]]), nombre))
  }, add = TRUE)
  Sys.setenv(FHIRVIEWS_R4_SALIDA = salida, FHIRVIEWS_R4_SQL = "true")
  expect_output(source(system.file("examples", "r4-estabilidad.R", package = "fhirviews")),
                 "Recorrido R4 aprobado")
  textos <- readLines(file.path(salida, "recursos-r4.ndjson"), encoding = "UTF-8")
  expect_length(textos, 6L)
  for (texto in textos) {
    tipo <- jsonlite::fromJSON(texto)$resourceType
    perfil <- paste0("http://hl7.org/fhir/StructureDefinition/", tipo)
    expect_true(attr(fhir_validar(con, texto, perfil = perfil), "valido"))
  }
  # El mismo validador debe detectar una alteracion del candidato.
  invalido <- fhir_recursos(textos)[[1L]]
  invalido$gender <- "invalido"
  validacion <- fhir_validar(con, invalido,
    perfil = "http://hl7.org/fhir/StructureDefinition/Patient")
  expect_false(isTRUE(attr(validacion, "valido")))
  expect_true(any(validacion$severidad %in% c("error", "fatal")))
})

test_that("SQL a FHIR, perfiles R4, referencias y retorno a tablas", {
  con <- fhir_conectar(servidor_escritura(), panel = FALSE)
  skip_if_not_installed("DBI")
  skip_if_not_installed("duckdb", "1.5.5")
  marca <- marca_prueba()
  id_paciente <- paste0(marca, "-p")
  ids_observaciones <- paste0(marca, "-o", 1:2)
  db <- conectar_duckdb()
  on.exit(DBI::dbDisconnect(db), add = TRUE)
  creados <- list()
  on.exit(for (r in rev(creados)) try(fhir_borrar(con, r), silent = TRUE), add = TRUE)

  DBI::dbWriteTable(db, "pacientes_sql", data.frame(
    id = id_paciente, sexo = "female", apellido = paste("Prueba", marca),
    nombre = "Ficticio", nacimiento = "1985-03-12"))
  DBI::dbWriteTable(db, "observaciones_sql", data.frame(
    id = ids_observaciones, paciente = id_paciente,
    valor = c("72.00", "88.5"), fecha = "2025-06-01T10:00:00-05:00"))
  perfil_p <- "http://hl7.org/fhir/StructureDefinition/Patient"
  perfil_o <- "http://hl7.org/fhir/StructureDefinition/Observation"
  mp <- fhir_mapa("Patient", c(id = "id", gender = "sexo",
    "name[0].family" = "apellido", "name[0].given[0]" = "nombre",
    birthDate = "nacimiento"), constantes = list("meta.profile[0]" = perfil_p))
  mo <- fhir_mapa("Observation", c(id = "id", "subject.reference" = "paciente",
    "valueQuantity.value" = "valor", effectiveDateTime = "fecha"),
    constantes = list(status = "final", "meta.profile[0]" = perfil_o,
      "category[0].coding[0].system" = "http://terminology.hl7.org/CodeSystem/observation-category",
      "category[0].coding[0].code" = "vital-signs",
      "code.coding[0].system" = "http://loinc.org", "code.coding[0].code" = "8867-4",
      "valueQuantity.unit" = "/min", "valueQuantity.system" = "http://unitsofmeasure.org",
      "valueQuantity.code" = "/min"), referencias = c("subject.reference" = "Patient"))
  p <- fhir_desde_sql(db, "SELECT * FROM pacientes_sql WHERE id = ?", mp, list(id_paciente))
  o <- fhir_desde_sql(db, "SELECT * FROM observaciones_sql ORDER BY id", mo)
  archivo <- withr_tempfile(".ndjson")
  fhir_escribir(c(p, o), archivo)
  textos <- readLines(archivo, encoding = "UTF-8")
  expect_length(textos, 3L)
  expect_match(textos[2], '"value":72.00', fixed = TRUE)

  # Validar el JSON exacto que se enviara, con perfiles base explicitos.
  expect_true(attr(fhir_validar(con, textos[1], perfil = perfil_p), "valido"))
  creado <- fhir_actualizar(con, textos[1])
  creados <- c(creados, list(creado))
  expect_identical(creado$id, id_paciente)
  for (i in 2:3) {
    expect_true(attr(fhir_validar(con, textos[i], perfil = perfil_o), "valido"))
    creado <- fhir_actualizar(con, textos[i])
    creados <- c(creados, list(creado))
    expect_identical(creado$subject$reference, paste0("Patient/", id_paciente))
  }
  # Un control negativo demuestra que el validador realmente aplica reglas.
  invalido <- p[[1]]
  invalido$gender <- "mujer"
  validacion <- fhir_validar(con, invalido, perfil = perfil_p)
  expect_false(isTRUE(attr(validacion, "valido")))
  expect_true(any(validacion$severidad %in% c("error", "fatal")))

  recuperados <- fhir_leer(con, "Patient", id_paciente, como_recursos = TRUE)
  for (id in ids_observaciones) {
    recuperados <- c(recuperados, fhir_leer(con, "Observation", id, como_recursos = TRUE))
  }
  expect_identical(recuperados[[1]]$id, id_paciente)
  vista <- vista_crear("Observation", c(
    paciente = "subject.getReferenceKey(Patient)", valor = "value.ofType(Quantity).value",
    limite = "value.ofType(Quantity).value.lowBoundary()"))
  v8 <- vista_ejecutar(recuperados, vista)
  sql <- vista_ejecutar_duckdb(recuperados, vista, con_db = db)
  expect_identical(v8$id, ids_observaciones)
  expect_equal(v8$valor, c(72, 88.5))
  expect_equal(v8$limite, c(71.995, 88.45))
  expect_identical(v8$paciente, rep(id_paciente, 2L))
  expect_equal(sql, v8)
})

test_that("Encounter y Condition desde SQL, perfiles R4 y referencias", {
  con <- fhir_conectar(servidor_escritura(), panel = FALSE)
  skip_if_not_installed("DBI")
  skip_if_not_installed("duckdb", "1.5.5")
  db <- conectar_duckdb()
  on.exit(DBI::dbDisconnect(db), add = TRUE)
  creados <- list()
  on.exit(for (r in rev(creados)) try(fhir_borrar(con, r), silent = TRUE), add = TRUE)
  marca <- marca_prueba()
  ip <- paste0(marca, "-p")
  ie <- paste0(marca, "-e")
  ic <- paste0(marca, "-c")
  base <- "http://hl7.org/fhir/StructureDefinition/"
  DBI::dbWriteTable(db, "pacientes_ec", data.frame(id = ip, sexo = "female"))
  DBI::dbWriteTable(db, "encuentros_ec", data.frame(id = ie, paciente = ip,
    estado = "finished", clase = "AMB", inicio = "2026-01-14T10:00:00-05:00",
    fin = "2026-01-14T11:00:00-05:00"))
  DBI::dbWriteTable(db, "diagnosticos_ec", data.frame(id = ic, paciente = ip,
    encuentro = ie, estado = "active", verificacion = "confirmed", inicio = "2026-01-14"))
  mp <- fhir_mapa("Patient", c(id = "id", gender = "sexo"),
    constantes = list("meta.profile[0]" = paste0(base, "Patient")))
  me <- fhir_mapa("Encounter", c(id = "id", status = "estado", "class.code" = "clase",
    "subject.reference" = "paciente", "period.start" = "inicio", "period.end" = "fin"),
    constantes = list("class.system" = "http://terminology.hl7.org/CodeSystem/v3-ActCode",
      "meta.profile[0]" = paste0(base, "Encounter")), referencias = c("subject.reference" = "Patient"))
  mc <- fhir_mapa("Condition", c(id = "id", "subject.reference" = "paciente",
    "encounter.reference" = "encuentro", "clinicalStatus.coding[0].code" = "estado",
    "verificationStatus.coding[0].code" = "verificacion", onsetDateTime = "inicio"),
    constantes = list("clinicalStatus.coding[0].system" = "http://terminology.hl7.org/CodeSystem/condition-clinical",
      "verificationStatus.coding[0].system" = "http://terminology.hl7.org/CodeSystem/condition-ver-status",
      "category[0].coding[0].system" = "http://terminology.hl7.org/CodeSystem/condition-category",
      "category[0].coding[0].code" = "encounter-diagnosis", "code.text" = "Diagnostico ficticio de integracion",
      "meta.profile[0]" = paste0(base, "Condition")),
    referencias = c("subject.reference" = "Patient", "encounter.reference" = "Encounter"))
  p <- fhir_desde_sql(db, "SELECT * FROM pacientes_ec WHERE id = ?", mp, list(ip))
  e <- fhir_desde_sql(db, "SELECT * FROM encuentros_ec WHERE id = ?", me, list(ie))
  cnd <- fhir_desde_sql(db, "SELECT * FROM diagnosticos_ec WHERE id = ?", mc, list(ic))
  archivo <- withr_tempfile(".ndjson")
  fhir_escribir(c(p, e, cnd), archivo)
  textos <- readLines(archivo, encoding = "UTF-8")
  expect_length(textos, 3L)
  for (i in seq_along(textos)) {
    perfil <- paste0(base, c("Patient", "Encounter", "Condition")[i])
    expect_true(attr(fhir_validar(con, textos[i], perfil = perfil), "valido"))
    creado <- fhir_actualizar(con, textos[i])
    creados <- c(creados, list(creado))
    expect_identical(creado$id, c(ip, ie, ic)[i])
  }
  expect_identical(creados[[2]]$subject$reference, paste0("Patient/", ip))
  expect_identical(creados[[3]]$subject$reference, paste0("Patient/", ip))
  expect_identical(creados[[3]]$encounter$reference, paste0("Encounter/", ie))
  # Probar tambien que el validador aplica los perfiles nuevos.
  invalido <- e[[1]]
  invalido$status <- "inexistente"
  validacion <- fhir_validar(con, invalido, perfil = paste0(base, "Encounter"))
  expect_false(isTRUE(attr(validacion, "valido")))
  expect_true(any(validacion$severidad %in% c("error", "fatal")))
  invalido <- cnd[[1]]
  invalido$subject$reference <- paste0("Encounter/", ie)
  invalido$subject$type <- "Encounter"
  validacion <- fhir_validar(con, invalido, perfil = paste0(base, "Condition"))
  detalle <- paste(capture.output(as.data.frame(validacion)), collapse = "\n")
  expect_false(isTRUE(attr(validacion, "valido")), info = detalle)
  expect_true(any(validacion$severidad %in% c("error", "fatal")), info = detalle)
  invalido <- cnd[[1]]
  invalido$clinicalStatus$coding[[1]]$code <- "inexistente"
  validacion <- fhir_validar(con, invalido, perfil = paste0(base, "Condition"))
  expect_false(isTRUE(attr(validacion, "valido")))
  expect_true(any(validacion$severidad %in% c("error", "fatal")))
  le <- fhir_leer(con, "Encounter", ie, como_recursos = TRUE)
  lc <- fhir_leer(con, "Condition", ic, como_recursos = TRUE)
  ve <- vista_crear("Encounter", c(paciente = "subject.getReferenceKey(Patient)",
    estado = "status", clase = "class.code"))
  vc <- vista_crear("Condition", c(paciente = "subject.getReferenceKey(Patient)",
    encuentro = "encounter.getReferenceKey(Encounter)", estado = "clinicalStatus.coding.code"))
  te <- vista_ejecutar(le, ve)
  tc <- vista_ejecutar(lc, vc)
  expect_identical(te, data.frame(id = ie, paciente = ip, estado = "finished", clase = "AMB"))
  expect_identical(tc, data.frame(id = ic, paciente = ip, encuentro = ie, estado = "active"))
  expect_equal(vista_ejecutar_duckdb(le, ve, con_db = db), te)
  expect_equal(vista_ejecutar_duckdb(lc, vc, con_db = db), tc)
})

test_that("Immunization desde SQL, perfil R4, dosis y referencias", {
  con <- fhir_conectar(servidor_escritura(), panel = FALSE)
  skip_if_not_installed("DBI")
  skip_if_not_installed("duckdb", "1.5.5")
  db <- conectar_duckdb()
  on.exit(DBI::dbDisconnect(db), add = TRUE)
  creados <- list()
  on.exit(for (r in rev(creados)) try(fhir_borrar(con, r), silent = TRUE), add = TRUE)
  marca <- marca_prueba()
  ip <- paste0(marca, "-p")
  ie <- paste0(marca, "-e")
  ids <- paste0(marca, "-i", 1:2)
  perfil <- "http://hl7.org/fhir/StructureDefinition/Immunization"
  DBI::dbWriteTable(db, "paciente_im", data.frame(id = ip))
  DBI::dbWriteTable(db, "encuentro_im", data.frame(id = ie, paciente = ip))
  DBI::dbWriteTable(db, "vacunaciones", data.frame(id = ids, paciente = ip, encuentro = ie,
    estado = c("completed", "not-done"), fecha = c("2026-01-14T10:00:00-05:00", NA),
    fecha_texto = c(NA, "Fecha desconocida"), dosis = c("0.50", NA), unidad = c("mL", NA),
    sistema_unidad = c("http://unitsofmeasure.org", NA), numero = c(1L, NA_integer_),
    numero_texto = c(NA, "desconocido"), motivo = c(NA, "Registro ficticio: no administrada"),
    fuente = c(TRUE, FALSE)))
  mp <- fhir_mapa("Patient", c(id = "id"))
  me <- fhir_mapa("Encounter", c(id = "id", "subject.reference" = "paciente"),
    constantes = list(status = "finished", "class.system" = "http://terminology.hl7.org/CodeSystem/v3-ActCode",
      "class.code" = "AMB", "subject.type" = "Patient"), referencias = c("subject.reference" = "Patient"))
  mi <- fhir_mapa("Immunization", c(id = "id", status = "estado", "patient.reference" = "paciente",
    "encounter.reference" = "encuentro", occurrenceDateTime = "fecha", occurrenceString = "fecha_texto",
    "doseQuantity.value" = "dosis", "doseQuantity.unit" = "unidad", "doseQuantity.code" = "unidad",
    "doseQuantity.system" = "sistema_unidad", "protocolApplied[0].doseNumberPositiveInt" = "numero",
    "protocolApplied[0].doseNumberString" = "numero_texto", "statusReason.text" = "motivo", primarySource = "fuente"),
    constantes = list("meta.profile[0]" = perfil, "patient.type" = "Patient", "encounter.type" = "Encounter",
      "vaccineCode.coding[0].system" = "https://example.org/fhir/CodeSystem/vacunas",
      "vaccineCode.coding[0].code" = "VAC-FICT-01", "vaccineCode.text" = "Vacuna ficticia"),
    referencias = c("patient.reference" = "Patient", "encounter.reference" = "Encounter"))
  p <- fhir_desde_sql(db, "SELECT * FROM paciente_im WHERE id = ?", mp, list(ip))
  e <- fhir_desde_sql(db, "SELECT * FROM encuentro_im WHERE id = ?", me, list(ie))
  vacunas <- fhir_desde_sql(db, "SELECT * FROM vacunaciones ORDER BY id", mi)
  archivo <- withr_tempfile(".ndjson")
  fhir_escribir(c(p, e, vacunas), archivo)
  textos <- readLines(archivo, encoding = "UTF-8")
  expect_length(textos, 4L)
  expect_match(textos[3], '"value":0.50', fixed = TRUE)
  perfiles <- paste0("http://hl7.org/fhir/StructureDefinition/", c("Patient", "Encounter", "Immunization", "Immunization"))
  for (i in seq_along(textos)) {
    expect_true(attr(fhir_validar(con, textos[i], perfil = perfiles[i]), "valido"))
    creado <- fhir_actualizar(con, textos[i])
    creados <- c(creados, list(creado))
    expect_identical(creado$id, c(ip, ie, ids)[i])
  }
  for (r in creados[3:4]) {
    expect_identical(r$patient$reference, paste0("Patient/", ip))
    expect_identical(r$encounter$reference, paste0("Encounter/", ie))
  }
  # Controles del perfil: estado, destino de referencia, SimpleQuantity e imm-1.
  invalidos <- list(vacunas[[1]], vacunas[[1]], vacunas[[1]], vacunas[[1]])
  invalidos[[1]]$status <- "inexistente"
  invalidos[[2]]$patient <- list(reference = paste0("Encounter/", ie), type = "Encounter")
  invalidos[[3]]$doseQuantity$comparator <- "<"
  invalidos[[4]]$education <- list(list(presentationDate = "2026-01-14"))
  for (r in invalidos) {
    validacion <- fhir_validar(con, r, perfil = perfil)
    detalle <- paste(capture.output(as.data.frame(validacion)), collapse = "\n")
    expect_false(isTRUE(attr(validacion, "valido")), info = detalle)
    expect_true(any(validacion$severidad %in% c("error", "fatal")), info = detalle)
  }
  leidas <- c(fhir_leer(con, "Immunization", ids[1], como_recursos = TRUE),
              fhir_leer(con, "Immunization", ids[2], como_recursos = TRUE))
  expect_identical(vapply(leidas, `[[`, "", "id"), ids)
  expect_identical(leidas[[1]]$occurrenceDateTime, "2026-01-14T10:00:00-05:00")
  expect_identical(leidas[[2]]$occurrenceString, "Fecha desconocida")
  expect_null(leidas[[2]]$doseQuantity)
  expect_false(leidas[[2]]$primarySource)
  vista <- vista_crear("Immunization", c(paciente = "patient.getReferenceKey(Patient)",
    encuentro = "encounter.getReferenceKey(Encounter)", estado = "status",
    fecha_texto = "occurrence.ofType(string)", dosis = "doseQuantity.value",
    limite = "doseQuantity.value.lowBoundary()", numero = "protocolApplied.doseNumber.ofType(positiveInt).first()",
    numero_texto = "protocolApplied.doseNumber.ofType(string).first()"))
  v8 <- vista_ejecutar(leidas, vista)
  sql <- vista_ejecutar_duckdb(leidas, vista, con_db = db)
  expect_identical(v8$id, ids)
  expect_identical(v8$paciente, rep(ip, 2L))
  expect_identical(v8$encuentro, rep(ie, 2L))
  expect_identical(v8$estado, c("completed", "not-done"))
  expect_equal(v8$dosis, c(0.5, NA_real_))
  expect_equal(v8$limite, c(0.495, NA_real_))
  expect_identical(v8$fecha_texto, c(NA_character_, "Fecha desconocida"))
  expect_equal(v8$numero, c(1L, NA_integer_))
  expect_identical(v8$numero_texto, c(NA_character_, "desconocido"))
  expect_equal(sql, v8)
  catalogo <- vista_plantilla("inmunizaciones")
  expect_equal(vista_ejecutar_duckdb(leidas, catalogo, con_db = db), vista_ejecutar(leidas, catalogo))
})

test_that("Specimen y DiagnosticReport desde SQL, perfiles R4 y retorno a tablas", {
  con <- fhir_conectar(servidor_escritura(), panel = FALSE)
  skip_if_not_installed("DBI")
  skip_if_not_installed("duckdb", "1.5.5")
  e <- new.env(parent = globalenv())
  sys.source(system.file("examples", "laboratorio-r4.R", package = "fhirviews"), e)
  prefijo <- marca_prueba()
  ejemplo <- e$laboratorio_r4(prefijo)
  if (nzchar(Sys.getenv("FHIRVIEWS_RUST_BIN"))) {
    componente <- fhir_componente_rust(Sys.getenv("FHIRVIEWS_RUST_BIN"), fallback = FALSE)
    expect_identical(ejemplo, e$laboratorio_r4(prefijo, componente))
  }
  recursos <- ejemplo$recursos
  archivo <- withr_tempfile(".ndjson")
  fhir_escribir(recursos, archivo)
  textos <- readLines(archivo, encoding = "UTF-8")
  expect_length(textos, 5L)
  expect_match(textos[2], '"value":5.00', fixed = TRUE)
  expect_match(textos[3], '"value":72.00', fixed = TRUE)
  creados <- list()
  on.exit(for (r in rev(creados)) try(fhir_borrar(con, r), silent = TRUE), add = TRUE)
  base <- "http://hl7.org/fhir/StructureDefinition/"
  for (i in seq_along(recursos)) {
    v <- fhir_validar(con, textos[i], perfil = paste0(base, recursos[[i]]$resourceType))
    expect_true(isTRUE(attr(v, "valido")), info = paste(capture.output(as.data.frame(v)), collapse = "\n"))
    creado <- fhir_actualizar(con, textos[i])
    creados <- c(creados, list(creado))
    expect_identical(creado$id, recursos[[i]]$id)
  }
  leidos <- fhir_recursos(NULL)
  for (r in creados) leidos <- c(leidos, fhir_leer(con, r$resourceType, r$id, como_recursos = TRUE))
  expect_identical(leidos[[5]]$result, recursos[[5]]$result)
  expect_identical(leidos[[5]]$specimen, recursos[[5]]$specimen)
  expect_identical(leidos[[3]]$specimen$reference, paste0("Specimen/", prefijo, "-s"))
  db <- conectar_duckdb(); on.exit(DBI::dbDisconnect(db), add = TRUE)
  for (nombre in names(ejemplo$vistas)) {
    tabla <- vista_ejecutar(leidos, ejemplo$vistas[[nombre]])
    expect_equal(tabla, ejemplo$tablas[[nombre]])
    expect_equal(vista_ejecutar_duckdb(leidos, ejemplo$vistas[[nombre]], con_db = db), tabla)
  }
  invalidos <- list(recursos[[2]], recursos[[2]], recursos[[5]], recursos[[5]], recursos[[5]], recursos[[5]])
  invalidos[[1]]$status <- "inexistente"
  invalidos[[2]]$subject <- list(reference = paste0("Observation/", prefijo, "-o1"), type = "Observation")
  invalidos[[3]]$status <- "inexistente"
  invalidos[[4]]$code <- NULL
  invalidos[[5]]$result <- list(list(reference = paste0("Specimen/", prefijo, "-s"), type = "Specimen"))
  invalidos[[6]]$media <- list(list(comment = "Sin link obligatorio"))
  for (r in invalidos) {
    v <- fhir_validar(con, r, perfil = paste0(base, r$resourceType))
    expect_false(isTRUE(attr(v, "valido")))
    expect_true(any(v$severidad %in% c("error", "fatal")))
  }
})

test_that("los doce recursos nuevos desde SQL cumplen los perfiles R4", {
  con <- fhir_conectar(servidor_escritura(), panel = FALSE)
  skip_if_not_installed("DBI")
  skip_if_not_installed("RSQLite")
  creados <- list()
  on.exit(for (r in rev(creados)) try(fhir_borrar(con, r), silent = TRUE), add = TRUE)
  for (ejemplo in ejemplos_sql_r4) {
    recursos <- ejecutar_ejemplo_sql(ejemplo)
    archivo <- withr_tempfile(".ndjson")
    fhir_escribir(recursos, archivo)
    textos <- readLines(archivo, encoding = "UTF-8")
    for (i in seq_along(textos)) {
      tipo <- recursos[[i]]$resourceType
      v <- fhir_validar(con, textos[i],
        perfil = paste0("http://hl7.org/fhir/StructureDefinition/", tipo))
      expect_true(attr(v, "valido"),
        info = paste(tipo, paste(v$severidad, v$mensaje, collapse = " | ")))
      creado <- fhir_actualizar(con, textos[i])
      creados <- c(creados, list(creado))
      expect_identical(creado$id, recursos[[i]]$id)
    }
  }
  # Control negativo: el servidor aplica las reglas del perfil
  invalido <- recursos[[3]]
  invalido$intent <- "inventado"
  expect_false(isTRUE(attr(fhir_validar(con, invalido), "valido")))
})

test_that("ciclo completo de escritura en un servidor de pruebas", {
  con <- fhir_conectar(servidor_escritura(), panel = FALSE)
  marca <- marca_prueba()
  apellido <- paste("Paredes", marca)

  creados <- lapply(1:3, function(i) {
    fhir_crear(con, list(
      resourceType = "Patient",
      identifier = list(list(system = sis_prueba,
                             value = paste0(marca, "-", i))),
      name = list(list(family = apellido,
                       given = list(paste0("Prueba", i)))),
      gender = if (i == 1) "female" else "male",
      birthDate = "1985-03-12"
    ))
  })
  on.exit(for (p in creados) try(fhir_borrar(con, p), silent = TRUE), add = TRUE)
  expect_true(all(vapply(creados, function(p) es_texto(p$id), logical(1))))

  encontrados <- fhir_buscar(
    con, "Patient", identifier = paste0(sis_prueba, "|", marca, "-1"),
    progreso = FALSE)
  expect_length(encontrados, 1L)
  expect_identical(attr(encontrados, "total"), 1L)

  # Paginación real: _count = 1 obliga a seguir los enlaces next
  todos <- fhir_buscar(con, "Patient", family = apellido, `_count` = 1,
                       progreso = FALSE)
  expect_length(todos, 3L)
  expect_setequal(vapply(todos, `[[`, "", "id"),
                  vapply(creados, `[[`, "", "id"))
  dos <- fhir_buscar(con, "Patient", family = apellido, `_count` = 1,
                     max_paginas = 2, progreso = FALSE)
  expect_length(dos, 2L)
  # Un número grande no se envía en notación científica (1e+05)
  expect_length(fhir_buscar(con, "Patient", family = apellido,
                            `_count` = 100000, progreso = FALSE), 3L)

  p <- creados[[1]]
  p$telecom <- list(list(system = "phone", value = "0991234567"))
  actualizado <- fhir_actualizar(con, p)
  expect_identical(actualizado$telecom[[1]]$value, "0991234567")
  expect_identical(actualizado$meta$versionId, "2")
  expect_identical(fhir_leer(con, "Patient", p$id, version = "1")$meta$versionId,
                   "1")
  expect_null(fhir_leer(con, "Patient", p$id, version = "1")$telecom)

  todo <- fhir_everything(con, "Patient", p$id, progreso = FALSE)
  expect_true(p$id %in% vapply(todo, `[[`, "", "id"))

  v <- fhir_validar(con, list(resourceType = "Patient", gender = "mujer"))
  if (attr(v, "estado") >= 400L) {
    expect_identical(attr(v, "valido"), NA)
  } else {
    expect_false(attr(v, "valido"))
  }
  expect_true(any(v$severidad %in% c("error", "fatal")))
  expect_true(attr(fhir_validar(con, creados[[2]]), "valido"))

  # fhir_peticion: cualquier petición, con la respuesta completa
  r <- fhir_peticion(con, "GET", paste0("Patient/", p$id))
  expect_identical(attr(r, "estado"), 200L)
  expect_identical(r$id, p$id)

  fhir_borrar(con, creados[[3]])
  expect_error(fhir_leer(con, "Patient", creados[[3]]$id),
               class = "fhirviews_error_http_410")
})

test_that("escritura condicional con If-Match e If-None-Exist", {
  con <- fhir_conectar(servidor_escritura(), panel = FALSE)
  valor <- marca_prueba()
  condicion <- list(identifier = paste0(sis_prueba, "|", valor))
  nuevo <- list(resourceType = "Patient", gender = "female",
                identifier = list(list(system = sis_prueba, value = valor)))
  uno <- fhir_crear(con, nuevo, si_no_existe = condicion)
  on.exit(try(fhir_borrar(con, "Patient", uno$id), silent = TRUE), add = TRUE)
  expect_true(attr(uno, "creado"))
  otra_vez <- fhir_crear(con, nuevo, si_no_existe = condicion)
  expect_false(attr(otra_vez, "creado"))
  expect_identical(otra_vez$id, uno$id)

  # El resultado se puede modificar y enviar tal cual
  uno$birthDate <- "1985-03-12"
  dos <- fhir_actualizar(con, uno, version = TRUE)
  expect_false(identical(dos$meta$versionId, uno$meta$versionId))
  uno$birthDate <- "1990-01-01"
  expect_error(fhir_actualizar(con, uno, version = TRUE),
               class = "fhirviews_error_version")
  expect_identical(fhir_leer(con, "Patient", uno$id)$birthDate, "1985-03-12")

  copia <- fhir_crear(con, nuevo)
  on.exit(try(fhir_borrar(con, "Patient", copia$id), silent = TRUE), add = TRUE)
  expect_error(fhir_crear(con, nuevo, si_no_existe = condicion),
               class = "fhirviews_error_condicion")
})

test_that("historial, parche JSON, conteo y lectura de una version", {
  con <- fhir_conectar(servidor_escritura(), panel = FALSE)
  marca <- marca_prueba()
  nuevo <- sprintf(paste0(
    '{"resourceType":"Patient","gender":"unknown",',
    '"identifier":[{"system":"%s","value":"%s"}],',
    '"name":[{"family":"%s","given":["Ana"]}],"extension":[',
    '{"url":"http://example.org/peso","valueDecimal":72.50}]}'),
    sis_prueba, marca, marca)
  uno <- fhir_crear(con, nuevo)
  otro <- fhir_crear(con, nuevo)
  on.exit(for (p in list(uno, otro)) try(fhir_borrar(con, p), silent = TRUE),
          add = TRUE)
  condicion <- list(identifier = paste0(sis_prueba, "|", marca))
  expect_equal(fhir_contar(con, "Patient", parametros = condicion), 2)
  expect_equal(fhir_contar(con, "Patient", family = marca, gender = "male",
                           `_count` = 1, `_sort` = "family"), 0)

  dos <- fhir_parchar(con, uno, parche = list(
    list(op = "test", path = "/gender", value = "unknown"),
    list(op = "replace", path = "/gender", value = "female"),
    list(op = "add", path = "/name/0/given/-", value = "Eva"),
    list(op = "add", path = "/telecom",
         value = list(list(system = "phone", value = "0991234567")))
  ), version = TRUE)
  expect_identical(dos$gender, "female")
  expect_identical(dos$name[[1]]$given, list("Ana", "Eva"))
  expect_identical(dos$telecom[[1]]$value, "0991234567")
  # `uno` sigue en la versión 1
  expect_error(fhir_parchar(con, uno, version = TRUE, parche = list(
    list(op = "remove", path = "/gender"))), class = "fhirviews_error_version")
  tres <- fhir_parchar(con, "Patient", uno$id, parche = paste0(
    '[{"op":"remove","path":"/telecom"},',
    '{"op":"replace","path":"/extension/0/valueDecimal","value":80.25}]'))
  expect_null(tres$telecom)
  expect_identical(tres$extension[[1]]$valueDecimal, 80.25)
  fhir_borrar(con, uno)

  # Una entrada por página obliga a seguir los enlaces next
  h <- fhir_historial(con, "Patient", uno$id, parametros = list(`_count` = 1),
                      progreso = FALSE)
  expect_identical(h$version, c("4", "3", "2", "1"))
  expect_identical(h$borrado, c(TRUE, FALSE, FALSE, FALSE))
  expect_identical(h$metodo[c(1, 4)], c("DELETE", "POST"))
  expect_identical(unique(h$tipo), "Patient")
  expect_identical(unique(h$id), uno$id)
  expect_false(anyNA(h$estado))
  # HAPI no informa la fecha de los borrados
  expect_false(anyNA(h$actualizado[-1]))
  expect_null(h$recurso[[1]])
  expect_identical(h$recurso[[4]]$gender, "unknown")
  expect_length(attr(h, "recursos"), 3L)
  archivo <- withr_tempfile(".ndjson")
  fhir_escribir(attr(h, "recursos"), archivo)
  expect_match(readLines(archivo)[3], "72.50", fixed = TRUE)

  # Tipo y servidor completo, desde que se creó el primero
  for (tipo in list("Patient", NULL)) {
    todo <- fhir_historial(con, tipo, desde = uno$meta$lastUpdated,
                           progreso = FALSE)
    expect_true(all(c(uno$id, otro$id) %in% todo$id))
    expect_identical(sum(todo$id == uno$id), 4L)
  }
  expect_identical(nrow(fhir_historial(con, "Patient", progreso = FALSE,
                                       desde = Sys.time() + 3600)), 0L)

  expect_identical(fhir_leer(con, "Patient", uno$id, version = 2)$gender,
                   "female")
})

test_that("transaccion, vistas con V8 y DuckDB y fhir_tabla con datos reales", {
  con <- fhir_conectar(servidor_escritura(), panel = FALSE)
  marca <- marca_prueba()
  uuid <- function(n) sprintf("urn:uuid:%08d-0000-4000-8000-%012d", n, n)
  paciente <- list(
    resourceType = "Patient",
    identifier = list(list(system = sis_prueba, value = marca)),
    name = list(list(family = "Salazar Moreno", given = list("Jorge", "Luis"))),
    gender = "male", birthDate = "2001-11-30",
    address = list(list(use = "home", city = "Loja", district = "Loja",
                        state = "Loja"))
  )
  observacion <- function(n, valor) {
    list(resourceType = "Observation", status = "final",
         category = list(list(coding = list(list(
           system = "http://terminology.hl7.org/CodeSystem/observation-category",
           code = "vital-signs")))),
         code = list(coding = list(list(system = "http://loinc.org",
                                        code = "8867-4",
                                        display = "Heart rate"))),
         subject = list(reference = uuid(1)),
         effectiveDateTime = sprintf("2025-06-0%dT10:00:00-05:00", n),
         valueQuantity = list(value = valor, unit = "/min",
                              system = "http://unitsofmeasure.org",
                              code = "/min"))
  }
  diagnostico <- list(
    resourceType = "Condition",
    clinicalStatus = list(coding = list(list(
      system = "http://terminology.hl7.org/CodeSystem/condition-clinical",
      code = "active"))),
    code = list(coding = list(list(system = "http://hl7.org/fhir/sid/icd-10",
                                   code = "A90", display = "Dengue"))),
    subject = list(reference = uuid(1)),
    recordedDate = "2025-06-01"
  )
  entrada <- function(n, recurso) {
    list(fullUrl = uuid(n), resource = recurso,
         request = list(method = "POST", url = recurso$resourceType))
  }
  transaccion <- list(resourceType = "Bundle", type = "transaction", entry = list(
    entrada(1, paciente), entrada(2, observacion(1, 72)),
    entrada(3, observacion(2, 88.5)), entrada(4, diagnostico)))

  res <- fhir_crear(con, transaccion)
  expect_identical(res$type, "transaction-response")
  ubicaciones <- vapply(res$entry, function(e) e$response$location, "")
  expect_length(ubicaciones, 4L)
  expect_true(all(startsWith(vapply(res$entry, function(e) e$response$status,
                                    ""), "201")))
  rutas <- sub("/_history/.*$", "", ubicaciones)
  # Se borran primero los que referencian al paciente
  on.exit(for (r in rev(rutas)) try(fhir_borrar(con, r), silent = TRUE),
          add = TRUE)
  id_paciente <- sub("^Patient/", "", rutas[1])

  obs <- fhir_buscar(con, "Observation", subject = rutas[1], progreso = FALSE)
  expect_length(obs, 2L)
  vista <- vista_crear("Observation", c(
    paciente = "subject.getReferenceKey(Patient)",
    fecha = "effective.ofType(dateTime)",
    valor = "value.ofType(Quantity).value",
    unidad = "value.ofType(Quantity).unit"))
  df <- vista_ejecutar(obs, vista)
  expect_identical(nrow(df), 2L)
  expect_identical(unique(df$paciente), id_paciente)
  expect_setequal(df$valor, c(72, 88.5))

  # La búsqueda con un único resultado (un Bundle de una entrada) da la misma
  # tabla con los dos motores
  pac <- fhir_buscar(con, "Patient", identifier = paste0(sis_prueba, "|", marca),
                     progreso = FALSE)
  expect_length(pac, 1L)
  vp <- vista_plantilla("pacientes")
  tabla_v8 <- vista_ejecutar(pac, vp)
  expect_identical(nrow(tabla_v8), 1L)
  expect_identical(tabla_v8$id, id_paciente)
  rapida <- fhir_tabla(pac)
  expect_identical(rapida$id, id_paciente)
  expect_match(rapida$name, "Salazar Moreno", fixed = TRUE)

  skip_if_not_installed("duckdb", "1.5.5")
  expect_identical(vista_ejecutar_duckdb(pac, vp), tabla_v8)
  expect_identical(vista_ejecutar_duckdb(obs, vista)[order(df$fecha), ],
                   df[order(df$fecha), ])
  todo <- fhir_everything(con, "Patient", id_paciente, progreso = FALSE)
  expect_setequal(vapply(todo, `[[`, "", "resourceType"),
                  c("Patient", "Observation", "Condition"))
  dx <- vista_ejecutar_duckdb(todo, vista_plantilla("diagnosticos"))
  expect_identical(nrow(dx), 1L)
  expect_identical(dx, vista_ejecutar(todo, vista_plantilla("diagnosticos")))
})

test_that("carga por lotes con fhir_subir y Bundles de fhir_crear_bundle", {
  con <- fhir_conectar(servidor_escritura(), panel = FALSE)
  marca <- marca_prueba()
  id <- function(x) paste0(marca, "-", x)
  paciente_c <- function(x) list(
    resourceType = "Patient", id = id(x), gender = "female",
    identifier = list(list(system = sis_prueba, value = id(x))))
  observacion <- function(x, de) sprintf(paste0(
    '{"resourceType":"Observation","id":"%s","status":"final",',
    '"code":{"text":"Peso"},"subject":{"reference":"Patient/%s"},',
    '"valueQuantity":{"value":91.50,"unit":"kg"}}'), id(x), id(de))
  borrar <- character()
  on.exit(for (r in rev(borrar)) try(fhir_borrar(con, r), silent = TRUE), add = TRUE)

  # Las observaciones van primero en la entrada y una apunta a un paciente que
  # no existe: HAPI rechaza solo esa
  recursos <- fhir_recursos(c(
    observacion("o1", "p1"), observacion("o2", "nadie"), observacion("o3", "p2"),
    vapply(c("p1", "p2"), function(x) {
      as.character(jsonlite::toJSON(paciente_c(x), auto_unbox = TRUE))
    }, "")))
  borrar <- paste0(rep(c("Patient/", "Observation/"), c(2, 3)),
                   id(c("p1", "p2", "o1", "o2", "o3")))
  expect_warning(res <- fhir_subir(con, recursos, tamano_lote = 2, progreso = FALSE),
                 "1 de 5")
  expect_identical(res$id, id(c("o1", "o2", "o3", "p1", "p2")))
  expect_identical(res$ok, c(TRUE, FALSE, TRUE, TRUE, TRUE))
  expect_identical(res$estado[-2], rep(201L, 4))
  expect_gte(res$estado[[2]], 400L)
  expect_match(res$mensaje[[2]], id("nadie"), fixed = TRUE)
  expect_match(res$ubicacion[[4]], paste0("Patient/", id("p1")), fixed = TRUE)
  leida <- fhir_leer(con, "Observation", id("o1"), como_recursos = TRUE)
  expect_match(attr(leida, "fuente"), "91.50", fixed = TRUE)

  # Repetir la carga no duplica; la transaccion con la referencia mala no
  # guarda nada
  res <- fhir_subir(con, recursos[-2], progreso = FALSE)
  expect_true(all(res$ok))
  expect_identical(res$estado, rep(200L, 4))
  expect_warning(res <- fhir_subir(con, c(recursos[2], fhir_recursos(paciente_c("p3"))),
                                   tipo = "transaction", progreso = FALSE), "2 de 2")
  expect_false(any(res$ok))
  expect_error(fhir_leer(con, "Patient", id("p3")), class = "fhirviews_error_http")

  # Dos pacientes que se referencian entre si
  a <- paciente_c("c1")
  b <- paciente_c("c2")
  a$link <- list(list(other = list(reference = paste0("Patient/", b$id)), type = "seealso"))
  b$link <- list(list(other = list(reference = paste0("Patient/", a$id)), type = "seealso"))
  res <- fhir_subir(con, list(a, b), tipo = "transaction", progreso = FALSE)
  expect_true(all(res$ok))

  # Con POST el servidor asigna los ids y resuelve las referencias
  res <- fhir_subir(con, recursos[c(1, 4)], tipo = "transaction", metodo = "POST",
                    progreso = FALSE)
  rutas <- sub("/_history/.*$", "", res$ubicacion)
  borrar <- c(borrar, rutas[2:1])
  expect_true(all(res$ok))
  expect_false(any(endsWith(rutas, res$id)))
  expect_identical(fhir_leer(con, rutas[[1]])$subject$reference, rutas[[2]])

  bundle <- fhir_crear_bundle(recursos[-2])
  r <- fhir_crear(con, bundle)
  expect_identical(r$type, "transaction-response")
  expect_length(r$entry, 4L)
})

test_that("terminologia del servidor: $expand y $validate-code en lote", {
  con <- fhir_conectar(servidor_escritura(), panel = FALSE)
  vs <- "http://hl7.org/fhir/ValueSet/administrative-gender"
  sis <- "http://hl7.org/fhir/administrative-gender"
  exp <- tryCatch(tx_expandir(con, vs), fhirviews_error_http = function(e) NULL)
  skip_if(is.null(exp), "the server does not expand administrative-gender")
  expect_setequal(exp$code, c("male", "female", "other", "unknown"))

  codigos <- c("female", "mujer", "male", "unknown")
  en_lote <- tx_validar_codigo(con, vs, sis, codigos)
  de_a_uno <- tx_validar_codigo(con, vs, sis, codigos, lote = FALSE)
  expect_identical(en_lote$valido, c(TRUE, FALSE, TRUE, TRUE))
  expect_identical(en_lote$valido, de_a_uno$valido)

})

test_that("terminologia con ValueSet en linea", {
  con <- fhir_conectar(servidor_escritura(), panel = FALSE)
  sis <- "http://hl7.org/fhir/administrative-gender"
  # Con el ValueSet como recurso (POST con un Parameters tipado)
  recurso <- list(resourceType = "ValueSet", url = "urn:fhirviews:vs",
                  status = "active",
                  compose = list(include = list(list(system = sis, concept = list(
                    list(code = "female"), list(code = "male"))))))
  expect_setequal(tx_expandir(con, recurso)$code, c("female", "male"))
  # HAPI no admite el parámetro valueSet en $validate-code (HAPI-0901); otros
  # servidores, como tx.fhir.org, sí
  r <- tryCatch(tx_validar_codigo(con, recurso, sis, c("female", "other")),
                fhirviews_error_http_400 = function(e) e)
  if (inherits(r, "fhirviews_error_http_400")) {
    expect_match(paste(tabla_outcome(r$outcome)$mensaje, collapse = " "),
                 "HAPI-0901")
    skip("the server does not validate with an inline ValueSet")
  }
  expect_identical(r$valido, c(TRUE, FALSE))
})

test_that("exportacion masiva ($export) de punta a punta", {
  con <- fhir_conectar(servidor_escritura(), panel = FALSE)
  marca <- marca_prueba()
  p <- fhir_crear(con, list(
    resourceType = "Patient",
    identifier = list(list(system = sis_prueba, value = marca)),
    gender = "female", birthDate = "1990-01-01"))
  on.exit(try(fhir_borrar(con, p), silent = TRUE), add = TRUE)

  inicio <- tryCatch(
    fhir_exportar(con, "paciente", tipos = "Patient", esperar = FALSE),
    fhirviews_error_exportacion = function(e) NULL,
    fhirviews_error_http = function(e) NULL)
  skip_if(is.null(inicio), "the server does not support $export")
  carpeta <- tempfile("export-")
  on.exit(unlink(carpeta, recursive = TRUE), add = TRUE)
  inicio$carpeta <- carpeta
  x <- fhir_exportar_estado(inicio, esperar = TRUE, intervalo = 1,
                            max_espera = 180, progreso = FALSE)
  expect_identical(x$estado, "completada")
  expect_true("Patient" %in% names(x$archivos))
  expect_true(all(file.exists(unlist(x$archivos))))
  r <- fhir_recursos(unlist(x$archivos))
  expect_true(p$id %in% vapply(r, `[[`, "", "id"))
  v <- vista_crear("Patient", c(sexo = "gender"))
  df <- vista_ejecutar(r, v)
  expect_identical(df$sexo[df$id == p$id], "female")
  skip_if_not_installed("duckdb", "1.5.5")
  db <- vista_ejecutar_duckdb(x$archivos$Patient, v)
  expect_identical(db[order(db$id), ], df[order(df$id), ],
                   ignore_attr = "row.names")
})
