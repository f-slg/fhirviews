# Evidencia de fhirviews

[Volver al README](../README.es.md) · [English](EVIDENCE.md)

Este documento conserva los registros que antes estaban en el README: fuentes
congeladas, huellas SHA, PR, ejecuciones de CI, mediciones históricas y protocolos
de piloto. El texto se movió completo el 31 de diciembre de 2026. Describe lo que
se observó en cada fecha y no se ha vuelto a comprobar aquí. Los artefactos de
GitHub caducan. Los datos son ficticios.

## Contenido

- [Estado y versiones](#estado-y-versiones)
- [Preparación de versiones y validación independiente](#preparación-de-versiones-y-validación-independiente)
  - [Versión correctiva: fuente exacta, sin envío a CRAN](#versión-correctiva-fuente-exacta-sin-envío-a-cran)
  - [Amplitud R4 experimental: construcción, lectura y validación son distintas](#amplitud-r4-experimental-construcción-lectura-y-validación-son-distintas)
  - [PR #49 exacto frente al descendiente estricto (26 de diciembre de 2026)](#pr-49-exacto-frente-al-descendiente-estricto-26-de-diciembre-de-2026)
- [Familia de paquetes y sus límites](#familia-de-paquetes-y-sus-límites)
- [Instalación de los candidatos probados](#instalación-de-los-candidatos-probados)
- [Conformidad y pruebas](#conformidad-y-pruebas)
  - [Validación de SQL → FHIR contra perfiles R4](#validación-de-sql--fhir-contra-perfiles-r4)
  - [SQL → FHIR con PostgreSQL y SQL Server](#sql--fhir-con-postgresql-y-sql-server)
  - [Secuencia de comprobación del candidato](#secuencia-de-comprobación-del-candidato)
- [Rendimiento](#rendimiento)
  - [Medición de la API Rust en 0.5.0.9002](#medición-de-la-api-rust-en-0509002)
  - [Evaluación experimental de Rust](#evaluación-experimental-de-rust)
  - [Mediciones anteriores de V8 y DuckDB](#mediciones-anteriores-de-v8-y-duckdb)
  - [Comparación con fhircrackr](#comparación-con-fhircrackr)
- [Estabilización de R4](#estabilización-de-r4)
- [Recursos admitidos y próximos grupos](#recursos-admitidos-y-próximos-grupos)
- [Pendientes y orden de trabajo](#pendientes-y-orden-de-trabajo)
- [Piloto y documentación local](#piloto-y-documentación-local)
  - [Protocolo actual para el cierre R4](#protocolo-actual-para-el-cierre-r4)
  - [Kit anterior de participantes: candidato 0.5.0](#kit-anterior-de-participantes-candidato-050)
  - [Alternativa avanzada: ejecutar el control técnico del paquete](#alternativa-avanzada-ejecutar-el-control-técnico-del-paquete)
- [Nota de versión que abría el README](#nota-de-versión-que-abría-el-readme)

## Estado y versiones

| Versión o componente | Estado y uso |
|---|---|
| **Código correctivo `0.6.0` de GitHub (congelado; no enviado)** | [Fuente exacta `364106e`](https://github.com/f-slg/fhirviews/tree/364106e780db7719f5d8e84be09b21ceddd60be9); API, ayuda y viñetas en inglés, alias en español, mensajes según idioma y corrección del error de extensión DuckDB. La preparación del código no equivale a una publicación en CRAN. Consulta la [evidencia de preparación](#preparación-de-versiones-y-validación-independiente). |
| **`0.5.1` (publicada en CRAN)** | API en español (sin alias en inglés). Primera versión publicada en [CRAN](https://CRAN.R-project.org/package=fhirviews), el 23 de diciembre de 2026. SQL → FHIR para siete recursos R4, colecciones de referencias y API para un componente Rust externo opcional; ocho vistas de catálogo; requiere duckdb >= 1.5.5 para el motor DuckDB. DOI de versión: [10.5281/zenodo.25581998](https://doi.org/10.5281/zenodo.25581998). |
| **PR #49 experimental / `0.6.0.9000` (0.7.0 prevista)** | [PR #49 original](https://github.com/f-slg/fhirviews/pull/49) en [head exacto `672ada20`](https://github.com/f-slg/fhirviews/tree/672ada20e29a878cd34ea05a5efcc4d6674c1f09), y [candidato separado con lectura JSON estricta `8c5f480`](https://github.com/f-slg/fhirviews/tree/8c5f4805699398f66080965fe4de7cf87510d8de). 143 tipos ordinarios R4 con evidencia de construcción local; Binary, Bundle y Parameters tienen rutas separadas. No incluido en 0.5.1 ni en 0.6.0. |
| **Candidato de piloto `0.5.0.9003`** | El kit actualizado incluye los siete constructores R4 y evaluación bilingüe por alcance; siete tipos exige la tarea Specimen → Observation → DiagnosticReport. No requiere Rust. |
| **Archivo `0.5.0.9000`** | Código anterior preservado en [Zenodo](https://doi.org/10.5281/zenodo.24238726). Su DOI identifica ese archivo concreto. |
| **`0.5.0`** | [Lanzamiento de GitHub](https://github.com/f-slg/fhirviews/releases/tag/v0.5.0), enviado a CRAN el 7 de noviembre de 2026 y devuelto para corregir el formato de la descripción; lo sustituye 0.5.1. No incluye SQL → FHIR. |
| **Rust** | Componente CLI opcional, seleccionado por el usuario; R sigue siendo la ruta predeterminada. ZIP independientes para Linux x86_64, Windows x64 y macOS Intel/Apple Silicon, con SHA-256 y procedencia. [Uso](../README.es.md#validación-con-el-componente-rust-opcional) · [Resultados y límites](#rendimiento). |
| **Federación y R4/R6** | Trabajo previsto; todavía no disponible. [Pendientes y orden de trabajo](#pendientes-y-orden-de-trabajo). |

La prioridad es cerrar R4 con el candidato instalado y un piloto externo.
La lectura y las vistas pueden trabajar con otros recursos R4; la construcción
desde SQL admite 143 tipos R4, que lista `fhir_mapa_recursos()`; los perfiles propios necesitan validación adicional.
Publicar en GitHub o Zenodo y ser aceptado por CRAN son procesos independientes.

## Preparación de versiones y validación independiente

### Versión correctiva: fuente exacta, sin envío a CRAN

| Evidencia | Qué demuestra | Límite |
|---|---|---|
| [Listado de CRAN](https://CRAN.R-project.org/package=fhirviews) | 0.5.1 publicada al 26 de diciembre de 2026. | El código correctivo 0.6.0 se prepara por separado; no se ha establecido su aceptación en CRAN. |
| [R CMD checks correctivos, fuente exacta](https://github.com/f-slg/fhirviews/actions/runs/51649719971) | Windows x86_64, macOS Intel, Linux release y R-devel: Status OK; R 4.1.3 tuvo una nota por DuckDB sugerido no disponible. | No demuestra el resultado del Fedora oficial de CRAN. |
| [Prueba correctiva LLVM 23/libc++](https://github.com/f-slg/fhirviews/blob/7b452313483916339249a2710e33bc6680bd190a/docs/CRAN060-CLANG-LIBCXX-OBSERVED-52002698442.md) | DuckDB 2.0.1 realmente desactivó extensiones JSON; se verificó el diagnóstico y alternativa V8. 137 comprobaciones dirigidas, 3 omisiones por capacidad (incluidas las dos pruebas que antes fallaban). R-devel as-CRAN/no-manual: 1719 aprobadas, 27 omitidas, cero errores/advertencias/notas. | Aproximación de la ABI crítica con Ubuntu, **no Fedora oficial de CRAN**. Verificaciones remotas de recepción y reloj desactivadas. |
| [Congelación final y manifiesto de cinco paquetes](https://github.com/f-slg/fhircore/blob/qa/final-five-source-freeze-no-submission/docs/FINAL-FIVE-SOURCE-FREEZE.md) · [CI 52006642444](https://github.com/f-slg/fhircore/actions/runs/52006642444) | Tarball de fuente exacta 0.6.0 construido y verificado junto con cuatro paquetes, pruebas sintéticas R4/R5, aislamiento sin salida a la red y controles de archivos/contenido. | Preparación local; sin lanzamiento, envío a CRAN, aceptación, verificaciones remotas completas ni validación productiva. |

> **Reemplazada el 31 de diciembre de 2026.** La fuente `364106e` y sus dos
> archivos, descritos aquí abajo, tienen el fallo corregido en
> [#53](https://github.com/f-slg/fhirviews/pull/53). No los envíes a CRAN. La fuente actual de la 0.6.0 es `73ca3290824a80a9f3fc2d0278fc5cf0dfee1a7b`.

Fuente congelada anterior: `364106e780db7719f5d8e84be09b21ceddd60be9`. El archivo
`fhirviews_0.6.0.tar.gz` preparado para CRAN ocupa 2.040.943 bytes y tiene SHA256
`54553c31792ca138c13a9587a8e513eeae0efee9236458c6e7cf7adcd3d6aeb6`.
Otra construcción del mismo commit, hecha en GitHub para la prueba de cinco
paquetes, ocupa 2.040.560 bytes y tiene SHA256
`1f70beba95470bdb3f9649100ebe5ab482f18effd631a884bc518f9de6d644d1`.
El [manifiesto durable](https://github.com/f-slg/fhircore/blob/qa/final-five-source-freeze-no-submission/docs/FINAL-FIVE-SOURCE-FREEZE.md) registra esa construcción de GitHub, las identidades exactas y
la conservación del artefacto; los artefactos de GitHub caducan y una nueva
construcción puede cambiar su huella. Actualizar la documentación de la rama
principal **no cambia** el commit congelado ni su tarball. La corrección de CRAN
tiene plazo antes del 14 de enero de 2027. Siguen siendo independientes la revisión
final de reglas de envío, manual/PDF, verificaciones remotas, permisos de marca
y el resultado oficial.

### Amplitud R4 experimental: construcción, lectura y validación son distintas

Sólo en el candidato fijado `0.6.0.9000`, no en 0.5.1 ni en 0.6.0:

| Control | Evidencia observada |
|---|---|
| Construcción local | [QA integrada estricta](https://github.com/f-slg/fhirviews/blob/45141bc8b5ed767ef2a733266e22412bbbb681d1/docs/STRICT-INTEGRATION-OBSERVED-51995036500.md): 143 declaraciones de recursos ordinarios construibles desde filas, 139 ejemplos normalizados exactos de 135 tipos distintos, 8 casos sintéticos de dominio. Binary, Bundle y Parameters se prueban aparte; 2 recursos abstractos excluidos. |
| Lectura estricta | 110 comprobaciones en `8c5f480`, con `fhir_resources_strict()` / `fhir_recursos_estrictos()` opcionales, rechazo de miembros JSON duplicados, NUL y entradas malformadas, conservación léxica de entradas admitidas sin cambios. No se modifica el lector genérico anterior. |
| Validación base independiente HAPI sin conexión externa | [145/146](https://github.com/f-slg/fhirviews/blob/351a4e70b89be012c5177ff15c9860fc2d7b8292/docs/STRICT-HAPI-UNION-OBSERVED-51998782973.md) casos seleccionados aceptados sin error/fatal; Parameters conservó un error en su envoltorio de operación. 412 advertencias en 144 casos. Sin afirmación de validez clínica ni de cobertura completa de terminología/perfiles. |
| Diagnóstico independiente con Validator oficial HL7 | [59/146](https://github.com/f-slg/fhircore/blob/d05d96dac2b83f350d8f138b1a23ec57ac0c0cb1/docs/OFFICIAL-VALIDATOR-R4-ALL-146.md) casos seleccionados sin error/fatal; 87 con errores (485 errores y 526 advertencias en total). Se conservan los diagnósticos de referencias, terminología, extensiones y políticas de ejemplos sin resolver. Validar estáticamente Parameters no ejecuta la operación HAPI. |

Los resultados del Validator y HAPI corresponden a metodologías distintas;
ninguno certifica clínicamente y ninguno sustituye los fallos del otro.
La evidencia de construcción local no equivale a validar todas las
combinaciones de campos, versiones FHIR, terminologías ni perfiles nacionales.

### PR #49 exacto frente al descendiente estricto (26 de diciembre de 2026)

La [CI 52025738599 con dos instalaciones](https://github.com/f-slg/fhirstack/blob/07004f543eaa2601f9a9c5d40a511cc436b20b32/benchmarks/PR49-HEAD-STRICT-COMPARE-OBSERVED.md) compara el head real del PR en borrador, `672ada20e29a878cd34ea05a5efcc4d6674c1f09`, con el descendiente estricto independiente `8c5f4805699398f66080965fe4de7cf87510d8de`. Ambos declaran **0.6.0.9000**; la versión 0.7.0 está prevista, no declarada ni publicada. El descendiente añade cuatro commits de lectura estricta, documentación y QA, sin modificar el núcleo del constructor. De esos dos commits, solo 8c5f exporta el lector estricto. Evaluar el head original no equivale a adoptar el candidato estricto; el control de versiones de stack rechaza 672ada para la integración estricta.

| Control reproducible adicional | Resultado observado |
|---|---|
| Ambos candidatos instalados | 143 tipos ordinarios; 139 ejemplos normalizados exactos (135 tipos distintos) y 8 casos ficticios faltantes = 147 registros de los 143 tipos. 19 etiquetas de verificación de origen / 124 generales; 3 tipos especiales y 2 abstractos tratados aparte. No valida perfiles completos. |
| [Lectura estricta / ETL SQLite, CI 52026692069](https://github.com/f-slg/fhirstack/blob/6f762fa297a314dd4c7980f1db2128401cf86b5e/benchmarks/R4-STRICT-ETL-OBSERVED.md) | Solo 8c5f: 147 entradas JSON estrictas leídas, transacciones SQLite por tipo en 143 tablas, 147 filas proyectadas, repetición sin cambios y huellas/identidad/versiones verificadas. UTF-8 inválido, claves duplicadas y SHA de motor incorrecto rechazados sin reemplazar el estado anterior. No equivale a una transacción global, datos reales ni garantía para cualquier motor. |
| [Repetición independiente de faltantes/prioritarios, CI 52026585999](https://github.com/f-slg/fhircore/blob/f596be16c7dbefd27a98e021f5aef8b4c508281e/docs/OFFICIAL-VALIDATOR-R4-STRICT-GAPS.md) | Validator oficial 7.0.11, R4. 7/8 casos sintéticos sin errores/fatales; DeviceUseStatement con 2 referencias sin resolver. Encounter, Immunization y Condition conservan 21 errores (20 de referencia y 1 terminológico). Los 11 SHA de entrada y conteos de severidad coinciden con inventario anterior; las huellas de OperationOutcome no. No se degradan errores. |
| [Regresión canónica de seis proyectos, CI 52031657764](https://github.com/f-slg/fhirstack/blob/73822a6be6e7a4b105c7e419ef3f144c3c7cb3c9/benchmarks/SIX-PROJECT-FHIRCDM-CONSOLIDATION-OBSERVED.md) | Revisión estricta 8c5f y compañeros exactos, fhircdm renombrado, dos instalaciones independientes, seis vistas previas OMOP sintéticas y proyección PCORnet DEMOGRAPHIC opcional. No reemplaza la congelación estable de cinco fuentes ni es una publicación. |

PR #49 y [propuesta anterior #39](https://github.com/f-slg/fhirviews/pull/39) permanecen en borrador. No fusionar/promover hasta resolver las puertas del correctivo y publicación. Estos resultados no demuestran un servidor productivo, perfiles nacionales, terminología completa, todas las combinaciones de campos R4 ni construcción nativa R5/R6 de fhirviews publicado.

## Familia de paquetes y sus límites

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

## Instalación de los candidatos probados

Comprueba la versión con `packageVersion("fhirviews")`. CRAN 0.5.1 usa
la API en español. En una biblioteca R separada, un evaluador puede instalar
opcionalmente la fuente correctiva exacta de GitHub:

```r
install.packages("pak")  # una sola vez
# Opcional: API en inglés y español preparada, NO publicación en CRAN
pak::pak("f-slg/fhirviews@73ca3290824a80a9f3fc2d0278fc5cf0dfee1a7b")
packageVersion("fhirviews") # 0.6.0
```

Sólo para pruebas locales experimentales, puedes fijar el candidato
independiente con JSON estricto en lugar de la versión correctiva:

```r
# Opcional; no es la versión estable ni la correctiva
pak::pak("f-slg/fhirviews@8c5f4805699398f66080965fe4de7cf87510d8de")
```

Elige una versión en una biblioteca aislada. Conserva `sessionInfo()`, commit
e identidad de los datos y vistas. Si dispones de un tarball verificado, sigue
la [instalación local](#piloto-y-documentación-local) y revisa las huellas del
[manifiesto congelado](https://github.com/f-slg/fhircore/blob/qa/final-five-source-freeze-no-submission/docs/FINAL-FIVE-SOURCE-FREEZE.md). Instalar desde GitHub no equivale a publicar
en CRAN.

## Conformidad y pruebas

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

```r
vista_conformidad()                   # motor V8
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

CI comprueba el paquete en Windows, macOS Intel y Linux, además de R-devel y R 4.1.
macOS usa por defecto `macos-26-intel`; esta matriz no valida Apple Silicon.
El workflow admite ejecución manual con elección entre macOS 26 Intel y macOS 15
Intel para reintentar problemas de disponibilidad. El selector no garantiza
capacidad del proveedor: macOS continúa siendo una comprobación obligatoria.
En R 4.1 y R-devel se comprueban el cliente y V8. Los tres sistemas con
R release incluyen DuckDB y sus pruebas SQL.
La prueba de privacidad de Bulk Data usa una credencial ficticia completa y
una carpeta que contiene `abc`: comprueba que se muestra la ruta y se oculta
el token, sin confundir coincidencias de la ruta con una credencial expuesta.
También exige el valor exacto de la cabecera de autorización de descarga.

Las pruebas HTTP usan respuestas simuladas. La integración de escritura se
habilita por separado contra un **servidor de pruebas propio**:

```sh
FHIRVIEWS_SERVIDOR_ESCRITURA=http://localhost:8080/fhir \
FHIRVIEWS_SOLO_SERVIDOR_PROPIO=true NOT_CRAN=true \
  Rscript -e 'testthat::test_local(filter = "^servidor$")'
```

Ese servidor debe permitir escritura; algunas pruebas requieren terminología
y Bulk Data. La suite omite operaciones que el servidor no admite. Consulta
[`tests/testthat/test-servidor.R`](../tests/testthat/test-servidor.R) para preparar
un HAPI aislado.

Para ejecutar la integración completa de forma reproducible desde el repositorio,
con Docker o Podman y las dependencias de prueba instaladas (además de las
dependencias obligatorias del paquete: `pkgload`, `testthat`, `DBI` y `duckdb`):

```sh
bash data-raw/probar-hapi.sh
```

El script usa una imagen fijada por digest, abre un puerto aleatorio solo en
localhost y elimina su propio contenedor al terminar, incluso si las pruebas
fallan. Imprime la carpeta que conserva los registros, el resumen JSON y CSV,
las omisiones y el entorno de R. La ejecución exige escritura, transacciones,
terminología básica, Bulk Data y el nuevo recorrido SQL → FHIR → servidor →
tabla; una omisión inesperada hace fallar la prueba.
La variante de ValueSet en línea no admitida por HAPI queda registrada aparte.
El workflow **Integracion HAPI** ejecuta este mismo script y conserva los
resultados durante 14 días. En la primera ejecución puede descargar la imagen
y la extensión JSON de DuckDB.

### Validación de SQL → FHIR contra perfiles R4

El grupo obligatorio `SQL a FHIR, perfiles R4, referencias y retorno a tablas`
usa un Patient y dos Observation ficticios obtenidos de consultas DuckDB con
parámetros. Realiza estas comprobaciones:

1. Construye y escribe los recursos conservando un decimal `72.00`.
2. Ejecuta `$validate` con los perfiles base explícitos
   `http://hl7.org/fhir/StructureDefinition/Patient` y
   `http://hl7.org/fhir/StructureDefinition/Observation`.
3. Guarda los recursos de prueba con sus identificadores y comprueba que
   `Observation.subject.reference` apunta al Patient creado.
4. Envía un `gender` inválido y exige que el validador detecte el error.
5. Lee con `fhir_leer(..., como_recursos = TRUE)` y compara los valores,
   referencias y límites decimales usando V8 y SQL nativo.
6. Elimina los recursos de prueba; el script elimina además su contenedor.

El resumen incluye fallos, errores, advertencias, comprobaciones y razones de
omisión. La política de aceptación impide aprobar si falta este grupo. Esta
validación cubre perfiles **base R4**; los perfiles clínicos o nacionales del
proyecto deben comprobarse expresamente con su URL canónica.

**Ensayo local de cierre R4:** integración aprobada con HAPI 8.12.0-2 fijado
por digest, **130 comprobaciones** y sin fallos, errores ni advertencias.
Incluye las 16 originales de SQL → FHIR, las 20 de Encounter/Condition,
las 38 de Immunization y las 10 del nuevo grupo del candidato R4. Se registraron
las dos omisiones previstas (lectura pública y ValueSet en línea), y el contenedor
se eliminó al finalizar. La
[evidencia de integración de 0.5.0.9000](https://github.com/f-slg/fhirviews/blob/main/data-raw/validacion-0.5.0.9000/cierre-r4/hapi/resumen.json)
incluye cada grupo, los registros y el entorno de R en la misma carpeta.
La [ejecución anterior de 120 comprobaciones](https://github.com/f-slg/fhirviews/blob/main/data-raw/validacion-0.5.0.9000/immunization-hapi/resumen.json)
se conserva como evidencia histórica. Ambas usan datos ficticios.

El nuevo grupo obligatorio `Encounter y Condition desde SQL, perfiles R4 y
referencias` construye Patient → Encounter → Condition con consultas DuckDB
parametrizadas. Valida los perfiles base explícitos, guarda y lee los tres
recursos y comprueba las referencias y las tablas en V8 y DuckDB. Sus controles
negativos exigen que HAPI rechace un estado de Encounter y un código clínico
de Condition inexistentes, además de un destino incorrecto con
`Reference.type` explícito. En este servidor, la referencia literal incorrecta
sin `Reference.type` no fue rechazada por `$validate`: por eso los ejemplos
lo declaran y el mapeador comprueba además el tipo de la referencia literal.

El grupo obligatorio `Immunization desde SQL, perfil R4, dosis y referencias`
añade dos eventos ficticios, con `occurrenceDateTime` y `occurrenceString`,
número de dosis entero o textual y una cantidad `0.50`. Comprueba los perfiles
base, Patient y Encounter referenciados, persistencia, lectura que conserva
escala, comparación de tablas y la vista de catálogo en V8 y DuckDB. Exige
que el validador rechace estado inválido, destino de paciente incorrecto con
tipo explícito, comparador en SimpleQuantity y una entrada de educación que
incumpla `imm-1`. La política de aceptación impide omitir este grupo.

### SQL → FHIR con PostgreSQL y SQL Server

Además de las pruebas locales con DuckDB y SQLite, el script
`data-raw/probar-sql-dbi.sh` ejecuta consultas contra **dos bases reales y
aisladas**. Crea contenedores propios de PostgreSQL y SQL Server Developer,
fijados por digest en `data-raw/postgres-image.txt` y
`data-raw/sqlserver-image.txt`, y los elimina al finalizar. Publica puertos
aleatorios solamente en localhost y usa credenciales aleatorias de un solo
uso, que no escribe en los informes. Los datos son ficticios.

Requisitos: Docker o Podman, `openssl`, los paquetes R siguientes y un
controlador **Microsoft ODBC Driver 18 for SQL Server** disponible para
`odbc`. `RPostgres` requiere las bibliotecas de PostgreSQL y `odbc`, unixODBC.
El script inicia SQL Server con `ACCEPT_EULA=Y` y edición Developer, para
desarrollo y pruebas, conforme a las condiciones de la imagen de Microsoft.

```r
install.packages(c("DBI", "RPostgres", "odbc", "duckdb", "pkgload", "testthat"))
```

```sh
# Ejecutar desde la raíz del repositorio; la carpeta indicada debe ser nueva.
FHIRVIEWS_CONTENEDOR=podman bash data-raw/probar-sql-dbi.sh /tmp/fhirviews-sql-dbi
# También se admite FHIRVIEWS_CONTENEDOR=docker.
```

`FHIRVIEWS_ODBC_DRIVER` permite indicar otro nombre registrado o la ruta
absoluta de la biblioteca del controlador; por defecto usa
`ODBC Driver 18 for SQL Server`. `FHIRVIEWS_SQL_ESPERA` ajusta la espera de
conexión, en segundos, cuyo valor predeterminado es 120. La conexión de
prueba ODBC cifra el tráfico y acepta el certificado del contenedor local;
esa configuración corresponde a este ensayo aislado.

Cada base debe superar cinco grupos obligatorios:

1. Tipos nativos: fechas `Date`, booleanos, tildes y claves BIGINT mayores
   que `2^53`, extraídas como texto sin redondeo.
2. Construcción de Patient con nombres, fecha de nacimiento, estado activo
   y omisión de valores SQL `NULL`.
3. Consultas con parámetros (`$1` en RPostgres; `?` en ODBC), cero filas,
   texto con caracteres SQL y rechazo de identificadores duplicados o
   códigos inválidos.
4. Construcción de Observation con referencias al paciente, fecha con hora
   en UTC y un `DECIMAL(12,2)` extraído como texto para conservar `72.00`.
   En SQL Server se convierte explícitamente `DATETIMEOFFSET` a UTC y
   `DATETIME2` antes de leerlo como `POSIXct`.
5. Escritura y lectura NDJSON y comparación de valores y límites decimales
   al regresar a tablas mediante V8 y DuckDB.

Las consultas y los `CAST` son específicos de cada base; `fhir_desde_sql()`
los ejecuta mediante DBI. La validación de perfiles base R4 se comprueba
por separado en la integración HAPI descrita arriba.

**Resultado local del 14 de noviembre de 2026:** 72 comprobaciones aprobadas,
sin fallos, errores, advertencias ni omisiones. Se probaron PostgreSQL
17.12 con RPostgres 1.4.10 y SQL Server 2022 CU27 (16.0.4295.3) con
`odbc` 1.7.2 y Microsoft ODBC 18.6.1.1. Ambos contenedores se eliminaron.
La [evidencia DBI](https://github.com/f-slg/fhirviews/blob/main/data-raw/validacion-0.5.0.9000/sql-dbi/resumen.json)
incluye las versiones y el resultado de cada grupo; la misma carpeta guarda
los recursos de salida ficticios, los registros y el entorno de R. Las
consultas ejecutables están en el script del repositorio.

El workflow **Integracion SQL DBI** ejecuta el mismo ensayo y conserva sus
resultados durante 14 días; exige los diez grupos y rechaza cualquier fallo,
advertencia u omisión. Consulta la CI del commit que se vaya a publicar para
comprobar también la matriz de R en Windows, macOS y Linux.

### Secuencia de comprobación del candidato

La matriz de R-CMD-check prueba primero el paquete y después instala el archivo
fuente construido en una biblioteca nueva. La aceptación se ejecuta en otro
proceso R y comprueba la ruta de carga, la ayuda, las viñetas y el informe del
perfil solicitado. Ambos perfiles exigen el recorrido de cinco tipos R4; el
completo añade SQL parametrizado, comparación V8/DuckDB y recuperación transaccional.

```mermaid
flowchart TD
    A["Commit en GitHub"] --> B["R CMD build con viñetas"]
    B --> C["R CMD check y pruebas del paquete"]
    C --> D["Instalar el mismo tar.gz en una biblioteca nueva"]
    D --> E["Proceso R independiente: verificar paquete y documentación"]
    E --> F["Cinco tipos R4 y perfil básico o completo"]
    F --> G{"Resultado técnico"}
    G -->|"Sin errores ni advertencias"| H["Aprobado para ese perfil"]
    G -->|"Advertencias"| I["Requiere revisión y salida distinta de cero"]
    G -->|"Error"| J["No aprobado y salida distinta de cero"]
    A --> K["Workflow HAPI: integración aislada"]
    A --> L["Integración PostgreSQL y SQL Server"]
    A --> P["pkgdown local; Pages en main"]
    H --> T["Revisar todos los controles del mismo commit"]
    K --> T
    L --> T
    P --> T
    T --> M["Piloto externo con protocolo R4"]
    M --> N["Resolver hallazgos y elegir versión estable"]
```

Los informes de aceptación se guardan como artefactos `piloto-*` durante 14 días.
Una aprobación de un perfil básico no evalúa la recuperación con DuckDB; ese
control queda como `no_evaluado`. Los workflows verifican el alcance declarado,
y su resultado debe consultarse para el commit específico que se vaya a entregar.

## Rendimiento

### Medición de la API Rust en 0.5.0.9002

El [informe verificable](https://github.com/f-slg/fhirviews/tree/main/data-raw/validacion-0.5.0.9002)
corresponde al paquete instalado desde el commit `8d6a122`, con bytecode R,
Ubuntu 26.04.1, Intel i7-10750H, R 4.5.2 y Rust 1.75.0. Compara los siete
mapas ficticios de `tests/testthat/helper-constructor-r4.R`: **126 muestras**,
300 y 3.000 filas, tres repeticiones y orden aleatorio. Cada llamada produjo
el mismo JSON exacto que la ruta R.

La medición usó el binario GNU Linux compilado localmente. Los ZIP de
distribución tienen pruebas funcionales separadas; estos tiempos no miden
el binario musl ni los ejecutables Windows/macOS.

Medianas para **3.000 filas**, en segundos:

| Recurso | R (s) | R con plan (s) | Componente Rust (s) | R / Rust |
|---|---:|---:|---:|---:|
| Condition | 6,983 | 6,703 | 2,307 | 3,03× |
| DiagnosticReport | 19,695 | 15,755 | 6,352 | 3,10× |
| Encounter | 8,666 | 5,500 | 2,642 | 3,28× |
| Immunization | 9,317 | 5,837 | 3,116 | 2,99× |
| Observation | 10,098 | 6,043 | 2,986 | 3,38× |
| Patient | 3,362 | 1,855 | 1,538 | 2,19× |
| Specimen | 9,564 | 6,382 | 3,447 | 2,77× |

En estos mapas y equipo, el componente fue entre **2,19 y 3,38 veces** más
rápido que R público, y entre **1,21 y 2,91 veces** más rápido que el plan R
experimental. Los mapas tienen estructuras distintas; las cifras no comparan
la complejidad de los recursos ni prueban que se hayan agotado las mejoras R.

**Los lotes pequeños pueden favorecer R.** Para 300 Patient se midieron
0,341 s con R, 0,166 s con el plan R y 0,437 s con el componente. El plan R
experimental también fue más rápido que Rust en algunos otros lotes de 300.
Por eso la selección es explícita y R sigue siendo la opción predeterminada;
no hay un umbral automático de activación validado para otras cargas.

La preparación del plan R experimental tardó 0,692 s y la primera llamada
al componente, con tres Patient, 0,437 s; se registran aparte. Los tiempos por
lote incluyen comprobación del binario, arranque, transporte temporal y lectura
del plan. Se excluyen compilación, instalación, generación de filas/mapas,
comparación del resultado y GC previo. Se guardan las muestras individuales,
que muestran variación; tres repeticiones no constituyen un estudio general
de rendimiento. No se midieron memoria de esta API, rendimiento en otros
sistemas, perfiles clínicos, consultas SQL on FHIR ni Helios.

El archivo fuente comprobado pasó `R CMD check --as-cran --no-manual` con
**0 errores, 0 advertencias y 1 nota por la numeración de desarrollo**.
Las diez comprobaciones CI del código pasaron: cinco configuraciones R,
componente Rust en tres plataformas, HAPI y SQL DBI. Cada plataforma ejecutó
286 comprobaciones dirigidas y los 587 controles del laboratorio; el núcleo
incluye 12 pruebas nativas. Los resultados y los SHA-256 quedan conservados
junto al script [medir-componente-rust.R](https://github.com/f-slg/fhirviews/blob/main/data-raw/medir-componente-rust.R).

<details>
<summary>Laboratorio histórico Rust de 0.5.0.9000</summary>

### Evaluación experimental de Rust

El constructor público utiliza R por defecto; desde 0.5.0.9002 puede seleccionar
el componente CLI descrito arriba. El [laboratorio Rust](https://github.com/f-slg/fhirviews/tree/main/data-raw/experimento-rust)
queda fuera del paquete instalado. Sus mediciones de referencia usan **0.5.0.9000**,
Ubuntu 26.04.1, R 4.5.2, Rust 1.75.0 e Intel i7-10750H; son anteriores a 0.5.0.9001.
Medianas para 3.000 filas, tres repeticiones por método:

| Recurso | R actual (s) | R con plan (s) | R + Rust (s) | R actual / Rust |
|---|---:|---:|---:|---:|
| Patient | 6,031 | 3,444 | 2,856 | 2,11× |
| Encounter | 12,231 | 7,988 | 2,748 | 4,45× |
| Condition | 13,753 | 8,888 | 3,153 | 4,36× |
| Observation | 10,904 | 5,891 | 2,553 | 4,27× |
| Immunization | 11,799 | 7,173 | 3,052 | 3,87× |

Las 90 muestras contrastan JSON exacto en cada lote e incluyen arranque de
Rust, lectura del plan y transporte temporal. La preparación común es de
0,52 s. Frente al plan R, Rust fue entre 1,21 y 2,91 veces más rápido en este
equipo. En una ejecución separada con 3.000 Immunization, la suma RSS muestreada
fue de 170,2 MiB (R), 184,1 MiB (plan R) y 192,6 MiB (Rust); puede contar
páginas compartidas dos veces. Estas medidas Linux no demuestran ahorro de memoria.

Pasaron siete tests Rust y 587 controles diferenciales en Windows, macOS y Linux.
La CI contrasta también la paridad con desarrollos posteriores. La API CLI de
0.5.0.9002 conserva diagnósticos R completos y respaldo explícito; un enlace
nativo, su ABI/toolchain y distribución dentro del paquete serían trabajo adicional.
Consulta [resultados, hashes y reproducción](https://github.com/f-slg/fhirviews/blob/main/data-raw/experimento-rust/README.md).

</details>

<details>
<summary>Mediciones históricas de motores y comparación con fhircrackr</summary>

### Mediciones anteriores de V8 y DuckDB

Las mediciones de esta sección son anteriores a los cambios de precisión de
0.5.0.9000; no se han vuelto a medir con esta versión de desarrollo.

La siguiente medición compara ambos motores con pacientes sintéticos y una
vista que incluye `where`, cuatro columnas y `forEach` sobre `name`.

<img src="../man/figures/README-rendimiento.png" width="90%" alt="Tiempos medidos para convertir NDJSON en tablas: comparación de V8 y DuckDB según el número de pacientes" />

| Pacientes | Filas | Motor V8 | Motor DuckDB | Veces más rápido |
|---:|---:|---:|---:|---:|
| 10 000 | 17 824 | 2,3 s | 0,22 s | 11 |
| 50 000 | 89 128 | 11,0 s | 0,92 s | 12 |
| 100 000 | 178 062 | 23,2 s | 1,18 s | 20 |
| 250 000 | 444 912 | 58,9 s | 1,56 s | 38 |
| 1 000 000 | 1 780 958 | — | 5,8 s | — |

Tiempo de punta a punta, desde el archivo NDJSON hasta el `data.frame`, con
pacientes sintéticos y una vista con `where`, cuatro columnas y `forEach` sobre
`name` (`data-raw/motor-duckdb.R`; Linux, 8 núcleos, R 4.5.2, duckdb 1.5.6).

Son resultados de ese equipo y esa vista, no una garantía de rendimiento.
La expansión de colecciones, el tamaño del resultado, el disco y la memoria
pueden cambiar el comportamiento. El script reproducible está en
[`data-raw/motor-duckdb.R`](https://github.com/f-slg/fhirviews/blob/main/data-raw/motor-duckdb.R).

### Comparación con fhircrackr

[fhircrackr](https://CRAN.R-project.org/package=fhircrackr) es un paquete de
CRAN para aplanar recursos FHIR en R. Describe las columnas con
XPath sobre Bundles XML y expande las colecciones con `fhir_melt()`. La
comparación obtiene **la misma tabla** con ambos paquetes: filtro por fecha,
cuatro columnas por paciente y una fila por nombre. Antes de medir, el script
comprueba que los tres resultados sean idénticos.

| Pacientes | Filas | fhircrackr 2.4.0 · 1 núcleo | fhircrackr 2.4.0 · 8 núcleos | fhirviews · V8 | fhirviews · DuckDB |
|---:|---:|---:|---:|---:|---:|
| 1 000 | 1 752 | 0,56 s | 0,35 s | 0,16 s | 0,10 s |
| 10 000 | 17 824 | 4,4 s | 1,6 s | 1,3 s | 0,18 s |
| 50 000 | 89 180 | 25,1 s | 6,9 s | 7,2 s | 0,60 s |
| 100 000 | 178 316 | 48,5 s | 15,8 s | 15,4 s | 1,11 s |

Tiempo de punta a punta, desde los archivos hasta el `data.frame`, mediana de
tres corridas. Cada paquete lee su formato natural: NDJSON en fhirviews y
Bundles XML de 500 recursos en fhircrackr. Con los datos ya en memoria, solo la
transformación, el motor V8 es entre 4 y 5 veces más rápido que
`fhir_crack()` + `fhir_melt()`.

Cómo leer estos números:

- El motor V8 usa un solo núcleo. Frente a fhircrackr con un núcleo es unas
  **3 veces más rápido**; con `ncores = 8`, fhircrackr alcanza tiempos
  similares a los de V8. DuckDB usa todos los núcleos disponibles, de modo que
  su ventaja combina el motor con el paralelismo.
- Se usó un solo tipo de recurso (`Patient`) sintético y sencillo, en un solo
  equipo (Linux, 12 núcleos, R 4.5.2, duckdb 2.0.0). Con recursos más anidados
  el resultado puede cambiar.
- En fhirviews la extracción es un `ViewDefinition` estándar y portable. En
  fhircrackr, el filtro por fecha y la numeración de los nombres se hacen en R
  después de `fhir_crack()`, porque XPath 1.0 no compara fechas.

El script reproducible está en
[`data-raw/benchmark-fhircrackr.R`](https://github.com/f-slg/fhirviews/blob/main/data-raw/benchmark-fhircrackr.R) y los
resultados en [`data-raw/benchmark-fhircrackr.csv`](https://github.com/f-slg/fhirviews/blob/main/data-raw/benchmark-fhircrackr.csv)
(un núcleo) y
[`data-raw/benchmark-fhircrackr-ncores8.csv`](https://github.com/f-slg/fhirviews/blob/main/data-raw/benchmark-fhircrackr-ncores8.csv)
(ocho núcleos).

#### Un recurso más anidado: Observation

La misma comparación con 100 000 `Observation` más complejas: dos codificaciones
por recurso que hay que filtrar por sistema, elementos de elección
(`effective[x]`, `value[x]`), la referencia al paciente y una fila por
componente de la presión arterial (`forEachOrNull`).

| Observaciones | Filas | fhircrackr · 1 núcleo | fhircrackr · 8 núcleos | fhirviews · V8 | fhirviews · DuckDB |
|---:|---:|---:|---:|---:|---:|
| 1 000 | 1 274 | 0,44 s | 0,32 s | 0,18 s | 0,07 s |
| 10 000 | 12 639 | 4,1 s | 1,6 s | 1,6 s | 0,18 s |
| 50 000 | 63 059 | 20,8 s | 7,2 s | 8,4 s | 0,72 s |
| 100 000 | 125 578 | 44,0 s | sin memoria | 17,6 s | 1,42 s |

El resultado se mantiene con un núcleo: V8 es unas 2,5 veces más rápido que
fhircrackr. Con ocho núcleos, fhircrackr iguala a V8 o lo supera ligeramente,
pero cada proceso paralelo copia los datos: con 100 000 observaciones los ocho
procesos superaron los 14 GB de memoria del equipo y el sistema los detuvo.
V8 y DuckDB procesaron ese tamaño sin problemas.

Script: [`data-raw/benchmark-fhircrackr-observation.R`](https://github.com/f-slg/fhirviews/blob/main/data-raw/benchmark-fhircrackr-observation.R).

</details>

## Estabilización de R4

La próxima entrega consolidará **FHIR R4 4.0.1** con un alcance explícito.
El candidato del piloto es `0.5.0.9003`; el kit actualizado entrega
ese mismo archivo y prueba por separado el ejemplo de laboratorio. El archivo
Zenodo de `0.5.0.9000` tiene un DOI propio, que no se transfiere al candidato.
Preparar el candidato no publica un lanzamiento ni emite otro DOI.

| Componente | Alcance del cierre R4 |
|---|---|
| Cliente y vistas V8 | Recursos R4, paginación, autenticación y operaciones según las capacidades del servidor. |
| Construcción desde tablas o DBI | 143 tipos R4, 19 de ellos verificados con ejemplos SQL y perfiles base (`fhir_mapa_recursos()`); una fila por recurso y mapeos explícitos. |
| Validación local | Tipos, cardinalidades, elecciones, fechas, destinos y bindings requeridos enumerables. Los controles léxicos de `code` y URI siguen las [reglas de primitivos R4](https://hl7.org/fhir/R4/datatypes.html#primitive). |
| Perfiles y terminología | HAPI comprueba perfiles base; perfiles del proyecto, invariantes y terminología externa se contrastan con su entorno acordado. |
| Motor DuckDB | Conserva la etiqueta experimental y el subconjunto FHIRPath documentado; se compara con V8. |
| Componente Rust | API opcional mediante CLI externa, con respaldo R explícito. Ejecutable y distribución nativa independientes del paquete R. |
| Recursos no admitidos desde SQL | `Bundle`, `Parameters` y `Binary`. |
| Federación y otras versiones | Consultas conjuntas entre servidores y conversión R4/R6 pendientes; no hay una API multiversión habilitada. |

El cierre técnico exige que el **mismo archivo fuente** se instale y apruebe
en una biblioteca nueva, con ayuda, viñetas y ejemplos incluidos. El control
instalado `r4_cinco_recursos` del candidato
`r4_cinco_recursos` construye seis recursos ficticios: un Patient, un Encounter,
un Condition, un Observation y dos Immunization. En ambos perfiles comprueba:

- Referencias a Patient y Encounter, booleanos falsos y ausencia completa de
  los objetos opcionales cuando faltan sus datos.
- Fecha válida de nacimiento, las dos variantes de `occurrence[x]` y las dos
  de `doseNumber[x]`, sin rellenar las variantes ausentes.
- Literales `72.00` y `0.50` en JSON y NDJSON, límites inferiores `71.995`
  y `0.495`, y regreso a las cinco tablas con V8.
- Rechazo de cinco casos: sujeto obligatorio ausente, ids duplicados,
  estado inválido, paciente ausente y comparador prohibido en SimpleQuantity.

El perfil `completo` construye los recursos del control mediante consultas
parametrizadas DBI/DuckDB y compara las cinco vistas con el motor SQL. La tarea R09/F09, obligatoria en alcance siete y excluida con motivo en núcleo, ejecuta `examples/laboratorio-r4.R`, que construye Specimen
y DiagnosticReport con referencias repetibles y compara V8/DuckDB. El grupo
obligatorio HAPI valida los recursos del control contra perfiles base; las
integraciones PostgreSQL y SQL Server comprueban sus controladores y tipos.

La **evaluación externa** requiere que otra persona instale el candidato,
explique los resultados, modifique una vista, contraste el NDJSON y repita las
tareas. El protocolo [PILOTO-R4.md](https://github.com/f-slg/fhirviews/blob/main/data-raw/piloto-r4-v2/PILOTO-R4.md) incluye tareas,
referencias y criterios de cierre. Los informes automáticos dejan
`validacion_usuario_externo = pendiente` hasta documentar esa evaluación aparte.
El ensayo local marca la validación de perfiles como no evaluada; HAPI aporta
su evidencia independiente, y los perfiles propios requieren otra comprobación.

Después del piloto y de corregir sus hallazgos se fijará la versión estable y
su artefacto. El archivo anterior 0.5.0.9000 conserva su DOI y el ORCID del autor;
el candidato 0.5.0.9003 mantiene metadatos de cita separados. El orden
posterior será federación entre servidores R4 y, después, adaptadores y
exportación R4/R6 por recurso. Rust dispone de una interfaz CLI opcional;
los ZIP por plataforma tienen su propia compilación y prueba de consumo.
La integración nativa dentro del paquete R sigue siendo un trabajo separado.

## Recursos admitidos y próximos grupos

> **Texto histórico.** Describe el alcance de 0.5.1 y 0.6.0, con siete tipos. En
> 0.6.0.9000, `fhir_mapa()` admite 143 tipos, incluidos los que aquí figuran como
> pendientes. Consulta `fhir_mapa_recursos()`.

El lector y las vistas ya pueden trabajar con otros tipos de recursos FHIR.
La construcción desde SQL o tablas admite **Patient, Observation, Encounter,
Condition, Immunization, Specimen y DiagnosticReport**. La ampliación se hace por grupos comprobados:

| Estado | Recursos | Recorrido |
|---|---|---|
| Admitidos | `Patient`, `Observation` | Pacientes y resultados, con escala decimal conservada. |
| Admitidos | `Encounter`, `Condition` | Paciente → encuentro → diagnóstico, con referencias entre los tres. |
| Admitido | `Immunization` | Paciente → evento de vacunación, con vacuna, estado y fecha explícitos. |
| Admitidos desde 0.5.0.9002 | `Specimen`, `DiagnosticReport` | Muestra → observaciones → informe, con colecciones de referencias variables. |
| Pendiente | `MedicationRequest`, `MedicationDispense` | Prescripción y dispensación, con medicamento y datos de dosificación declarados. |
| Pendiente según el origen | `Organization`, `Practitioner` | Instituciones y profesionales referenciados por los recursos anteriores. |

El orden prioriza vigilancia y puede adaptarse al origen de datos. No hace
falta un conversor independiente por recurso: el motor de rutas, tipos,
cardinalidades y campos de elección ya usa metadatos de los snapshots
canónicos de **FHIR R4 4.0.1**. Antes de ampliar el soporte se requiere:

1. Ampliar el generador `data-raw/mapeo_r4.py` con una lista explícita de
   recursos y sus tipos dependientes, manteniendo la versión y procedencia
   del esquema, sus bindings a ValueSets y los destinos de `Reference`.
2. Revisar los bindings del recurso y qué conjuntos pueden enumerarse.
   Añadir un recurso al esquema no comprueba por sí solo toda su terminología
   ni sus invariantes. Los bindings externos y los perfiles se validarán
   con el servidor correspondiente.
3. Comprobar los obligatorios y las elecciones de cada recurso. Por ejemplo,
   `Encounter` exige `status` y `class`; `Condition`, `subject`;
   `Immunization`, `status`, `vaccineCode`, `patient` y una de las variantes
   `occurrence[x]`. Los perfiles del proyecto pueden exigir campos adicionales.
4. Diseñar las colecciones de objetos. Se admiten colecciones de primitivos
   y referencias `[].reference`; los demás objetos, como `dosageInstruction`,
   requieren índices explícitos y reglas para relacionar sus columnas.
5. Exigir por recurso casos válidos e inválidos y un recorrido reproducible:
   SQL → FHIR → `$validate` del perfil base → guardar y leer → tabla con V8
   y DuckDB. Revisar referencias, ausentes, códigos inválidos y elecciones
   incompatibles; añadir la URL canónica del perfil del proyecto cuando se
   disponga de él. La documentación y los ejemplos se amplían con cada grupo.

Los recursos pendientes todavía no están habilitados en `fhir_mapa()`. Las
referencias pueden apuntar a tipos R4 válidos que ya existan en el servidor,
como `Practitioner`, aunque este módulo aún no los construya.

## Pendientes y orden de trabajo

Las pruebas automáticas, el archivo Zenodo y el laboratorio Rust ya tienen
evidencia. Las siguientes tareas requieren trabajo adicional:

| Prioridad | Pendiente | Criterio para cerrarlo |
|---|---|---|
| 1 | **Piloto externo R4** | Una persona ajena al desarrollo instala el candidato identificado, repite las tareas y registra comprensión, ayuda y hallazgos con el [protocolo R4](https://github.com/f-slg/fhirviews/blob/main/data-raw/piloto-r4-v2/PILOTO-R4.md). La CI no sustituye esa evaluación. |
| 2 | **Entrega estable del alcance R4** | Resolver los hallazgos, elegir versión y artefacto, comprobar ese mismo archivo y verificar su cita. La publicación en CRAN sigue su propio proceso. |
| 3 | **Evaluación adicional de Rust** | La API, el respaldo R y los ZIP para cuatro plataformas disponen de pruebas separadas. Falta evaluar otras cargas, equipos y memoria. Las mediciones existentes usaron el binario GNU Linux; no acreditan el rendimiento de los nuevos ZIP. Un enlace nativo dentro del paquete exigiría revisar ABI, toolchains, vendoring y licencias para CRAN. |
| 4 | **Más constructores R4 verificados** | Se construyen 143 tipos y 19 están verificados con ejemplos SQL y perfiles base. Los demás pasan a ese nivel según se necesiten, con el recorrido SQL → FHIR → perfiles → tablas. |
| 5 | **Federación entre servidores R4** | Conservar origen y procedencia, distinguir ids repetidos entre servidores, revisar referencias y contrastar las consultas conjuntas. |
| 6 | **Adaptadores R4/R6** | Elegir recursos y reglas por versión, conservar el original y documentar pérdidas o campos sin equivalencia antes de exportar. |

La nueva vista `alergias` amplía la extracción de **AllergyIntolerance**; la
construcción SQL → FHIR también admite este tipo. Ninguna de las dos sustituye la
validación de perfiles.

## Piloto y documentación local

### Protocolo actual para el cierre R4

**[Descargar el kit externo R4 ZIP](https://github.com/f-slg/fhirviews/raw/refs/heads/main/data-raw/fhirviews-kit-piloto-r4-v2.zip)**
· [SHA-256 del ZIP](https://github.com/f-slg/fhirviews/raw/refs/heads/main/data-raw/fhirviews-kit-piloto-r4-v2.zip.sha256)

El kit incluye el **paquete comprobado 0.5.0.9003**, su identidad, un lanzador,
protocolos R/FHIR y un formulario local en **español e inglés**. El protocolo
**2.1** distingue perfil de persona, nivel técnico y alcance núcleo/siete.
Cada perfil tiene nueve tareas diferentes, preguntas de comprensión, criterios
observables, evidencia, ayuda, tiempos activos/esperas y repetición por tarea.
El alcance siete exige completo y laboratorio R09/F09; núcleo lo excluye
expresamente. La autonomía se limita a tareas repetidas sin ayuda y con evidencia.
[Evaluación detallada](https://github.com/f-slg/fhirviews/blob/main/data-raw/piloto-r4-v2/EVALUACION-PILOTO.md)
· [English](https://github.com/f-slg/fhirviews/blob/main/data-raw/piloto-r4-v2/EVALUACION-PILOTO.en.md).
Conserva las fichas 2.0 con su kit y hash: no se importan en 2.1.

Extrae todo el ZIP y abre R desde esa carpeta. Instala las dependencias indicadas en `LEEME.md` y ejecuta:

```r
source("INICIAR.R")
iniciar_piloto("basico", "sesion-P01-intento01")
abrir_sesion("sesion-P01-intento01")
```

El lanzador verifica el archivo antes de instalarlo en una biblioteca aislada.
Completo añade DBI/DuckDB y requiere R >= 4.2 en este kit; básico usa R >= 4.1.
El formulario conserva fichas separadas, tareas, ayudas e incidencias, y exporta
JSON/CSV/texto. No ejecuta R ni envía resultados. La comprobación técnica deja
pendientes las tareas humanas y la decisión de cierre. Las
[instrucciones del kit](https://github.com/f-slg/fhirviews/blob/main/data-raw/piloto-r4-v2/LEEME.md)
son la guía detallada para participantes: explican cómo comprobar la descarga,
elegir perfil y nivel técnico, ejecutar y repetir tareas, interpretar los
cinco controles, exportar fichas y compartir evidencia con privacidad. Los
[protocolos de perfil R y FHIR](https://github.com/f-slg/fhirviews/tree/main/data-raw/piloto-r4-v2)
describen las tareas individuales. El formulario y el lanzador son herramientas
distintas: uno registra la sesión; el otro instala y ejecuta los controles.

La [guía del participante R4](https://github.com/f-slg/fhirviews/blob/main/data-raw/piloto-r4-v2/PILOTO-R4.md) se incluye en el kit. Usa el candidato que indique su manifiesto
y el ensayo instalado de esta sección. Para ejecutar solamente el recorrido
de seis recursos, sin todo el kit de vigilancia:

```r
Sys.setenv(FHIRVIEWS_R4_SALIDA = "r4-basico-01", FHIRVIEWS_R4_SQL = "false")
source(system.file("examples", "r4-estabilidad.R", package = "fhirviews"))
```

Con `FHIRVIEWS_R4_SQL = "true"` requiere DBI/DuckDB y compara ambos motores.
Cada carpeta debe ser nueva. Este ejemplo local utiliza datos ficticios y
conserva los JSON de salida y su resumen.

### Kit anterior de participantes: candidato 0.5.0

<details>
<summary>Material histórico del piloto 0.5.0</summary>

**[Descargar el kit del piloto ZIP](https://github.com/f-slg/fhirviews/raw/refs/heads/main/data-raw/fhirviews-kit-piloto-v1.zip)**

1. Descarga y descomprime el ZIP.
2. Abre `FORMULARIO-PILOTO.html` en un navegador.
3. Elige el perfil **R** o **FHIR**, registra el candidato y sigue las tareas.
4. Exporta el JSON para conservar ambas fichas y prepara el aviso al mantenedor.
   El envío se realiza manualmente por el canal acordado.

El kit incluye protocolos detallados, casillas de comprobación, registro de
tiempos y ayuda, incidencias, criterios de cierre y un anexo para el observador.
El formulario funciona localmente y no transmite información automáticamente.
El guardado del navegador no sustituye la exportación del informe.

También puedes consultar los protocolos en el repositorio:

- [Perfil R: analista, investigador o epidemiólogo](https://github.com/f-slg/fhirviews/blob/main/data-raw/piloto-participantes-v1/PROTOCOLO-PERFIL-R.md).
- [Perfil FHIR: interoperabilidad e informática sanitaria](https://github.com/f-slg/fhirviews/blob/main/data-raw/piloto-participantes-v1/PROTOCOLO-PERFIL-FHIR.md).
- [Instrucciones y archivos del kit](https://github.com/f-slg/fhirviews/blob/main/data-raw/piloto-participantes-v1/LEEME.md).

El ZIP contiene los materiales de evaluación, no el paquete R. Para un
piloto, el mantenedor entrega el archivo candidato
identificado en el manifiesto para evaluar exactamente la misma versión.
Este kit v1 mantiene la referencia histórica al candidato 0.5.0; para el
cierre actual de SQL → FHIR R4 usa el protocolo R4 anterior.

</details>

### Alternativa avanzada: ejecutar el control técnico del paquete

Este procedimiento manual instala un archivo fuente y ejecuta el ejemplo
técnico incluido en el paquete. **No reemplaza el kit del piloto externo**:
no verifica el ZIP completo, no instala en la biblioteca aislada del kit y no
incluye por sí solo la observación de tareas, la ficha de participante ni el
cierre humano. Para participar, sigue la sección anterior y su
[guía detallada](https://github.com/f-slg/fhirviews/blob/main/data-raw/piloto-r4-v2/LEEME.md).

Úsalo solo si el mantenedor solicita explícitamente repetir ese control. El
archivo debe ser el candidato exacto identificado en `CANDIDATO.json`; no
descargues un `.tar.gz` de otra versión y lo presentes como resultado del kit.

#### Control técnico manual (no es una sesión completa del piloto)

El control usa los datos ficticios incluidos. Instala las dependencias y el
archivo fuente que te entregue el mantenedor:

```r
install.packages(c("cli", "httr2", "jsonlite", "rlang", "V8"))
install.packages("fhirviews_0.5.0.9003.tar.gz", repos = NULL, type = "source")
```

Reinicia R, elige una carpeta nueva y ejecuta:

```r
Sys.setenv(
  FHIRVIEWS_PILOTO_SALIDA = "piloto-basico-01",
  FHIRVIEWS_PILOTO_PERFIL = "basico"
)
source(system.file("examples", "piloto.R", package = "fhirviews"))
```

Abre `piloto-basico-01/aceptacion.csv` para ver los controles y
`aceptacion.json` para sus diagnósticos. Los estados son `aprobado`, `fallo`,
`requiere_revision`, `pendiente` y `no_evaluado`. Cualquier advertencia requiere
revisión y evita la aprobación automática; el informe registra códigos seguros
sin copiar los mensajes originales.

El informe actual usa `esquema_informe = 2`. El perfil `basico` comprueba la API,
los resultados de vigilancia, el rechazo estricto de un bloque incompatible y
el recorrido R4 de cinco tipos desde tablas. Para comprobar también rollback,
consultas SQL parametrizadas y ambas implementaciones de las cinco vistas,
instala `DBI` y `duckdb`, cambia el perfil a `completo` y usa otra carpeta nueva.
Los archivos permanecen locales; completa `experiencia-usuario.txt` con los
obstáculos, la ayuda necesaria y tu evaluación. La aprobación técnica deja
pendiente esa evaluación humana y no valida un servidor ni datos propios.

La ayuda y las viñetas están disponibles en la instalación:

```r
help(package = "fhirviews")
help("vista_ejecutar_lotes", package = "fhirviews")
browseVignettes("fhirviews")
```

La [guía del mantenedor](https://github.com/f-slg/fhirviews/blob/main/inst/examples/PILOTO-MANTENEDOR.md) describe cómo
construir y verificar el candidato, interpretar los códigos y cerrar el piloto.
También se distribuye dentro del paquete, en `examples/PILOTO-MANTENEDOR.md`.

## Nota de versión que abría el README

> **Elige tu versión.** Para CRAN **0.5.1**, empieza por el
> [ejemplo sin conexión](../README.es.md#de-una-tabla-a-fhir-y-de-vuelta).
> La revisión correctiva **0.6.0** añade alias en inglés y conserva la
> API en español. La [guía de instalación](../README.es.md#instalación) distingue
> estas versiones de las de desarrollo.
>
> **Esta rama usa 0.6.0.9000.** Reúne los constructores R4, el lector
> estricto de JSON y las claves de referencia por servidor. Varias revisiones
> comparten este número. El ejemplo de abajo comprueba las funciones disponibles.
