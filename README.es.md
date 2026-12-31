# fhirviews <img src="man/figures/logo.png" align="right" height="120" alt="Logo de fhirviews" />

**De recursos FHIR a tablas reproducibles en R, y de SQL a FHIR mediante mapeos explícitos.**

**Español** · [English](https://github.com/f-slg/fhirviews/blob/main/README.md)

<!-- badges: start -->
[![CRAN](https://www.r-pkg.org/badges/version/fhirviews)](https://CRAN.R-project.org/package=fhirviews)
[![R-CMD-check](https://github.com/f-slg/fhirviews/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/f-slg/fhirviews/actions/workflows/R-CMD-check.yaml)
[![Documentación](https://github.com/f-slg/fhirviews/actions/workflows/pkgdown.yaml/badge.svg)](https://f-slg.github.io/fhirviews/)
[![SQL on FHIR: 144/144](https://img.shields.io/badge/SQL%20on%20FHIR-144%2F144-2a78d6.svg)](#conformidad-y-pruebas)
[![FHIR R4](https://img.shields.io/badge/FHIR-R4-0F2233.svg)](https://hl7.org/fhir/R4/)
[![Licencia MIT](https://img.shields.io/badge/licencia-MIT-blue.svg)](https://github.com/f-slg/fhirviews/blob/main/LICENSE.md)
[![DOI](https://zenodo.org/badge/DOI/10.5281/zenodo.24238725.svg)](https://doi.org/10.5281/zenodo.24238725)
<!-- badges: end -->

> **Estado al 31 de diciembre de 2026.** En CRAN está la **0.5.1**, con la API
> en español. La **0.6.0** está preparada para CRAN y **no se ha enviado**:
> añade los nombres en inglés. Este README describe la **0.6.0.9000**, la
> versión de desarrollo. Cada recorrido dice qué versión necesita. Usa datos
> ficticios mientras pruebas.

**fhirviews** consulta servidores **HL7 FHIR R4** y transforma sus recursos en
`data.frame` mediante **SQL on FHIR** y **FHIRPath**. Define una vista una vez,
guárdala como `ViewDefinition` y reutilízala sobre archivos locales, respuestas
del servidor o exportaciones poblacionales.

Los siete constructores de 0.5.1 y 0.6.0 cubren **Patient, Observation,
Encounter, Condition, Immunization, Specimen y DiagnosticReport**.
Esta rama de desarrollo admite **143** tipos de recursos R4 para la
construcción desde filas. Consulta el nivel de pruebas de cada tipo con
`fhir_mapa_recursos()`. Puedes mapear columnas, constantes y referencias
desde un `data.frame` o una consulta SQL por DBI. La salida JSON y NDJSON
conserva la escala decimal disponible.

Está pensado para análisis clínico, investigación, vigilancia epidemiológica y
docencia desde R. Incluye autenticación SMART on FHIR, vistas para salud pública
y procesamiento NDJSON por bloques, sin instalar Java ni Spark.

El flujo técnico combina un cliente HTTP basado en `httr2`, un evaluador
FHIRPath con `fhirpath.js` en V8 y un traductor SQL opcional para DuckDB.
La definición de extracción es independiente del origen: un mismo
`ViewDefinition` puede aplicarse a recursos obtenidos por REST o a archivos
locales. La compatibilidad del motor SQL se comprueba por separado.

[Documentación](https://f-slg.github.io/fhirviews/) ·
[Referencia](https://f-slg.github.io/fhirviews/reference/) ·
[Novedades](NEWS.md) ·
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

La lectura usa V8 o el traductor experimental de DuckDB. Al construir
recursos desde una tabla, define el mapeo de las columnas y decide cómo
tratar los datos ausentes o agregados.

## Contenido

- [Qué problema resuelve](#qué-problema-resuelve)
  - [Qué puedes hacer](#qué-puedes-hacer)
- [Conceptos mínimos](#conceptos-mínimos)
- [Instalación](#instalación)
  - [Qué versión instalar](#qué-versión-instalar)
  - [Instalar desde CRAN](#instalar-desde-cran)
  - [Instalar desde GitHub](#instalar-desde-github)
  - [Requisitos del sistema](#requisitos-del-sistema)
  - [Comprobar la instalación](#comprobar-la-instalación)
- [Primeros pasos](#primeros-pasos)
  - [De una tabla a FHIR y de vuelta](#de-una-tabla-a-fhir-y-de-vuelta)
  - [De FHIR a una tabla](#de-fhir-a-una-tabla)
- [Recorridos completos](#recorridos-completos)
  - [Recorrido 1: de FHIR a una tabla](#recorrido-1-de-fhir-a-una-tabla)
  - [Recorrido 2: de SQL a FHIR](#recorrido-2-de-sql-a-fhir)
  - [Recorrido 3: consultar un servidor](#recorrido-3-consultar-un-servidor)
- [Guía por tema](#guía-por-tema)
  - [Arquitectura y secuencia de procesamiento](#arquitectura-y-secuencia-de-procesamiento)
  - [Semántica de una vista](#semántica-de-una-vista)
  - [Elegir cómo procesar los datos](#elegir-cómo-procesar-los-datos)
  - [Procesar archivos por bloques](#procesar-archivos-por-bloques)
  - [Autenticación y exportación masiva](#autenticación-y-exportación-masiva)
  - [Distinguir pacientes con el mismo identificador en dos servidores](#distinguir-pacientes-con-el-mismo-identificador-en-dos-servidores)
  - [Trabajar con DuckDB](#trabajar-con-duckdb)
  - [De SQL a FHIR: reglas y casos](#de-sql-a-fhir-reglas-y-casos)
  - [Vistas de salud pública y terminologías](#vistas-de-salud-pública-y-terminologías)
- [Referencia de funciones](#referencia-de-funciones)
  - [Conectarse a un servidor](#conectarse-a-un-servidor)
  - [Buscar y leer](#buscar-y-leer)
  - [Escribir en un servidor](#escribir-en-un-servidor)
  - [Exportar una población (Bulk Data)](#exportar-una-población-bulk-data)
  - [Leer y guardar recursos](#leer-y-guardar-recursos)
  - [Definir vistas](#definir-vistas)
  - [Ejecutar vistas](#ejecutar-vistas)
  - [Construir recursos desde tablas o SQL](#construir-recursos-desde-tablas-o-sql)
  - [Terminologías](#terminologías)
  - [Motor, conformidad y RStudio](#motor-conformidad-y-rstudio)
  - [Opciones globales](#opciones-globales)
- [Formatos de entrada y salida](#formatos-de-entrada-y-salida)
- [Errores frecuentes](#errores-frecuentes)
  - [Los más habituales](#los-más-habituales)
  - [Otros problemas](#otros-problemas)
  - [Capturar los errores en un programa](#capturar-los-errores-en-un-programa)
- [Preguntas frecuentes](#preguntas-frecuentes)
- [Seguridad, privacidad y límites](#seguridad-privacidad-y-límites)
  - [Antes de usar datos reales](#antes-de-usar-datos-reales)
  - [Validación y privacidad](#validación-y-privacidad)
  - [Límites conocidos](#límites-conocidos)
- [Lugar en la familia de siete paquetes](#lugar-en-la-familia-de-siete-paquetes)
- [Estado, conformidad y evidencia](#estado-conformidad-y-evidencia)
  - [Conformidad y pruebas](#conformidad-y-pruebas)
- [Guías y referencia](#guías-y-referencia)
- [Desarrollo y pruebas](#desarrollo-y-pruebas)
- [Contribuir](#contribuir)
- [Citar el paquete](#citar-el-paquete)
- [Licencia](#licencia)

## Qué problema resuelve

Imagina que diriges la vigilancia de un cantón. El hospital te entrega un
archivo con miles de recursos FHIR. Cada diagnóstico es un objeto JSON con
listas dentro de listas, y tú necesitas una tabla: una fila por caso, con el
código, la fecha y el paciente. Escribir ese recorrido a mano para cada archivo
es lento y difícil de revisar.

Con fhirviews escribes una **vista**: "del recurso `Condition` quiero estas
cuatro columnas". La vista se guarda en un archivo, se revisa como cualquier
documento y da la misma tabla con un archivo local, con la respuesta de un
servidor o con una exportación de toda la población.

También cubre el camino contrario. Si tus datos están en una base SQL y otra
institución te pide FHIR, declaras a qué campo va cada columna y el paquete
construye los recursos y revisa su estructura.

| Úsalo cuando | Busca otra herramienta cuando |
|---|---|
| Tienes recursos FHIR R4 en JSON, NDJSON o en un servidor y quieres tablas. | Tus datos son FHIR XML, o R5 o R6. |
| Quieres que la definición de la tabla quede escrita y se pueda repetir. | Necesitas un servidor FHIR: este paquete es un cliente. |
| Tienes tablas o consultas SQL y debes entregar recursos R4. | Quieres convertir cualquier formato automáticamente: aquí el mapeo lo escribes tú. |
| Trabajas en R y no quieres instalar Java ni Spark. | Necesitas anonimizar datos: fhirviews no lo hace. |

### Qué puedes hacer

| Necesidad | Herramientas |
|---|---|
| Convertir JSON, Bundles o recursos de R en tablas | `vista_crear()`, `vista_ejecutar()` |
| Consultar FHIR con paginación automática | `fhir_conectar()`, `fhir_buscar()`, `fhir_leer()` |
| Acceder a servidores protegidos | `fhir_auth_cliente()`, `fhir_auth_backend()`, `fhir_auth_interactiva()` |
| Descargar una población mediante Bulk Data | `fhir_exportar()`, `fhir_exportar_estado()` |
| Recorrer NDJSON y gzip sin reunir toda la salida en memoria | `vista_ejecutar_lotes()` |
| Ejecutar una vista traducible a SQL sobre NDJSON o Parquet | `vista_ejecutar_duckdb()` — experimental |
| Consultar varias tablas con SQL | `vista_duckdb()` — vistas evaluadas con V8 y guardadas en una transacción |
| Construir 143 tipos de recursos R4 desde tablas o consultas SQL | `fhir_mapa()`, `fhir_desde_tabla()`, `fhir_desde_sql()` |
| Convertir consultas grandes por bloques | `fhir_desde_sql_lotes()` |
| Ver los campos y códigos de un recurso, y revisar una tabla antes de construir | `fhir_mapa_campos()`, `fhir_mapa_codigos()`, `fhir_mapa_revisar()` |
| Agrupar recursos en un Bundle y subirlos a un servidor | `fhir_crear_bundle()`, `fhir_subir()` |
| Ver versiones anteriores, cambiar parte de un recurso y contar resultados | `fhir_historial()`, `fhir_parchar()`, `fhir_contar()` |
| Seleccionar el validador estructural Rust externo opcional | `fhir_componente_rust()` y argumento `componente` |
| Guardar recursos conservando decimales del JSON original | `fhir_escribir()` — JSON o NDJSON |
| Partir de vistas para salud pública | `vista_catalogo()`, `vista_plantilla()` |
| Definir cohortes con códigos de un ValueSet | `tx_expandir()`, `vista_con_valueset()` |
| Escribir y validar recursos en el servidor | `fhir_crear()`, `fhir_actualizar()`, `fhir_borrar()`, `fhir_validar()` |

Un `ViewDefinition` describe las columnas, filtros y colecciones que se quieren
extraer mediante expresiones FHIRPath. Guardar esa definición junto al análisis
hace explícitas las decisiones de transformación y facilita su revisión.

## Conceptos mínimos

| Término | Qué significa aquí |
|---|---|
| **FHIR** | Estándar de HL7 para intercambiar datos de salud. La versión que usa este paquete es la **R4** (4.0.1). |
| **Recurso** | Una ficha en JSON: un paciente (`Patient`), un resultado (`Observation`), un diagnóstico (`Condition`). |
| **Referencia** | El enlace de un recurso a otro. `Patient/p1` apunta al paciente con `id` `p1`. |
| **Bundle** | Un sobre que lleva varios recursos juntos. |
| **NDJSON** | Archivo de texto con un recurso JSON por línea. Es el formato de las exportaciones masivas. |
| **FHIRPath** | Lenguaje corto para señalar una parte de un recurso: `name.family`, `birthDate`. |
| **SQL on FHIR** | Especificación que define cómo pasar de recursos a tablas. |
| **ViewDefinition** o **vista** | El documento que dice qué recurso, qué filtros y qué columnas. |
| **CodeableConcept** y **Coding** | Un concepto con su texto y uno o más códigos. Cada código lleva su `system`, que dice de qué catálogo sale. |
| **ValueSet** | Lista de códigos para un uso concreto. |
| **Binding requerido** | Regla de FHIR: ese campo solo admite los códigos de su ValueSet. |
| **Perfil** | Reglas adicionales de un país o institución sobre un recurso base. |
| **SMART on FHIR** | Forma de iniciar sesión en servidores protegidos, basada en OAuth2. |
| **Bulk Data** o `$export` | Descarga de los datos de una población en archivos NDJSON. |
| **Mapeo** | En este paquete, la lista de qué columna va a qué campo FHIR. |

## Instalación

### Qué versión instalar

| Versión | Dónde está | Qué trae |
|---|---|---|
| **0.5.1** | CRAN | 50 funciones con nombres en español. Construye siete tipos de recursos desde tablas. |
| **0.6.0** | GitHub, rama principal. Preparada para CRAN, no enviada | Lo mismo, con los nombres en inglés y los nombres en español: 100 funciones. Mensajes y ayuda en inglés. |
| **0.6.0.9000** | GitHub, en desarrollo | 122 funciones. Construye 143 tipos de recursos, lee JSON estricto, sube por grupos, cuenta, parcha y muestra el historial. |

Si empiezas hoy y prefieres lo publicado, instala la 0.5.1 y usa los nombres en
español. Varias revisiones comparten el número 0.6.0.9000: anota el commit.
La [historia completa de versiones](#estado-conformidad-y-evidencia) está más abajo.

### Instalar desde CRAN

El cliente y el motor V8 requieren **R ≥ 4.1.0**. Instala la versión
publicada en CRAN:

```r
install.packages("fhirviews")
```

### Instalar desde GitHub

Necesitas el paquete `pak`. Instala cada versión en una biblioteca aparte si no
quieres reemplazar la de CRAN.

```r
install.packages("pak")  # una sola vez

# 0.6.0: preparada para CRAN, todavía no publicada allí
pak::pak("f-slg/fhirviews@73ca3290824a80a9f3fc2d0278fc5cf0dfee1a7b")

# 0.6.0.9000: la versión de desarrollo que describe este README
pak::pak("f-slg/fhirviews@3a61359b9fabc496bf7598023e542409aec85cf7")
```

Conserva `sessionInfo()`, el commit y la identidad de los datos y las vistas.
Instalar desde GitHub no equivale a publicar en CRAN. El candidato anterior con
lectura estricta y los tarballs congelados se describen en la
[evidencia](documentacion/EVIDENCIA.md).

### Requisitos del sistema

FHIRPath se ejecuta con [fhirpath.js](https://github.com/HL7/fhirpath.js),
incluido en el paquete, a través de [V8](https://cran.r-project.org/package=V8).
En sistemas con binarios disponibles, la instalación de V8 no requiere pasos
adicionales. Si compilas desde código fuente, consulta sus
[instrucciones de instalación](https://github.com/jeroen/V8#installation).

| Sistema | Qué hacer |
|---|---|
| Windows y macOS | CRAN ofrece V8 y duckdb ya compilados. Con `install.packages()` basta. |
| Linux | R suele compilar los paquetes. Para V8, sigue sus instrucciones o usa un repositorio con binarios de tu distribución. |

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

### Comprobar la instalación

Este bloque funciona sin conexión y sin paquetes opcionales, con cualquiera de
las tres versiones:

```r
library(fhirviews)
packageVersion("fhirviews")
#> [1] '0.6.0.9000'
fhirviews_motor()
#> Motor de FHIRPath: v8
#> fhirpath.js:       5.2.2
#> V8:                12.4.254.21
vista_conformidad("basic.json")
#> Banco de pruebas de SQL on FHIR (FHIR/sql-on-fhir.js@6677c20, 2026-07-09)
#> fhirviews 0.6.0.9000 · fhirpath.js 5.2.2
#>
#>   shareable       11 de  11 aprobadas
#>   total           11 de  11 aprobadas
```

Si ves la versión de fhirpath.js y ningún fallo en las pruebas, el paquete y V8
funcionan. Para saber si tu versión tiene una función concreta:

```r
"fhir_subir" %in% getNamespaceExports("fhirviews")
#> [1] TRUE
```

`FALSE` significa que tienes la 0.5.1 o la 0.6.0.

## Primeros pasos

### De una tabla a FHIR y de vuelta

**Versión: 0.5.1 o posterior.**

Dos pacientes ficticios con identificadores inventados, constructor explícito
Patient y V8, sin servidor, paquetes opcionales ni datos reales.

```r
library(fhirviews)

datos <- data.frame(pid = c("demo-p1", "demo-p2"),
                    sexo = c("female", "male"))
mapa <- fhir_mapa("Patient", c(id = "pid", gender = "sexo"))
recursos <- fhir_desde_tabla(datos, mapa)

vista <- vista_crear("Patient", c(sexo = "gender"))
tabla <- vista_ejecutar(recursos, vista)

stopifnot(identical(tabla$id, datos$pid),
          identical(tabla$sexo, datos$sexo))
tabla
#>        id   sexo
#> 1 demo-p1 female
#> 2 demo-p2   male
```

Esto reconcilia los dos identificadores y el campo mapeado; no demuestra
equivalencia general de ida y vuelta ni validación de perfiles.

### De FHIR a una tabla

**Versión: 0.5.1 o posterior.**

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
#>         id paciente encuentro estado                     fecha codigo
#> 1   obs-pa  patient encounter  final 2025-03-20T07:30:00-05:00 8480-6
#> 2   obs-pa  patient encounter  final 2025-03-20T07:30:00-05:00 8462-4
#> 3 obs-temp  patient encounter  final 2025-03-20T07:30:00-05:00 8310-5
#> 4   obs-fr  patient encounter  final 2025-03-20T07:30:00-05:00 9279-1
#> 5   obs-fc  patient encounter  final 2025-03-20T07:30:00-05:00 8867-4
#> 6  obs-bsa  patient      <NA>  final                2025-07-01 8277-6
#>               descripcion  valor            unidad unidad_ucum
#> 1       Presión sistólica 128.00              mmHg      mm[Hg]
#> 2      Presión diastólica  84.00              mmHg      mm[Hg]
#> 3    Temperatura corporal  38.40                °C         Cel
#> 4 Frecuencia respiratoria  20.00 respiraciones/min        /min
#> 5     Frecuencia cardíaca 102.00       latidos/min        /min
#> 6     Superficie corporal   1.77                m2          m2

# Guardar la definición en JSON para versionarla o compartirla
json_vista <- vista_json(signos)
writeLines(json_vista, "signos-vitales.json")
vista_reutilizable <- vista_leer("signos-vitales.json")
```

## Recorridos completos

Son tres casos de principio a fin. Todos usan datos ficticios. Puedes copiar los
bloques en orden.

### Recorrido 1: de FHIR a una tabla

**Versión: 0.5.1 o posterior.** Partimos del caso clínico incluido en el paquete:
una persona ficticia con sus consultas, resultados y diagnósticos.

**Paso 1. Mira qué hay en el archivo.** `fhir_recursos()` lo lee y resume los tipos.

```r
library(fhirviews)
archivo <- system.file("extdata", "caso_clinico.ndjson", package = "fhirviews")
caso <- fhir_recursos(archivo)
length(caso)
#> [1] 60
head(sort(table(vapply(caso, function(r) r$resourceType, "")), decreasing = TRUE), 4)
#>
#>  Observation    Encounter Immunization Practitioner
#>           12            3            3            3
```

**Paso 2. Prueba las expresiones.** `vista_fhirpath()` evalúa una ruta en cada
recurso. Así sabes qué devuelve antes de escribir la vista.

```r
pacientes <- caso[vapply(caso, function(r) r$resourceType == "Patient", NA)]
vista_fhirpath(pacientes, "birthDate")
#> [1] "1979-03-12"
vista_fhirpath(pacientes, "name.where(use = 'official').given")
#> [[1]]
#> [1] "Luis"    "Alberto"
```

La segunda ruta da dos valores, porque la persona tiene dos nombres. En una
tabla eso no cabe en una celda: hay que elegir uno, juntarlos o abrir una fila
por valor.

**Paso 3. Define la vista de pacientes.** `join(' ')` junta los nombres.

```r
vista_pacientes <- vista_crear("Patient", c(
  nombres    = "name.where(use = 'official').given.join(' ')",
  apellidos  = "name.where(use = 'official').family",
  sexo       = "gender",
  nacimiento = "birthDate"
))
tabla_pacientes <- vista_ejecutar(caso, vista_pacientes)
tabla_pacientes
#>        id      nombres        apellidos sexo nacimiento
#> 1 patient Luis Alberto Paredes Cevallos male 1979-03-12
```

**Paso 4. Define la vista de diagnósticos.** `getReferenceKey(Patient)` da el
`id` del paciente, que sirve para unir las tablas. El filtro por `system`
separa los códigos CIE-10 de los demás.

```r
vista_diagnosticos <- vista_crear("Condition", c(
  paciente = "subject.getReferenceKey(Patient)",
  cie10    = "code.coding.where(system = 'http://hl7.org/fhir/sid/icd-10').code.first()",
  texto    = "code.text",
  estado   = "clinicalStatus.coding.code.first()",
  inicio   = "onset.ofType(dateTime)"
))
diagnosticos <- vista_ejecutar(caso, vista_diagnosticos)
diagnosticos[, c("id", "paciente", "cie10", "estado", "inicio")]
#>                 id paciente cie10   estado     inicio
#> 1  condition-intox  patient A05.9 resolved 2025-03-17
#> 2 condition-cancer  patient C50.4   active 2025-05-13
```

**Paso 5. Une las tablas.** Ya son `data.frame` normales.

```r
unida <- merge(diagnosticos, tabla_pacientes, by.x = "paciente", by.y = "id")
unida[, c("cie10", "estado", "apellidos", "sexo")]
#>   cie10   estado        apellidos sexo
#> 1 A05.9 resolved Paredes Cevallos male
#> 2 C50.4   active Paredes Cevallos male
```

**Paso 6. Abre una lista en varias filas.** Con `por_cada` sale una fila por
elemento. Aquí, una por cada identificador del paciente. `use` y `value` se
leen desde cada identificador; `id` sale del paciente.

```r
vista_ejecutar(caso, vista_crear(
  "Patient", c(uso = "use", valor = "value"), por_cada = "identifier"
))
#>        id      uso      valor
#> 1 patient official 9900000017
#> 2 patient    usual  HC-000123
```

**Paso 7. Guarda la vista y la tabla.** La vista en JSON es la constancia de
cómo se hizo la tabla. Las fechas quedan como texto porque FHIR admite fechas
incompletas, como `2025-03`.

```r
carpeta <- tempfile("analisis-")
dir.create(carpeta)
writeLines(vista_json(vista_diagnosticos), file.path(carpeta, "diagnosticos.json"))
write.csv(diagnosticos, file.path(carpeta, "diagnosticos.csv"), row.names = FALSE)

# Quien reciba la vista obtiene la misma tabla
otra <- vista_ejecutar(caso, file.path(carpeta, "diagnosticos.json"))
identical(otra, diagnosticos)
#> [1] TRUE
```

### Recorrido 2: de SQL a FHIR

**Versión: 0.6.0.9000.** Usa funciones que no están en 0.5.1 ni en 0.6.0:
`fhir_mapa_campos()`, `fhir_mapa_codigos()`, `fhir_mapa_revisar()` y
`fhir_subir()`. Para esas versiones sigue el
[ejemplo completo con una base SQL](#ejemplo-completo-con-una-base-sql). Necesitas
`DBI` y `RSQLite`.

**Paso 1. Las tablas de origen.** Dos tablas ficticias, con los defectos
habituales: sexo como `F` y `M`, y una fecha escrita de otra forma.

```r
db <- DBI::dbConnect(RSQLite::SQLite(), ":memory:")
DBI::dbWriteTable(db, "personas", data.frame(
  id = c("p1", "p2", "p3"), sexo = c("F", "M", "F"),
  nacimiento = c("1990-05-01", "1985-03-12", "30/07/2001"),
  apellido = c("Paredes", "Muñoz", "Vega")
))
DBI::dbWriteTable(db, "vacunas", data.frame(
  id = c("v1", "v2", "v3"), persona = c("p1", "p2", "p3"),
  vacuna = c("INF", "INF", "INF"), aplicada = c(1L, 1L, 0L),
  dia = c("2026-01-14", "2026-01-15", "2026-01-15"),
  motivo = c(NA, NA, "Fiebre")
))
```

**Paso 2. Averigua qué campos necesitas.** Las filas que comparten `eleccion`
son alternativas: basta una.

```r
fhir_mapa_campos("Immunization", obligatorios = TRUE)[, c("campo", "tipo", "eleccion")]
#>                campo            tipo      eleccion
#> 1                 id              id          <NA>
#> 2             status            code          <NA>
#> 3        vaccineCode CodeableConcept          <NA>
#> 4            patient       Reference          <NA>
#> 5 occurrenceDateTime        dateTime occurrence[x]
#> 6   occurrenceString          string occurrence[x]
fhir_mapa_codigos("Immunization", "status")$codigo
#> [1] "completed"        "entered-in-error" "not-done"
fhir_mapa_codigos("Patient", "gender")$codigo
#> [1] "male"    "female"  "other"   "unknown"
```

**Paso 3. Escribe las consultas y los mapeos.** La consulta traduce los
códigos. El mapeo dice a qué campo va cada columna. `referencias` convierte `p1`
en `Patient/p1`.

```r
sql_personas <- "
  SELECT id, nacimiento, apellido,
         CASE sexo WHEN 'F' THEN 'female' WHEN 'M' THEN 'male' ELSE 'unknown' END AS sexo
  FROM personas"
mapa_personas <- fhir_mapa("Patient", c(
  id = "id", gender = "sexo", birthDate = "nacimiento", "name[0].family" = "apellido"
))

sql_vacunas <- "
  SELECT id, persona, vacuna, dia, motivo,
         CASE aplicada WHEN 1 THEN 'completed' WHEN 0 THEN 'not-done' END AS estado
  FROM vacunas"
mapa_vacunas <- fhir_mapa("Immunization", c(
    id = "id", status = "estado", "patient.reference" = "persona",
    "vaccineCode.coding[0].code" = "vacuna", occurrenceDateTime = "dia",
    "statusReason.text" = "motivo"
  ),
  constantes = list(
    "vaccineCode.coding[0].system" = "https://example.org/fhir/CodeSystem/vacunas"
  ),
  referencias = c("patient.reference" = "Patient")
)
```

La dirección de `system` es ficticia. En tus datos usa el catálogo real, por
ejemplo CVX, SNOMED CT o ATC.

**Paso 4. Revisa las filas antes de construir.**

```r
personas <- DBI::dbGetQuery(db, sql_personas)
fhir_mapa_revisar(personas, mapa_personas)
#>   fila id     campo                      mensaje
#> 1    3 p3 birthDate Fecha u hora FHIR no valida.
```

El paquete no adivina: `03/07/2001` podría ser marzo o julio. Tú conoces los
datos y decides.

```r
mal <- grepl("/", personas$nacimiento)
personas$nacimiento[mal] <- format(as.Date(personas$nacimiento[mal], "%d/%m/%Y"))
nrow(fhir_mapa_revisar(personas, mapa_personas))
#> [1] 0
```

Cero problemas: la tabla está lista.

**Paso 5. Construye los recursos y mira el resultado.** Una vista los devuelve a
una tabla para comprobar que cada dato quedó en su sitio.

```r
recursos <- c(
  fhir_desde_tabla(personas, mapa_personas),
  fhir_desde_sql(db, sql_vacunas, mapa_vacunas)
)
recursos
#> <fhir_recursos> 6 recursos
#>   Immunization: 3
#>   Patient: 3
vista_ejecutar(recursos, vista_crear("Immunization", c(
  paciente = "patient.getReferenceKey(Patient)", estado = "status",
  dia = "occurrence.ofType(dateTime)", motivo = "statusReason.text"
)))
#>   id paciente    estado        dia motivo
#> 1 v1       p1 completed 2026-01-14   <NA>
#> 2 v2       p2 completed 2026-01-15   <NA>
#> 3 v3       p3  not-done 2026-01-15 Fiebre
```

**Paso 6. Guarda.** NDJSON lleva un recurso por línea.

```r
salida <- tempfile(fileext = ".ndjson")
fhir_escribir(recursos, salida)
readLines(salida, n = 1)
#> [1] "{\"resourceType\":\"Patient\",\"id\":\"p1\",\"gender\":\"female\",\"birthDate\":\"1990-05-01\",\"name\":[{\"family\":\"Paredes\"}]}"
```

**Paso 7. Sube y comprueba.** La salida de este paso viene de un servidor FHIR
**simulado** que se ejecutó en el mismo equipo, solo para este README. En tu
servidor cambiarán las direcciones y los mensajes.

```r
con <- fhir_conectar("http://localhost:8099/fhir")
fhir_validar(con, recursos[1])
#> Válido (0 advertencias).
#>   severidad   codigo        ubicacion mensaje
#> 1 information informational <NA>      No issues detected during validation
resultado <- fhir_subir(con, recursos, progreso = FALSE)
resultado[, c("tipo", "id", "estado", "ok")]
#>           tipo id estado   ok
#> 1      Patient p1    201 TRUE
#> 2      Patient p2    201 TRUE
#> 3      Patient p3    201 TRUE
#> 4 Immunization v1    201 TRUE
#> 5 Immunization v2    201 TRUE
#> 6 Immunization v3    201 TRUE
fhir_contar(con, "Immunization", patient = "p1")
#> [1] 1
DBI::dbDisconnect(db)
```

`fhir_subir()` envía primero los pacientes, porque las vacunas apuntan a ellos.
Con el método predeterminado, `PUT`, repetir la subida reemplaza los recursos y
no crea copias. También **reemplaza** lo que otra persona haya cambiado en ellos.
En un servidor compartido, un `id` como `p1` puede ser de otro paciente: usa un
prefijo propio o `metodo = "POST"`.

La guía larga, con resultados de laboratorio y subida por bloques, está en
[`vignettes/articles/de-sql-a-fhir.Rmd`](vignettes/articles/de-sql-a-fhir.Rmd) y, en
inglés, en `vignette("sql-to-fhir")`. Todavía no está en el sitio web.

### Recorrido 3: consultar un servidor

**Versión: 0.6.0.9000.** Las funciones de los pasos 1, 3 y 4 existen desde
0.5.1; `fhir_contar()`, `fhir_historial()` y el argumento `version` son de la
versión de desarrollo. La salida viene del mismo servidor simulado, con tres
pacientes y tres resultados ficticios.

**Paso 1. Conéctate y mira qué admite.**

```r
con <- fhir_conectar("http://localhost:8099/fhir")
con
#> <fhir_conexion> http://localhost:8099/fhir
#>   Servidor:     Servidor simulado 1
#>   Versión FHIR: 4.0.1
fhir_capacidades(con)
#>        recurso                             interacciones parametros_busqueda
#> 1      Patient read, search-type, create, update, delete      gender, family
#> 2  Observation read, search-type, create, update, delete       patient, code
#> 3 Immunization read, search-type, create, update, delete             patient
```

**Paso 2. Cuenta antes de descargar.**

```r
fhir_contar(con, "Observation")
#> [1] 3
```

**Paso 3. Busca.** `_count` es el tamaño de página. Aquí el servidor entrega dos
páginas y la función las reúne.

```r
pacientes <- fhir_buscar(con, "Patient", `_count` = 2, progreso = FALSE)
pacientes
#> <fhir_recursos> 3 recursos
#>   Patient: 3
vista_ejecutar(pacientes, vista_crear("Patient", c(
  apellido = "name.family.first()", sexo = "gender", nacimiento = "birthDate"
)))
#>   id apellido   sexo nacimiento
#> 1 a1  Paredes female 1990-05-01
#> 2 a2     Vega   male 1985-03-12
#> 3 a3  Salazar female 2001-07-30
```

**Paso 4. Busca y arma la tabla en un paso.** Los parámetros filtran en el
servidor. El `where` de una vista filtra después de descargar.

```r
glucosas <- fhir_vista(con, vista_crear("Observation", c(
  paciente = "subject.getReferenceKey(Patient)",
  valor = "value.ofType(Quantity).value", unidad = "value.ofType(Quantity).unit"
)), patient = "a1", progreso = FALSE)
glucosas
#>   id paciente valor unidad
#> 1 g1       a1    98  mg/dL
#> 2 g3       a1   104  mg/dL
```

**Paso 5. Corrige un recurso sin pisar cambios ajenos.** Con `version = TRUE`, el
servidor rechaza el envío si alguien cambió el recurso desde que lo leíste.

```r
ana <- fhir_leer(con, "Patient/a1")
ana$birthDate <- "1990-05-11"
ana2 <- fhir_actualizar(con, ana, version = TRUE)
ana2$meta$versionId
#> [1] "2"

# `ana` todavía es la versión 1: el segundo envío se rechaza
fhir_actualizar(con, ana, version = TRUE)
#> Error:
#> ! No se actualizó el recurso: el servidor informó un conflicto al esperar la
#>   versión "1".
#> ℹ Lo más probable es que otra persona o sistema lo cambiara desde que lo leíste. Vuelve
#>   a leerlo con `fhir_leer()`, aplica tus cambios y envíalo de nuevo.
#> Caused by error:
#> ! El servidor respondió 412 Precondition Failed.
#> ✖ PUT http://localhost:8099/fhir/Patient/a1
fhir_historial(con, "Patient/a1", progreso = FALSE)[, c("version", "metodo", "borrado")]
#>   version metodo borrado
#> 1 2       PUT    FALSE
#> 2 1       PUT    FALSE
```

La siguiente sección explica cómo se pagina, y
[más abajo](#autenticación-y-exportación-masiva) están los servidores protegidos.

#### Cómo funciona la consulta, con un servidor público

El siguiente ejemplo usa un servidor público de pruebas y requiere conexión:

```r
con <- fhir_conectar("https://hapi.fhir.org/baseR4")

pacientes <- fhir_buscar(
  con, "Patient", `_count` = 20, max_paginas = 2, progreso = FALSE
)

vista_pacientes <- vista_crear(
  "Patient", c(sexo = "gender", nacimiento = "birthDate")
)
vista_ejecutar(pacientes, vista_pacientes)
```

La búsqueda sigue los enlaces `next` del servidor. `_count` solicita el tamaño
de página; `max_paginas` limita las páginas descargadas. La disponibilidad y
los resultados de los servidores públicos pueden variar.

```mermaid
sequenceDiagram
    autonumber
    participant R as Sesión R
    participant C as Cliente httr2
    participant S as Servidor FHIR
    R->>C: fhir_buscar(con, tipo, parámetros)
    C->>S: GET con parámetros de búsqueda
    S-->>C: Bundle con entry, total y link next
    loop Mientras haya next y no se alcance max_paginas
        C->>S: GET a la URL de next
        S-->>C: Siguiente Bundle
    end
    C-->>R: fhir_recursos con recursos y JSON de origen
    R->>R: vista_ejecutar(recursos, vista)
    Note over C,S: Un enlace next repetido detiene la paginación con aviso
```

La paginación sigue el enlace entregado por el servidor; no calcula números de
página. Las cabeceras de la conexión y su token se restringen a su base FHIR.
Los archivos de Bulk Data tienen su propia política de origen y autorización.

Usa `fhir_capacidades(con)` para consultar los recursos y operaciones que
admite el servidor, `fhir_leer()` para leer un recurso concreto y
`fhir_everything()` para solicitar `$everything`. En RStudio, el panel
**Connections** permite explorar recursos y los addins ejecutan peticiones
FHIR o vistas desde el editor.

## Guía por tema

### Arquitectura y secuencia de procesamiento

La extracción se distribuye en cuatro capas. El cliente obtiene
recursos; la definición declara la extracción; los motores generan filas; el
consumidor decide cómo guardar, resumir o consultar el resultado.
La [construcción desde SQL](#de-sql-a-fhir-reglas-y-casos) tiene un mapeo y controles propios.

```mermaid
flowchart TB
    subgraph EN["1. Entrada"]
        REST["Servidor FHIR R4"]
        FILE["JSON, Bundle, NDJSON o gzip"]
        PAR["Parquet"]
    end
    subgraph AC["2. Acceso y definición"]
        HTTP["httr2: REST, SMART y Bulk Data"]
        RES["fhir_recursos(): listas y JSON de origen"]
        VIEW["ViewDefinition: resource, where, select y constant"]
        VALID["vista_validar(): estructura y expresiones"]
    end
    subgraph EX["3. Ejecución"]
        V8["vista_ejecutar(): fhirpath.js en V8"]
        LOT["vista_ejecutar_lotes(): lectura incremental y V8"]
        SQL["vista_ejecutar_duckdb(): traducción SQL experimental"]
    end
    subgraph OUT["4. Consumo"]
        DF["data.frame completo"]
        CB["procesar(tabla, bloque)"]
        DB["Tabla DuckDB o consulta diferida"]
        DBI["Tablas DBI en una transacción"]
    end
    REST --> HTTP --> RES
    FILE --> RES --> V8 --> DF
    FILE -->|"Solo NDJSON y gzip"| LOT --> CB
    HTTP -->|"Archivos exportados"| LOT
    HTTP -->|"Archivos exportados"| SQL
    FILE -->|"NDJSON"| SQL
    PAR --> SQL
    VIEW --> VALID
    VALID --> V8
    VALID --> LOT
    VALID --> SQL
    SQL --> DF
    SQL --> DB
    V8 -->|"vista_duckdb"| DBI
```

Para construir un análisis reproducible, sigue esta secuencia:

1. **Identifica la entrada:** servidor, archivos y versión FHIR esperada.
2. **Define la vista:** recurso, filtros, columnas, tipos y expansión de listas.
3. **Contrasta una muestra:** revisa las filas frente al JSON original con V8.
4. **Elige la ejecución:** tabla en memoria, bloques o SQL sobre archivos.
5. **Controla la persistencia:** transacción o destino temporal según el consumidor.
6. **Reconcilia resultados:** eventos incluidos y excluidos, referencias y agregados.
7. **Conserva evidencia:** vista JSON, identidad de la entrada, versiones y controles.

La evaluación por lotes de `vista_ejecutar()` agrupa llamadas a V8 para los
recursos ya cargados. La lectura por bloques de `vista_ejecutar_lotes()` divide
además el archivo de entrada; son dos niveles diferentes de procesamiento.

### Semántica de una vista

Un `ViewDefinition` describe una transformación declarativa. No es una consulta
SQL escrita por el usuario: sus rutas se expresan en FHIRPath y el motor las
aplica sobre recursos del tipo indicado en `resource`.

| Elemento | Responsabilidad | Efecto sobre las filas |
|---|---|---|
| `resource` | Elegir el tipo FHIR de entrada | Los otros tipos no participan |
| `where` | Evaluar condiciones booleanas sobre el recurso | Descarta recursos que no cumplen |
| `column` | Evaluar una ruta y asignarle nombre y tipo | Añade columnas al contexto actual |
| `forEach` | Recorrer una colección | Genera una fila por elemento; cero si está vacía |
| `forEachOrNull` | Recorrer conservando el contexto sin elementos | Mantiene una fila con valores ausentes |
| `select` | Componer extracciones anidadas | Las partes se combinan dentro del mismo origen |
| `unionAll` | Concatenar ramas con columnas compatibles | Conserva las filas de las ramas, incluidos duplicados |
| `constant` | Declarar parámetros usados por las expresiones | Permite ajustar filtros sin reescribir rutas |
| `repeat` | Recorrer estructuras anidadas por las rutas declaradas | Expande descendientes para extraer filas de estructuras recursivas |
| `collection: true` | Conservar varios valores en una columna | Produce una columna de listas |

```mermaid
flowchart TD
    A["Recursos del tipo declarado"] --> B["Evaluar where"]
    B --> C["Recorrer select"]
    C --> D["column: evaluar rutas"]
    C --> E["forEach: expandir colección"]
    C --> F["unionAll: ejecutar ramas"]
    E --> G["Evaluar columnas en el elemento hijo"]
    D --> H["Combinar filas por recurso de origen"]
    G --> H
    F --> H
    H --> I["Aplicar tipos y construir data.frame"]
```

Una columna escalar que devuelve varios valores produce un error: declara
`collection: true` para conservarlos o usa una expresión que devuelva uno.
Dos colecciones expandidas en partes hermanas pueden multiplicar las filas de
un mismo recurso. Por eso deben verificarse tanto la cardinalidad como las
claves antes de contar eventos o unir tablas. `%rowIndex` identifica el índice
del elemento en su contexto de expansión; no sustituye la clave del recurso.

#### Una vista con varios niveles

`vista_crear()` cubre las vistas de un nivel. Para combinar partes, escribe el
`ViewDefinition` como lista de R o como JSON y léelo con `vista_leer()`. Este
ejemplo usa una constante, un filtro y una lista que se abre en filas:

```r
vista_niveles <- vista_leer(list(
  resource = "Condition",
  constant = list(list(name = "cie", valueString = "http://hl7.org/fhir/sid/icd-10")),
  where = list(list(path = "clinicalStatus.exists()")),
  select = list(
    list(column = list(list(name = "id", path = "getResourceKey()", type = "id"))),
    list(forEach = "code.coding.where(system = %cie)",
         column = list(list(name = "codigo", path = "code", type = "code")))
  )
))
vista_ejecutar(system.file("extdata", "caso_clinico.ndjson", package = "fhirviews"),
               vista_niveles)
#>                 id codigo
#> 1  condition-intox  A05.9
#> 2 condition-cancer  C50.4
```

### Elegir cómo procesar los datos

| Situación | Función | Dónde queda el resultado |
|---|---|---|
| Los recursos y la tabla caben en memoria | `vista_ejecutar()` | Un `data.frame` completo |
| Quieres leer NDJSON o gzip por bloques con FHIRPath en V8 | `vista_ejecutar_lotes()` | En la función `procesar(tabla, bloque)` que tú defines |
| Tienes NDJSON o Parquet y una vista compatible con el traductor SQL | `vista_ejecutar_duckdb()` | En R, una tabla de DuckDB o una consulta diferida |
| Quieres consultar juntas varias vistas evaluadas con V8 | `vista_duckdb()` | Tablas en una conexión DBI |

El procesamiento por bloques limita la entrada que se lee en cada paso. La
memoria total depende también de las filas generadas por la vista y de lo que
conserve tu función. En DuckDB, usa `tabla` o `diferido = TRUE` para evitar traer
toda la salida a R.

### Procesar archivos por bloques

Este ejemplo completo recorre el archivo incluido y muestra un resumen por
bloque. La función de procesamiento puede escribir cada tabla en una base de
datos o generar agregados:

```r
archivo <- system.file("extdata", "caso_clinico.ndjson", package = "fhirviews")
vista <- vista_crear("Observation", c(medida = "code.text"))

totales <- vista_ejecutar_lotes(
  archivo, vista,
  procesar = function(tabla, bloque) {
    cat("Bloque", bloque, ":", nrow(tabla), "filas\n")
  },
  tamano_lote = 20
)
#> Bloque 1 : 8 filas
#> Bloque 2 : 2 filas
#> Bloque 3 : 2 filas
totales
#> $bloques
#> [1] 3
#>
#> $recursos
#> [1] 60
#>
#> $filas
#> [1] 12
```

Para una exportación propia, sustituye `archivo` por sus rutas NDJSON o
`.ndjson.gz`. El retorno contiene `bloques`, `recursos` y `filas`; los resultados
de la función `procesar()` se descartan.

#### Contrato estricto antes de escribir

Activa `estricto = TRUE` y declara `type` en **todas** las columnas. El contrato
se comprueba desde el inicio y debe coincidir entre las ramas de `unionAll`:

```r
vista <- vista_leer(list(
  resource = "Observation",
  where = list(list(path = "value.ofType(Quantity).exists()")),
  select = list(list(column = list(
    list(name = "id", path = "getResourceKey()", type = "id"),
    list(name = "valor", path = "value.ofType(Quantity).value", type = "decimal")
  )))
))

vista_ejecutar_lotes(
  archivo, vista,
  procesar = function(tabla, bloque) {
    cat("Bloque validado:", bloque, "Filas:", nrow(tabla), "\n")
  },
  tamano_lote = 20, estricto = TRUE
)
#> Bloque validado: 1 Filas: 3
#> Bloque validado: 2 Filas: 1
#> Bloque validado: 3 Filas: 1
```

Cada valor se valida **antes** de entregar el bloque. No se convierten textos
numéricos en números ni números en texto. Los enteros deben ser finitos,
integrales y representables en R; se respetan los rangos de `positiveInt` y
`unsignedInt`. Se rechazan números no finitos en la entrada y en los
resultados antes de que la serialización pueda convertirlos en ausentes.
Los decimales deben ser finitos. Los ausentes producen `NA`
tipados; los elementos de colecciones también se comprueban. Los tipos de
texto no validan aquí el formato de fechas, URI ni códigos clínicos.

Un error de clase `fhirviews_error_lotes` informa `bloque`, `fase`,
`indice_archivo`, `completados` y, cuando corresponde, `columna`,
`tipo_esperado` y `motivo`. La fase distingue `esquema`, `lectura`, `evaluacion`
y `procesar`. Los mensajes omiten los valores y el error original del destino.
El bloque 0 corresponde a una definición incompatible detectada antes de leer.

Con `estricto = FALSE`, el comportamiento sigue siendo el habitual: los tipos
pueden inferirse por bloque y las conversiones incompatibles pueden generar
avisos y conservar los valores sin convertir.

```mermaid
sequenceDiagram
    autonumber
    participant L as Lector NDJSON
    participant V as Motor V8
    participant T as Contrato estricto
    participant P as procesar
    L->>T: Comprobar type y collection antes de leer
    loop Por cada bloque de líneas
        L->>L: Parsear recursos y comprobar números finitos
        L->>V: Evaluar filtros y columnas
        V->>T: Validar valores antes de convertir
        alt Bloque compatible
            T-->>V: Columnas con tipos declarados
            V-->>L: Tabla y liberación de nodos
            L->>P: Entregar tabla y número de bloque
            P-->>L: Retornar sin error
            L->>L: Actualizar contadores completados
        else Valor o cardinalidad incompatible
            T-->>L: Error estructurado
            Note over L,P: El bloque rechazado no se entrega al consumidor
        end
    end
```

El error termina la ejecución. La validación previa protege la entrega del
bloque; la atomicidad de lo que escriba `procesar()` depende del destino y de
la transacción configurada por el consumidor.

#### Recuperación y escrituras parciales

`vista_ejecutar_lotes()` detiene la carga al fallar y no reintenta escrituras.
El bloque que falla en `procesar()` puede haber escrito parcialmente. Los
contadores `completados` indican llamadas que retornaron sin error; no son una
confirmación de persistencia ni un checkpoint seguro para saltarse bloques.

El ejemplo siguiente usa datos ficticios y una base DuckDB temporal. Ejecuta
una carga dentro de una transacción, provoca un fallo después de escribir,
comprueba el rollback y repite la carga completa dos veces:

```r
# Requiere DBI y duckdb; no necesita servidor ni extensión JSON de DuckDB
source(system.file("examples", "lotes-transaccion.R", package = "fhirviews"))
#> Rollback verificado; dos cargas completas conservaron 5 filas sin acumular duplicados.
```

La estrategia reemplaza el resultado completo dentro de la misma transacción;
no acumula otra copia al reintentar. No deduplica eventos ya presentes en la
entrada. Para usar otra base, verifica su soporte y límites de transacciones.
Para archivos o destinos sin rollback, escribe en una carpeta temporal nueva y
publica el conjunto solo después de validar la carga completa. Conserva la
entrada, su orden, la vista y el tamaño de bloque; no reanudes mediante un
`append` ciego sobre una salida parcial.

```mermaid
sequenceDiagram
    autonumber
    participant R as Carga en R
    participant B as Base de datos
    R->>B: BEGIN y reemplazo del resultado dentro de la transacción
    loop Bloques validados
        R->>B: Insertar filas
    end
    alt Toda la carga termina correctamente
        R->>B: COMMIT
        B-->>R: Nuevo resultado persistido
    else Falla la lectura, evaluación o escritura
        R->>B: ROLLBACK
        B-->>R: Resultado anterior conservado
        R->>R: Corregir la causa y repetir toda la carga
    end
```

### Autenticación y exportación masiva

Para SMART Backend Services, registra previamente el cliente y su clave pública
en el servidor de autorización. La clave privada debe ser RSA de al menos
2048 bits o EC P-384.

```r
# Sustituye la URL, el identificador y la clave por los de tu entorno
con <- fhir_conectar(
  "https://fhir.hospital.ejemplo/r4",
  autenticacion = fhir_auth_backend(
    "tablero-vigilancia", "~/.claves/privada.pem",
    alcances = "system/*.rs", kid = "clave-2026"
  )
)

# Iniciar el trabajo y conservar su referencia antes de descargar
exp <- fhir_exportar(
  con, "paciente", tipos = c("Patient", "Condition"),
  carpeta = "exportacion", esperar = FALSE
)
exp <- fhir_exportar_estado(exp, esperar = TRUE)
```

El cliente obtiene y renueva el token. La exportación respeta `Retry-After` y
verifica el NDJSON recibido antes de registrar cada archivo como completo:
contenido JSON, tipo de recurso y conteo cuando el manifiesto lo incluye.
También admite archivos gzip.

Si una descarga se interrumpe, vuelve a ejecutar
`exp <- fhir_exportar_estado(exp, esperar = TRUE)` conservando el objeto y la
carpeta. Los archivos completos del mismo trabajo se reutilizan si su checksum
coincide; los ausentes o alterados se descargan de nuevo. Cada archivo
incompleto se reinicia desde el comienzo. La recuperación depende de que el
servidor conserve el trabajo y sus URL de descarga.

```mermaid
sequenceDiagram
    autonumber
    participant R as Sesión R
    participant A as Servidor de autorización
    participant F as Servidor FHIR
    participant D as Archivos locales
    R->>A: Solicitar token con credenciales SMART
    A-->>R: access_token y caducidad
    R->>F: GET Patient/$export con Prefer respond-async
    F-->>R: 202 y Content-Location
    loop Hasta finalizar o alcanzar max_espera
        R->>F: Consultar Content-Location
        F-->>R: 202 con Retry-After o 200 con manifiesto
    end
    loop Por cada archivo del manifiesto listo
        R->>D: Comprobar identidad del trabajo y checksum
        alt Archivo completo reutilizable
            D-->>R: Usar archivo local
        else Archivo ausente o alterado
            R->>F: Descargar URL de salida según autorización
            F-->>R: NDJSON o gzip
            R->>R: Validar JSON, tipo y conteo declarado
            R->>D: Publicar archivo completo y registro de checksum
        end
    end
    Note over R,D: Una descarga fallida conserva los archivos anteriores completos
```

El manifiesto es el contrato de la descarga, no una garantía de calidad clínica.
La validación de contenido y el checksum verifican aspectos distintos: el primero
comprueba el NDJSON esperado; el segundo permite detectar cambios en el archivo
local entre reintentos. La recuperación es por archivo completo, sin reanudar
bytes parciales ni asegurar que las URL del servidor sigan vigentes.

También están disponibles *client credentials* con secreto e inicio de sesión
interactivo con PKCE. Consulta la
[guía de autenticación y Bulk Data](https://f-slg.github.io/fhirviews/articles/servers-and-volume.html).

### Distinguir pacientes con el mismo identificador en dos servidores

Dos servidores pueden tener un paciente con la referencia `Patient/p`.
En este ejemplo de desarrollo, el archivo proviene del servidor A. La
primera referencia es relativa a A. La segunda pertenece a B, así que el
resultado incluye un `NA` y un aviso. El ejemplo funciona sin conexión.

```r
library(fhirviews)
stopifnot("fhir_recursos_estrictos" %in% getNamespaceExports("fhirviews"),
          "servidor" %in% names(formals(vista_ejecutar)))
x <- fhir_recursos_estrictos(c(
  '{"resourceType":"Observation","subject":{"reference":"Patient/p"}}',
  '{"resourceType":"Observation","subject":{"reference":"https://b.example/fhir/Patient/p"}}'
))
v <- vista_crear("Observation", c(paciente = "subject.getReferenceKey(Patient)"))
resultado <- vista_ejecutar(x, v, servidor = "https://a.example/fhir")
#> Warning: Quedaron sin clave las referencias a 1 recurso de otros servidores:
#> <https://b.example/fhir>.
#> ℹ La dirección completa está en reference.
stopifnot(identical(resultado$paciente, c("p", NA_character_)))
```

Procesa cada origen por separado. Usa alias solo para un mismo servidor.
Si omites `servidor`, un aviso sobre varias direcciones absolutas no permite
determinar el origen de una referencia relativa. Para NDJSON,
`vista_ejecutar_lotes(estricto = TRUE)` comprueba cada lote antes de
llamar a `procesar`. Un error posterior no revierte los lotes ya procesados.

### Trabajar con DuckDB

El motor SQL **experimental** traduce un `ViewDefinition` a una consulta de
DuckDB. Es útil cuando la entrada es grande y la vista puede expresarse en el
subconjunto FHIRPath que admite el traductor:

```r
archivo <- system.file("extdata", "caso_clinico.ndjson", package = "fhirviews")
vista <- vista_crear("Patient", c(sexo = "gender"))

pacientes_sql <- vista_ejecutar_duckdb(archivo, vista)
vista_sql(vista)  # inspeccionar la consulta generada
#> SELECT f."id" AS "id", f."sexo" AS "sexo"
#> FROM (
#>   SELECT unnest([{'id': json_extract_string(r, '$.id'), 'sexo': json_extract_string(list_extract(list_transform([flatten(list_transform([json_extract(r, '$."gender"')], lambda z1: CASE WHEN z1 IS NULL OR CAST(z1 AS VARCHAR) = 'null' THEN []::JSON[] WHEN starts_with(CAST(z1 AS VARCHAR), '[') THEN list_filter(CAST(z1 AS JSON[]), lambda z2: z2 IS NOT NULL AND CAST(z2 AS VARCHAR) <> 'null') ELSE [z1] END))], lambda z3: CASE WHEN len(z3) > 1 THEN error('La columna sexo devolvió varios valores para una fila; usa collection: true o first()') ELSE z3[1] END), 1), '$')}]) AS f
#>   FROM (SELECT json AS r FROM "recursos")
#>   WHERE json_extract_string(r, '$.resourceType') = 'Patient'
#> )
```

Prueba primero la vista con `vista_ejecutar()` sobre una muestra representativa.
Las expresiones que el traductor no admite producen un error. Para NDJSON o
Parquet propios, usa sus rutas en lugar de `archivo`.

El motor SQL necesita la extensión `json` de DuckDB y puede descargarla una
vez por sesión de R. Para trabajar sin internet, usa una caché de confianza
que ya contenga `json` para tu versión y plataforma de DuckDB. Antes de abrir
la conexión, indica la carpeta que contiene los subdirectorios de versión
y plataforma.

```r
options(fhirviews.duckdb_extensions = "~/.duckdb/extensions")
pacientes_sql <- vista_ejecutar_duckdb(archivo, vista)
```

Con esa opción, fhirviews omite `INSTALL json` y desactiva la instalación
automática de extensiones en las conexiones que abre. Si pasas `con_db`,
esa conexión conserva su configuración y debe admitir `LOAD json`. También
puedes usar el nombre `fhirviews.extensiones_duckdb`. El nombre en inglés
tiene prioridad. Para volver al comportamiento habitual, asigna `NULL` a la
opción que usaste y abre una conexión nueva. Los ejemplos SQL de las
viñetas se habilitan con `FHIRVIEWS_VINETAS_DUCKDB=true`.

En Linux, si `duckdb` se compiló con `libc++`, no permite cargar extensiones y
`vista_ejecutar_duckdb()` se detiene con un error que lo explica. En ese caso
usa `vista_ejecutar()`, que trabaja con V8 y no necesita la extensión.

#### Versiones de DuckDB

El mínimo es **duckdb 1.5.5**, la versión más antigua verificada de una
línea con soporte (la 1.5 lo tiene hasta marzo de 2027; la 1.4 terminó el
17 de noviembre de 2026). La CI la prueba junto con la versión vigente de
CRAN, **2.0**, que además se verifica en Windows, macOS y Linux. El workflow
`DuckDB versiones` falla si alguna prueba del motor se omite.

Antes se declaraba 1.3.0, pero DuckDB 1.3 no tiene `trunc(DECIMAL, n)`, que
el traductor usa para `lowBoundary()` y `highBoundary()`, y el cliente R
1.4.0 falla al agregar filas con columnas de lista en `vista_duckdb()`.

| Aspecto | Qué cambia con DuckDB 2.0 |
|---|---|
| Consultas generadas | Sin cambios: el traductor usa `lambda x: ...`, la sintaxis que 2.0 exige por defecto y que 2.1 dejará como única. |
| Archivos `.duckdb` | Una base **creada** con DuckDB 2.0 no se abre con versiones anteriores. Si `vista_duckdb()` o `tabla =` escriben en un archivo que también leen equipos con DuckDB 1.x, usa la misma versión en todos o comparte los resultados en Parquet. Las bases creadas con 1.x siguen abriéndose en 2.0. |
| NDJSON y Parquet | Los archivos de entrada no cambian: cualquier versión los lee. |
| Producción | DuckDB recomienda esperar la primera versión de corrección (2.0.1) y probar antes en un entorno paralelo cuando el proceso sea crítico. La línea 1.5 sigue soportada mientras tanto. |

Para guardar varias vistas evaluadas con el motor V8 y consultarlas con SQL,
usa `vista_duckdb()`. Esta función escribe las tablas en una transacción; no
utiliza el traductor experimental.

#### Selección del resultado SQL

| Opción | Ejecución y resultado | Uso habitual |
|---|---|---|
| Predeterminada | Ejecuta SQL y recoge el resultado en un `data.frame` | Tablas finales que caben en R |
| `tabla = "nombre"` | Materializa el resultado en DuckDB y devuelve la conexión | Consultas posteriores sin transportar toda la tabla |
| `diferido = TRUE` | Devuelve una consulta de dbplyr ligada a la conexión | Filtrar o agregar antes de `collect()` |

```mermaid
flowchart TD
    A["ViewDefinition validado"] --> B["Traductor FHIRPath a SQL"]
    B --> C{"¿Expresiones admitidas?"}
    C -->|"No"| X["Error: revisar la vista o elegir V8"]
    C -->|"Sí"| D["Consulta DuckDB sobre NDJSON o Parquet"]
    D --> E["data.frame en R"]
    D --> F["Tabla materializada en DuckDB"]
    D --> G["Consulta diferida de dbplyr"]
    G --> H["Filtrar, agrupar y collect"]
```

`tabla` y `diferido = TRUE` son opciones mutuamente excluyentes.
No hay cambio automático a V8 cuando falla la traducción. Una consulta diferida
puede volver a leer los archivos al ejecutarse, por lo que sus entradas deben
permanecer disponibles. Cierra las conexiones creadas cuando termines; los
resultados diferidos dependen de que su conexión siga abierta.

### De SQL a FHIR: reglas y casos

`fhir_desde_sql()` ejecuta una consulta mediante una conexión **DBI**, lee
sus filas y construye recursos con un `fhir_mapa()`. `fhir_desde_tabla()`
aplica el mismo mapeo a un `data.frame`. Admite
**Patient, Observation, Encounter, Condition, Immunization, Specimen y DiagnosticReport de FHIR R4 4.0.1**.

```mermaid
flowchart LR
    DB["Consulta SQL DBI / data.frame"] --> M["fhir_mapa: columnas, constantes y referencias"]
    M --> CHECK["Construir y comprobar estructura R4"]
    CHECK --> R["Patient, Observation, Encounter, Condition,<br/>Immunization, Specimen y DiagnosticReport"]
    R --> J["JSON / NDJSON"]
    R --> V["ViewDefinition → tabla"]
    R --> C["Validación de perfiles con fhir_validar"]
```

SQL on FHIR define una **proyección** de recursos a tablas. El camino de
regreso necesita un mapeo propio: `where()`, `first()`, `join()`, agregaciones
o columnas omitidas pueden perder información. Un `ViewDefinition` no se
invierte automáticamente y no se promete reconstruir el recurso original.

**Desde 0.5.1** se construyen los siete tipos de esa lista. **La 0.6.0.9000**
construye 143. La tabla `fhir_mapa_recursos()` dice cuáles tienen un ejemplo SQL
validado en un servidor (`verificado`, 19 tipos) y cuáles se comprobaron con
ejemplos oficiales de HL7 cuando había uno utilizable (`general`, 124 tipos). No se
admiten `Bundle`, `Parameters` ni `Binary`.

```r
subset(fhir_mapa_recursos(), nivel == "verificado")$recurso
#>  [1] "AllergyIntolerance"       "Condition"                "DiagnosticReport"
#>  [4] "Encounter"                "Immunization"             "Location"
#>  [7] "Medication"               "MedicationAdministration" "MedicationDispense"
#> [10] "MedicationRequest"        "MedicationStatement"      "Observation"
#> [13] "Organization"             "Patient"                  "Practitioner"
#> [16] "PractitionerRole"         "Procedure"                "ServiceRequest"
#> [19] "Specimen"
```

#### Ejemplo completo con una base SQL

Este ejemplo usa SQLite en memoria y datos ficticios. Instala `DBI` y
`RSQLite` si los necesitas. Con DuckDB, PostgreSQL o SQL Server, cambia la
conexión por la de su controlador DBI y adapta la sintaxis de la consulta.

```r
library(fhirviews)
con_db <- DBI::dbConnect(RSQLite::SQLite(), ":memory:")

DBI::dbWriteTable(con_db, "pacientes", data.frame(
  paciente_id = c("p1", "p2"), sexo = c("female", "male"),
  nacimiento = c("1985-03-12", "2001-11-30"),
  apellido = c("Paredes", "Salazar"), nombre = c("Ana", "Jorge")
))
DBI::dbWriteTable(con_db, "resultados", data.frame(
  resultado_id = c("o1", "o2"), paciente_id = c("p1", "p2"),
  valor = c("98.00", "131.0"), unidad = c("mg/dL", "mg/dL")
))

mapa_pacientes <- fhir_mapa("Patient", c(
  id = "paciente_id", gender = "sexo", birthDate = "nacimiento",
  "name[0].family" = "apellido", "name[0].given[0]" = "nombre"
))
pacientes <- fhir_desde_sql(con_db,
  "SELECT * FROM pacientes ORDER BY paciente_id", mapa_pacientes)

mapa_resultados <- fhir_mapa("Observation", c(
  id = "resultado_id", "subject.reference" = "paciente_id",
  "valueQuantity.value" = "valor", "valueQuantity.unit" = "unidad"
), constantes = list(
  status = "final", "code.text" = "Glucosa"
), referencias = c("subject.reference" = "Patient"))
observaciones <- fhir_desde_sql(con_db,
  "SELECT * FROM resultados ORDER BY resultado_id", mapa_resultados)

observaciones[[1]]$subject$reference
#> [1] "Patient/p1"
vista_fhirpath(observaciones, "value.ofType(Quantity).value")
#> [1]  98 131

salida <- tempfile(fileext = ".ndjson")
fhir_escribir(c(pacientes, observaciones), salida)
fhir_escribir(observaciones, tempfile(fileext = ".json"), formato = "json")

# Comprobar los campos extraídos de los recursos construidos
vista <- vista_crear("Observation", c(
  paciente = "subject.getReferenceKey(Patient)",
  valor = "value.ofType(Quantity).value"
))
vista_ejecutar(salida, vista)
#>   id paciente valor
#> 1 o1       p1    98
#> 2 o2       p2   131

# Parámetros enlazados por el controlador, sin interpolar valores
uno <- fhir_desde_sql(con_db,
  "SELECT * FROM pacientes WHERE paciente_id = ?", mapa_pacientes,
  parametros = list("p1"))
DBI::dbDisconnect(con_db)
```

Los nombres de las funciones y argumentos permanecen en español. El marcador
de parámetro depende del controlador: `?` en SQLite/DuckDB; por ejemplo, `$1`
en RPostgres. Las uniones, filtros y traducciones de códigos se definen en la
consulta o antes de construir los recursos. `status = "final"` y el nombre de
la medición son decisiones explícitas del ejemplo, no valores predeterminados.
En una implementación real declara los sistemas, códigos y unidades que
correspondan a tus datos y perfiles.

#### Reglas del mapeo

| Elemento | Comportamiento |
|---|---|
| `campos` | Los nombres son destinos JSON FHIR y los valores son columnas de origen. |
| `constantes` | Lista con destinos y valores fijos. No puede repetir un destino de `campos`. |
| `referencias` | Destino `.reference` → tipo FHIR; una clave `p1` produce `Patient/p1`. Recibe claves, no URLs ni referencias ya prefijadas. |
| `name[0].family` | Índices desde cero; los campos repetidos deben indicar un índice. |
| `name[0].given[]` | Colección de primitivos desde una columna de listas. |
| `result[].reference` | Colección de referencias desde una columna de listas. Mantiene orden y duplicados y omite ausentes; admite `referencias = c("result[].reference" = "Observation")`. No puede compartir otros campos ni índices del mismo arreglo. |
| Campos de elección | Se usa el nombre JSON concreto: `valueQuantity.value`, `deceasedBoolean`, etc. No se evalúan expresiones FHIRPath. |
| `NA`, `NULL`, `""`, colecciones vacías | Se omiten; los objetos y posiciones sin contenido se compactan. Los índices identifican posiciones de construcción, no huecos que se guardan como `null`. |
| `id` | Debe estar mapeado, ser válido y único en el resultado. Los enteros seguros se convierten a texto. |
| Booleanos y enteros | Se exigen valores lógicos o enteros dentro del rango FHIR; no se convierte `"false"` en booleano ni se trunca `1.7`. |
| `code`, `uri`, `url`, `canonical` | Un código permite solo espacios simples internos; las URI no permiten separadores, incluidos tabulaciones y espacios Unicode. El constructor rechaza el valor sin recortarlo ni modificarlo. |
| Fechas | Se aceptan fechas FHIR parciales válidas y `Date`. `Date` conserva precisión de fecha en destinos `date` y `dateTime`; los instantes requieren hora. Las fechas con hora requieren zona; `POSIXct`/`POSIXlt` se convierten a UTC. |
| Errores | Clase `fhirviews_error_mapeo`, con `fila` y `campo` cuando se conocen. |

Para varios nombres por paciente, prepara una fila por paciente y columnas de
listas, por ejemplo:

```r
datos <- data.frame(id = "p1")
datos$nombres <- list(c("Ana", "Lucía"))
mapa <- fhir_mapa("Patient", c(id = "id", "name[0].given[]" = "nombres"))
fhir_desde_tabla(datos, mapa)
#> <fhir_recursos> 1 recurso
#>   Patient: 1
```

Las filas con el mismo `id` se rechazan; no se agrupan ni sobrescriben
silenciosamente. Una consulta con varias filas por paciente debe agruparse
antes. Una consulta sin filas produce cero recursos.

#### Decimales, validación y salida

Una columna decimal acepta números o **literales numéricos como texto**.
`"1.00"` se escribe como el número JSON `1.00`, sin comillas. Si el controlador
convierte un `DECIMAL(p,s)` a `double`, ya se han perdido sus ceros finales:
extráelo como texto con el `CAST` apropiado de tu motor. Para BIGINT y claves
fuera del rango de enteros seguros, usa también texto. Se rechazan `NaN`,
infinitos numéricos y conversiones incompatibles.

`fhir_escribir()` conserva los literales de la fuente JSON y reemplaza el
archivo indicado: NDJSON contiene un recurso por línea; `formato = "json"`
contiene un arreglo, no un Bundle de transacción. Modificar las listas de
recursos descarta la fuente original; a partir de números de R no es posible
recuperar la escala perdida. La conversión no envía recursos al servidor.

Al volver a leer recursos de un servidor, utiliza el modo que conserva la
fuente. La lectura habitual devuelve una lista de R y no retiene la escala:

```r
# con_fhir es una conexión creada con fhir_conectar()
originales <- fhir_leer(con_fhir, "Observation", "o1", como_recursos = TRUE)
vista_fhirpath(originales, "value.ofType(Quantity).value.lowBoundary()")
#> [1] 97.995
fhir_escribir(originales, tempfile(fileext = ".ndjson"))
```

`como_recursos = TRUE` devuelve una colección `fhir_recursos`; por defecto,
`fhir_leer()` mantiene la lista habitual para conservar compatibilidad. No
se puede recuperar `72.00` desde una lista que ya lo convirtió en `72`.

Las comprobaciones locales cubren rutas, tipos, cardinalidades, obligatorios
del modelo base, elecciones incompatibles, destinos de referencias y los
bindings **required** que pueden enumerarse completamente con el paquete R4.
Incluyen `Patient.gender`, `Observation.status`, `Encounter.status`, `Immunization.status` y los
estados clínico y de verificación de `Condition`, además de códigos anidados
como `HumanName.use`. Para `Coding` y `CodeableConcept` se exige un par
`system`/`code` del ValueSet; se permiten traducciones adicionales si hay al
menos uno válido. Un `CodeableConcept` requerido necesita codificación:
`text` no la sustituye. Los bindings extensibles, preferidos y de ejemplo
conservan su flexibilidad; por ejemplo, `Encounter.class` es extensible.

El generador registra versión y SHA256 de la fuente y conserva los bindings
y los destinos de `Reference`. Los conjuntos con filtros, imports o fuentes
externas se remiten al servidor de terminología; no se usa una lista parcial
como si fuera completa. Las referencias comprueban el destino declarado en
`referencias`, el tipo identificable en literales `Tipo/id` o URLs y la
coherencia con `Reference.type`. Los identificadores externos y las referencias
URN requieren comprobaciones de existencia y resolución en el servidor.

**Estas comprobaciones no son validación completa de FHIR**: los perfiles,
invariantes y terminologías se comprueban con `fhir_validar(con, recurso,
perfil = "URL-canónica")` sobre los recursos y el servidor elegidos.

`fhir_desde_sql()` recoge toda la consulta en memoria y conserva la conexión
abierta; ciérrala cuando termines. `fhir_desde_sql_lotes()` trabaja por bloques.
No hay todavía agrupación automática de filas ni traducción de `StructureMap`. El ejemplo
ejecutable se instala en `system.file("examples", "sql-a-fhir.R", package =
"fhirviews")`.

#### Preparar, revisar y subir

```r
# Qué se puede llenar y con qué códigos
fhir_mapa_campos("Observation", obligatorios = TRUE)
#>    campo            tipo min max obligatorio eleccion referencias
#> 1     id              id   0   1        TRUE     <NA>        <NA>
#> 2 status            code   1   1        TRUE     <NA>        <NA>
#> 3   code CodeableConcept   1   1        TRUE     <NA>        <NA>
#>                                                valueset  binding
#> 1                                                  <NA>     <NA>
#> 2 http://hl7.org/fhir/ValueSet/observation-status|4.0.1 required
#> 3        http://hl7.org/fhir/ValueSet/observation-codes  example
fhir_mapa_codigos("Observation", "status")
#>             codigo                                sistema
#> 1       registered http://hl7.org/fhir/observation-status
#> 2      preliminary http://hl7.org/fhir/observation-status
#> 3            final http://hl7.org/fhir/observation-status
#> 4          amended http://hl7.org/fhir/observation-status
#> 5        corrected http://hl7.org/fhir/observation-status
#> 6        cancelled http://hl7.org/fhir/observation-status
#> 7 entered-in-error http://hl7.org/fhir/observation-status
#> 8          unknown http://hl7.org/fhir/observation-status

# Todas las filas con problemas, sin detenerse en la primera
fhir_mapa_revisar(datos, mapa)
#> [1] fila    id      campo   mensaje
#> <0 rows> (o 0- extensión row.names)

# Una fila por recurso, con la respuesta del servidor
resultado <- fhir_subir(con_fhir, fhir_desde_tabla(datos, mapa))
resultado[!resultado$ok, ]
#> [1] tipo      id        estado    ubicacion ok        mensaje
#> <0 rows> (o 0- extensión row.names)
```

`fhir_desde_sql_lotes()` hace lo mismo por partes, para consultas que no caben en
memoria. Puede escribir un NDJSON o entregar cada bloque a una función:

```r
db <- DBI::dbConnect(RSQLite::SQLite(), ":memory:")
DBI::dbWriteTable(db, "personas", data.frame(pid = sprintf("p%03d", 1:250)))
totales <- fhir_desde_sql_lotes(
  db, "SELECT pid FROM personas ORDER BY pid", fhir_mapa("Patient", c(id = "pid")),
  archivo = tempfile(fileext = ".ndjson"), tamano_lote = 100
)
unlist(totales)
#>  bloques recursos
#>        3      250
DBI::dbDisconnect(db)
```

#### Encuentros y diagnósticos desde SQL

`Encounter` necesita `status` y `class`. `Condition` necesita `subject` en el
snapshot base; sus invariantes y los perfiles pueden exigir otros campos.
El estado clínico y el de verificación usan `CodeableConcept`, por lo que
deben declarar su sistema y código. Los estados proceden de los datos o de
constantes explícitas del mapeo.

```r
me <- fhir_mapa("Encounter", c(
  id = "id", status = "estado", "class.code" = "clase",
  "subject.reference" = "paciente", "period.start" = "inicio"
), constantes = list(
  "class.system" = "http://terminology.hl7.org/CodeSystem/v3-ActCode",
  "subject.type" = "Patient"
), referencias = c("subject.reference" = "Patient"))

mc <- fhir_mapa("Condition", c(
  id = "id", "subject.reference" = "paciente",
  "encounter.reference" = "encuentro",
  "clinicalStatus.coding[0].code" = "estado", "code.text" = "descripcion"
), constantes = list(
  "clinicalStatus.coding[0].system" =
    "http://terminology.hl7.org/CodeSystem/condition-clinical",
  "subject.type" = "Patient", "encounter.type" = "Encounter"
), referencias = c(
  "subject.reference" = "Patient", "encounter.reference" = "Encounter"
))
```

Las columnas `estado` de ambos mapeos representan vocabularios diferentes:
por ejemplo, `finished` para el encuentro y `active` para el diagnóstico.
El ejemplo ejecutable completo crea las tablas ficticias, ejecuta consultas
con parámetros, incluye el estado de verificación, escribe NDJSON y
reconstruye una tabla de diagnósticos enlazados:

```r
source(system.file("examples", "encuentros-diagnosticos.R", package = "fhirviews"))
#>   id paciente encuentro estado
#> 1 c1       p1        e1 active
```

Usa una consulta con una fila por encuentro y otra con una fila por
diagnóstico. Un paciente puede aparecer en varios recursos mediante
referencias; las filas del mismo recurso siguen exigiendo un `id` único.
En un servidor, guarda primero los recursos referenciados o utiliza una
transacción apropiada. Verifica con `fhir_validar()` los perfiles base o
los perfiles canónicos del proyecto antes de utilizar su salida.

#### Inmunizaciones desde SQL

`Immunization` representa un evento de vacunación registrado. El mapeo exige
`id`, único por fila, además de los obligatorios de R4:

| Elemento | Regla de construcción |
|---|---|
| `status` | Código exacto: `completed`, `not-done` o `entered-in-error`. |
| `vaccineCode` | `CodeableConcept` con la vacuna. El binding base es de ejemplo; el perfil del proyecto puede exigir un sistema y catálogo concretos. |
| `patient.reference` | Referencia a `Patient`; `Group` y otros tipos se rechazan. |
| `occurrenceDateTime` o `occurrenceString` | Debe existir exactamente una variante. La primera admite una fecha FHIR válida; la segunda conserva texto cuando la fecha no está expresada como fecha. |
| `encounter.reference` | Opcional; su destino es `Encounter`. |
| `protocolApplied[0].doseNumberPositiveInt` o `doseNumberString` | Si existe una entrada de `protocolApplied`, exige exactamente una variante de número de dosis. El entero debe ser positivo; el texto no se convierte automáticamente a entero. |
| `doseQuantity` | Cantidad de tipo `SimpleQuantity`; se prohíbe `comparator`. El valor decimal puede venir como texto, por ejemplo `"0.50"`, para conservar la escala. |
| `primarySource` | Valor lógico explícito. El mapeador no deduce si una fuente es primaria ni convierte `0`, `1`, `"true"` o `"false"` automáticamente. |

Las `Quantity` generales conservan los comparadores admitidos por su modelo.
La restricción de `SimpleQuantity` se aplica en su contexto, por ejemplo a
`doseQuantity` y a los extremos de un `Range`.

El siguiente mapeo recibe las claves del paciente y del encuentro, las dos
variantes de fecha y las dos de número de dosis en columnas independientes:

```r
mi <- fhir_mapa("Immunization", c(
  id = "id", status = "estado", "patient.reference" = "paciente",
  "encounter.reference" = "encuentro", "encounter.type" = "tipo_encuentro",
  "vaccineCode.coding[0].system" = "sistema_vacuna",
  "vaccineCode.coding[0].code" = "vacuna", "vaccineCode.text" = "descripcion",
  occurrenceDateTime = "fecha", occurrenceString = "fecha_texto",
  "doseQuantity.value" = "dosis", "doseQuantity.unit" = "unidad",
  "doseQuantity.code" = "unidad", "doseQuantity.system" = "sistema_unidad",
  "protocolApplied[0].doseNumberPositiveInt" = "numero",
  "protocolApplied[0].doseNumberString" = "numero_texto",
  "statusReason.text" = "motivo"
), constantes = list("patient.type" = "Patient", primarySource = TRUE),
referencias = c("patient.reference" = "Patient", "encounter.reference" = "Encounter"))

# con_db es la conexión DBI abierta y vacunaciones contiene una fila por evento.
sql <- paste(
  "SELECT *, CASE WHEN NULLIF(encuentro, '') IS NOT NULL THEN 'Encounter' END AS tipo_encuentro",
  "FROM vacunaciones ORDER BY id"
)
vacunas <- fhir_desde_sql(con_db, sql, mi)
```

Aquí `primarySource = TRUE` es una decisión explícita del ejemplo: todas sus
filas representan registros de la fuente primaria. Los estados, motivos,
unidades, fechas y dosis deben proceder de los datos o de constantes que
correspondan a ese origen. El estado `not-done` no rellena ni elimina campos
por su cuenta. Los códigos de vacuna del ejemplo instalado son ficticios y
usan `https://example.org/fhir/CodeSystem/vacunas`.

Para una fecha conocida, llena `fecha` y deja `fecha_texto = NA`. Para una
fecha textual, haz lo contrario. `Date` se conserva como `YYYY-MM-DD` en
`occurrenceDateTime`, sin inventar una hora; `POSIXct` se convierte a UTC.
El mismo criterio de exclusión se aplica a `numero` y `numero_texto`.

Si no hay encuentro, el `CASE` deja también su tipo vacío. Si no hay cantidad
de dosis, deja vacíos su valor, unidad y sistema. Una constante en una ruta
anidada crea ese contenido en todas las filas: los campos de objetos opcionales
deben conservar sus ausencias conjuntamente. El constructor rechaza una
referencia que solo contenga `type`; necesita `reference`, `identifier` o
`display`. Para booleanos que SQLite entregue
como enteros, verifica primero que solo haya `0`, `1` o `NA`, conviértelos a
lógicos en R y usa `fhir_desde_tabla()`; las conexiones que entregan booleanos
nativos pueden usarlos directamente en `fhir_desde_sql()`.

El ejemplo completo crea Patient y Encounter, consulta SQLite, construye las
dos variantes de Immunization, escribe NDJSON y obtiene una tabla con fecha,
fecha textual, cantidad y número de dosis:

```r
source(system.file("examples", "inmunizaciones-sql.R", package = "fhirviews"))
#>   id paciente encuentro    estado                     fecha       fecha_texto dosis
#> 1 i1       p1        e1 completed 2026-01-14T10:00:00-05:00              <NA>   0.5
#> 2 i2       p1      <NA>  not-done                      <NA> Fecha desconocida    NA
#>   numero numero_texto
#> 1      1         <NA>
#> 2     NA  desconocido
```

La vista de catálogo `vista_plantilla("inmunizaciones")` sigue disponible.
Su columna `fecha` proyecta la variante `dateTime`; para conservar también
`occurrenceString`, el ejemplo define una columna `fecha_texto` con
`occurrence.ofType(string)`.

Valida el JSON contra
`http://hl7.org/fhir/StructureDefinition/Immunization` o la URL canónica del
perfil del proyecto mediante `fhir_validar()`. Las invariantes y la terminología
clínica se comprueban en esa etapa; por ejemplo, cada entrada de `education`
debe contener `documentType` o `reference` según la invariante R4 `imm-1`.

#### Muestras e informes de laboratorio

`Specimen` admite muestras clínicas y ambientales. En la base R4, `status`
y `subject` son opcionales; si se aporta estado se comprueba su ValueSet y
el origen puede ser Patient, Group, Device, Substance o Location. También se
comprueban las alternativas `collection.collected[x]` y los destinos de
`parent`, `request`, `collection.collector` y los aditivos. El `id` sigue
siendo obligatorio por el contrato del constructor.

`DiagnosticReport` exige `status` y `code`. Su `subject` es opcional en la
base R4; `result` referencia Observation y `specimen`, Specimen. Las variantes
de `effective[x]` son excluyentes, `issued` necesita un instante con zona
horaria y cada entrada `media` necesita `link`. Los perfiles del proyecto
pueden exigir más campos. Las invariantes y terminologías externas se
contrastan con `fhir_validar()`.

Un informe puede contener cualquier número de referencias por fila:

```r
informes <- data.frame(id = c("d1", "d2"))
informes$resultados <- list(c("o1", "o2"), "o3")
informes$muestras <- list("s1", c("s2", "s3"))
mapa <- fhir_mapa("DiagnosticReport", c(
  id = "id", "result[].reference" = "resultados", "specimen[].reference" = "muestras"
), constantes = list(status = "final", "code.text" = "Informe ficticio"),
referencias = c("result[].reference" = "Observation", "specimen[].reference" = "Specimen"))
recursos <- fhir_desde_tabla(informes, mapa)
recursos[[1]]$result
#> [[1]]
#> [[1]]$reference
#> [1] "Observation/o1"
#>
#>
#> [[2]]
#> [[2]]$reference
#> [1] "Observation/o2"
```

El mapa crea las referencias; los recursos enlazados se construyen aparte.
No se mezclan `result[].reference` y `result[0].display` u otros destinos del
mismo arreglo. Las demás colecciones de objetos siguen usando índices
explícitos, por ejemplo `presentedForm[0].contentType` y `presentedForm[0].data`.
No se agrupan filas automáticamente ni se infiere la correspondencia entre
listas independientes.

El ejemplo instalado [laboratorio-r4.R](https://github.com/f-slg/fhirviews/blob/main/inst/examples/laboratorio-r4.R)
crea tablas DuckDB ficticias, construye Patient, Specimen, dos Observation y
DiagnosticReport mediante consultas SQL, y compara tres vistas con V8 y DuckDB.
Las colecciones de resultados y muestras proceden de agregaciones SQL `list()`:

```r
source(system.file("examples", "laboratorio-r4.R", package = "fhirviews"))
ejemplo <- laboratorio_r4()
ejemplo$tablas$resultados  # dos filas: una por Observation referenciada
#>           id   paciente observacion
#> 1 demo-lab-d demo-lab-p demo-lab-o1
#> 2 demo-lab-d demo-lab-p demo-lab-o2
fhir_escribir(ejemplo$recursos, tempfile(fileext = ".ndjson"))
```

La integración HAPI exige validar los perfiles base, guardar, recuperar y
comparar referencias y tablas; también debe rechazar estados, destinos,
campos obligatorios y entradas `media` inválidos. Los literales `5.00`,
`72.00` y `13.50` conservan su escala al escribir y evaluar límites.

#### Validación con el componente Rust opcional

`fhir_componente_rust()` está disponible desde **0.5.0.9002**. Puedes usar
un ZIP precompilado del [catálogo HTTPS](https://f-slg.github.io/fhirviews/componentes/rust/catalogo.json)
sin instalar Cargo, rustc ni Rtools. Estos archivos contienen el componente;
el paquete R se instala por separado. El catálogo identifica el commit fuente,
protocolo, tamaño y SHA-256 de cada ZIP y enlaza un manifiesto inmutable.

| Clave del catálogo | Binario | Plataforma de la prueba de consumo |
|---|---|---|
| `linux-x86_64` | Linux x86_64, musl estático; no depende de glibc | Ubuntu 22.04 |
| `windows-x86_64` | Windows x64, runtime C enlazado estáticamente | Windows del runner de GitHub |
| `macos-intel` | macOS Intel, mínimo 15.0 | macOS 15 Intel |
| `macos-apple-silicon` | macOS ARM64, mínimo 15.0 | macOS 15 Apple Silicon |

Ejemplo de descarga explícita y comprobación **antes de descomprimir o
ejecutar**. Elige la clave que corresponda a tu sistema y arquitectura:

```r
catalogo <- jsonlite::fromJSON(
  "https://f-slg.github.io/fhirviews/componentes/rust/catalogo.json",
  simplifyVector = FALSE)
plataforma <- "linux-x86_64" # o windows-x86_64, macos-intel, macos-apple-silicon
p <- catalogo$plataformas[[plataforma]]
stopifnot(!is.null(p), catalogo$contrato == "fhirviews-r4-validator/1")
archivo <- tempfile(fileext = ".zip")
utils::download.file(p$url, archivo, mode = "wb")
conexion <- file(archivo, "rb")
huella <- unclass(as.character(openssl::sha256(conexion)))
close(conexion)
stopifnot(identical(huella, p$sha256))
destino <- tempfile("fhirviews-componente-")
dir.create(destino)
utils::unzip(archivo, exdir = destino)
binario <- file.path(destino, p$directorio, p$ejecutable)
Sys.chmod(binario, "0755")
componente <- fhir_componente_rust(binario, fallback = FALSE)
```

El ejemplo usa una carpeta temporal; elige una carpeta persistente nueva
si quieres conservar el ejecutable entre sesiones. Los ZIP incluyen
`MANIFIESTO.json`, `SHA256SUMS`, `Cargo.lock`, licencias y atribuciones.
El SHA-256 comprueba integridad respecto del catálogo; los binarios no están
firmados ni notarizados. En macOS se aplican las políticas de seguridad del
equipo; no se desactiva Gatekeeper ni se elimina cuarentena automáticamente.
Consulta la [guía de distribución y reproducción](https://github.com/f-slg/fhirviews/tree/main/data-raw/distribucion-rust).

También puedes compilar [el código del componente](https://github.com/f-slg/fhirviews/tree/main/componentes/rust)
con Cargo y rustc >= 1.75 y el enlazador de tu plataforma:

```sh
cargo build --release --locked --jobs 2 --manifest-path componentes/rust/Cargo.toml
cargo test --locked --jobs 2 --manifest-path componentes/rust/Cargo.toml
```

```r
componente <- fhir_componente_rust(
  "componentes/rust/target/release/fhirviews-rust-validator",
  fallback = FALSE, tiempo = 60L) # en Windows, termina en .exe
ejemplo_rust <- laboratorio_r4(componente = componente)
stopifnot(identical(ejemplo$recursos, ejemplo_rust$recursos))
# También: fhir_desde_tabla(datos, mapa, componente = componente)
#          fhir_desde_sql(db, sql, mapa, parametros, componente = componente)
```

Sin `componente`, la validación estructural sigue en R. El componente revisa
recursos ya construidos y tipificados por R: campos obligatorios, elecciones,
cardinalidades, bindings enumerables y destinos de referencias. R conserva
las conversiones, la serialización y los decimales. No evalúa SQL on FHIR ni
FHIRPath, no convierte R4/R6 y no sustituye un validador de perfiles.

El contrato CLI `fhirviews-r4-validator/1` comprueba capacidades, versión
FHIR, identidad del esquema y conteo de recursos. El plan se prepara una vez
por sesión R; el proceso Rust lo lee en cada llamada. Ante datos inválidos,
R reproduce el primer error con su mensaje completo, clase, fila y campo.
`fallback = TRUE` avisa y valida con R si el ejecutable falta, falla, excede
el tiempo o devuelve una respuesta incompatible. `FALSE` exige el componente
y produce `fhirviews_error_componente` ante esos fallos.

La comunicación usa archivos temporales locales que se eliminan al terminar;
el componente no usa la red. La consulta DBI y los recursos siguen completos
en memoria R. La instalación del paquete no descarga Rust ni ejecutables.
La CLI evita enlazar con la ABI de R. Los ZIP se prueban en trabajos separados
desde el paquete R instalado con sus pruebas, usando el ejecutable extraído
y bloqueando Cargo/rustc/rustup. La publicación exige que pasen las cuatro
plataformas; conserva rutas por versión y commit sin reemplazar sus bytes.
La integración nativa dentro del paquete R sigue pendiente.

La [revisión de Helios](https://github.com/f-slg/fhirviews/blob/main/data-raw/revision-helios-20261115.md)
identifica mejoras aplicables: interfaces entre componentes, esquema fijo,
procesamiento incremental y capacidades por versión. Esta entrega aplica la
interfaz opcional y las colecciones de referencias. Los cursores DBI por
bloques, Arrow directo y adaptadores multiversión siguen pendientes. La
comparación es de diseño y código; no se realizó un benchmark contra Helios.

### Vistas de salud pública y terminologías

El catálogo incluye ocho vistas: pacientes, diagnósticos, encuentros,
inmunizaciones, medicamentos, signos vitales, alergias y notificación obligatoria.
Puedes inspeccionarlas y adaptar sus constantes:

```r
vista_catalogo()[, c("nombre", "recurso")]
#>                     nombre            recurso
#> 1                 alergias AllergyIntolerance
#> 2             diagnosticos          Condition
#> 3               encuentros          Encounter
#> 4           inmunizaciones       Immunization
#> 5             medicamentos  MedicationRequest
#> 6 notificacion_obligatoria          Condition
#> 7                pacientes            Patient
#> 8           signos_vitales        Observation

archivo_dengue <- system.file(
  "extdata", "dengue_2025.ndjson.gz", package = "fhirviews"
)
casos <- vista_ejecutar(archivo_dengue, vista_plantilla("notificacion_obligatoria"))
```

Con un servidor de terminología, `tx_expandir()` obtiene los códigos de un
ValueSet, `tx_buscar_codigo()` consulta `$lookup` y `tx_validar_codigo()` invoca
`$validate-code`. `vista_con_valueset()` incorpora los códigos expandidos a la
vista para que su ejecución posterior no dependa de la red.

#### Alergias e intolerancias R4

La vista `alergias` conserva cada manifestación dentro de su reacción, con
su gravedad y fecha. Las categorías se guardan como listas. Un registro sin
reacciones conserva una fila; `criticidad` y `gravedad_reaccion` son campos
distintos y no se completan ni se infieren entre sí.

```r
archivo <- system.file("extdata", "alergias_r4.ndjson", package = "fhirviews")
alergias <- vista_ejecutar(archivo, vista_plantilla("alergias"))
alergias[, c("id", "paciente", "estado_clinico", "gravedad_reaccion", "reaccion_codigo")]
#>   id paciente estado_clinico gravedad_reaccion reaccion_codigo
#> 1 a1       p1         active            severe              M1
#> 2 a1       p1         active            severe              M2
#> 3 a1       p1         active              mild              M3
#> 4 a2       p2           <NA>              <NA>            <NA>
#> 5 a3       p3       inactive              <NA>            <NA>
length(unique(alergias$id))  # 3 registros de alergia; la tabla tiene 5 filas
#> [1] 3
```

Los datos son ficticios. Las filas pueden repetir `id` cuando hay varias
manifestaciones; cuenta ids distintos para contar registros de alergia.
Los códigos de estado se seleccionan por su sistema canónico. Código, sistema
y descripción de sustancia o manifestación proceden del mismo primer `Coding`.
La definición se puede consultar con `vista_json(vista_plantilla("alergias"))`.

#### Demostración reproducible de vigilancia

Para ejecutar un flujo completo con los datos ficticios incluidos:

```r
source(system.file("examples", "vigilancia.R", package = "fhirviews"))
#>               metrica valor
#>       eventos_entrada   755
#>   eventos_confirmados   661
#>     eventos_excluidos    94
#>             pacientes   755
#>  cantones_con_eventos    65
#> Salida: /tmp/Rtmp6YOPyA/fhirviews-vigilancia-370c7f3a62993d
```

El script imprime la carpeta de salida y comprueba que los resúmenes coincidan
con los eventos seleccionados. Con el conjunto incluido parte de 755 eventos,
selecciona 661 confirmados con CIE-10 A90/A91 y excluye 94 refutados. Genera:

- Eventos confirmados y resúmenes por cantón y mes de inicio, en CSV.
- Controles de conteo para revisar la transformación.
- Las vistas JSON, la versión del paquete, el checksum de entrada y `sessionInfo()`.
- Un archivo `LEEME.txt` con la definición del indicador y sus límites.

Son **conteos de eventos ficticios**, no pacientes únicos ni tasas poblacionales.
Los códigos territoriales deben leerse como texto para conservar los ceros
iniciales. Para elegir otra carpeta, configura `FHIRVIEWS_DEMO_SALIDA` antes de
ejecutar el script; la carpeta debe ser nueva para evitar sobrescrituras.

Para convertir casos en indicadores territoriales, consulta el
[ejemplo de tasas por cantón con FHIR y pobecu](https://f-slg.github.io/fhirviews/articles/tasas-pobecu.html).

<img src="man/figures/README-tasas.png" width="90%" alt="Ejemplo de análisis de tasas por territorio con datos FHIR ficticios y población de pobecu" />

## Referencia de funciones

El paquete exporta 122 funciones: 61 con nombre en español y las mismas 61 con
nombre en inglés. Hacen lo mismo y se pueden mezclar. Las españolas devuelven
columnas con nombre en español y las inglesas, en inglés. Las clases de los
objetos y de los errores no cambian. La página `?spanish_names` lista las
equivalencias, y `?fhir_search` abre la ayuda, que está en inglés.

La columna **Desde** se refiere al nombre en español. Los nombres en inglés
existen desde 0.6.0, salvo las funciones marcadas 0.6.0.9000, que son nuevas en
los dos idiomas.

**Conectarse a un servidor**

| Función | Nombre en inglés | Qué hace | Desde |
|---|---|---|---|
| [`fhir_conectar()`](#fhir_conectar) | `fhir_connect()` | Crea la conexión que usan las demás funciones del cliente. Queda como conexión activa. | 0.5.1 |
| [`fhir_disponible()`](#fhir_disponible) | `fhir_available()` | Comprueba si un servidor responde, sin dar error. | 0.5.1 |
| [`fhir_capacidades()`](#fhir_capacidades) | `fhir_capabilities()` | Resume qué recursos y operaciones declara el servidor. | 0.5.1 |
| [`fhir_conexion_activa()`](#fhir_conexion_activa) | `fhir_active_connection()` | Devuelve la última conexión creada. | 0.5.1 |
| [`fhir_desconectar()`](#fhir_desconectar) | `fhir_disconnect()` | Quita la conexión del panel de RStudio y deja de usarla como activa. | 0.5.1 |
| [`fhir_smart_configuracion()`](#fhir_smart_configuracion) | `fhir_smart_configuration()` | Lee las direcciones SMART del servidor de autorización. | 0.5.1 |
| [`fhir_auth_cliente()`](#fhir_auth_cliente) | `fhir_auth_client()` | Autenticación *client credentials* con un secreto compartido. | 0.5.1 |
| [`fhir_auth_backend()`](#fhir_auth_backend) | `fhir_auth_backend_service()` | SMART Backend Services: el sistema se identifica con un JWT firmado. Requiere `jose` y `openssl`. | 0.5.1 |
| [`fhir_auth_interactiva()`](#fhir_auth_interactiva) | `fhir_auth_interactive()` | Inicio de sesión de una persona en el navegador, con PKCE. Solo en sesiones interactivas; requiere `httpuv`. | 0.5.1 |

**Buscar y leer**

| Función | Nombre en inglés | Qué hace | Desde |
|---|---|---|---|
| [`fhir_buscar()`](#fhir_buscar) | `fhir_search()` | Busca recursos y sigue los enlaces `next` hasta reunir todas las páginas. | 0.5.1 |
| [`fhir_contar()`](#fhir_contar) | `fhir_count()` | Cuenta las coincidencias sin descargarlas. | 0.6.0.9000 |
| [`fhir_leer()`](#fhir_leer) | `fhir_read()` | Lee un recurso, o una versión anterior. | 0.5.1 |
| [`fhir_everything()`](#fhir_everything) | `fhir_get_everything()` | Pide `$everything`: todos los datos de un paciente. | 0.5.1 |
| [`fhir_historial()`](#fhir_historial) | `fhir_history()` | Lista las versiones de un recurso, de un tipo o de todo el servidor. | 0.6.0.9000 |
| [`fhir_vista()`](#fhir_vista) | `fhir_view()` | Busca los recursos de una vista y la ejecuta, en un solo paso. | 0.5.1 |
| [`fhir_peticion()`](#fhir_peticion) | `fhir_send_request()` | Envía cualquier petición, para lo que no cubren las demás funciones. | 0.5.1 |
| [`fhir_ejecutar_texto()`](#fhir_ejecutar_texto) | `fhir_run_text()` | Ejecuta una petición escrita como texto, al estilo de los archivos `.http`. | 0.5.1 |

**Escribir en un servidor**

| Función | Nombre en inglés | Qué hace | Desde |
|---|---|---|---|
| [`fhir_crear()`](#fhir_crear) | `fhir_create()` | Crea un recurso (`POST`). El servidor asigna el `id`. | 0.5.1 |
| [`fhir_actualizar()`](#fhir_actualizar) | `fhir_update()` | Reemplaza un recurso completo (`PUT`). | 0.5.1 |
| [`fhir_parchar()`](#fhir_parchar) | `fhir_patch()` | Cambia solo una parte del recurso (JSON Patch). | 0.6.0.9000 |
| [`fhir_borrar()`](#fhir_borrar) | `fhir_delete()` | Borra un recurso. | 0.5.1 |
| [`fhir_validar()`](#fhir_validar) | `fhir_validate()` | Pide al servidor que valide un recurso (`$validate`). | 0.5.1 |
| [`fhir_crear_bundle()`](#fhir_crear_bundle) | `fhir_bundle()` | Agrupa recursos en un Bundle, con sus decimales originales. | 0.6.0.9000 |
| [`fhir_subir()`](#fhir_subir) | `fhir_upload()` | Sube muchos recursos por grupos. Los referenciados van primero. | 0.6.0.9000 |

**Exportar una población (Bulk Data)**

| Función | Nombre en inglés | Qué hace | Desde |
|---|---|---|---|
| [`fhir_exportar()`](#fhir_exportar) | `fhir_export()` | Pide `$export` y descarga los NDJSON. | 0.5.1 |
| [`fhir_exportar_estado()`](#fhir_exportar_estado) | `fhir_export_status()` | Consulta el trabajo y descarga lo que esté listo. | 0.5.1 |
| [`fhir_exportar_cancelar()`](#fhir_exportar_cancelar) | `fhir_export_cancel()` | Cancela el trabajo en el servidor. | 0.5.1 |

**Leer y guardar recursos**

| Función | Nombre en inglés | Qué hace | Desde |
|---|---|---|---|
| [`fhir_recursos()`](#fhir_recursos) | `fhir_resources()` | Reúne recursos de casi cualquier forma habitual. | 0.5.1 |
| [`fhir_recursos_estrictos()`](#fhir_recursos_estrictos) | `fhir_resources_strict()` | Lee JSON y rechaza lo ambiguo: nombres repetidos, NUL, texto que no es UTF-8. | 0.6.0.9000 |
| [`fhir_tabla()`](#fhir_tabla) | `fhir_table()` | Tabla rápida para una primera mirada, sin definir una vista. | 0.5.1 |
| [`fhir_escribir()`](#fhir_escribir) | `fhir_write()` | Guarda recursos en NDJSON o JSON y conserva los decimales de origen. | 0.5.1 |

**Definir vistas**

| Función | Nombre en inglés | Qué hace | Desde |
|---|---|---|---|
| [`vista_crear()`](#vista_crear) | `view_create()` | Crea una vista sencilla sin escribir JSON. | 0.5.1 |
| [`vista_leer()`](#vista_leer) | `view_read()` | Lee y valida un `ViewDefinition` de un archivo, un texto o una lista. | 0.5.1 |
| [`vista_validar()`](#vista_validar) | `view_validate()` | Comprueba la estructura y las expresiones. Informa todos los problemas juntos. | 0.5.1 |
| [`vista_json()`](#vista_json) | `view_json()` | Convierte la vista en JSON para guardarla o compartirla. | 0.5.1 |
| [`vista_catalogo()`](#vista_catalogo) | `view_catalog()` | Lista las ocho vistas incluidas. | 0.5.1 |
| [`vista_plantilla()`](#vista_plantilla) | `view_template()` | Devuelve una vista del catálogo y permite cambiar sus constantes. | 0.5.1 |
| [`vista_con_valueset()`](#vista_con_valueset) | `view_with_valueset()` | Añade a una vista el filtro por los códigos de un `ValueSet`. | 0.5.1 |

**Ejecutar vistas**

| Función | Nombre en inglés | Qué hace | Desde |
|---|---|---|---|
| [`vista_ejecutar()`](#vista_ejecutar) | `view_run()` | Aplica una vista a los recursos con el motor V8. Es la función principal. | 0.5.1 |
| [`vista_ejecutar_lotes()`](#vista_ejecutar_lotes) | `view_run_batches()` | Lee NDJSON por bloques y entrega cada tabla a tu función. | 0.5.1 |
| [`vista_ejecutar_duckdb()`](#vista_ejecutar_duckdb) | `view_run_duckdb()` | Traduce la vista a SQL y la ejecuta en DuckDB sobre los archivos. **Experimental.** | 0.5.1 |
| [`vista_duckdb()`](#vista_duckdb) | `view_duckdb()` | Ejecuta varias vistas con V8 y guarda cada una como tabla, en una transacción. | 0.5.1 |
| [`vista_sql()`](#vista_sql) | `view_sql()` | Devuelve el SQL de DuckDB de una vista, sin ejecutarlo. **Experimental.** | 0.5.1 |
| [`vista_fhirpath()`](#vista_fhirpath) | `view_fhirpath()` | Evalúa una expresión FHIRPath. Sirve para probarla antes de ponerla en una vista. | 0.5.1 |

**Construir recursos desde tablas o SQL**

| Función | Nombre en inglés | Qué hace | Desde |
|---|---|---|---|
| [`fhir_mapa()`](#fhir_mapa) | `fhir_mapping()` | Declara a qué campo FHIR va cada columna. | 0.5.1 |
| [`fhir_mapa_recursos()`](#fhir_mapa_recursos) | `fhir_mapping_resources()` | Lista los 143 tipos que se pueden construir y su nivel de prueba. | 0.6.0.9000 |
| [`fhir_mapa_campos()`](#fhir_mapa_campos) | `fhir_mapping_fields()` | Lista los destinos posibles de un recurso. | 0.6.0.9000 |
| [`fhir_mapa_codigos()`](#fhir_mapa_codigos) | `fhir_mapping_codes()` | Lista los códigos que admite un campo con ValueSet obligatorio. | 0.6.0.9000 |
| [`fhir_mapa_revisar()`](#fhir_mapa_revisar) | `fhir_mapping_check()` | Revisa toda la tabla y devuelve las filas con problemas. | 0.6.0.9000 |
| [`fhir_desde_tabla()`](#fhir_desde_tabla) | `fhir_from_table()` | Construye un recurso por fila de un `data.frame`. | 0.5.1 |
| [`fhir_desde_sql()`](#fhir_desde_sql) | `fhir_from_sql()` | Ejecuta una consulta por DBI y construye un recurso por fila. | 0.5.1 |
| [`fhir_desde_sql_lotes()`](#fhir_desde_sql_lotes) | `fhir_from_sql_batches()` | Hace lo mismo por bloques, sin reunir todos los recursos en memoria. | 0.6.0.9000 |
| [`fhir_componente_rust()`](#fhir_componente_rust) | `fhir_rust_component()` | Selecciona el validador estructural externo en Rust. Es opcional. | 0.5.1 |

**Terminologías**

| Función | Nombre en inglés | Qué hace | Desde |
|---|---|---|---|
| [`tx_expandir()`](#tx_expandir) | `tx_expand()` | Pide la lista de códigos de un `ValueSet` (`$expand`). | 0.5.1 |
| [`tx_buscar_codigo()`](#tx_buscar_codigo) | `tx_lookup()` | Busca el nombre y las propiedades de un código (`$lookup`). | 0.5.1 |
| [`tx_validar_codigo()`](#tx_validar_codigo) | `tx_validate_code()` | Pregunta si cada código pertenece a un `ValueSet` (`$validate-code`). | 0.5.1 |

**Motor, conformidad y RStudio**

| Función | Nombre en inglés | Qué hace | Desde |
|---|---|---|---|
| [`vista_conformidad()`](#vista_conformidad) | `view_conformance()` | Ejecuta el banco oficial de pruebas de SQL on FHIR. | 0.5.1 |
| [`fhirviews_motor()`](#fhirviews_motor) | `fhirviews_engine()` | Dice qué motor FHIRPath se usa y sus versiones. | 0.5.1 |
| [`fhirviews_version_fhirpath()`](#fhirviews_version_fhirpath) | `fhirviews_fhirpath_version()` | Versión de fhirpath.js incluida, sin iniciar V8. | 0.5.1 |
| [`addin_peticion()`](#addin_peticion) | `addin_request()` | Addin de RStudio: ejecuta la petición seleccionada. No hace falta llamarlo desde el código. | 0.5.1 |
| [`addin_vista()`](#addin_vista) | `addin_view()` | Addin de RStudio: ejecuta el `ViewDefinition` seleccionado en el servidor activo. Baja como máximo cinco páginas. | 0.5.1 |

En los ejemplos que siguen, `con` es la conexión al servidor simulado del
[recorrido 3](#recorrido-3-consultar-un-servidor). La salida se generó al ejecutar
cada bloque con la 0.6.0.9000.

### Conectarse a un servidor

#### `fhir_conectar()`

Crea la conexión que usan las demás funciones del cliente. Queda como conexión activa.

**En inglés:** `fhir_connect()` · **Desde:** 0.5.1

| Argumento | Qué acepta | Por defecto |
|---|---|---|
| `url` | URL base del servidor FHIR, por ejemplo `"http://localhost:8080/fhir"`. | obligatorio |
| `token` | Token OAuth2 *bearer*. No se imprime y solo se envía al propio servidor. No se combina con `autenticacion`. | `NULL` |
| `cabeceras` | Lista con nombres de cabeceras HTTP adicionales. | `list()` |
| `tiempo` | Máximo de segundos de espera por petición. | `60` |
| `verificar` | Si es `TRUE`, lee `/metadata` para comprobar que el servidor responde y anotar su versión. | `TRUE` |
| `panel` | Si es `TRUE` y usas RStudio, registra la conexión en el panel *Connections*. | `TRUE` |
| `autenticacion` | Autenticación creada con una de las funciones `fhir_auth_*()`. | `NULL` |

**Devuelve:** Objeto de clase `fhir_conexion`.

```r
con <- fhir_conectar("http://localhost:8099/fhir")
con
#> <fhir_conexion> http://localhost:8099/fhir
#>   Servidor:     Servidor simulado 1
#>   Versión FHIR: 4.0.1
```

#### `fhir_disponible()`

Comprueba si un servidor responde, sin dar error.

**En inglés:** `fhir_available()` · **Desde:** 0.5.1

| Argumento | Qué acepta | Por defecto |
|---|---|---|
| `url` | URL base del servidor FHIR, por ejemplo `"http://localhost:8080/fhir"`. | obligatorio |
| `tiempo` | Máximo de segundos de espera. | `5` |

**Devuelve:** `TRUE` o `FALSE`.

```r
fhir_disponible("http://localhost:9/fhir", tiempo = 1)
#> [1] FALSE
```

#### `fhir_capacidades()`

Resume qué recursos y operaciones declara el servidor.

**En inglés:** `fhir_capabilities()` · **Desde:** 0.5.1

| Argumento | Qué acepta | Por defecto |
|---|---|---|
| `con` | Conexión creada con `fhir_conectar()`. | obligatorio |

**Devuelve:** `data.frame` con `recurso`, `interacciones` y `parametros_busqueda`.

```r
fhir_capacidades(con)[, c("recurso", "parametros_busqueda")]
#>        recurso parametros_busqueda
#> 1      Patient      gender, family
#> 2  Observation       patient, code
#> 3 Immunization             patient
```

#### `fhir_conexion_activa()`

Devuelve la última conexión creada.

**En inglés:** `fhir_active_connection()` · **Desde:** 0.5.1

No tiene argumentos.

**Devuelve:** Conexión, o un error si no hay ninguna.

```r
fhir_conexion_activa()
#> <fhir_conexion> http://localhost:8099/fhir
#>   Servidor:     Servidor simulado 1
#>   Versión FHIR: 4.0.1
```

#### `fhir_desconectar()`

Quita la conexión del panel de RStudio y deja de usarla como activa.

**En inglés:** `fhir_disconnect()` · **Desde:** 0.5.1

| Argumento | Qué acepta | Por defecto |
|---|---|---|
| `con` | Conexión creada con `fhir_conectar()`. | obligatorio |

**Devuelve:** `TRUE`, invisible.

```r
otra <- fhir_conectar("http://localhost:8099/fhir")
fhir_desconectar(otra)
```

#### `fhir_smart_configuracion()`

Lee las direcciones SMART del servidor de autorización.

**En inglés:** `fhir_smart_configuration()` · **Desde:** 0.5.1

| Argumento | Qué acepta | Por defecto |
|---|---|---|
| `url` | URL base del servidor FHIR, por ejemplo `"http://localhost:8080/fhir"`. | obligatorio |
| `tiempo` | Máximo de segundos de espera por petición. | `30` |

**Devuelve:** Lista con `token_endpoint`, `authorization_endpoint`, `origen` y `configuracion`.

```r
fhir_smart_configuracion("http://localhost:8099/fhir")$token_endpoint
#> [1] "http://localhost:8099/token"
```

#### `fhir_auth_cliente()`

Autenticación *client credentials* con un secreto compartido.

**En inglés:** `fhir_auth_client()` · **Desde:** 0.5.1

| Argumento | Qué acepta | Por defecto |
|---|---|---|
| `id` | Identificador del cliente (`client_id`) registrado. | obligatorio |
| `secreto` | Secreto del cliente. Léelo de una variable de entorno con `Sys.getenv()`. | obligatorio |
| `alcances` | Permisos SMART, por ejemplo `"system/*.rs"`. | `"system/*.read"` |
| `url_token` | URL para pedir el token. Con `NULL` se descubre en el servidor. | `NULL` |
| `envio` | `"header"` o `"body"`: dónde viaja el secreto. Con `NULL` se decide según el servidor. | `NULL` |

**Devuelve:** Objeto `fhir_auth` para el argumento `autenticacion`.

```r
fhir_auth_cliente("mi-aplicacion", Sys.getenv("FHIR_SECRETO", "secreto-de-ejemplo"))
#> <fhir_auth> SMART client credentials (secreto)
#>   Cliente:  mi-aplicacion
#>   Alcances: system/*.read
#>   Secreto:  (oculto)
```

#### `fhir_auth_backend()`

SMART Backend Services: el sistema se identifica con un JWT firmado. Requiere `jose` y `openssl`.

**En inglés:** `fhir_auth_backend_service()` · **Desde:** 0.5.1

| Argumento | Qué acepta | Por defecto |
|---|---|---|
| `id` | Identificador del cliente (`client_id`) registrado. | obligatorio |
| `clave_privada` | Clave privada RSA (2048 bits o más) o EC P-384: ruta PEM, texto PEM u objeto `key` de openssl. | obligatorio |
| `alcances` | Permisos SMART, por ejemplo `"system/*.rs"`. | `"system/*.read"` |
| `kid` | Identificador de la clave que se escribe en el JWT. | `NULL` |
| `contrasena` | Contraseña de la clave privada, si está cifrada. | `NULL` |
| `url_token` | URL para pedir el token. Con `NULL` se descubre en el servidor. | `NULL` |

**Devuelve:** Objeto `fhir_auth`.

```r
clave <- openssl::rsa_keygen(2048)
fhir_auth_backend("tablero", clave, alcances = "system/*.rs", kid = "clave-2026")
#> <fhir_auth> SMART Backend Services (JWT)
#>   Cliente:  tablero
#>   Alcances: system/*.rs
#>   Clave:    (oculta, firma RS384)
```

#### `fhir_auth_interactiva()`

Inicio de sesión de una persona en el navegador, con PKCE. Solo en sesiones interactivas; requiere `httpuv`.

**En inglés:** `fhir_auth_interactive()` · **Desde:** 0.5.1

| Argumento | Qué acepta | Por defecto |
|---|---|---|
| `id` | Identificador del cliente (`client_id`) registrado. | obligatorio |
| `alcances` | Permisos SMART, por ejemplo `"system/*.rs"`. | `c("openid", "fhirUser", "launch/patient", "patient/*.read")` |
| `secreto` | Secreto del cliente. Léelo de una variable de entorno con `Sys.getenv()`. | `NULL` |
| `url_autorizacion` | URL de autorización. Con `NULL` se descubre. | `NULL` |
| `url_token` | URL para pedir el token. Con `NULL` se descubre en el servidor. | `NULL` |
| `redireccion` | Dirección de retorno registrada para el cliente. | `"http://localhost:1410/"` |
| `cache_disco` | Si es `TRUE`, guarda el token en disco, cifrado por httr2. | `FALSE` |

**Devuelve:** Objeto `fhir_auth`.

```r
fhir_auth_interactiva("mi-aplicacion")
#> <fhir_auth> SMART authorization code + PKCE (standalone)
#>   Cliente:  mi-aplicacion
#>   Alcances: openid fhirUser launch/patient patient/*.read
```

### Buscar y leer

#### `fhir_buscar()`

Busca recursos y sigue los enlaces `next` hasta reunir todas las páginas.

**En inglés:** `fhir_search()` · **Desde:** 0.5.1

| Argumento | Qué acepta | Por defecto |
|---|---|---|
| `con` | Conexión creada con `fhir_conectar()`. | obligatorio |
| `recurso` | Tipo de recurso (`"Patient"`), referencia (`"Patient/123"`) o, donde se indica, el propio recurso. | obligatorio |
| `...` | Parámetros de búsqueda FHIR con nombre: `gender = "female"`, `` `_count` = 100 ``. Un vector repite el parámetro (Y); las comas dentro del texto significan O. | ninguno |
| `parametros` | Lista con nombres de parámetros adicionales. Útil para nombres como `"subject:Patient"`. | `list()` |
| `max_paginas` | Máximo de páginas que se descargan. | `Inf` |
| `progreso` | Si es `TRUE`, muestra el avance. | `interactive()` |

**Devuelve:** Recursos `fhir_recursos`; el atributo `total` guarda el total del servidor.

```r
fhir_buscar(con, "Patient", gender = "female", progreso = FALSE)
#> <fhir_recursos> 2 recursos
#>   Patient: 2
```

#### `fhir_contar()`

Cuenta las coincidencias sin descargarlas.

**En inglés:** `fhir_count()` · **Desde:** 0.6.0.9000

| Argumento | Qué acepta | Por defecto |
|---|---|---|
| `con` | Conexión creada con `fhir_conectar()`. | obligatorio |
| `recurso` | Tipo de recurso (`"Patient"`), referencia (`"Patient/123"`) o, donde se indica, el propio recurso. | obligatorio |
| `...` | Parámetros de búsqueda FHIR con nombre: `gender = "female"`, `` `_count` = 100 ``. Un vector repite el parámetro (Y); las comas dentro del texto significan O. | ninguno |
| `parametros` | Lista con nombres de parámetros adicionales. Útil para nombres como `"subject:Patient"`. | `list()` |

**Devuelve:** Un número.

```r
fhir_contar(con, "Observation", patient = "a1")
#> [1] 2
```

#### `fhir_leer()`

Lee un recurso, o una versión anterior.

**En inglés:** `fhir_read()` · **Desde:** 0.5.1

| Argumento | Qué acepta | Por defecto |
|---|---|---|
| `con` | Conexión creada con `fhir_conectar()`. | obligatorio |
| `recurso` | Tipo de recurso (`"Patient"`), referencia (`"Patient/123"`) o, donde se indica, el propio recurso. | obligatorio |
| `id` | Identificador del recurso. No hace falta si `recurso` ya es una referencia. | `NULL` |
| `version` | Versión del historial que se lee. | `NULL` |
| `como_recursos` | Con `TRUE` devuelve `fhir_recursos()` y conserva los decimales originales; con `FALSE`, una lista de R. | `FALSE` |

**Devuelve:** Lista de R, o `fhir_recursos` con `como_recursos = TRUE`.

```r
fhir_leer(con, "Patient/a2")$birthDate
#> [1] "1985-03-12"
```

#### `fhir_everything()`

Pide `$everything`: todos los datos de un paciente.

**En inglés:** `fhir_get_everything()` · **Desde:** 0.5.1

| Argumento | Qué acepta | Por defecto |
|---|---|---|
| `con` | Conexión creada con `fhir_conectar()`. | obligatorio |
| `recurso` | Tipo de recurso (`"Patient"`), referencia (`"Patient/123"`) o, donde se indica, el propio recurso. | `"Patient"` |
| `id` | Identificador del recurso. | obligatorio |
| `parametros` | Lista con nombres de parámetros adicionales. Útil para nombres como `"subject:Patient"`. | `list()` |
| `max_paginas` | Máximo de páginas que se descargan. | `Inf` |
| `progreso` | Si es `TRUE`, muestra el avance. | `interactive()` |

**Devuelve:** Recursos `fhir_recursos`.

```r
fhir_everything(con, "Patient", "a1", progreso = FALSE)
#> <fhir_recursos> 3 recursos
#>   Observation: 2
#>   Patient: 1
```

#### `fhir_historial()`

Lista las versiones de un recurso, de un tipo o de todo el servidor.

**En inglés:** `fhir_history()` · **Desde:** 0.6.0.9000

| Argumento | Qué acepta | Por defecto |
|---|---|---|
| `con` | Conexión creada con `fhir_conectar()`. | obligatorio |
| `recurso` | Tipo, referencia o recurso. Con `NULL`, todo el servidor. | `NULL` |
| `id` | Identificador del recurso. No hace falta si `recurso` ya es una referencia. | `NULL` |
| `desde` | Solo lo modificado desde ese momento: `Date`, `POSIXct` o texto `instant`. | `NULL` |
| `parametros` | Lista con nombres de parámetros adicionales. Útil para nombres como `"subject:Patient"`. | `list()` |
| `max_paginas` | Máximo de páginas que se descargan. | `Inf` |
| `progreso` | Si es `TRUE`, muestra el avance. | `interactive()` |

**Devuelve:** `data.frame` con `tipo`, `id`, `version`, `actualizado`, `metodo`, `estado`, `borrado` y `recurso`.

```r
fhir_historial(con, "Patient/a2", progreso = FALSE)$version
#> [1] "1"
```

#### `fhir_vista()`

Busca los recursos de una vista y la ejecuta, en un solo paso.

**En inglés:** `fhir_view()` · **Desde:** 0.5.1

| Argumento | Qué acepta | Por defecto |
|---|---|---|
| `con` | Conexión creada con `fhir_conectar()`. | obligatorio |
| `vista` | `ViewDefinition` en cualquier forma que acepte `vista_leer()`. | obligatorio |
| `...` | Parámetros de búsqueda FHIR con nombre: `gender = "female"`, `` `_count` = 100 ``. Un vector repite el parámetro (Y); las comas dentro del texto significan O. | ninguno |
| `parametros` | Lista con nombres de parámetros adicionales. Útil para nombres como `"subject:Patient"`. | `list()` |
| `max_paginas` | Máximo de páginas que se descargan. | `Inf` |
| `progreso` | Si es `TRUE`, muestra el avance. | `interactive()` |

**Devuelve:** `data.frame`, como `vista_ejecutar()`.

```r
fhir_vista(con, vista_crear("Patient", c(sexo = "gender")), progreso = FALSE)
#>   id   sexo
#> 1 a1 female
#> 2 a2   male
#> 3 a3 female
```

#### `fhir_peticion()`

Envía cualquier petición, para lo que no cubren las demás funciones.

**En inglés:** `fhir_send_request()` · **Desde:** 0.5.1

| Argumento | Qué acepta | Por defecto |
|---|---|---|
| `con` | Conexión creada con `fhir_conectar()`. | obligatorio |
| `metodo` | Método HTTP: `"GET"`, `"POST"`, `"PUT"`, `"PATCH"` o `"DELETE"`. | `"GET"` |
| `ruta` | Ruta relativa a la base, o URL completa. | `""` |
| `cuerpo` | Cuerpo: lista de R, texto JSON o ruta de un archivo JSON. | `NULL` |
| `parametros` | Lista con nombres de parámetros adicionales. Útil para nombres como `"subject:Patient"`. | `list()` |
| `cabeceras` | Lista con nombres de cabeceras HTTP adicionales. | `list()` |

**Devuelve:** Lista `fhir_respuesta` con los atributos `estado` y `cabeceras`.

```r
fhir_peticion(con, "GET", "Patient/a2")$gender
#> [1] "male"
```

#### `fhir_ejecutar_texto()`

Ejecuta una petición escrita como texto, al estilo de los archivos `.http`.

**En inglés:** `fhir_run_text()` · **Desde:** 0.5.1

| Argumento | Qué acepta | Por defecto |
|---|---|---|
| `texto` | Petición como texto: método y ruta, cabeceras opcionales, línea en blanco y cuerpo. | obligatorio |
| `con` | Conexión. Por defecto, la activa. | `fhir_conexion_activa()` |

**Devuelve:** La respuesta, como `fhir_peticion()`.

```r
fhir_ejecutar_texto("GET Patient/a3", con)$gender
#> [1] "female"
```

### Escribir en un servidor

#### `fhir_crear()`

Crea un recurso (`POST`). El servidor asigna el `id`.

**En inglés:** `fhir_create()` · **Desde:** 0.5.1

| Argumento | Qué acepta | Por defecto |
|---|---|---|
| `con` | Conexión creada con `fhir_conectar()`. | obligatorio |
| `recurso` | Recurso como lista de R, texto JSON o archivo. Un Bundle `transaction` o `batch` se envía a la base. | obligatorio |
| `si_no_existe` | Búsqueda para crear solo si no hay coincidencias: lista o texto. Desde 0.6.0.9000. | `NULL` |

**Devuelve:** El recurso guardado, o el Bundle de respuesta.

```r
nuevo <- fhir_crear(con, list(resourceType = "Patient", gender = "male"))
nuevo$meta$versionId
#> [1] "1"
```

#### `fhir_actualizar()`

Reemplaza un recurso completo (`PUT`).

**En inglés:** `fhir_update()` · **Desde:** 0.5.1

| Argumento | Qué acepta | Por defecto |
|---|---|---|
| `con` | Conexión creada con `fhir_conectar()`. | obligatorio |
| `recurso` | Recurso completo, con su `id`. | obligatorio |
| `version` | Versión esperada en el servidor (`If-Match`). `TRUE` usa `meta.versionId` del recurso. Con `NULL` no se comprueba. Desde 0.6.0.9000. | `NULL` |

**Devuelve:** El recurso guardado.

```r
nuevo$gender <- "other"
nuevo <- fhir_actualizar(con, nuevo, version = TRUE)
nuevo$meta$versionId
#> [1] "2"
```

#### `fhir_parchar()`

Cambia solo una parte del recurso (JSON Patch).

**En inglés:** `fhir_patch()` · **Desde:** 0.6.0.9000

| Argumento | Qué acepta | Por defecto |
|---|---|---|
| `con` | Conexión creada con `fhir_conectar()`. | obligatorio |
| `recurso` | Tipo de recurso (`"Patient"`), referencia (`"Patient/123"`) o, donde se indica, el propio recurso. | obligatorio |
| `id` | Identificador del recurso. No hace falta si `recurso` ya es una referencia. | `NULL` |
| `parche` | Lista de operaciones JSON Patch (`op`, `path`, `value`, `from`) o texto JSON. | obligatorio |
| `version` | Versión esperada en el servidor (`If-Match`). `TRUE` usa `meta.versionId` del recurso. Con `NULL` no se comprueba. Desde 0.6.0.9000. | `NULL` |

**Devuelve:** El recurso después del cambio.

```r
fhir_parchar(con, nuevo, parche = list(
  list(op = "replace", path = "/gender", value = "male")
))$gender
#> [1] "male"
```

#### `fhir_borrar()`

Borra un recurso.

**En inglés:** `fhir_delete()` · **Desde:** 0.5.1

| Argumento | Qué acepta | Por defecto |
|---|---|---|
| `con` | Conexión creada con `fhir_conectar()`. | obligatorio |
| `recurso` | Tipo de recurso (`"Patient"`), referencia (`"Patient/123"`) o, donde se indica, el propio recurso. | obligatorio |
| `id` | Identificador del recurso. No hace falta si `recurso` ya es una referencia. | `NULL` |

**Devuelve:** `TRUE`, invisible.

```r
fhir_borrar(con, nuevo)
```

#### `fhir_validar()`

Pide al servidor que valide un recurso (`$validate`).

**En inglés:** `fhir_validate()` · **Desde:** 0.5.1

| Argumento | Qué acepta | Por defecto |
|---|---|---|
| `con` | Conexión creada con `fhir_conectar()`. | obligatorio |
| `recurso` | Recurso como lista de R, texto JSON o archivo. | obligatorio |
| `perfil` | URL canónica del perfil contra el que se valida. | `NULL` |

**Devuelve:** `data.frame` de problemas; el atributo `valido` es `TRUE`, `FALSE` o `NA`.

```r
fhir_validar(con, list(resourceType = "Patient", gender = "F"))
#> No válido: 1 error y 0 advertencias.
#>   severidad codigo       ubicacion mensaje
#> 1 error     code-invalid <NA>      Unknown code 'F' for administrative-gender
```

#### `fhir_crear_bundle()`

Agrupa recursos en un Bundle, con sus decimales originales.

**En inglés:** `fhir_bundle()` · **Desde:** 0.6.0.9000

| Argumento | Qué acepta | Por defecto |
|---|---|---|
| `recursos` | Recursos en cualquier forma que acepte `fhir_recursos()`: listas, Bundle, texto JSON o rutas de archivo. | obligatorio |
| `tipo` | Tipo de Bundle: todo o nada (`transaction`), por separado (`batch`) o solo agrupar (`collection`). | `c("transaction", "batch", "collection")` |
| `metodo` | `PUT` conserva cada `id`; `POST` deja que el servidor los asigne. | `c("PUT", "POST")` |

**Devuelve:** `fhir_recursos` con un solo recurso, el Bundle.

```r
b <- fhir_crear_bundle(list(resourceType = "Patient", id = "p1"))
b[[1]]$entry[[1]]$request
#> $method
#> [1] "PUT"
#>
#> $url
#> [1] "Patient/p1"
```

#### `fhir_subir()`

Sube muchos recursos por grupos. Los referenciados van primero.

**En inglés:** `fhir_upload()` · **Desde:** 0.6.0.9000

| Argumento | Qué acepta | Por defecto |
|---|---|---|
| `con` | Conexión creada con `fhir_conectar()`. | obligatorio |
| `recursos` | Recursos en cualquier forma que acepte `fhir_recursos()`: listas, Bundle, texto JSON o rutas de archivo. | obligatorio |
| `tamano_lote` | Máximo de recursos por petición. | `100L` |
| `tipo` | `batch` guarda cada recurso por separado; `transaction`, todos o ninguno en cada petición. | `c("batch", "transaction")` |
| `metodo` | `PUT` conserva cada `id`; `POST` deja que el servidor los asigne. | `c("PUT", "POST")` |
| `progreso` | Si es `TRUE`, muestra el avance. | `interactive()` |

**Devuelve:** `data.frame` con `tipo`, `id`, `estado`, `ubicacion`, `ok` y `mensaje`.

```r
fhir_subir(con, list(resourceType = "Patient", id = "p1"), progreso = FALSE)
#>      tipo id estado             ubicacion   ok mensaje
#> 1 Patient p1    201 Patient/p1/_history/1 TRUE    <NA>
```

### Exportar una población (Bulk Data)

#### `fhir_exportar()`

Pide `$export` y descarga los NDJSON.

**En inglés:** `fhir_export()` · **Desde:** 0.5.1

| Argumento | Qué acepta | Por defecto |
|---|---|---|
| `con` | Conexión creada con `fhir_conectar()`. | obligatorio |
| `nivel` | Qué se exporta: todo el servidor, todos los pacientes o un grupo. | `c("sistema", "paciente", "grupo")` |
| `grupo` | Identificador del recurso `Group`. | `NULL` |
| `tipos` | Tipos de recurso que se exportan. Con `NULL`, todos. | `NULL` |
| `desde` | Solo lo modificado desde ese momento: `Date`, `POSIXct` o texto `instant`. | `NULL` |
| `filtros` | Filtros de búsqueda por tipo (`_typeFilter`). | `NULL` |
| `carpeta` | Carpeta donde se guardan los NDJSON. | `tempfile("fhir_export_")` |
| `esperar` | Si es `TRUE`, espera a que termine y descarga. | `TRUE` |
| `intervalo` | Segundos entre consultas. Con `NULL` se respeta `Retry-After`. | `NULL` |
| `max_espera` | Máximo de segundos de espera. | `3600` |
| `progreso` | Si es `TRUE`, muestra el avance. | `interactive()` |

**Devuelve:** Objeto `fhir_export` con `estado`, `archivos`, `errores`, `manifiesto` y `carpeta`.

```r
trabajo <- fhir_exportar(con, "paciente", esperar = FALSE)
trabajo$estado
#> [1] "en_curso"
```

#### `fhir_exportar_estado()`

Consulta el trabajo y descarga lo que esté listo.

**En inglés:** `fhir_export_status()` · **Desde:** 0.5.1

| Argumento | Qué acepta | Por defecto |
|---|---|---|
| `x` | Exportación que devolvió `fhir_exportar()`. | obligatorio |
| `esperar` | Si es `TRUE`, espera a que termine y descarga. | `FALSE` |
| `descargar` | Si es `TRUE`, descarga los archivos cuando están listos. | `TRUE` |
| `intervalo` | Segundos entre consultas. Con `NULL` se respeta `Retry-After`. | `NULL` |
| `max_espera` | Máximo de segundos de espera. | `3600` |
| `progreso` | Si es `TRUE`, muestra el avance. | `interactive()` |

**Devuelve:** La exportación actualizada. Guárdala de nuevo.

```r
trabajo <- fhir_exportar_estado(trabajo, esperar = TRUE, progreso = FALSE)
names(trabajo$archivos)
#> [1] "Patient"     "Observation"
```

#### `fhir_exportar_cancelar()`

Cancela el trabajo en el servidor.

**En inglés:** `fhir_export_cancel()` · **Desde:** 0.5.1

| Argumento | Qué acepta | Por defecto |
|---|---|---|
| `x` | Exportación que devolvió `fhir_exportar()`. | obligatorio |

**Devuelve:** La exportación, con estado de cancelada, invisible.

```r
otro <- fhir_exportar(con, esperar = FALSE)
fhir_exportar_cancelar(otro)$estado
#> [1] "cancelada"
```

### Leer y guardar recursos

#### `fhir_recursos()`

Reúne recursos de casi cualquier forma habitual.

**En inglés:** `fhir_resources()` · **Desde:** 0.5.1

| Argumento | Qué acepta | Por defecto |
|---|---|---|
| `x` | Recurso, Bundle, lista, texto JSON o NDJSON, o rutas `.json`, `.ndjson` y `.ndjson.gz`. | obligatorio |

**Devuelve:** Lista de clase `fhir_recursos`.

```r
fhir_recursos('{"resourceType":"Patient","id":"p1"}')
#> <fhir_recursos> 1 recurso
#>   Patient: 1
```

#### `fhir_recursos_estrictos()`

Lee JSON y rechaza lo ambiguo: nombres repetidos, NUL, texto que no es UTF-8.

**En inglés:** `fhir_resources_strict()` · **Desde:** 0.6.0.9000

| Argumento | Qué acepta | Por defecto |
|---|---|---|
| `x` | Texto UTF-8, bytes o rutas locales, según `origen`. | obligatorio |
| `origen` | `"text"` o `"file"`. Los archivos solo se abren si lo pides. | `c("text", "file")` |
| `max_bytes` | Límite total de bytes. Máximo 64 MiB. | `16777216L` |
| `max_depth` | Límite de anidamiento. Máximo 128. | `64L` |

**Devuelve:** `fhir_recursos`. Los errores tienen la clase `fhirviews_error_json_strict`.

```r
fhir_recursos_estrictos('{"resourceType":"Patient","id":"p1"}')
#> <fhir_recursos> 1 recurso
#>   Patient: 1
```

#### `fhir_tabla()`

Tabla rápida para una primera mirada, sin definir una vista.

**En inglés:** `fhir_table()` · **Desde:** 0.5.1

| Argumento | Qué acepta | Por defecto |
|---|---|---|
| `recursos` | Recursos en cualquier forma que acepte `fhir_recursos()`: listas, Bundle, texto JSON o rutas de archivo. | obligatorio |
| `tipo` | Conserva solo ese tipo de recurso. | `NULL` |
| `max_caracteres` | Largo máximo del texto de cada celda compleja. | `200L` |

**Devuelve:** `data.frame` con una columna por elemento de primer nivel.

```r
fhir_tabla(list(resourceType = "Patient", id = "p1", gender = "male"))
#>   resourceType id gender
#> 1      Patient p1   male
```

#### `fhir_escribir()`

Guarda recursos en NDJSON o JSON y conserva los decimales de origen.

**En inglés:** `fhir_write()` · **Desde:** 0.5.1

| Argumento | Qué acepta | Por defecto |
|---|---|---|
| `recursos` | Recursos en cualquier forma que acepte `fhir_recursos()`: listas, Bundle, texto JSON o rutas de archivo. | obligatorio |
| `archivo` | Ruta del archivo de salida. Se reemplaza su contenido. | obligatorio |
| `formato` | `ndjson`, un recurso por línea, o `json`, un arreglo. | `c("ndjson", "json")` |

**Devuelve:** La ruta, invisible.

```r
ruta <- fhir_escribir(list(resourceType = "Patient", id = "p1"), tempfile(fileext = ".ndjson"))
readLines(ruta)
#> [1] "{\"resourceType\":\"Patient\",\"id\":\"p1\"}"
```

### Definir vistas

#### `vista_crear()`

Crea una vista sencilla sin escribir JSON.

**En inglés:** `view_create()` · **Desde:** 0.5.1

| Argumento | Qué acepta | Por defecto |
|---|---|---|
| `recurso` | Tipo de recurso FHIR, por ejemplo `"Patient"`. | obligatorio |
| `columnas` | Vector con nombres: cada nombre es una columna y cada valor, una expresión FHIRPath. | obligatorio |
| `por_cada` | Expresión que devuelve una colección: sale una fila por elemento. | `NULL` |
| `incluir_vacios` | Con `por_cada`, conserva una fila con `NA` si no hay elementos. | `FALSE` |
| `columnas_recurso` | Columnas que se evalúan sobre el recurso y no sobre cada elemento. | `c(id = "getResourceKey()")` |
| `where` | Condiciones FHIRPath. Se conservan los recursos que cumplen todas. | `NULL` |
| `constantes` | Lista con nombres de constantes, que se usan como `%nombre`. | `NULL` |
| `nombre` | Nombre de la vista. | `NULL` |

**Devuelve:** Vista de clase `fhir_vista`.

```r
vista <- vista_crear("Patient", c(sexo = "gender"))
vista
#> <ViewDefinition>
#>   Recurso: Patient
#>   Columnas (2): id, sexo
```

#### `vista_leer()`

Lee y valida un `ViewDefinition` de un archivo, un texto o una lista.

**En inglés:** `view_read()` · **Desde:** 0.5.1

| Argumento | Qué acepta | Por defecto |
|---|---|---|
| `x` | Texto JSON, ruta de un archivo `.json` o lista de R. | obligatorio |
| `validar` | Si es `TRUE`, valida la vista antes de usarla. | `TRUE` |

**Devuelve:** Vista de clase `fhir_vista`.

```r
vista_leer('{"resource":"Patient","select":[{"column":[{"name":"id","path":"id"}]}]}')
#> <ViewDefinition>
#>   Recurso: Patient
#>   Columnas (1): id
```

#### `vista_validar()`

Comprueba la estructura y las expresiones. Informa todos los problemas juntos.

**En inglés:** `view_validate()` · **Desde:** 0.5.1

| Argumento | Qué acepta | Por defecto |
|---|---|---|
| `vista` | `ViewDefinition` en cualquier forma que acepte `vista_leer()`. | obligatorio |

**Devuelve:** La vista, invisible, o un error `fhirviews_error_vista`.

```r
vista_validar(vista)
```

#### `vista_json()`

Convierte la vista en JSON para guardarla o compartirla.

**En inglés:** `view_json()` · **Desde:** 0.5.1

| Argumento | Qué acepta | Por defecto |
|---|---|---|
| `vista` | `ViewDefinition` en cualquier forma que acepte `vista_leer()`. | obligatorio |
| `bonito` | Si es `TRUE`, escribe el JSON con sangrías. | `TRUE` |

**Devuelve:** Texto JSON.

```r
vista_json(vista, bonito = FALSE)
#> {"resourceType":"ViewDefinition","status":"active","resource":"Patient","select":[{"column":[{"name":"id","path":"getResourceKey()"},{"name":"sexo","path":"gender"}]}]}
```

#### `vista_catalogo()`

Lista las ocho vistas incluidas.

**En inglés:** `view_catalog()` · **Desde:** 0.5.1

No tiene argumentos.

**Devuelve:** `data.frame` con `nombre`, `recurso`, `titulo` y `descripcion`.

```r
vista_catalogo()[, c("nombre", "recurso")]
#>                     nombre            recurso
#> 1                 alergias AllergyIntolerance
#> 2             diagnosticos          Condition
#> 3               encuentros          Encounter
#> 4           inmunizaciones       Immunization
#> 5             medicamentos  MedicationRequest
#> 6 notificacion_obligatoria          Condition
#> 7                pacientes            Patient
#> 8           signos_vitales        Observation
```

#### `vista_plantilla()`

Devuelve una vista del catálogo y permite cambiar sus constantes.

**En inglés:** `view_template()` · **Desde:** 0.5.1

| Argumento | Qué acepta | Por defecto |
|---|---|---|
| `nombre` | Nombre de la vista en `vista_catalogo()`. | obligatorio |
| `constantes` | Lista con los valores nuevos de constantes que la vista ya tiene. | `NULL` |

**Devuelve:** Vista de clase `fhir_vista`.

```r
vista_plantilla("notificacion_obligatoria", constantes = list(codigos = "A90,A91"))
#> <ViewDefinition> notificacion_obligatoria
#>   Recurso: Condition
#>   Columnas (9): id, paciente, cie10, categoria, descripcion, inicio, registro, verificacion, origen_cie10
#>   Condiciones: code.coding.where(system = %sistema_cie10 and %codigos.contains(code.substring(0, 3))).exists() or code.coding.where((',' & %sistemas_cie10_nacionales & ',').contains(',' & system & ',') and %codigos.contains(code.substring(0, 3))).exists()
```

#### `vista_con_valueset()`

Añade a una vista el filtro por los códigos de un `ValueSet`.

**En inglés:** `view_with_valueset()` · **Desde:** 0.5.1

| Argumento | Qué acepta | Por defecto |
|---|---|---|
| `vista` | `ViewDefinition` en cualquier forma que acepte `vista_leer()`. | obligatorio |
| `expansion` | `data.frame` con `system` y `code`, como el de `tx_expandir()`. | obligatorio |
| `ruta` | Expresión FHIRPath que lleva al `Coding` que se compara. | `"code.coding"` |
| `nombre` | Prefijo de las constantes que se añaden. | `"vs"` |
| `columna` | Con `NULL` filtra; con un nombre, añade una columna lógica en lugar de filtrar. | `NULL` |

**Devuelve:** La vista modificada.

```r
codigos <- data.frame(system = "http://hl7.org/fhir/sid/icd-10", code = c("A90", "A91"))
vista_con_valueset(vista_crear("Condition", c(texto = "code.text")), codigos)
#> <ViewDefinition>
#>   Recurso: Condition
#>   Columnas (2): id, texto
#>   Condiciones: code.coding.where(system = %vs_sistema and %vs_codigos.contains('|' & code & '|')).exists()
```

### Ejecutar vistas

#### `vista_ejecutar()`

Aplica una vista a los recursos con el motor V8. Es la función principal.

**En inglés:** `view_run()` · **Desde:** 0.5.1

| Argumento | Qué acepta | Por defecto |
|---|---|---|
| `recursos` | Recursos en cualquier forma que acepte `fhir_recursos()`: listas, Bundle, texto JSON o rutas de archivo. | obligatorio |
| `vista` | `ViewDefinition` en cualquier forma que acepte `vista_leer()`. | obligatorio |
| `validar` | Si es `TRUE`, valida la vista antes de usarla. | `TRUE` |
| `servidor` | Dirección del servidor de donde salieron los datos. Evita confundir pacientes de servidores distintos. Desde 0.6.0.9000. | `NULL` |

**Devuelve:** `data.frame` con una columna por `column` de la vista.

```r
caso <- system.file("extdata", "caso_clinico.ndjson", package = "fhirviews")
vista_ejecutar(caso, vista)
#>        id sexo
#> 1 patient male
```

#### `vista_ejecutar_lotes()`

Lee NDJSON por bloques y entrega cada tabla a tu función.

**En inglés:** `view_run_batches()` · **Desde:** 0.5.1

| Argumento | Qué acepta | Por defecto |
|---|---|---|
| `archivos` | Rutas NDJSON, incluidas `.ndjson.gz`. | obligatorio |
| `vista` | `ViewDefinition` en cualquier forma que acepte `vista_leer()`. | obligatorio |
| `procesar` | Función `function(tabla, bloque)`. Su resultado se descarta. | obligatorio |
| `tamano_lote` | Máximo de líneas por bloque. | `10000L` |
| `estricto` | Exige `type` en cada columna y valida cada valor antes de entregar el bloque. | `FALSE` |
| `servidor` | Dirección del servidor de donde salieron los datos. Evita confundir pacientes de servidores distintos. Desde 0.6.0.9000. | `NULL` |

**Devuelve:** Lista invisible con `bloques`, `recursos` y `filas`.

```r
t <- vista_ejecutar_lotes(caso, vista, function(tabla, bloque) NULL, tamano_lote = 30)
unlist(t)
#>  bloques recursos    filas
#>        2       60        1
```

#### `vista_ejecutar_duckdb()`

Traduce la vista a SQL y la ejecuta en DuckDB sobre los archivos. **Experimental.**

**En inglés:** `view_run_duckdb()` · **Desde:** 0.5.1

| Argumento | Qué acepta | Por defecto |
|---|---|---|
| `archivos` | Rutas NDJSON o Parquet (admite comodines), una tabla de `con_db` con la columna `json`, o recursos. | obligatorio |
| `vista` | `ViewDefinition` en cualquier forma que acepte `vista_leer()`. | obligatorio |
| `con_db` | Conexión a DuckDB. Con `NULL` se usa una en memoria. | `NULL` |
| `tabla` | Nombre de la tabla de DuckDB donde se guarda el resultado, en lugar de traerlo a R. | `NULL` |
| `diferido` | Si es `TRUE`, devuelve una consulta diferida de dbplyr. | `FALSE` |
| `servidor` | Dirección del servidor de donde salieron los datos. Evita confundir pacientes de servidores distintos. Desde 0.6.0.9000. | `NULL` |

**Devuelve:** `data.frame`, conexión (con `tabla`) o tabla diferida (con `diferido`).

```r
vista_ejecutar_duckdb(caso, vista)
#>        id sexo
#> 1 patient male
```

#### `vista_duckdb()`

Ejecuta varias vistas con V8 y guarda cada una como tabla, en una transacción.

**En inglés:** `view_duckdb()` · **Desde:** 0.5.1

| Argumento | Qué acepta | Por defecto |
|---|---|---|
| `recursos` | Recursos en cualquier forma que acepte `fhir_recursos()`: listas, Bundle, texto JSON o rutas de archivo. | obligatorio |
| `vistas` | Una vista o una lista con nombres. Cada nombre es una tabla. | obligatorio |
| `con_db` | Conexión DBI. Con `NULL` se crea una base DuckDB en memoria. | `NULL` |
| `sobrescribir` | `TRUE` reemplaza las tablas; `FALSE` agrega filas. | `TRUE` |
| `servidor` | Dirección del servidor de donde salieron los datos. Evita confundir pacientes de servidores distintos. Desde 0.6.0.9000. | `NULL` |

**Devuelve:** La conexión DBI, invisible. Ciérrala al terminar.

```r
db <- vista_duckdb(caso, list(pacientes = vista))
DBI::dbGetQuery(db, "SELECT count(*) AS n FROM pacientes")
#>   n
#> 1 1
DBI::dbDisconnect(db)
```

#### `vista_sql()`

Devuelve el SQL de DuckDB de una vista, sin ejecutarlo. **Experimental.**

**En inglés:** `view_sql()` · **Desde:** 0.5.1

| Argumento | Qué acepta | Por defecto |
|---|---|---|
| `vista` | `ViewDefinition` en cualquier forma que acepte `vista_leer()`. | obligatorio |
| `desde` | Archivos, o nombre de una tabla con la columna `json`. | `"recursos"` |
| `servidor` | Dirección del servidor de donde salieron los datos. Evita confundir pacientes de servidores distintos. Desde 0.6.0.9000. | `NULL` |

**Devuelve:** Texto de clase `fhir_sql`.

```r
nchar(vista_sql(vista)) > 0
#> [1] TRUE
```

#### `vista_fhirpath()`

Evalúa una expresión FHIRPath. Sirve para probarla antes de ponerla en una vista.

**En inglés:** `view_fhirpath()` · **Desde:** 0.5.1

| Argumento | Qué acepta | Por defecto |
|---|---|---|
| `recursos` | Recursos en cualquier forma que acepte `fhir_recursos()`: listas, Bundle, texto JSON o rutas de archivo. | obligatorio |
| `expresion` | Texto con la expresión FHIRPath. | obligatorio |
| `variables` | Lista con nombres de variables, que se usan como `%nombre`. | `list()` |
| `simplificar` | Si es `TRUE` y hay un valor simple por recurso, devuelve un vector. | `TRUE` |
| `servidor` | Dirección del servidor de donde salieron los datos. Evita confundir pacientes de servidores distintos. Desde 0.6.0.9000. | `NULL` |

**Devuelve:** Vector, o lista con un elemento por recurso.

```r
vista_fhirpath(list(resourceType = "Patient", gender = "male"), "gender")
#> [1] "male"
```

### Construir recursos desde tablas o SQL

#### `fhir_mapa()`

Declara a qué campo FHIR va cada columna.

**En inglés:** `fhir_mapping()` · **Desde:** 0.5.1

| Argumento | Qué acepta | Por defecto |
|---|---|---|
| `recurso` | Uno de los tipos de `fhir_mapa_recursos()`. | obligatorio |
| `campos` | Vector con nombres: destino FHIR = columna de origen. | `character()` |
| `constantes` | Lista con nombres: destino FHIR = valor fijo para todas las filas. | `list()` |
| `referencias` | Vector con nombres: destino `.reference` = tipo al que apunta. | `character()` |

**Devuelve:** Mapeo de clase `fhir_mapa`.

```r
mapa <- fhir_mapa("Patient", c(id = "pid", gender = "sexo"))
class(mapa)
#> [1] "fhir_mapa"
```

#### `fhir_mapa_recursos()`

Lista los 143 tipos que se pueden construir y su nivel de prueba.

**En inglés:** `fhir_mapping_resources()` · **Desde:** 0.6.0.9000

No tiene argumentos.

**Devuelve:** `data.frame` con `recurso` y `nivel`.

```r
table(fhir_mapa_recursos()$nivel)
#>
#>    general verificado
#>        124         19
```

#### `fhir_mapa_campos()`

Lista los destinos posibles de un recurso.

**En inglés:** `fhir_mapping_fields()` · **Desde:** 0.6.0.9000

| Argumento | Qué acepta | Por defecto |
|---|---|---|
| `recurso` | Uno de los tipos de `fhir_mapa_recursos()`. | obligatorio |
| `profundidad` | Cuántos objetos se abren para llegar a un campo, de 0 a 5. | `2` |
| `obligatorios` | Si es `TRUE`, solo devuelve lo obligatorio. | `FALSE` |

**Devuelve:** `data.frame` con el campo, tipo, cardinalidad, referencias y `ValueSet`.

```r
fhir_mapa_campos("Encounter", obligatorios = TRUE)[, 1:4]
#>    campo   tipo min max
#> 1     id     id   0   1
#> 2 status   code   1   1
#> 3  class Coding   1   1
```

#### `fhir_mapa_codigos()`

Lista los códigos que admite un campo con ValueSet obligatorio.

**En inglés:** `fhir_mapping_codes()` · **Desde:** 0.6.0.9000

| Argumento | Qué acepta | Por defecto |
|---|---|---|
| `recurso` | Uno de los tipos de `fhir_mapa_recursos()`. | obligatorio |
| `campo` | Destino u objeto, por ejemplo `"status"`. | obligatorio |

**Devuelve:** `data.frame` con el código y su sistema.

```r
fhir_mapa_codigos("Patient", "gender")
#>    codigo                                   sistema
#> 1    male http://hl7.org/fhir/administrative-gender
#> 2  female http://hl7.org/fhir/administrative-gender
#> 3   other http://hl7.org/fhir/administrative-gender
#> 4 unknown http://hl7.org/fhir/administrative-gender
```

#### `fhir_mapa_revisar()`

Revisa toda la tabla y devuelve las filas con problemas.

**En inglés:** `fhir_mapping_check()` · **Desde:** 0.6.0.9000

| Argumento | Qué acepta | Por defecto |
|---|---|---|
| `datos` | `data.frame` con una fila por recurso. | obligatorio |
| `mapa` | Mapeo creado con `fhir_mapa()`. | obligatorio |
| `max_errores` | Máximo de problemas que se devuelven. `Inf` los devuelve todos. | `100` |

**Devuelve:** `data.frame` con `fila`, `id`, `campo` y `mensaje`. Sin filas, todo está bien.

```r
fhir_mapa_revisar(data.frame(pid = c("p1", "p2"), sexo = c("male", "M")), mapa)
#>   fila id  campo
#> 1    2 p2 gender
#>                                                                                                                      mensaje
#> 1 El codigo o par system/code no pertenece al ValueSet requerido "http://hl7.org/fhir/ValueSet/administrative-gender|4.0.1".
```

#### `fhir_desde_tabla()`

Construye un recurso por fila de un `data.frame`.

**En inglés:** `fhir_from_table()` · **Desde:** 0.5.1

| Argumento | Qué acepta | Por defecto |
|---|---|---|
| `datos` | `data.frame` con una fila por recurso. | obligatorio |
| `mapa` | Mapeo creado con `fhir_mapa()`. | obligatorio |
| `componente` | Componente creado con `fhir_componente_rust()`. Con `NULL` se comprueba en R. | `NULL` |

**Devuelve:** Recursos `fhir_recursos`.

```r
fhir_desde_tabla(data.frame(pid = "p1", sexo = "male"), mapa)
#> <fhir_recursos> 1 recurso
#>   Patient: 1
```

#### `fhir_desde_sql()`

Ejecuta una consulta por DBI y construye un recurso por fila.

**En inglés:** `fhir_from_sql()` · **Desde:** 0.5.1

| Argumento | Qué acepta | Por defecto |
|---|---|---|
| `con_db` | Conexión DBI abierta. | obligatorio |
| `sql` | Consulta que da una fila por recurso. | obligatorio |
| `mapa` | Mapeo creado con `fhir_mapa()`. | obligatorio |
| `parametros` | Lista de parámetros que enlaza el controlador DBI. | `NULL` |
| `componente` | Componente creado con `fhir_componente_rust()`. Con `NULL` se comprueba en R. | `NULL` |

**Devuelve:** Recursos `fhir_recursos`.

```r
db <- DBI::dbConnect(RSQLite::SQLite(), ":memory:")
fhir_desde_sql(db, "SELECT ? AS pid, 'male' AS sexo", mapa, parametros = list("p1"))
#> <fhir_recursos> 1 recurso
#>   Patient: 1
```

#### `fhir_desde_sql_lotes()`

Hace lo mismo por bloques, sin reunir todos los recursos en memoria.

**En inglés:** `fhir_from_sql_batches()` · **Desde:** 0.6.0.9000

| Argumento | Qué acepta | Por defecto |
|---|---|---|
| `con_db` | Conexión DBI abierta. | obligatorio |
| `sql` | Consulta que da una fila por recurso. | obligatorio |
| `mapa` | Mapeo creado con `fhir_mapa()`. | obligatorio |
| `procesar` | Función `function(recursos, bloque)`. Usa esto o `archivo`, no los dos. | `NULL` |
| `archivo` | NDJSON de salida. Solo se reemplaza si toda la consulta termina bien. | `NULL` |
| `tamano_lote` | Máximo de filas por bloque. | `10000L` |
| `parametros` | Lista de parámetros que enlaza el controlador DBI. | `NULL` |
| `componente` | Componente creado con `fhir_componente_rust()`. Con `NULL` se comprueba en R. | `NULL` |

**Devuelve:** Lista invisible con `bloques` y `recursos`.

```r
sql <- "SELECT 'p1' AS pid, 'male' AS sexo UNION ALL SELECT 'p2', 'female'"
unlist(fhir_desde_sql_lotes(db, sql, mapa, archivo = tempfile(), tamano_lote = 1))
#>  bloques recursos
#>        2        2
DBI::dbDisconnect(db)
```

#### `fhir_componente_rust()`

Selecciona el validador estructural externo en Rust. Es opcional.

**En inglés:** `fhir_rust_component()` · **Desde:** 0.5.1

| Argumento | Qué acepta | Por defecto |
|---|---|---|
| `binario` | Ruta del ejecutable compilado. | obligatorio |
| `fallback` | Si es `TRUE`, avisa y comprueba con R cuando el componente falla. | `TRUE` |
| `tiempo` | Límite de segundos de cada proceso, de 1 a 3600. | `60L` |

**Devuelve:** Objeto `fhir_componente_rust`. No se ejecuta hasta construir recursos.

```r
componente <- fhir_componente_rust("ruta/fhirviews-rust-validator", fallback = FALSE)
```

### Terminologías

#### `tx_expandir()`

Pide la lista de códigos de un `ValueSet` (`$expand`).

**En inglés:** `tx_expand()` · **Desde:** 0.5.1

| Argumento | Qué acepta | Por defecto |
|---|---|---|
| `con` | Conexión creada con `fhir_conectar()`. | obligatorio |
| `valueset` | URL canónica del `ValueSet`, o el recurso como lista, JSON o archivo. | obligatorio |
| `filtro` | Texto para filtrar los códigos por nombre. | `NULL` |
| `max` | Máximo de códigos que se descargan. | `Inf` |
| `tamano_pagina` | Códigos por petición. | `1000L` |
| `parametros` | Lista con nombres de parámetros adicionales. Útil para nombres como `"subject:Patient"`. | `list()` |

**Devuelve:** `data.frame` con `system`, `code` y `display`.

```r
tx_expandir(con, "https://example.org/fhir/ValueSet/dengue")[, c("code", "display")]
#>   code                         display
#> 1  A90 Dengue fever [classical dengue]
#> 2  A91       Dengue haemorrhagic fever
```

#### `tx_buscar_codigo()`

Busca el nombre y las propiedades de un código (`$lookup`).

**En inglés:** `tx_lookup()` · **Desde:** 0.5.1

| Argumento | Qué acepta | Por defecto |
|---|---|---|
| `con` | Conexión creada con `fhir_conectar()`. | obligatorio |
| `sistema` | URL del sistema de códigos, por ejemplo `"http://loinc.org"`. | obligatorio |
| `codigo` | Código que se consulta. | obligatorio |
| `version` | Versión del sistema de códigos. | `NULL` |
| `propiedades` | Propiedades que se piden. | `NULL` |

**Devuelve:** Lista con `display`, `designaciones`, `propiedades` y otros datos.

```r
tx_buscar_codigo(con, "http://hl7.org/fhir/sid/icd-10", "A90")$display
#> [1] "Dengue fever [classical dengue]"
```

#### `tx_validar_codigo()`

Pregunta si cada código pertenece a un `ValueSet` (`$validate-code`).

**En inglés:** `tx_validate_code()` · **Desde:** 0.5.1

| Argumento | Qué acepta | Por defecto |
|---|---|---|
| `con` | Conexión creada con `fhir_conectar()`. | obligatorio |
| `valueset` | URL canónica del `ValueSet`, o el recurso como lista, JSON o archivo. | obligatorio |
| `sistema` | URL del sistema de códigos, por ejemplo `"http://loinc.org"`. | obligatorio |
| `codigo` | Vector de códigos. | obligatorio |
| `display` | Nombres que el servidor también comprueba. | `NULL` |
| `lote` | Si es `TRUE`, envía hasta 100 códigos por petición cuando es posible. | `TRUE` |

**Devuelve:** `data.frame` con `sistema`, `codigo`, `valido`, `display` y `mensaje`.

```r
tx_validar_codigo(con, "https://example.org/fhir/ValueSet/dengue",
                  "http://hl7.org/fhir/sid/icd-10", c("A90", "J00"),
                  lote = FALSE)[, c("codigo", "valido")]
#>   codigo valido
#> 1    A90   TRUE
#> 2    J00  FALSE
```

### Motor, conformidad y RStudio

#### `vista_conformidad()`

Ejecuta el banco oficial de pruebas de SQL on FHIR.

**En inglés:** `view_conformance()` · **Desde:** 0.5.1

| Argumento | Qué acepta | Por defecto |
|---|---|---|
| `archivos` | Archivos de prueba, por ejemplo `"basic.json"`. Con `NULL`, todos. | `NULL` |
| `descargar` | Si es `TRUE`, descarga el banco de GitHub. | `FALSE` |
| `ref` | Rama, etiqueta o commit que se descarga. | `"main"` |
| `directorio` | Carpeta con tu propia copia del banco. | `NULL` |
| `informe` | Ruta de un JSON donde se guarda el informe. | `NULL` |
| `motor` | Motor que ejecuta las vistas. | `c("v8", "duckdb")` |

**Devuelve:** `data.frame` con una fila por prueba.

```r
vista_conformidad("basic.json")
#> Banco de pruebas de SQL on FHIR (FHIR/sql-on-fhir.js@6677c20, 2026-07-09)
#> fhirviews 0.6.0.9000 · fhirpath.js 5.2.2
#>
#>   shareable       11 de  11 aprobadas
#>   total           11 de  11 aprobadas
```

#### `fhirviews_motor()`

Dice qué motor FHIRPath se usa y sus versiones.

**En inglés:** `fhirviews_engine()` · **Desde:** 0.5.1

No tiene argumentos.

**Devuelve:** Lista con el motor y las versiones.

```r
fhirviews_motor()
#> Motor de FHIRPath: v8
#> fhirpath.js:       5.2.2
#> V8:                12.4.254.21
```

#### `fhirviews_version_fhirpath()`

Versión de fhirpath.js incluida, sin iniciar V8.

**En inglés:** `fhirviews_fhirpath_version()` · **Desde:** 0.5.1

No tiene argumentos.

**Devuelve:** Texto.

```r
fhirviews_version_fhirpath()
#> [1] "5.2.2"
```

#### `addin_peticion()`

Addin de RStudio: ejecuta la petición seleccionada. No hace falta llamarlo desde el código.

**En inglés:** `addin_request()` · **Desde:** 0.5.1

No tiene argumentos.

**Devuelve:** `NULL`, invisible.

#### `addin_vista()`

Addin de RStudio: ejecuta el `ViewDefinition` seleccionado en el servidor activo. Baja como máximo cinco páginas.

**En inglés:** `addin_view()` · **Desde:** 0.5.1

No tiene argumentos.

**Devuelve:** `NULL`, invisible.

### Opciones globales

| Opción | Qué hace | Por defecto |
|---|---|---|
| `fhirviews.idioma` o `fhirviews.language` | Idioma de los mensajes: `"es"` o `"en"` | El de R |
| `fhirviews.mostrar_detalles` o `fhirviews.show_details` | Muestra en los errores lo que respondió el servidor | `FALSE` |
| `fhirviews.mostrar_consulta` o `fhirviews.show_query` | Muestra los valores de la consulta en los errores | `FALSE` |
| `fhirviews.addin_paginas` o `fhirviews.addin_pages` | Páginas que baja el addin de vistas | `5` |
| `fhirviews.extensiones_duckdb` o `fhirviews.duckdb_extensions` | Carpeta local de extensiones de DuckDB, para [trabajar sin internet](#trabajar-con-duckdb). Desde 0.6.0.9000 | `NULL` |
| `fhirviews.sql_profundidad` o `fhirviews.sql_depth` | Niveles de `repeat` que traduce a SQL | `12` |

## Formatos de entrada y salida

| Formato | Entrada | Salida |
|---|---|---|
| Lista de R con `resourceType` | `fhir_recursos()` y todas las que reciben recursos | `fhir_leer()` |
| JSON: un recurso, un Bundle o un arreglo | `fhir_recursos()`, texto o archivo `.json` | `fhir_escribir(formato = "json")`, un arreglo |
| NDJSON y `.ndjson.gz` | `fhir_recursos()`, `vista_ejecutar_lotes()`, `vista_ejecutar_duckdb()` | `fhir_escribir()`; `fhir_exportar()` descarga NDJSON |
| Parquet | `vista_ejecutar_duckdb()` | DuckDB, con tu propio `COPY` |
| `data.frame` o consulta DBI | `fhir_desde_tabla()`, `fhir_desde_sql()` | `vista_ejecutar()`, `vista_duckdb()` |
| `ViewDefinition` en JSON | `vista_leer()` | `vista_json()` |
| XML | No se admite | No se admite |

Un NDJSON es un recurso por línea, sin comas entre líneas:

```r
datos <- data.frame(id = c("o1", "o2"), paciente = c("p1", "p2"), valor = c("98.00", "131.0"))
mapa <- fhir_mapa("Observation", c(
  id = "id", "subject.reference" = "paciente", "valueQuantity.value" = "valor"
), constantes = list(status = "final", "code.text" = "Glucosa"),
referencias = c("subject.reference" = "Patient"))
ruta <- tempfile(fileext = ".ndjson")
fhir_escribir(fhir_desde_tabla(datos, mapa), ruta)
writeLines(readLines(ruta))
#> {"resourceType":"Observation","id":"o1","subject":{"reference":"Patient/p1"},"valueQuantity":{"value":98.00},"status":"final","code":{"text":"Glucosa"}}
#> {"resourceType":"Observation","id":"o2","subject":{"reference":"Patient/p2"},"valueQuantity":{"value":131.0},"status":"final","code":{"text":"Glucosa"}}
```

Fíjate en `98.00`: el valor entró como texto y conserva sus dos decimales. Una
vista guardada tiene esta forma:

```r
cat(vista_json(vista_crear("Observation", c(valor = "value.ofType(Quantity).value"))))
#> {
#>   "resourceType": "ViewDefinition",
#>   "status": "active",
#>   "resource": "Observation",
#>   "select": [
#>     {
#>       "column": [
#>         {
#>           "name": "id",
#>           "path": "getResourceKey()"
#>         },
#>         {
#>           "name": "valor",
#>           "path": "value.ofType(Quantity).value"
#>         }
#>       ]
#>     }
#>   ]
#> }
```

**Tipos de R en la tabla.** `boolean` pasa a lógico; `integer`, `positiveInt` y
`unsignedInt`, a entero; `decimal`, a numérico; lo demás queda como texto. Las
fechas quedan como texto ISO 8601. Una columna con `collection: true` es una lista.

## Errores frecuentes

Cada bloque provoca el error de verdad, con la 0.6.0.9000. En las versiones
anteriores algún texto puede cambiar.

### Los más habituales

#### La ruta del archivo no existe

```r
vista_ejecutar("mis-datos.ndjson", vista_plantilla("pacientes"))
#> Error:
#> ! No se encontró el archivo 'mis-datos.ndjson'.
#> ℹ Directorio de trabajo: '/tmp/Rtmp6YOPyA/k370c7f2081c12c'.
```

**Causa y solución:** R busca en el directorio de trabajo. Mira `getwd()` o usa la ruta completa.

#### Una columna devuelve varios valores

```r
caso <- system.file("extdata", "caso_clinico.ndjson", package = "fhirviews")
vista_ejecutar(caso, vista_crear("Patient", c(nombre = "name.given")))
#> Error:
#> ! La columna nombre devolvió varios valores para una fila.
#> ✖ `name.given` dio `["Luis","Alberto"]`.
#> ℹ Usa `"collection": true` para guardar todos los valores, o una expresión que devuelva
#>   uno solo (por ejemplo con `first()`).
```

**Causa y solución:** Una celda admite un valor. Usa `first()`, `join(' ')`, `por_cada` o `collection: true`.

#### El nombre de la columna no es válido

```r
vista_ejecutar(caso, vista_crear("Patient", c("fecha nac" = "birthDate")))
#> Error:
#> ! El ViewDefinition no es válido.
#> ✖ El nombre de columna "fecha nac" (select[1].column[2]) no es válido: debe empezar con
#>   una letra y usar solo letras, números y _.
```

**Causa y solución:** Empieza con una letra y usa letras, números y `_`. Sin espacios ni tildes.

#### La ruta tiene un error de escritura (aviso)

```r
vista_validar(vista_crear("Patient", c(nacimiento = "birthDat")))
#> Warning: El ViewDefinition usa elementos que no existen en FHIR R4.
#> ! select[1].column[2].path: birthDat no es un elemento de <Patient> (`birthDat`).
#> ℹ Esas rutas no devuelven valores: revisa la ortografía.
#> El ViewDefinition usa elementos que no existen en FHIR R4.
#> ! select[1].column[2].path: birthDat no es un elemento de <Patient> (`birthDat`).
#> ℹ Esas rutas no devuelven valores: revisa la ortografía.
```

**Causa y solución:** No es un error: la columna saldría vacía. Corrige la ruta. El aviso sale una vez al crear la vista y otra al validarla.

#### La vista no está en el catálogo

```r
vista_plantilla("paciente")
#> Error in `vista_plantilla()`:
#> ! No hay una vista llamada "paciente" en el catálogo.
#> ℹ Vistas disponibles: "alergias", "diagnosticos", "encuentros", "inmunizaciones",
#>   "medicamentos", "notificacion_obligatoria", "pacientes", and "signos_vitales".
```

**Causa y solución:** Usa un nombre de `vista_catalogo()`.

#### Falta una columna del mapeo

```r
mapa <- fhir_mapa("Patient", c(id = "id", gender = "sexo", birthDate = "nacimiento"))
fhir_desde_tabla(data.frame(id = "p1", sexo = "female"), mapa)
#> Error:
#> ! Faltan columnas requeridas por el mapeo: "nacimiento".
```

**Causa y solución:** El valor de cada elemento de `campos` es el nombre exacto de una columna.

#### El código no está en el ValueSet

```r
fhir_desde_tabla(data.frame(id = "p1", sexo = "F", nacimiento = "1990-05-01"), mapa)
#> Error:
#> ! El codigo o par system/code no pertenece al ValueSet requerido
#>   "http://hl7.org/fhir/ValueSet/administrative-gender|4.0.1".
#> Fila 1.
#> Destino "gender".
```

**Causa y solución:** FHIR exige `female`, no `F`. Consulta `fhir_mapa_codigos()` y traduce la columna.

#### El id se repite

```r
fhir_desde_tabla(data.frame(
  id = c("p1", "p1"), sexo = "female", nacimiento = "1990-05-01"
), mapa)
#> Error:
#> ! Cada fila debe producir un id no vacio y unico.
#> Fila 2.
#> Destino "id".
```

**Causa y solución:** Cada fila es un recurso. Agrupa antes la consulta y usa columnas de lista para lo repetido.

#### La fecha no tiene formato FHIR

```r
fhir_desde_tabla(data.frame(id = "p1", sexo = "female", nacimiento = "30/07/2001"), mapa)
#> Error:
#> ! Fecha u hora FHIR no valida.
#> Fila 1.
#> Destino "birthDate".
```

**Causa y solución:** Usa `2001-07-30` o un objeto `Date`. Si hay hora, añade la zona, como `-05:00`.

#### El destino no existe

```r
fhir_mapa("Patient", c(id = "id", genero = "sexo"))
#> Error:
#> ! El destino no existe en FHIR R4.
#> Destino "genero".
```

**Causa y solución:** Los destinos usan los nombres JSON de FHIR. Búscalos con `fhir_mapa_campos()`.

#### Falta un campo obligatorio

```r
mapa_obs <- fhir_mapa("Observation", c(id = "id"), constantes = list(status = "final"))
fhir_desde_tabla(data.frame(id = "o1"), mapa_obs)
#> Error:
#> ! Falta un campo obligatorio o hay tipos de eleccion incompatibles.
#> Fila 1.
#> Destino "code".
```

**Causa y solución:** `Observation` exige `code`. Añade, por ejemplo, `code.text` como constante o columna.

#### La referencia ya trae el tipo

```r
mapa_ref <- fhir_mapa("Observation", c(id = "id", "subject.reference" = "persona"),
  constantes = list(status = "final", "code.text" = "Glucosa"),
  referencias = c("subject.reference" = "Patient"))
fhir_desde_tabla(data.frame(id = "o1", persona = "Patient/p1"), mapa_ref)
#> Error:
#> ! La referencia necesita una clave FHIR valida.
#> Fila 1.
#> Destino "subject.reference".
```

**Causa y solución:** `referencias` añade `Patient/`. Entrega solo la clave: `p1`.

#### El texto no está en UTF-8

```r
mapa_nombre <- fhir_mapa("Patient", c(id = "id", "name[0].family" = "apellido"))
fhir_desde_tabla(data.frame(id = "p1", apellido = "Mu\xf1oz"), mapa_nombre)
#> Error:
#> ! El texto no está en UTF-8.
#> ℹ Convierte la columna con `iconv()` o indica la codificación al conectar con la base
#>   de datos.
#> Fila 1.
#> Destino "name[0].family".
```

**Causa y solución:** Convierte la columna: `iconv(x, "latin1", "UTF-8")`.

#### El modo estricto pide el tipo

```r
vista_ejecutar_lotes(caso, vista_crear("Patient", c(sexo = "gender")),
                     function(tabla, bloque) NULL, estricto = TRUE)
#> Error:
#> ! No se pudo completar el bloque 0 en la fase "esquema". Columna id. Declare
#>   type para esta columna.
```

**Causa y solución:** `vista_crear()` no declara tipos. Escribe la vista con `type` en cada columna y léela con `vista_leer()`.

#### DuckDB no traduce la expresión

```r
vista_ejecutar_duckdb(caso, vista_crear("Patient", c(x = "name.repeat(given)")))
#> Error:
#> ! No se puede traducir `name.repeat(given)` a SQL.
#> ✖ La función `repeat()` no está en el subconjunto de FHIRPath que se traduce a SQL.
#> ℹ Usa `vista_ejecutar()`, que evalúa FHIRPath completo con fhirpath.js.
```

**Causa y solución:** Ese motor cubre una parte de FHIRPath. Usa `vista_ejecutar()`.

#### El JSON repite un nombre

```r
fhir_recursos_estrictos('{"resourceType":"Patient","id":"a","id":"b"}')
#> Error:
#> ! Strict JSON input rejected: duplicate_member.
```

**Causa y solución:** El archivo es ambiguo: corrígelo en el origen. `fhir_recursos()` no lo detecta. Este mensaje sale en inglés en los dos idiomas.

#### Los datos vienen de dos servidores (aviso)

```r
dos <- c(
  '{"resourceType":"Observation","subject":{"reference":"https://a.example/fhir/Patient/p"}}',
  '{"resourceType":"Observation","subject":{"reference":"https://b.example/fhir/Patient/p"}}'
)
vista_ejecutar(dos, vista_crear("Observation", c(paciente = "subject.getReferenceKey(Patient)")))$paciente
#> Warning: Hay referencias a 2 servidores: <https://a.example/fhir> and <https://b.example/fhir>.
#> ! El mismo id en dos servidores da la misma clave.
#> ℹ Indica el de tus datos con `servidor`.
#> [1] "p" "p"
```

**Causa y solución:** Las dos `p` pueden ser personas distintas. Procesa cada servidor por separado con `servidor`.

#### El servidor no responde

```r
fhir_conectar("http://localhost:9/fhir", tiempo = 2)
#> Error:
#> ! No se pudo conectar con el servidor FHIR.
#> ✖ GET http://localhost:9/fhir/metadata
#> ℹ Failed to perform HTTP request. Caused by error in `curl::curl_fetch_memory()`: !
#>   Could not connect to server [localhost]: Failed to connect to localhost port 9 after
#>   0 ms: Could not connect to server
```

**Causa y solución:** Revisa la dirección, la red, la VPN o el proxy. La URL base no lleva `/metadata`.

#### El recurso no existe

```r
fhir_leer(con, "Patient/no-existe")
#> Error:
#> ! El servidor respondió 404 Not Found.
#> ✖ GET http://localhost:8099/fhir/Patient/no-existe
```

**Causa y solución:** Comprueba el tipo y el `id`. Con un 401 o 403 falta permiso; con 405 o 501, el servidor no admite la operación.

### Otros problemas

| Qué pasa | Qué hacer |
|---|---|
| `could not find function "fhir_subir"` | La función es de 0.6.0.9000 y tienes 0.5.1 o 0.6.0. Mira la columna **Desde** de la [referencia](#referencia-de-funciones). |
| `7.10` se convierte en `7.1` | R guarda números sin ceros finales. Trae el valor como texto con un `CAST` en la consulta. |
| Hay más filas que recursos | Abriste una lista con `por_cada`, o dos listas a la vez. Cuenta `id` distintos. |
| Una columna sale toda en `NA` | Prueba la ruta con `vista_fhirpath()`. Los elementos de elección se escriben `value.ofType(Quantity)`, no `valueQuantity`. |
| El servidor rechaza una referencia | El recurso de destino todavía no existe. Sube los dos en la misma llamada a `fhir_subir()`. |
| `fhir_search()` se comporta de otra forma | El paquete fhircrackr exporta una función con ese nombre. Escribe `fhirviews::fhir_search()`. |
| DuckDB no carga la extensión `json` | Sin internet, indica una [caché local](#trabajar-con-duckdb). Con un duckdb compilado con `libc++` no se puede: usa `vista_ejecutar()`. |

### Capturar los errores en un programa

Todos heredan de `fhirviews_error`. Los nombres de las clases y de sus campos están
en español en los dos idiomas.

| Clase | Cuándo aparece |
|---|---|
| `fhirviews_error_vista` | La vista no es válida o una columna da varios valores. |
| `fhirviews_error_mapeo` | Un dato no encaja en el mapeo. Trae `fila` y `campo` cuando se conocen. |
| `fhirviews_error_sql` | La vista no se puede traducir a DuckDB. |
| `fhirviews_error_conexion` | El servidor no responde. |
| `fhirviews_error_http`, `fhirviews_error_http_404` | El servidor respondió con un error. `outcome` guarda el detalle. |
| `fhirviews_error_version` | El recurso cambió desde que lo leíste. |
| `fhirviews_error_lotes`, `fhirviews_error_esquema` | Falló un bloque en modo estricto. |
| `fhirviews_error_json_strict` | El lector estricto rechazó la entrada. |
| `fhirviews_error_codificacion` | Un archivo no está en UTF-8. |
| `fhirviews_error_componente` | Falló el componente Rust con `fallback = FALSE`. |

```r
malos <- data.frame(id = c("p1", "p2"), sexo = c("male", "M"))
tryCatch(
  fhir_desde_tabla(malos, fhir_mapa("Patient", c(id = "id", gender = "sexo"))),
  fhirviews_error_mapeo = function(e) c(fila = e$fila, campo = e$campo)
)
#>     fila    campo
#>      "2" "gender"
```

## Preguntas frecuentes

**¿Necesito saber FHIR para empezar?** No. Usa una vista de `vista_catalogo()`
sobre tu archivo y mira la tabla. Después cambia una columna.

**¿Necesito un servidor?** No. Todo lo que lee archivos funciona sin conexión. El
servidor solo hace falta para las funciones que reciben `con`.

**¿Uso los nombres en español o en inglés?** Los que prefieras, si tienes 0.6.0 o
posterior. En CRAN 0.5.1 solo están los nombres en español.

**¿Mi código de 0.5.1 seguirá funcionando?** Los nombres en español se conservan en
0.6.0 y en la versión de desarrollo. Lee las [novedades](NEWS.md) antes de
actualizar: algunas vistas del catálogo tienen columnas nuevas.

**¿V8 o DuckDB?** Empieza con V8, `vista_ejecutar()`. Pasa a DuckDB cuando el
archivo sea grande y hayas comprobado en una muestra que da la misma tabla.

**¿Puedo convertir una vista en un mapeo para volver a FHIR?** No. Una vista pierde
datos: filtra, junta y elige. El regreso necesita su propio mapeo.

**¿`fhir_validar()` y las comprobaciones locales son lo mismo?** No. El paquete
revisa la estructura base de R4. Los perfiles, las invariantes y la terminología
los revisa el servidor.

**¿Sirve para R5?** No se declara compatibilidad con R5 ni R6.

**¿Los mensajes pueden salir en español?** Sí, si R está en español. Para elegirlo:
`options(fhirviews.idioma = "es")`.

**¿Quita los datos personales?** No. fhirviews copia a la tabla lo que pides.
Decide tú qué columnas incluir y quién puede ver el resultado.

## Seguridad, privacidad y límites

### Antes de usar datos reales

- El paquete no anonimiza, no cifra archivos y no controla quién los lee.
- Las tablas, los NDJSON y los registros de carga pueden contener datos de
  pacientes. Guárdalos en un lugar con acceso controlado.
- No escribas tokens ni secretos en el código. Usa variables de entorno.
- `mensaje`, en el resultado de `fhir_subir()`, puede repetir datos del recurso.
- Prueba primero con datos ficticios y en un servidor de pruebas.

### Fallo de la 0.5.1: los datos originales pueden volver al archivo

**Afecta a la 0.5.1 de CRAN y a las revisiones de GitHub anteriores al 31 de
diciembre de 2026.** Las que instala este README ya están corregidas. Con el
fallo, si cambias recursos con `rapply(how = "replace")` o
`purrr::modify()`, R muestra el valor nuevo, pero `fhir_escribir()` y
`vista_ejecutar()` usan el JSON leído al principio. No hay ningún aviso. Si
ocultas nombres así, **los nombres reales salen en el archivo**.

```r
library(fhirviews)
r <- fhir_recursos('{"resourceType":"Patient","id":"demo-1","gender":"female"}')
cambiado <- rapply(r, function(x) if (x == "female") "unknown" else x,
                   classes = "character", how = "replace")
archivo <- tempfile(fileext = ".ndjson")

fhir_escribir(cambiado, archivo)          # con el fallo sale "female"

seguro <- fhir_recursos(lapply(cambiado, identity))   # descarta el JSON original
fhir_escribir(seguro, archivo)
cat(readLines(archivo))
#> {"resourceType":"Patient","id":"demo-1","gender":"unknown"}
```

Si usas la 0.5.1, pasa los recursos por
`fhir_recursos(lapply(x, identity))` después de cambiarlos y **lee el archivo
escrito** antes de compartirlo. Ese paso no conserva decimales como `72.00`.
Cambiar un recurso con `[[<-` no tiene este fallo. También en las versiones
corregidas, el objeto de R guarda el texto original como atributo: comparte el archivo, no un `.rds`.

### Validación y privacidad

`vista_validar()` revisa una definición de vista. `fhir_validar()` pide al
**servidor** que valide un recurso mediante `$validate`; el alcance de esa
validación depende de los perfiles y capacidades del servidor.

Desde 0.5.0, el atributo `valido` distingue tres resultados:

| Valor | Significado |
|---|---|
| `TRUE` | El servidor devuelve un OperationOutcome completo, sin errores ni problemas fatales, en una respuesta HTTP satisfactoria |
| `FALSE` | El OperationOutcome contiene errores o problemas fatales en una respuesta HTTP satisfactoria |
| `NA` | La operación falla por HTTP o la respuesta no permite determinar la validez |

```r
# Requiere una conexión y un servidor que admita $validate
resultado <- fhir_validar(con, list(resourceType = "Patient", gender = "female"))
if (!isTRUE(attr(resultado, "valido"))) {
  stop("El recurso no tiene una validación positiva del servidor.")
}
```

El estado HTTP queda disponible en `attr(resultado, "estado")`. Una validación
positiva no certifica la calidad clínica de los datos.

Los errores HTTP omiten por defecto el contenido del servidor, que puede
contener información de pacientes. También se ocultan los valores sensibles
de la consulta, incluido `_id`. Para depuración controlada:

```r
options(fhirviews.mostrar_detalles = TRUE)  # contenido del servidor en errores
options(fhirviews.mostrar_consulta = TRUE) # valores completos de la consulta

# Volver al comportamiento predeterminado
options(fhirviews.mostrar_detalles = FALSE, fhirviews.mostrar_consulta = FALSE)
```

Los mensajes salen en español si R está en español y en inglés en los demás
casos. Para elegir el idioma sin cambiar el de R:

```r
options(fhirviews.idioma = "es")  # o "en"
```

Los detalles estructurados siguen disponibles en `error$outcome` al capturar
un error HTTP. Estas opciones no anonimizan recursos, rutas URL ni archivos de
salida: el acceso y almacenamiento de datos clínicos corresponden al entorno
que ejecuta el análisis. Los tokens se mantienen en memoria salvo que se
solicite explícitamente caché en disco con `cache_disco = TRUE`.

### Límites conocidos

- **FHIR R4 y JSON.** El modelo incluido es R4; no se declara compatibilidad
  con R5 ni con recursos XML.
- **FHIRPath.** La evaluación ocurre en V8. La resolución remota con
  `resolve()` está desactivada; las consultas de terminología se realizan con
  las funciones `tx_*` antes de ejecutar la vista.
- **Precisión y fechas.** La evaluación y salida JSON/NDJSON conservan los
  literales decimales de la fuente original. Las columnas numéricas ordinarias
  de R no conservan su escala; modificar recursos con `[[<-` descarta su fuente JSON (mira el [fallo de la 0.5.1](#fallo-de-la-051-los-datos-originales-pueden-volver-al-archivo)).
  Las fechas quedan como texto ISO 8601 para admitir `2025` o `2025-03`.
- **Memoria y esquema.** `vista_ejecutar()` reúne el resultado en memoria;
  el procesamiento por bloques requiere que tu función gestione la salida.
  Los avisos de conversión de tipos deben revisarse antes de persistir datos.
- **DuckDB experimental.** El traductor SQL cubre un subconjunto de FHIRPath.
  Contrasta tus vistas con V8 antes de llevarlas a gran escala.
- **Capacidades del servidor.** SMART, `$validate`, terminología y `$export`
  dependen de la configuración y los permisos del servidor conectado.

Las propuestas y su seguimiento están en
[GitHub Issues](https://github.com/f-slg/fhirviews/issues).

## Lugar en la familia de siete paquetes

Los siete paquetes de R se instalan por separado. El conjunto de fuentes
congeladas abarca cinco de ellos. Solo fhirviews está disponible en CRAN.

| Repositorio | Función |
|---|---|
| [fhircore](https://github.com/f-slg/fhircore) | Metadatos de versiones exactas, identidad/referencia, procedencia y contratos estructurales. |
| [fhirbuild](https://github.com/f-slg/fhirbuild) | Mapeos explícitos y construcción experimental desde formatos/versiones; no convierte universalmente. |
| **fhirviews** | Cliente, FHIRPath, análisis SQL on FHIR y construcción explícita R4 desde tablas. No es un servidor FHIR. |
| [fhiretl](https://github.com/f-slg/fhiretl) | Extracción acotada, ETL con puntos de control/reconciliación y adaptadores probados; los previstos no son conexiones operativas. |
| [fhirsafe](https://github.com/f-slg/fhirsafe) | Seudonimiza un conjunto definido de recursos R4 y mide el riesgo en tablas. Revisa los datos que aún puedan identificar a alguien antes de compartirlos. |
| [fhirstack](https://github.com/f-slg/fhirstack) | Compatibilidad/versiones explícitas, integración sintética y diagnósticos. |
| [fhircdm](https://github.com/f-slg/fhircdm) | Paquete experimental independiente orientado a CDM; OMOP CDM 5.4 es el primer adaptador sintético acotado (tres tablas en main), fuera de la congelación de cinco fuentes, sin validación como CDM de investigación. Ramas de desarrollo verificadas aparte amplían a seis estructuras OMOP y DEMOGRAPHIC PCORnet acotado; [evidencia de seis proyectos](https://github.com/f-slg/fhirstack/blob/73822a6be6e7a4b105c7e419ef3f144c3c7cb3c9/benchmarks/SIX-PROJECT-FHIRCDM-CONSOLIDATION-OBSERVED.md). |

```mermaid
flowchart LR
    Entrada["Fuente autorizada"] --> ETL["fhiretl"]
    ETL --> Build["fhirbuild"]
    Build --> Recursos["Recursos FHIR"]
    Recursos --> Views["fhirviews"]
    Views --> Tablas["Tablas R / análisis SQL"]
    Core["fhircore: contratos"] -.-> ETL
    Core -.-> Build
    Stack["fhirstack: versiones verificadas"] -.-> Core
    Stack -.-> Views
    Recursos -. "experimento sintético" .-> OMOP["fhircdm: vista previa OMOP sintética"]
```

Las combinaciones exactas y versiones de modelos constan en el
[manifiesto final](https://github.com/f-slg/fhircore/blob/qa/final-five-source-freeze-no-submission/docs/FINAL-FIVE-SOURCE-FREEZE.md). La prueba estructural R5 utiliza el flujo
de modelos y ETL de los paquetes complementarios, **no implica soporte R5
nativo del lector o constructor de fhirviews publicado**. Para flujos
institucionales o de investigación, conserva identidad/versiones y procedencia
terminológica, valida contra la guía requerida y prueba localmente antes de
usar datos reales.

Las combinaciones exactas que se probaron juntas están en la
[evidencia](documentacion/EVIDENCIA.md#familia-de-paquetes-y-sus-límites).

## Estado, conformidad y evidencia

Resumen. El detalle está en **[documentacion/EVIDENCIA.md](documentacion/EVIDENCIA.md)**,
con cada enlace, huella y resultado.

| Tema | Dónde estamos | Detalle |
|---|---|---|
| Versiones | 0.5.1 en CRAN desde el 23 de diciembre de 2026. 0.6.0 preparada y no enviada; su plazo vence antes del 14 de enero de 2027. 0.6.0.9000 en desarrollo. | [Versiones](documentacion/EVIDENCIA.md#estado-y-versiones) |
| Preparación de 0.6.0 | Fuente congelada, tarball y comprobaciones en cinco configuraciones. No demuestra la aceptación de CRAN. | [Preparación](documentacion/EVIDENCIA.md#preparación-de-versiones-y-validación-independiente) |
| Construcción R4 | 143 tipos con pruebas locales. El validador oficial de HL7 aceptó sin errores 59 de 146 ejemplos; HAPI, 145 de 146. Son métodos distintos. | [Amplitud R4](documentacion/EVIDENCIA.md#amplitud-r4-experimental-construcción-lectura-y-validación-son-distintas) |
| Rendimiento | Mediciones históricas de V8, DuckDB, Rust y fhircrackr en un equipo. No son una garantía. | [Rendimiento](documentacion/EVIDENCIA.md#rendimiento) |
| Piloto externo | **Pendiente.** Ninguna persona ajena al desarrollo ha cerrado la evaluación. | [Piloto](documentacion/EVIDENCIA.md#piloto-y-documentación-local) |
| Trabajo pendiente | Piloto, entrega estable, federación entre servidores y adaptadores R4/R6. | [Pendientes](documentacion/EVIDENCIA.md#pendientes-y-orden-de-trabajo) |

### Conformidad y pruebas

El paquete incluye el [banco oficial de SQL on FHIR](https://github.com/FHIR/sql-on-fhir.js/tree/main/tests).
Los dos motores superan **144/144 pruebas del banco incluido**:

| Motor | Shareable | Experimental | Total |
|---|---:|---:|---:|
| V8 / fhirpath.js | 133/133 | 11/11 | 144/144 |
| DuckDB / SQL nativo | 133/133 | 11/11 | 144/144 |

Las cuatro pruebas experimentales de límites ahora conservan la precisión de
`1.0` y completan las zonas desconocidas de DateTime (`+14:00` en el límite
inferior, `-12:00` en el superior), conservando zonas explícitas. El banco se
lee sin alterar sus literales ni resultados esperados. V8 usa un lector JSON
portable; DuckDB relaciona los tokens numéricos originales con `json_tree()`.
La conformidad se refiere a ese banco y no certifica un sistema clínico.

Puedes repetirlo en tu equipo. El motor V8 no necesita conexión:

```r
vista_conformidad()
#> Banco de pruebas de SQL on FHIR (FHIR/sql-on-fhir.js@6677c20, 2026-07-09)
#> fhirviews 0.6.0.9000 · fhirpath.js 5.2.2
#>
#>   experimental    11 de  11 aprobadas
#>   shareable      133 de 133 aprobadas
#>   total          144 de 144 aprobadas
```

```r
vista_conformidad(motor = "duckdb")   # requiere DuckDB y su extensión json
vista_conformidad(descargar = TRUE)  # contrastar con el banco actual de GitHub
vista_conformidad(informe = "sof-test-results.json") # formato de la matriz pública
```

El 144/144 no significa que toda expresión FHIRPath sea traducible a SQL.
Los límites decimales en DuckDB admiten literales sin signo o rutas estáticas desde el
recurso con índices explícitos, escalas entre -18 y 8 y números representables
en `DECIMAL(38,18)`. Las escalas negativas corresponden a exponentes positivos.
No se admite el argumento opcional de precisión ni se infiere escala tras
operaciones, filtros o iteraciones. Esos casos fallan con un mensaje explícito.
Con Parquet o tablas ya normalizadas se usa la representación JSON disponible;
no se recupera una escala que se haya perdido antes. Las vistas que no usan
límites decimales no pagan el coste de extraer los tokens y rutas.

## Guías y referencia

El código fuente está disponible en el repositorio público. La ayuda y las
viñetas también se pueden consultar localmente, como se describe al final de esta
sección, sin depender de la disponibilidad del sitio web.

| Guía | Contenido |
|---|---|
| [Primeros pasos](https://f-slg.github.io/fhirviews/articles/fhirviews.html) | Cliente, recursos y primeras vistas con el caso clínico |
| [ViewDefinition en detalle](https://f-slg.github.io/fhirviews/articles/views.html) | Columnas, colecciones, filtros, tipos y SQL |
| [Servidores y grandes volúmenes](https://f-slg.github.io/fhirviews/articles/servers-and-volume.html) | SMART, exportación masiva y DuckDB |
| [De una tabla SQL a un servidor FHIR](vignettes/articles/de-sql-a-fhir.Rmd) | Vacunas y laboratorio desde una base de datos: revisar, construir y subir |
| [Tasas por cantón](https://f-slg.github.io/fhirviews/articles/tasas-pobecu.html) | Indicadores con FHIR y población de Ecuador |
| [Arquitectura](https://f-slg.github.io/fhirviews/articles/arquitectura.html) | Motores, evaluación por lotes y seguridad |
| [Referencia de funciones](https://f-slg.github.io/fhirviews/reference/) | Firmas, argumentos y ejemplos de la API |

Proyectos relacionados:
[pobecu](https://f-slg.github.io/pobecu/) aporta proyecciones poblacionales
del INEC y permite calcular tasas; [geoecu](https://f-slg.github.io/geoecu/)
aporta límites territoriales de CONALI para mapearlas. El artículo de
[tasas por cantón](https://f-slg.github.io/fhirviews/articles/tasas-pobecu.html)
muestra el recorrido completo desde datos FHIR hasta la tasa y el mapa.
[aprende-fhir](https://github.com/f-slg/aprende-fhir) ofrece material docente
con un caso clínico ficticio.

La ayuda y las viñetas están disponibles en la instalación:

```r
help(package = "fhirviews")
help("vista_ejecutar_lotes", package = "fhirviews")
browseVignettes("fhirviews")
```

## Desarrollo y pruebas

Con el repositorio clonado y las dependencias de prueba instaladas:

```r
testthat::test_local()            # pruebas del paquete, con HTTP simulado
```

```sh
R CMD build .
R CMD check --no-manual fhirviews_*.tar.gz
```

Las pruebas contra un servidor HAPI, PostgreSQL y SQL Server usan contenedores
locales. Sus requisitos y resultados están en la
[evidencia](documentacion/EVIDENCIA.md#validación-de-sql--fhir-contra-perfiles-r4).

## Contribuir

Para dudas de uso, participa en [Discussions](https://github.com/f-slg/fhirviews/discussions).
Para errores o propuestas, abre un [issue](https://github.com/f-slg/fhirviews/issues/new/choose)
con un ejemplo mínimo reproducible y datos ficticios. Consulta la
[guía de contribución](https://github.com/f-slg/fhirviews/blob/main/.github/CONTRIBUTING.md) y el
[código de conducta](https://github.com/f-slg/fhirviews/blob/main/.github/CODE_OF_CONDUCT.md).

## Citar el paquete

**Autor y mantenedor:** Ronald Fabricio Salas Guerrero,
[ORCID 0000-0001-5077-1522](https://orcid.org/0000-0001-5077-1522).

```r
citation("fhirviews")
#> To cite package 'fhirviews' in publications use:
#>
#>   Salas Guerrero, R. F. (2026). fhirviews: HL7 FHIR Client and SQL on FHIR
#>   View Engine. R package version 0.6.0.9000.
#>   https://doi.org/10.5281/zenodo.24238725
#>
#> A BibTeX entry for LaTeX users is
#>
#>   @Manual{fhirviews,
#>     title = {fhirviews: HL7 FHIR Client and SQL on FHIR View Engine},
#>     author = {Ronald Fabricio {Salas Guerrero}},
#>     year = {2026},
#>     note = {R package version 0.6.0.9000},
#>     doi = {10.5281/zenodo.24238725},
#>     url = {https://github.com/f-slg/fhirviews},
#>   }
toBibtex(citation("fhirviews"))
#> @Manual{fhirviews,
#>   title = {fhirviews: HL7 FHIR Client and SQL on FHIR View Engine},
#>   author = {Ronald Fabricio {Salas Guerrero}},
#>   year = {2026},
#>   note = {R package version 0.6.0.9000},
#>   doi = {10.5281/zenodo.24238725},
#>   url = {https://github.com/f-slg/fhirviews},
#> }
```

| Qué utilizaste | Cómo identificarlo |
|---|---|
| Versión de CRAN | Cita la versión instalada, que muestra `packageVersion("fhirviews")`. La 0.5.1 tiene el DOI [10.5281/zenodo.25581998](https://doi.org/10.5281/zenodo.25581998); el de cada versión nueva se asigna al publicarla en GitHub. |
| Versión de GitHub | Cita la versión instalada y conserva el SHA del commit. |
| Archivo `0.5.0.9000` | [DOI 10.5281/zenodo.24238726](https://doi.org/10.5281/zenodo.24238726), correspondiente al código archivado desde `565243e`. |
| Proyecto y sus versiones | [DOI de concepto 10.5281/zenodo.24238725](https://doi.org/10.5281/zenodo.24238725). Para reproducir un análisis, identifica además la versión concreta. |

ORCID identifica al autor; Zenodo preserva un archivo citable. Ninguno de los
dos es un requisito de CRAN. La cita de R usa el DOI de concepto e
indica la versión instalada. Los metadatos están en
[`CITATION.cff`](https://github.com/f-slg/fhirviews/blob/main/CITATION.cff) y
[`.zenodo.json`](https://github.com/f-slg/fhirviews/blob/main/.zenodo.json).

La [guía de Zenodo](https://github.com/f-slg/fhirviews/blob/main/data-raw/zenodo/README.md)
detalla autoría, archivos, hashes y futuras versiones. La
[constancia de publicación](https://github.com/f-slg/fhirviews/blob/main/data-raw/zenodo/publicacion-0.5.0.9000.json)
identifica el ZIP realmente preservado; el paquete R complementario de GitHub
tiene un hash distinto y se documenta por separado. Los nuevos cambios no
modifican el archivo al que corresponde el DOI anterior.

## Licencia

Licencia [MIT](https://github.com/f-slg/fhirviews/blob/main/LICENSE.md). Las licencias y atribuciones del código y los datos
incluidos se detallan en [`inst/COPYRIGHTS`](https://github.com/f-slg/fhirviews/blob/main/inst/COPYRIGHTS).

fhirviews es un proyecto independiente. FHIR® y HL7® son marcas registradas de
Health Level Seven International; su uso no implica respaldo institucional.
Consulta la [licencia y marcas de HL7 FHIR R4](https://hl7.org/fhir/R4/license.html). El permiso escrito de marca para el nombre del producto es un requisito separado; no queda demostrado por esta documentación, publicación previa o pruebas.
Todos los datos de ejemplo incluidos son ficticios.
