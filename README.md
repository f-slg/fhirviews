# fhirviews <img src="man/figures/logo.png" align="right" height="120" alt="Logo de fhirviews" />

**De recursos FHIR a tablas reproducibles en R, y de SQL a FHIR mediante mapeos explícitos.**

**Español** · [English](https://github.com/f-slg/fhirviews/blob/main/README.en.md)

<!-- badges: start -->
[![CRAN](https://www.r-pkg.org/badges/version/fhirviews)](https://CRAN.R-project.org/package=fhirviews)
[![R-CMD-check](https://github.com/f-slg/fhirviews/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/f-slg/fhirviews/actions/workflows/R-CMD-check.yaml)
[![Documentación](https://github.com/f-slg/fhirviews/actions/workflows/pkgdown.yaml/badge.svg)](https://f-slg.github.io/fhirviews/)
[![SQL on FHIR: 144/144](https://img.shields.io/badge/SQL%20on%20FHIR-144%2F144-2a78d6.svg)](https://f-slg.github.io/fhirviews/articles/conformidad-y-rendimiento.html)
[![FHIR R4](https://img.shields.io/badge/FHIR-R4-0F2233.svg)](https://hl7.org/fhir/R4/)
[![Licencia MIT](https://img.shields.io/badge/licencia-MIT-blue.svg)](https://github.com/f-slg/fhirviews/blob/main/LICENSE.md)
[![DOI](https://zenodo.org/badge/DOI/10.5281/zenodo.24238725.svg)](https://doi.org/10.5281/zenodo.24238725)
<!-- badges: end -->

**fhirviews** consulta servidores **HL7 FHIR R4** y convierte sus recursos en
`data.frame` con **SQL on FHIR** y **FHIRPath**. Defines una vista una vez, la
guardas como `ViewDefinition` y la reutilizas sobre archivos, respuestas del
servidor o exportaciones masivas.

También construye recursos FHIR desde una tabla o una consulta SQL, con un
mapeo explícito y sin perder los decimales. Está pensado para análisis clínico,
investigación, vigilancia epidemiológica y docencia. No necesita Java ni Spark.

[Documentación](https://f-slg.github.io/fhirviews/) ·
[Referencia](https://f-slg.github.io/fhirviews/reference/) ·
[Novedades](https://f-slg.github.io/fhirviews/news/) ·
[Reportar un problema](https://github.com/f-slg/fhirviews/issues/new/choose)

```mermaid
flowchart TB
    accTitle: Recorridos de fhirviews con FHIR R4
    accDescr: Una vista extrae tablas de recursos FHIR. Otro recorrido construye recursos R4 desde filas mediante un mapeo explicito, conserva decimales y permite validar perfiles.
    subgraph LECTURA["FHIR → tablas"]
        direction LR
        FHIR["FHIR R4<br/>servidor o archivos"] --> VIEW["ViewDefinition<br/>FHIRPath"]
        VIEW --> TABLE["Tablas<br/>R y SQL"]
    end
    subgraph CONSTRUCCION["Tablas → FHIR R4"]
        direction LR
        ROWS["Filas<br/>R o SQL DBI"] --> MAP["Mapeo<br/>explícito"]
        MAP --> BUILD["Tipado y construcción<br/>en R"]
        BUILD --> CHECK["Comprobar estructura<br/>R o componente Rust opcional"]
        CHECK --> R4["Recursos<br/>FHIR R4"]
        R4 --> OUT["JSON / NDJSON"]
        R4 --> PROFILE["Validar perfiles<br/>con servidor"]
    end
```

## Instalación

El cliente y el motor V8 requieren **R ≥ 4.1.0**. Instala la versión
publicada en CRAN:

```r
install.packages("fhirviews")
```

Para probar la versión en desarrollo, instala desde GitHub:

```r
install.packages("pak")  # una sola vez
pak::pak("f-slg/fhirviews")
```

La rama principal recibe cambios. Para reproducir un análisis, instala un
commit concreto y conserva `sessionInfo()` junto con la vista y los datos:

```r
pak::pak("f-slg/fhirviews@<SHA-del-commit>")
```

FHIRPath se ejecuta con [fhirpath.js](https://github.com/HL7/fhirpath.js),
incluido en el paquete, a través de [V8](https://cran.r-project.org/package=V8).
En sistemas con binarios disponibles, la instalación de V8 no requiere pasos
adicionales. Si compilas desde código fuente, consulta sus
[instrucciones de instalación](https://github.com/jeroen/V8#installation).

Instala las dependencias opcionales según tu flujo:

| Funcionalidad | Paquetes adicionales |
|---|---|
| Tablas y motor SQL de DuckDB | `DBI`, `duckdb` ≥ 1.5.5; la versión actual de DuckDB requiere R ≥ 4.2 |
| Consultas diferidas sobre DuckDB | Los anteriores, más `dplyr` y `dbplyr` |
| SMART Backend Services, con JWT firmado | `jose`, `openssl` |
| Inicio de sesión interactivo, con PKCE | `httpuv` |
| Addins y panel Connections de RStudio | `rstudioapi` |

```r
# Ejemplo: habilitar DuckDB
install.packages(c("DBI", "duckdb"))
```

## Inicio rápido: de FHIR a una tabla

Este ejemplo usa datos **ficticios incluidos en el paquete**. Una vez instalado,
funciona sin conexión y no requiere dependencias opcionales.

```r
library(fhirviews)

archivo <- system.file("extdata", "caso_clinico.ndjson", package = "fhirviews")

signos <- vista_crear(
  "Observation",
  c(fecha  = "effective.ofType(dateTime)",
    medida = "code.text",
    valor  = "value.ofType(Quantity).value",
    unidad = "value.ofType(Quantity).unit"),
  where = "value.ofType(Quantity).exists()"
)

tabla <- vista_ejecutar(archivo, signos)
tabla[, c("id", "medida", "valor", "unidad")]
#>          id                  medida  valor            unidad
#> 1  obs-temp    Temperatura corporal  38.40                °C
#> 2    obs-fr Frecuencia respiratoria  20.00 respiraciones/min
#> 3    obs-fc     Frecuencia cardíaca 102.00       latidos/min
#> 4 obs-tumor        Tamaño del tumor   3.50                cm
#> 5   obs-bsa     Superficie corporal   1.77                m2
```

La vista selecciona `Observation`, filtra las que tienen `valueQuantity` y
extrae cuatro columnas. `vista_crear()` añade la clave del recurso en `id`.
También puedes empezar con una vista del catálogo:

```r
tabla_catalogo <- vista_ejecutar(archivo, vista_plantilla("signos_vitales"))
head(tabla_catalogo)

# Guardar la definición en JSON para versionarla o compartirla
json_vista <- vista_json(signos)
writeLines(json_vista, "signos-vitales.json")
vista_reutilizable <- vista_leer("signos-vitales.json")
```

## De una consulta SQL a FHIR

```r
db <- DBI::dbConnect(RSQLite::SQLite(), ":memory:")
DBI::dbWriteTable(db, "resultados", data.frame(
  id = c("o1", "o2"), paciente = c("p1", "p2"), valor = c("98.00", "131.0")))

mapa <- fhir_mapa("Observation",
  c(id = "id", "subject.reference" = "paciente", "valueQuantity.value" = "valor"),
  constantes = list(status = "final", "code.text" = "Glucosa"),
  referencias = c("subject.reference" = "Patient"))

observaciones <- fhir_desde_sql(db, "SELECT * FROM resultados ORDER BY id", mapa)
fhir_escribir(observaciones, "observaciones.ndjson")  # conserva 98.00
DBI::dbDisconnect(db)
```

Admite Patient, Observation, Encounter, Condition, Immunization, Specimen y
DiagnosticReport. Las reglas y los ejemplos por recurso están en
[De SQL a FHIR R4](https://f-slg.github.io/fhirviews/articles/sql-a-fhir.html).

## Qué puedes hacer

| Necesidad | Herramientas |
|---|---|
| Convertir JSON, Bundles o recursos de R en tablas | `vista_crear()`, `vista_ejecutar()` |
| Consultar FHIR con paginación automática | `fhir_conectar()`, `fhir_buscar()`, `fhir_leer()` |
| Acceder a servidores protegidos | `fhir_auth_cliente()`, `fhir_auth_backend()`, `fhir_auth_interactiva()` |
| Descargar una población mediante Bulk Data | `fhir_exportar()`, `fhir_exportar_estado()` |
| Recorrer NDJSON y gzip sin reunir toda la salida en memoria | `vista_ejecutar_lotes()` |
| Ejecutar una vista traducible a SQL sobre NDJSON o Parquet | `vista_ejecutar_duckdb()` — experimental |
| Consultar varias tablas con SQL | `vista_duckdb()` — vistas evaluadas con V8 y guardadas en una transacción |
| Construir siete tipos de recursos R4 desde tablas o consultas SQL | `fhir_mapa()`, `fhir_desde_tabla()`, `fhir_desde_sql()`, `fhir_desde_sql_lotes()` |
| Seleccionar el validador estructural Rust externo opcional | `fhir_componente_rust()` y argumento `componente` |
| Guardar recursos conservando decimales del JSON original | `fhir_escribir()` — JSON o NDJSON |
| Partir de vistas para salud pública | `vista_catalogo()`, `vista_plantilla()` |
| Definir cohortes con códigos de un ValueSet | `tx_expandir()`, `vista_con_valueset()` |
| Escribir y validar recursos, sin pisar cambios ajenos ni duplicar | `fhir_crear()`, `fhir_actualizar()`, `fhir_borrar()`, `fhir_validar()` |

Un `ViewDefinition` describe las columnas, filtros y colecciones que se quieren
extraer mediante expresiones FHIRPath. Guardar esa definición junto al análisis
hace explícitas las decisiones de transformación y facilita su revisión.

## Alcance y límites

- **Solo FHIR R4 en JSON.** No se declara compatibilidad con R5 ni con XML.
- **DuckDB es experimental.** Traduce una parte de FHIRPath: contrasta tus
  vistas con el motor V8 antes de usarlas a gran escala. No funciona si `duckdb`
  se compiló con `libc++` en Linux, porque no permite cargar extensiones.
- **Las columnas numéricas de R no guardan la escala decimal.** El JSON original
  sí la conserva, mientras no modifiques los recursos.
- **SMART, `$validate`, terminologías y `$export`** dependen del servidor.
- **La validación local es estructural.** Los perfiles y la terminología externa
  se comprueban en un servidor con `fhir_validar()`.

La versión 0.5.1 está en [CRAN](https://CRAN.R-project.org/package=fhirviews) desde el 23 de diciembre de 2026. El
[estado de cada versión](https://f-slg.github.io/fhirviews/articles/estado-y-piloto.html) y los pendientes están en
la documentación.

## Guías

| Guía | Contenido |
|---|---|
| [Primeros pasos](https://f-slg.github.io/fhirviews/articles/fhirviews.html) | Cliente, recursos y primeras vistas con un caso clínico |
| [ViewDefinition en detalle](https://f-slg.github.io/fhirviews/articles/vistas.html) | Columnas, colecciones, filtros, tipos y SQL |
| [Vistas, servidores FHIR y DuckDB](https://f-slg.github.io/fhirviews/articles/vistas-servidores-y-duckdb.html) | Semántica, autenticación, bloques, catálogo y privacidad |
| [Servidores y grandes volúmenes](https://f-slg.github.io/fhirviews/articles/servidores-y-volumen.html) | SMART, exportación masiva y DuckDB paso a paso |
| [De SQL a FHIR R4](https://f-slg.github.io/fhirviews/articles/sql-a-fhir.html) | Mapeo, decimales, siete recursos y validador Rust opcional |
| [Tasas por cantón](https://f-slg.github.io/fhirviews/articles/tasas-pobecu.html) | De datos FHIR a tasas y un mapa de Ecuador |
| [Conformidad, pruebas y rendimiento](https://f-slg.github.io/fhirviews/articles/conformidad-y-rendimiento.html) | Banco oficial, servidores reales y mediciones |
| [Estado, alcance y piloto](https://f-slg.github.io/fhirviews/articles/estado-y-piloto.html) | Versiones, límites, pendientes y protocolo del piloto |
| [Cómo funciona por dentro](https://f-slg.github.io/fhirviews/articles/arquitectura.html) | Motores, evaluación por lotes y seguridad |

Proyectos relacionados: [pobecu](https://f-slg.github.io/pobecu/) (población de
Ecuador y tasas), [geoecu](https://f-slg.github.io/geoecu/) (límites
territoriales) y [aprende-fhir](https://github.com/f-slg/aprende-fhir) (material
docente con un caso ficticio).

## Citar el paquete

Autor y mantenedor: Ronald Fabricio Salas Guerrero,
[ORCID 0000-0001-5077-1522](https://orcid.org/0000-0001-5077-1522).
Usa `citation("fhirviews")` e indica la versión instalada. El
[DOI 10.5281/zenodo.24238725](https://doi.org/10.5281/zenodo.24238725) identifica
el proyecto; el DOI de cada archivo está en
[Citar el paquete](https://f-slg.github.io/fhirviews/articles/estado-y-piloto.html#citar-el-paquete).

## Contribuir

Para dudas de uso, participa en [Discussions](https://github.com/f-slg/fhirviews/discussions).
Para errores o propuestas, abre un [issue](https://github.com/f-slg/fhirviews/issues/new/choose)
con un ejemplo mínimo reproducible y datos ficticios. Consulta la
[guía de contribución](https://github.com/f-slg/fhirviews/blob/main/.github/CONTRIBUTING.md) y el
[código de conducta](https://github.com/f-slg/fhirviews/blob/main/.github/CODE_OF_CONDUCT.md).

## Licencia

Licencia [MIT](https://github.com/f-slg/fhirviews/blob/main/LICENSE.md). Las licencias y atribuciones del código y los datos
incluidos se detallan en [`inst/COPYRIGHTS`](https://github.com/f-slg/fhirviews/blob/main/inst/COPYRIGHTS).

fhirviews es un proyecto independiente. FHIR® y HL7® son marcas registradas de
Health Level Seven International; su uso no implica respaldo institucional.
Todos los datos de ejemplo incluidos son ficticios.
