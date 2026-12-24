es_primitivo <- function(tipo) grepl("^[a-z]", tipo)

test_that("fhir_mapa() acepta todos los campos primitivos de los 143 tipos", {
  for (recurso in fhir_mapa_recursos()$recurso) {
    x <- fhir_mapa_campos(recurso)
    expect_false(anyDuplicated(x$campo) > 0L, info = recurso)
    campos <- x$campo[es_primitivo(x$tipo)]
    # ruta_mapeo() es la comprobacion que hace fhir_mapa() con cada destino
    tipos <- vapply(campos, function(campo) {
      tryCatch(ruta_mapeo(campo, recurso)$tipo, error = conditionMessage)
    }, "")
    expect_identical(unname(tipos), x$tipo[es_primitivo(x$tipo)], info = recurso)
  }
})

test_that("los objetos listados existen, pero no son destinos", {
  for (recurso in c("Patient", "Questionnaire", "Observation")) {
    x <- fhir_mapa_campos(recurso, profundidad = 1)
    objetos <- setdiff(x$campo[!es_primitivo(x$tipo)], "contained[0]")
    rechazados <- vapply(objetos, function(campo) {
      tryCatch({
        ruta_mapeo(campo, recurso)
        ""
      }, error = conditionMessage)
    }, "")
    expect_true(all(grepl("campo primitivo, no un objeto", rechazados)), info = recurso)
  }
})

test_that("fhir_mapa() acepta de una vez los campos sencillos de cada tipo", {
  for (recurso in fhir_mapa_recursos()$recurso) {
    x <- fhir_mapa_campos(recurso, profundidad = 0)
    x <- x[es_primitivo(x$tipo), ]
    expect_s3_class(fhir_mapa(recurso, stats::setNames(rep("c", nrow(x)), x$campo)),
                    "fhir_mapa")
  }
})

# Un valor valido para cada campo primitivo
valor_ejemplo <- function(recurso, campo, tipo, binding) {
  if (binding %in% "required" && tipo == "code") {
    codigos <- tryCatch(fhir_mapa_codigos(recurso, campo)$codigo, error = function(e) "x")
    return(codigos[1])
  }
  switch(tipo, boolean = TRUE, decimal = 1, integer = , positiveInt = , unsignedInt = 1L,
         date = , dateTime = "2026-01-14", instant = "2026-01-14T15:00:00Z", time = "10:00:00",
         "x")
}

test_that("lo obligatorio basta y es necesario en los 143 tipos", {
  skip_on_cran()
  for (recurso in fhir_mapa_recursos()$recurso) {
    todos <- fhir_mapa_campos(recurso, profundidad = 5)
    x <- todos[todos$obligatorio, ]
    # De cada eleccion obligatoria basta una variante
    x <- x[is.na(x$eleccion) | !duplicated(paste(sub("[^.]*$", "", x$campo), x$eleccion)), ]
    constantes <- list()
    for (i in seq_len(nrow(x))) {
      if (es_primitivo(x$tipo[i])) {
        j <- match(x$campo[i], todos$campo)
      } else {
        prefijo <- paste0(x$campo[i], ".")
        if (any(startsWith(x$campo, prefijo))) next
        dentro <- which(startsWith(todos$campo, prefijo) & es_primitivo(todos$tipo) &
                          is.na(todos$eleccion))
        directos <- dentro[!grepl(".", substring(todos$campo[dentro], nchar(prefijo) + 1L),
                                  fixed = TRUE)]
        # Los min 1 de la variante elegida, o un campo cualquiera del objeto
        j <- directos[todos$min[directos] > 0L]
        if (!length(j)) {
          j <- if (x$tipo[i] == "Reference") match(paste0(prefijo, "display"), todos$campo) else
            (if (length(directos)) directos else dentro)[1]
        }
      }
      for (k in j) {
        constantes[[todos$campo[k]]] <- valor_ejemplo(recurso, todos$campo[k], todos$tipo[k],
                                                      todos$binding[k])
      }
    }
    constantes$id <- NULL
    datos <- data.frame(id = "a")
    completo <- fhir_mapa_revisar(datos, fhir_mapa(recurso, c(id = "id"), constantes))
    expect_identical(completo$mensaje, character(), info = recurso)
    # Sin una fila obligatoria, falta algo
    for (campo in setdiff(x$campo, "id")) {
      quedan <- constantes[!(names(constantes) == campo |
                               startsWith(names(constantes), paste0(campo, ".")))]
      expect_identical(nrow(fhir_mapa_revisar(datos, fhir_mapa(recurso, c(id = "id"), quedan))),
                       1L, info = paste(recurso, campo))
    }
  }
})

test_that("los campos describen tipo, cardinalidad, referencias y codigos", {
  x <- fhir_mapa_campos("Observation")
  expect_named(x, c("campo", "tipo", "min", "max", "obligatorio", "eleccion", "referencias",
                    "valueset", "binding"))
  fila <- function(campo) x[x$campo == campo, ]
  expect_identical(fila("code.coding[0].code")$tipo, "code")
  expect_identical(fila("valueQuantity.value")$tipo, "decimal")
  expect_identical(fila("valueQuantity")$eleccion, "value[x]")
  expect_true(fila("code")$obligatorio)
  expect_true(fila("id")$obligatorio)
  expect_identical(fila("id")$min, 0L)
  expect_match(fila("subject.reference")$referencias, "Patient")
  expect_identical(fila("category[0]")$max, "*")
  # min 1 dentro de un componente opcional
  expect_identical(fila("component[0].code")$min, 1L)
  expect_false(fila("component[0].code")$obligatorio)

  y <- fhir_mapa_campos("Condition")
  binding <- y[y$campo %in% c("clinicalStatus", "clinicalStatus.coding[0].code"), ]
  expect_identical(binding$binding, c("required", "required"))
  expect_true(is.na(y$binding[y$campo == "clinicalStatus.text"]))
  # SimpleQuantity no admite comparator
  z <- fhir_mapa_campos("Immunization")
  expect_true("doseQuantity.value" %in% z$campo)
  expect_false("doseQuantity.comparator" %in% z$campo)
})

test_that("la profundidad limita los tipos recursivos", {
  expect_false(any(grepl(".", fhir_mapa_campos("Patient", 0)$campo, fixed = TRUE)))
  x <- fhir_mapa_campos("Questionnaire", 5)
  expect_true("item[0].item[0].item[0].item[0].item[0].linkId" %in% x$campo)
  expect_lt(nrow(x), 10000L)
  menos <- fhir_mapa_campos("Questionnaire", 2)$campo
  expect_true(all(menos %in% x$campo))
  expect_lt(length(menos), nrow(x))
  expect_identical(fhir_mapa_campos("Patient", obligatorios = TRUE)$campo, "id")
  for (malo in list(-1, 6, 1.5, NA, "2", c(1, 2), NULL)) {
    expect_error(fhir_mapa_campos("Patient", malo), class = "fhirviews_error_mapeo")
  }
  expect_error(fhir_mapa_campos("Patient", obligatorios = NA), class = "fhirviews_error_mapeo")
  expect_error(fhir_mapa_campos("Bundle"), class = "fhirviews_error_mapeo")
})

test_that("los codigos son los que acepta la construccion", {
  x <- fhir_mapa_codigos("Patient", "gender")
  expect_named(x, c("codigo", "sistema"))
  expect_setequal(x$codigo, c("male", "female", "other", "unknown"))
  mapa <- fhir_mapa("Patient", c(id = "id", gender = "g"))
  expect_length(fhir_desde_tabla(data.frame(id = letters[1:4], g = x$codigo), mapa), 4L)

  y <- fhir_mapa_codigos("Condition", "clinicalStatus")
  expect_identical(fhir_mapa_codigos("Condition", "clinicalStatus.coding[0].code"), y)
  expect_identical(fhir_mapa_codigos("Condition", "clinicalStatus.coding[1]"), y)
  mapa <- fhir_mapa("Condition", c(id = "id", "clinicalStatus.coding[0].code" = "codigo",
                                   "clinicalStatus.coding[0].system" = "sistema"),
                    list("subject.display" = "x"))
  y$id <- paste0("c", seq_len(nrow(y)))
  expect_length(fhir_desde_tabla(y, mapa), nrow(y))
})

test_that("todos los bindings requeridos se enumeran o dan un error claro", {
  skip_on_cran()
  for (recurso in fhir_mapa_recursos()$recurso) {
    x <- fhir_mapa_campos(recurso, profundidad = 1)
    x <- x[x$binding %in% "required", ]
    for (campo in x$campo) {
      codigos <- tryCatch(fhir_mapa_codigos(recurso, campo),
                          fhirviews_error_mapeo = conditionMessage)
      if (is.character(codigos)) {
        expect_match(codigos, "no enumera", info = paste(recurso, campo))
      } else {
        expect_gt(nrow(codigos), 0L)
        expect_false(anyNA(codigos))
      }
    }
  }
})

test_that("los campos sin codigos explican el motivo", {
  expect_error(fhir_mapa_codigos("Observation", "code"), "binding requerido.*example")
  expect_error(fhir_mapa_codigos("Patient", "birthDate"), "binding requerido")
  # system y display no son el codigo
  expect_error(fhir_mapa_codigos("Condition", "clinicalStatus.text"), "binding requerido")
  expect_error(fhir_mapa_codigos("Condition", "clinicalStatus.coding[0].system"),
               "binding requerido")
  expect_error(fhir_mapa_codigos("Patient", "photo[0].contentType"), "no enumera")
  expect_error(fhir_mapa_codigos("Patient", "nada"), "no existe")
  expect_error(fhir_mapa_codigos("Patient", "gender.nada"), "no existe")
  expect_error(fhir_mapa_codigos("Patient", "contained[0].status"), "sin ese prefijo")
  expect_error(fhir_mapa_codigos("Patient", 1), class = "fhirviews_error_mapeo")
})

mapa_revision <- function() {
  fhir_mapa("Patient", c(id = "id", gender = "g", birthDate = "f", "name[0].given[]" = "n",
                         "identifier[0].value" = "cedula"))
}

tabla_revision <- function(n = 6L) {
  x <- data.frame(id = paste0("p", seq_len(n)), g = "male", f = "2001-02-03",
                  cedula = as.character(seq_len(n)))
  x$n <- rep(list(c("Ana", "Eva")), n)
  x
}

test_that("la revision da todas las filas con problemas", {
  datos <- tabla_revision(8L)
  expect_identical(fhir_mapa_revisar(datos, mapa_revision()),
                   data.frame(fila = integer(), id = character(), campo = character(),
                              mensaje = character()))
  datos$g[2] <- "F"
  datos$f[3] <- "03/02/2001"
  datos$id[5] <- "p4"
  datos$id[6] <- NA
  datos$id[7] <- "con espacio"
  datos$g[7] <- "F"
  datos$g[4] <- "F"
  x <- fhir_mapa_revisar(datos, mapa_revision())
  expect_identical(x$fila, c(2L, 3L, 4L, 4L, 5L, 6L, 7L))
  expect_identical(x$id, c("p2", "p3", "p4", "p4", "p4", NA, NA))
  expect_identical(x$campo, c("gender", "birthDate", "gender", "id", "id", "id", "id"))
  # Cada fila con su primer error, igual que al construirla sola
  for (i in c(2L, 3L, 4L, 7L)) {
    e <- tryCatch(fhir_desde_tabla(datos[i, ], mapa_revision()), error = identity)
    expect_identical(x$campo[match(i, x$fila)], e$campo)
    expect_identical(x$mensaje[match(i, x$fila)], e$message)
  }
  expect_identical(fhir_mapa_revisar(datos, mapa_revision(), max_errores = 3), x[1:3, ])
  expect_identical(fhir_mapa_revisar(datos, mapa_revision(), max_errores = Inf), x)
  # Corregidas esas filas, la tabla se construye
  buenas <- datos[-x$fila, ]
  expect_identical(nrow(fhir_mapa_revisar(buenas, mapa_revision())), 0L)
  expect_length(fhir_desde_tabla(buenas, mapa_revision()), 2L)
})

test_that("la revision esta vacia solo si la tabla se construye", {
  set.seed(7)
  valores <- list(
    id = c("a", "b", "c", "d", "e", "f", "g", "h", "", NA, "x y"),
    g = c("male", "female", NA, "", "M"),
    f = c("2001", "2001-02", "2001-02-29", "2001-02-03", NA),
    cedula = c("1", NA, "2"))
  construye <- logical(60)
  for (k in seq_along(construye)) {
    n <- sample(0:3, 1L)
    datos <- as.data.frame(lapply(valores, function(v) {
      sample(v, n, replace = TRUE, prob = c(rep(6, length(v) - 2L), 1, 1))
    }))
    datos$n <- lapply(seq_len(n), function(i) sample(c("Ana", "", NA), 2L))
    construye[k] <- !inherits(try(fhir_desde_tabla(datos, mapa_revision()), silent = TRUE),
                              "try-error")
    x <- fhir_mapa_revisar(datos, mapa_revision())
    expect_identical(nrow(x) == 0L, construye[k])
    # Las filas senaladas son justo las que fallan solas o repiten el id
    solas <- vapply(seq_len(n), function(i) {
      inherits(try(fhir_desde_tabla(datos[i, ], mapa_revision()), silent = TRUE), "try-error")
    }, NA)
    repetidas <- !is.na(datos$id) & (duplicated(datos$id) | duplicated(datos$id, fromLast = TRUE))
    expect_setequal(x$fila, which(solas | repetidas))
  }
  expect_true(any(construye) && !all(construye))
})

test_that("la revision cubre constantes, referencias y contained", {
  mapa <- fhir_mapa("MedicationRequest", c(
    id = "id", "subject.reference" = "p", "contained[0].id" = "m", "contained[0].code.text" = "t",
    "medicationReference.reference" = "r"),
    list(status = "active", intent = "order", "contained[0].resourceType" = "Medication"),
    c("subject.reference" = "Patient"))
  datos <- data.frame(id = c("a", "b", "c", "d"), p = c("1", "2", NA, "4"), m = "m1",
                      t = "Amoxicilina", r = c("#m1", "#otro", "#m1", "#m1"))
  x <- fhir_mapa_revisar(datos, mapa)
  expect_identical(x$fila, 2:3)
  expect_identical(x$campo, c("contained", "subject"))
  expect_match(x$mensaje[1], "m1")

  # Una constante no valida afecta a todas las filas; un id constante se repite
  malo <- fhir_mapa("Patient", c(id = "id"), list(gender = "F"))
  expect_identical(fhir_mapa_revisar(datos, malo)$fila, 1:4)
  fijo <- fhir_mapa("Patient", c("name[0].text" = "t"), list(id = "uno"))
  expect_identical(fhir_mapa_revisar(datos, fijo)$campo, rep("id", 4L))
  expect_identical(nrow(fhir_mapa_revisar(datos[1, ], fijo)), 0L)
})

test_that("los problemas de toda la tabla dan el mismo error que la construccion", {
  mapa <- mapa_revision()
  for (datos in list(1, data.frame(id = "a"), stats::setNames(tabla_revision(), rep("id", 5)))) {
    a <- tryCatch(fhir_desde_tabla(datos, mapa), error = conditionMessage)
    b <- tryCatch(fhir_mapa_revisar(datos, mapa), error = conditionMessage)
    expect_type(a, "character")
    expect_identical(a, b)
  }
  expect_error(fhir_mapa_revisar(tabla_revision(), 1), class = "fhirviews_error_mapeo")
  for (malo in list(0, NA_real_, "1", c(1, 2))) {
    expect_error(fhir_mapa_revisar(tabla_revision(), mapa, malo), class = "fhirviews_error_mapeo")
  }
})

test_that("la revision detecta los textos que no se pueden escribir", {
  datos <- tabla_revision(3L)
  Encoding(datos$cedula[2]) <- "unknown"
  raro <- "x\xe9"
  Encoding(raro) <- "bytes"
  datos$cedula[2] <- raro
  expect_error(fhir_desde_tabla(datos, mapa_revision()))
  expect_identical(fhir_mapa_revisar(datos, mapa_revision())$fila, 2L)
})

test_that("las funciones en ingles usan columnas y mensajes en ingles", {
  anterior <- options(fhirviews.idioma = NULL, fhirviews.language = "en")
  on.exit(options(anterior))
  expect_named(fhir_mapping_fields("Patient", depth = 0, required = TRUE),
               c("field", "type", "min", "max", "required", "choice", "references", "value_set",
                 "binding"))
  expect_named(fhir_mapping_codes("Patient", "gender"), c("code", "system"))
  mapping <- fhir_mapping("Patient", c(id = "id", gender = "g"))
  x <- fhir_mapping_check(data.frame(id = c("a", "a"), g = c("male", "F")), mapping)
  expect_named(x, c("row", "id", "field", "message"))
  expect_identical(x$row, c(1L, 2L, 2L))
  expect_match(x$message[1], "Each row must")
  expect_error(fhir_mapping_fields("Patient", depth = 9), "`depth` must be")
  expect_error(fhir_mapping_codes("Observation", "code"), "no required binding")
  expect_error(fhir_mapping_check(data.frame(id = "a", g = "male"), mapping, max_errors = 0),
               "`max_errors`")
})
