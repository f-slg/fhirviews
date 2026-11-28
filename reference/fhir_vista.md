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
#> 1  nhanes-111640   male 1974-03-10
#> 2  nhanes-121480   male 1957-04-08
#> 3  nhanes-122691   male 1983-07-03
#> 4  nhanes-113734   male 1951-01-26
#> 5  nhanes-120636   male 1972-09-05
#> 6  nhanes-112406   male 1988-04-09
#> 7  nhanes-116052   male 1992-10-25
#> 8  nhanes-110270   male 1965-12-17
#> 9  nhanes-116335   male 1964-07-15
#> 10 nhanes-111523 female 1966-08-25
```
