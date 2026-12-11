# Ejecutar una vista contra un servidor FHIR

Busca en el servidor los recursos del tipo de la vista (con
[`fhir_buscar()`](https://f-slg.github.io/fhirviews/reference/fhir_buscar.md))
y les aplica el `ViewDefinition` con
[`vista_ejecutar()`](https://f-slg.github.io/fhirviews/reference/vista_ejecutar.md).
Los `where` de la vista se aplican después de descargar los datos; para
descargar menos, filtra también con parámetros de búsqueda en `...`.

## Usage

``` r
fhir_vista(
  con,
  vista,
  ...,
  parametros = list(),
  max_paginas = Inf,
  progreso = interactive()
)
```

## Arguments

- con:

  Conexión creada con
  [`fhir_conectar()`](https://f-slg.github.io/fhirviews/reference/fhir_conectar.md).

- vista:

  Un `ViewDefinition` en cualquier forma que acepte
  [`vista_leer()`](https://f-slg.github.io/fhirviews/reference/vista_leer.md).

- ...:

  Parámetros de búsqueda con nombre, por ejemplo `family = "Paredes"`,
  `birthdate = "ge1980-01-01"` o `` `_count` = 100 ``. Un vector repite
  el parámetro (Y lógico); para un O lógico usa comas dentro del texto
  (`code = "8480-6,8462-4"`).

- parametros:

  Lista con nombre de parámetros adicionales, útil para nombres como
  `"subject:Patient"` o construidos en un programa.

- max_paginas:

  Número máximo de páginas que se descargan.

- progreso:

  Si es `TRUE`, muestra el avance (por defecto, en sesiones
  interactivas).

## Value

Un `data.frame`, como
[`vista_ejecutar()`](https://f-slg.github.io/fhirviews/reference/vista_ejecutar.md).

## Examples

``` r
con <- fhir_conectar("https://hapi.fhir.org/baseR4")
fhir_vista(con, vista_crear("Patient", c(sexo = "gender",
                                         nacimiento = "birthDate")),
           `_count` = 10, max_paginas = 1)
#>               id   sexo nacimiento
#> 1  nhanes-116335   male 1964-07-15
#> 2  nhanes-111523 female 1966-08-25
#> 3  nhanes-114998   male 1945-12-19
#> 4  nhanes-119765   male 1945-03-17
#> 5  nhanes-121041   male 1983-06-27
#> 6  nhanes-113082 female 1978-12-12
#> 7  nhanes-114425 female 1982-11-09
#> 8  nhanes-119155 female 1955-03-14
#> 9  nhanes-111827   male 1985-11-09
#> 10 nhanes-112919 female 1964-10-02
```
