# Extracted from test-vista.R:293

# setup ------------------------------------------------------------------------
library(testthat)
test_env <- simulate_test_env(package = "fhirviews", path = "..")
attach(test_env, warn.conflicts = FALSE)

# prequel ----------------------------------------------------------------------
pacientes <- list(
  list(resourceType = "Patient", id = "p1", gender = "female",
       birthDate = "1985-03-12", active = TRUE,
       name = list(list(use = "official", family = "Paredes Cevallos",
                        given = list("Ana", "Lucia")),
                   list(use = "nickname", given = list("Anita"))),
       contact = list(list(name = list(family = "Paredes"),
                           address = list(city = "Quito")))),
  list(resourceType = "Patient", id = "p2", gender = "male",
       birthDate = "2001-11-30", active = FALSE,
       name = list(list(family = "Salazar Moreno", given = list("Jorge"))),
       address = list(list(city = "Loja"))),
  list(resourceType = "Observation", id = "o1", status = "final")
)

# test -------------------------------------------------------------------------
p <- paste0('{"resourceType":"Patient","id":"p%d","extension":',
              '[{"url":"a","valueDecimal":1.50}]}')
p <- sprintf(p, 1:3)
o <- '{"resourceType":"Observation","id":"o1"}'
b <- sprintf(paste0('{"resourceType":"Bundle","entry":[{"resource":%s},',
                      '{"resource":null},{"resource":%s}]}'), p[2], o)
v <- vista_crear("Patient", c(
    limite = "extension.first().value.ofType(decimal).lowBoundary()"))
nd <- tempfile(fileext = ".ndjson")
js <- tempfile(fileext = ".json")
on.exit(unlink(c(nd, js)))
writeLines(c(p[1], "", o, b), nd)
writeLines(sprintf("[%s,\n\n%s]", p[3], o), js)
m <- motor_actual()
inicio <- m$tamano()
casos <- list(p, b, c(p[1], NA, b), c(nd, js), paste(p, collapse = "\n"),
                "[]", c(p, ""))
for (x in casos) {
    expect_identical(vista_ejecutar(x, v), vista_ejecutar(fhir_recursos(x), v))
  }
