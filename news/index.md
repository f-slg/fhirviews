# Changelog

## fhirviews 0.6.0

- Resources changed with `rapply(how = "replace")` or
  [`purrr::modify()`](https://purrr.tidyverse.org/reference/modify.html)
  no longer give back their original content. These functions keep the
  attributes of the object, and
  [`fhir_write()`](https://f-slg.github.io/fhirviews/reference/fhir_write.md),
  [`view_run()`](https://f-slg.github.io/fhirviews/reference/view_run.md)
  and the other functions used the JSON text read at the beginning
  instead of the changed resources: names hidden that way appeared again
  in the file, without any warning. The same happened with a changed
  response of
  [`fhir_read()`](https://f-slg.github.io/fhirviews/reference/fhir_read.md).
  The object in R still keeps the original text as an attribute: to
  share data, share the file written by
  [`fhir_write()`](https://f-slg.github.io/fhirviews/reference/fhir_write.md),
  not the R object.
- Every function now has an English name, with English arguments,
  results and documentation:
  [`view_run()`](https://f-slg.github.io/fhirviews/reference/view_run.md)
  for
  [`vista_ejecutar()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md),
  [`fhir_connect()`](https://f-slg.github.io/fhirviews/reference/fhir_connect.md)
  for
  [`fhir_conectar()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md),
  etc. The Spanish names still work and are not deprecated; see
  [`?spanish_names`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  for the full list. The two sets of functions can be mixed.
- The English functions return English columns and fields
  (`fhir_validate()$severity`, `fhir_export()$files`), and
  [`view_catalog()`](https://f-slg.github.io/fhirviews/reference/view_catalog.md)
  and
  [`view_template()`](https://f-slg.github.io/fhirviews/reference/view_template.md)
  use a catalog of views with English names and columns (`"patients"`,
  `"vital_signs"`…).
- Errors raised by the English functions mention their names and
  arguments. The classes of objects and errors do not change.
- The help pages, the vignettes and the main README are now in English.
- Messages, warnings, errors and printed summaries are in English unless
  R runs in Spanish, as requested by CRAN. Use
  `options(fhirviews.language = "en")` or `"es"` to choose. Code that
  looks for text in the messages should use the classes instead (for
  example `fhirviews_error_http`).
- Options have English names: `fhirviews.language`,
  `fhirviews.show_query`, `fhirviews.show_details`, `fhirviews.engine`,
  `fhirviews.sql_depth` and `fhirviews.addin_pages`. The Spanish ones
  still work.
- The two tests that ran the DuckDB engine on CRAN are skipped there and
  wherever the `json` extension cannot be loaded. They failed on Linux
  with ‘duckdb’ built with libc++, which disables extensions.
  [`view_run_duckdb()`](https://f-slg.github.io/fhirviews/reference/view_run_duckdb.md)
  now explains this case in its error message.
- [`view_run_batches()`](https://f-slg.github.io/fhirviews/reference/view_run_batches.md)
  and the check of the files of
  [`fhir_export()`](https://f-slg.github.io/fhirviews/reference/fhir_export.md)
  read accented characters correctly when R does not use UTF-8.
- The example of
  [`fhir_disponible()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  no longer sends a request to a public server.
- The example clinical case (`inst/extdata/caso_clinico.ndjson`) follows
  the corrected version of the aprende-fhir workshop: the vaccine is dT,
  given as a booster against tetanus and diphtheria, the breast cancer
  uses the ICD-10 code C50.4 and the oncologist prescribes the
  chemotherapy. Ids do not change.
- [`fhir_update()`](https://f-slg.github.io/fhirviews/reference/fhir_create.md)
  and
  [`fhir_delete()`](https://f-slg.github.io/fhirviews/reference/fhir_create.md)
  reject a resource without a valid `id` before sending any request. A
  resource with `identifier` but no `id` could reach another resource.
  Numeric ids such as `100000` are no longer written as `1e+05`.
- Requests that create or patch resources are no longer repeated after a
  503, because the server may have processed the first one. They are
  still repeated after a 429.
- Text received as JSON is never treated as an address to download.
- `citation("fhirviews")` uses the concept DOI of Zenodo.

## fhirviews 0.5.1

CRAN release: 2026-12-23

- Reenvio a CRAN. `Title` y `Description` solo usan comillas simples
  para nombres de software y paquetes (‘fhirpath.js’, ‘V8’, ‘DuckDB’,
  ‘RStudio’); estandares, especificaciones, formatos y operaciones (HL7
  FHIR, SQL on FHIR, SMART on FHIR, OAuth2, FHIRPath, NDJSON, Parquet,
  \$export, etc.) van sin comillas, como pidio la revision de CRAN.
- Incluye todos los cambios de 0.5.0.9000 a 0.5.0.9003, entre ellos los
  constructores SQL -\> FHIR R4 y el minimo duckdb \>= 1.5.5.

## fhirviews 0.5.0.9003

- Nuevo candidato del piloto R4 con duckdb \>= 1.5.5 declarado tambien
  en Suggests. El lanzador y las guias bilingues exigen la misma version
  minima antes de crear una sesion completa. El protocolo sigue siendo
  2.1; la nueva version, el commit fuente y los checksums distinguen sus
  fichas de las rondas anteriores. La evaluacion con personas sigue
  pendiente.
- El paquete y el kit se reconstruyen y comprueban con identidades
  propias. Los archivos y la evidencia anteriores conservan sus
  versiones originales; este candidato no modifica el envio 0.5.0 a CRAN
  ni asigna un DOI nuevo.

## fhirviews 0.5.0.9002

- El motor DuckDB requiere ahora duckdb 1.5.5 o posterior (antes 1.3.0).
  DuckDB 1.3 no tiene `trunc(DECIMAL, n)`, que el traductor usa para
  `lowBoundary()` y `highBoundary()`; con el cliente R 1.4.0,
  `vista_duckdb(sobrescribir = FALSE)` falla al agregar columnas de
  lista; la linea 1.4 dejo de tener soporte el 17 de noviembre de 2026.
  El kit del piloto R4 conserva su identidad y aun indica 1.3.0.

- Nuevo workflow `DuckDB versiones`: prueba el motor SQL con duckdb
  1.5.5 (minimo) y la version vigente de CRAN (2.0), y falla si alguna
  prueba de DuckDB se omite. Los README y
  [`vista_duckdb()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  documentan que una base creada con DuckDB 2.0 no se abre con versiones
  anteriores; las consultas generadas ya usan la sintaxis `lambda` que
  exige DuckDB 2.0.

- El formulario del piloto conserva respuestas largas y todas las
  incidencias al exportar/retomar JSON. El CSV traduce rótulos y valores
  y conserva códigos para análisis entre idiomas; la autonomía requiere
  comprobaciones y evidencia completas. La CI contrasta los materiales
  del ZIP con los archivos del repositorio.

- Evaluación externa R4, protocolo 2.1: guías equivalentes en español e
  inglés, tareas distintas para perfiles R/FHIR y formulario bilingüe.
  Se registran comprensión, respuestas, evidencia, ayuda y repetición
  por tarea. El alcance de siete constructores exige laboratorio y nivel
  completo; se conserva el mismo candidato comprobado y se separan las
  fichas de rondas anteriores.

- Distribucion independiente del componente Rust en ZIP para Linux
  x86_64 con musl estatico, Windows x64 con CRT estatico y macOS 15
  Intel/Apple Silicon. Incluye SHA-256, fuente, manifiestos y licencias;
  cada plataforma debe aprobar compilacion y consumo desde R instalado
  sin invocar Rust. GitHub Pages conserva los paquetes por version y
  commit. No se crea una release R ni se modifica la identidad de los
  archivos Zenodo anteriores.

- La prueba de privacidad de Bulk Data distingue el token de una ruta de
  archivos: usa una credencial ficticia inequivoca y una carpeta que
  contiene `abc`. Evita fallos intermitentes al coincidir esas letras
  con una ruta temporal y mantiene la comprobacion de que no se imprime
  la credencial.

- El constructor SQL/R a FHIR incorpora `Specimen` y `DiagnosticReport`
  R4, con metadatos generados de los snapshots oficiales 4.0.1. No exige
  paciente o status en Specimen ni subject en DiagnosticReport cuando la
  base R4 no los exige; el id sigue siendo obligatorio por el contrato
  del constructor.

- Nuevas colecciones de referencias como `result[].reference`,
  `specimen[].reference` y `parent[].reference`, desde columnas de
  listas. Mantienen orden y duplicados y rechazan campos/indices que se
  solapen. Los demas objetos complejos repetidos siguen usando indices
  explicitos.

- [`fhir_componente_rust()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  selecciona un ejecutable local opcional mediante un contrato CLI
  versionado.
  [`fhir_desde_tabla()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  y
  [`fhir_desde_sql()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  aceptan `componente`; R conserva las conversiones, construccion y
  salida. Los errores de datos mantienen el diagnostico R completo y su
  precedencia; el respaldo R avisa ante indisponibilidad o
  incumplimiento del contrato. La instalacion del paquete no instala
  Rust ni compila el componente.

- Nuevo ejemplo `inst/examples/laboratorio-r4.R`: consulta SQL, muestra,
  dos observaciones, informe con colecciones variables y tablas
  equivalentes en V8/DuckDB. El candidato de piloto 0.5.0.9001 conserva
  su identidad.

- Concatenar recursos a un acumulador `fhir_recursos(NULL)` conserva
  ahora los literales decimales de las partes no vacias. Antes el
  acumulador descartaba la fuente JSON y cambiaba los limites de
  precision al volver a evaluar decimales recuperados del servidor.

## fhirviews 0.5.0.9001

- El repositorio incluye un kit externo R4 con el candidato comprobado,
  verificacion SHA-256, instalacion aislada, protocolos R/FHIR y
  formulario local. Las tareas y decisiones humanas empiezan pendientes.
  El kit no se distribuye dentro del paquete R ni envia resultados
  automaticamente.
- El catalogo incorpora `vista_plantilla("alergias")` para
  AllergyIntolerance R4. Conserva categorias, estados por su sistema
  canonico y la relacion entre cada reaccion y sus manifestaciones.
  Incluye datos ficticios y comparacion V8/DuckDB; la construccion SQL a
  FHIR mantiene sus cinco tipos.
- Los README separan uso, estado de versiones, pendientes, cita y
  experimentos. La version actual de desarrollo no hereda el DOI del
  archivo 0.5.0.9000.

## fhirviews 0.5.0.9000

- Se prioriza estabilizar el alcance R4 antes de federacion y conversion
  R6. La aceptacion instalada exige ahora cinco tipos y seis recursos
  ficticios, con referencias, elecciones, falsos, ausentes y escala
  decimal conservada. El perfil completo usa SQL parametrizado y compara
  V8 con DuckDB; HAPI valida los seis JSON contra los perfiles base.
  Incluye protocolo externo R4. Los README sustituyen la imagen inicial
  por Mermaid, actualizan arquitectura y aceptacion. El laboratorio Rust
  quedo separado del paquete y comparo los cinco tipos con R, con siete
  tests y 587 controles en los tres sistemas.
- El constructor rechaza separadores invalidos en code y espacios en
  uri, url y canonical, incluso en campos sin un binding cerrado. Los
  errores conservan fila y destino y no cambian los valores para
  hacerlos validos.
- SQL a FHIR admite Immunization, con elecciones de fecha y numero de
  dosis, estado R4, paciente, vacuna y referencias. Incluye ejemplo
  SQLite y un grupo obligatorio de integracion con perfiles, cantidades
  y catalogo de vistas.
- Los contextos SimpleQuantity conservan su restriccion sobre comparator
  sin modificar Quantity general. Date se admite tambien para dateTime
  con precision de fecha, conservando la ausencia de una hora conocida.
- Se incorpora el ORCID del autor en DESCRIPTION, citation() y
  CITATION.cff. El archivo 0.5.0.9000 se publico en Zenodo con DOI
  10.5281/zenodo.24238726; la familia de versiones tiene DOI
  10.5281/zenodo.24238725. Las citas mantienen la asociacion con el
  archivo exacto, independiente de la aceptacion por CRAN.
- SQL a FHIR admite tambien Encounter y Condition. Los metadatos R4
  incluyen bindings, codigos requeridos enumerables y destinos de
  Reference; se comprueban pares system/code, traducciones y tipos de
  referencia. Los bindings extensibles no se convierten en enumeraciones
  cerradas.
- Se anade un ejemplo instalado de paciente, encuentro y diagnostico, y
  un grupo obligatorio de integracion con perfiles base Encounter y
  Condition.
- La integracion SQL DBI prueba PostgreSQL y SQL Server Developer reales
  en contenedores fijados por digest: parametros, tipos nativos, BIGINT,
  escala decimal, valores ausentes y retorno a tablas con V8 y DuckDB.
  Incluye ejecucion automatica, evidencia local y limpieza de
  contenedores.
- Los README documentan la ampliacion de SQL a FHIR por grupos y los
  recursos pendientes: laboratorio, medicamentos, organizaciones y
  profesionales.
- `fhir_leer(..., como_recursos = TRUE)` conserva el JSON recibido para
  mantener la escala decimal al volver del servidor a las vistas. El
  valor por defecto mantiene la lista de R habitual.
- La integracion aislada exige el recorrido SQL a Patient/Observation,
  validacion contra perfiles base R4, referencias persistidas y retorno
  a tablas con ambos motores, con control negativo del validador.
- Los motores V8 y DuckDB superan las 144 pruebas incluidas de SQL on
  FHIR (133 shareable y 11 experimentales). Se preserva la escala
  decimal del JSON original y se completan las zonas desconocidas de los
  limites DateTime, sin cambiar zonas explicitas ni la biblioteca
  fhirpath.js.
- [`fhir_mapa()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md),
  [`fhir_desde_tabla()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  y
  [`fhir_desde_sql()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  construyen Patient y Observation desde columnas mediante destinos JSON
  explicitos, con constantes, referencias, colecciones y comprobaciones
  estructurales de R4.
  [`fhir_escribir()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  guarda JSON o NDJSON conservando los decimales originales.
- DuckDB calcula limites decimales sobre literales y rutas estaticas
  desde el recurso con indices explicitos. Las operaciones que pierden
  identidad, escalas fuera de -18 a 8 o numeros no representables
  producen un error.
- Se incluye lossless-json 4.3.3 para conservar precision en V8
  antiguos. El banco oficial y la conversion de Bundles a NDJSON
  conservan los literales numericos originales, incluidos sus ceros
  finales.

## fhirviews 0.5.0

Primera versión preparada para enviarse a CRAN.

### Nuevas funciones

- [`vista_ejecutar_lotes()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  lee NDJSON y gzip por bloques y entrega cada tabla a una función de
  procesamiento, sin acumular la entrada ni la salida. Con
  `estricto = TRUE` exige un contrato explícito de tipos, comprueba los
  valores antes de convertir o entregar cada bloque y produce errores
  estructurados sin incluir datos ni mensajes del destino.
- Nuevos ejemplos en `inst/examples/`: `vigilancia.R`, una demostración
  reproducible de vigilancia con datos ficticios, controles de conteo,
  resúmenes territoriales y mensuales y procedencia de los resultados; y
  `lotes-transaccion.R`, con el rollback de una carga fallida y el
  reemplazo completo al reintentar, sin acumular duplicados.

### Exportación masiva

- Las exportaciones usan archivos temporales y registros de checksum. Al
  consultar de nuevo el mismo trabajo se reutilizan los archivos
  completos; los ausentes o alterados se vuelven a descargar desde el
  inicio.
- Cada recurso NDJSON (también gzip) se verifica por bloques, con su
  tipo y el conteo del manifiesto, antes de registrar la descarga como
  completa. Los registros anteriores se vuelven a descargar para aplicar
  la validación.

### Privacidad y seguridad

- Los errores HTTP y de respuestas no JSON omiten el contenido del
  servidor por defecto; `fhirviews.mostrar_detalles = TRUE` permite
  depurarlo. El parámetro `_id` también se oculta en las URL de error.
- Las cabeceras de la conexión se envían únicamente a su base FHIR.
- SMART Backend Services rechaza claves RSA menores de 2048 bits.

### Correcciones

- [`fhir_validar()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  devuelve `valido = NA` ante errores HTTP o respuestas incompletas y
  conserva el estado HTTP en el atributo `estado`.
- Se corrigen los enlaces de paginación relativos al origen y los que
  contienen solo parámetros, sin duplicar la ruta base del servidor.
- [`vista_duckdb()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  guarda todas las vistas en una transacción y cierra las conexiones
  propias si falla, evitando tablas parcialmente actualizadas.
- Los tipos de texto explícitos se convierten a caracteres;
  `positiveInt` y `unsignedInt` avisan ante valores fuera de rango,
  conservando los datos. Los enteros no finitos también generan un
  aviso.
- La caché FHIRPath ya no confunde nombres con propiedades heredadas de
  JavaScript.
- Se corrige un mensaje no ASCII de
  [`vista_ejecutar_lotes()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  que causaba una advertencia de portabilidad en `R CMD check`.

### Documentación y desarrollo

- La viñeta de grandes volúmenes requiere
  `FHIRVIEWS_VINETAS_DUCKDB=true` para ejecutar DuckDB, evitando
  descargas durante la construcción estándar.
- La guía del mantenedor (`inst/examples/PILOTO-MANTENEDOR.md`) describe
  el kit de aceptación técnica del piloto, con perfiles básico y
  completo.
- La integración continua comprueba el paquete en R-devel y R 4.1,
  verifica el archivo fuente construido en una instalación independiente
  y prueba el cliente contra un servidor HAPI aislado con una imagen
  fijada por digest.

## fhirviews 0.4.0

Correcciones de una auditoría del paquete, con pruebas de escritura
contra un servidor HAPI FHIR propio, y preparación para CRAN. No hay
cambios incompatibles.

### Correcciones

- [`vista_ejecutar_duckdb()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  devolvía una tabla vacía con recursos que venían de un Bundle de una
  sola entrada, por ejemplo una búsqueda de
  [`fhir_buscar()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  con un único resultado: el Bundle se escribía como si fuera el
  recurso.
  [`vista_ejecutar()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  no estaba afectada.
- Los parámetros numéricos de búsqueda se enviaban en notación
  científica: `fhir_buscar(con, "Patient", _count = 100000)` llegaba al
  servidor como `_count=1e+05`. Ahora los números se envían completos y
  las fechas y horas de R (`POSIXct`), en ISO 8601 y UTC.
- [`vista_ejecutar_duckdb()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  ya no altera el generador de números aleatorios de R (`.Random.seed`)
  al crear su tabla temporal.
- [`vista_ejecutar_duckdb()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  acepta, como
  [`vista_ejecutar()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md),
  texto JSON y archivos `.json` con un recurso o un Bundle (antes los
  tomaba como rutas NDJSON o nombres de tabla y fallaba).
- [`fhir_recursos()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  da un error claro con valores que no son recursos, como `'[1, 2, 3]'`
  o `list(42)`, en lugar de “subíndice fuera de los límites”.
- [`tx_expandir()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  y
  [`tx_validar_codigo()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  con un ValueSet como recurso envían cada parámetro con su tipo de la
  operación (`system` y `url` como `valueUri`, `code` como `valueCode`,
  `count` como `valueInteger`…): los servidores estrictos, como HAPI,
  rechazaban `system` enviado como texto.

### Mejoras

- [`vista_validar()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  (y por tanto
  [`vista_ejecutar()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md))
  avisa, con la clase `fhirviews_aviso_vista`, si `resource` no es un
  tipo de recurso de FHIR R4 o si una ruta usa un elemento que no existe
  (`name.familia`, `resource = "Patiente"`): FHIRPath no da error en
  esos casos y la vista devolvía una tabla vacía o columnas sin valores.
- [`tx_validar_codigo()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  envía varios códigos en Bundles `batch` de hasta 100 (nuevo argumento
  `lote = TRUE`), con una petición por Bundle en lugar de una por
  código. Si el servidor no admite `batch`, valida de a uno como antes.
- Los mensajes de error ya no muestran los valores de la consulta de la
  URL (`identifier=***`), que pueden ser datos de pacientes o firmas de
  URL de descarga. La opción `fhirviews.mostrar_consulta = TRUE` muestra
  la URL completa. La ayuda del paquete
  ([`?fhirviews`](https://f-slg.github.io/fhirviews/reference/fhirviews-package.md))
  describe las opciones.
- [`fhir_tabla()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  es unas 20 veces más rápida (100 000 pacientes en 1,5 s en lugar de 30
  s), lo que también acelera la vista previa del panel *Connections* de
  RStudio.
- [`fhir_buscar()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  y
  [`fhir_everything()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  reúnen las páginas en tiempo lineal (antes el costo crecía con el
  cuadrado del número de páginas).
- fhirpath.js 5.2.2 (solo cambia el empaquetado de npm).
- La caché de expresiones FHIRPath compiladas tiene un límite de 1000.

### Preparación para CRAN

- La viñeta *Tasas por cantón con FHIR y pobecu* pasa a ser un artículo
  de la web (`vignettes/articles/`, misma dirección) y pobecu sale de
  Suggests: así todas las dependencias están en CRAN.
- Los ejemplos que usan servidores públicos (hapi.fhir.org, tx.fhir.org)
  corren en sesiones interactivas y en la web, no en `R CMD check`; la
  viñeta de volumen no descarga la extensión json de DuckDB durante el
  check.
- [`fhirviews_motor()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  devuelve un objeto que se imprime, en lugar de escribir en la consola
  al llamarla.
- Título más corto y los contribuyentes de SQL on FHIR como titulares
  del banco de pruebas incluido.

### Pruebas

- `tests/testthat/test-servidor.R` prueba contra un servidor propio
  (variable `FHIRVIEWS_SERVIDOR_ESCRITURA`, por ejemplo un HAPI local)
  el ciclo de escritura completo, una transacción con referencias
  `urn:uuid`, las vistas con V8 y DuckDB sobre los datos del servidor,
  [`fhir_tabla()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md),
  `$expand`, `$validate-code` en lote y la exportación masiva `$export`
  de punta a punta.

## fhirviews 0.3.0

Esta versión amplía el motor DuckDB a todo el perfil *shareable* y la
mayor parte de FHIRPath N1, con la misma semántica que fhirpath.js;
agrega las operaciones de terminología (`$expand`, `$lookup`,
`$validate-code`) y un catálogo de vistas listas para salud pública, y
corrige el envío de las operaciones (`$`) a servidores reales. No hay
cambios incompatibles.

### Motor DuckDB

- El motor DuckDB
  ([`vista_ejecutar_duckdb()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md),
  [`vista_sql()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md))
  traduce muchas más funciones de FHIRPath:
  [`union()`](https://rdrr.io/r/base/sets.html), `combine()`,
  [`intersect()`](https://rdrr.io/r/base/sets.html), `exclude()`,
  `isDistinct()`, `subsetOf()`, `supersetOf()`, `allTrue()`,
  `anyTrue()`, `allFalse()`, `anyFalse()`, `indexOf()`,
  `replaceMatches()`, [`split()`](https://rdrr.io/r/base/split.html),
  `toChars()`, `toBoolean()`, `convertsToInteger()`,
  `convertsToDecimal()`, `convertsToBoolean()`, `convertsToString()`,
  [`abs()`](https://rdrr.io/r/base/MathFun.html),
  [`ceiling()`](https://rdrr.io/r/base/Round.html),
  [`floor()`](https://rdrr.io/r/base/Round.html),
  [`round()`](https://rdrr.io/r/base/Round.html),
  [`truncate()`](https://rdrr.io/r/base/seek.html),
  [`sqrt()`](https://rdrr.io/r/base/MathFun.html),
  [`power()`](https://rdrr.io/r/stats/power.html) (exacta),
  [`trace()`](https://rdrr.io/r/base/trace.html), `is()`/`as()` como
  funciones y `lowBoundary()`/`highBoundary()` de fechas y horas. Pasa 7
  de las 11 pruebas experimentales del banco oficial, como el motor V8
  (antes 3).
- Las funciones que ya traducía siguen ahora la semántica de fhirpath.js
  en los casos límite que antes daban otro resultado sin aviso:
  comparaciones de fechas con distinta precisión y zona horaria,
  igualdad entre valores de distinto tipo (`birthDate = '1970-06-15'` es
  falso), números comparados con 8 decimales (`0.1 + 0.2 = 0.3`),
  `toInteger()`/`toDecimal()` de textos,
  [`substring()`](https://rdrr.io/r/base/substr.html) fuera de rango,
  [`replace()`](https://rdrr.io/r/base/replace.html) con patrón vacío,
  `trim()` con espacios de Unicode, `iif()` con condiciones no lógicas,
  el orden de `|` y [`toString()`](https://rdrr.io/r/base/toString.html)
  de números.
- Sigue el tipo FHIR de cada expresión con el modelo R4 (el mismo de
  fhirpath.js), lo que permite elegir solo las variantes de cada
  elemento de elección y comparar fechas, textos y horas según su tipo.
- Lo que no se puede traducir con certeza da un error:
  `fhirviews_error_sql` al traducir (por ejemplo, expresiones regulares
  con construcciones que JavaScript y RE2 interpretan distinto, o
  `lowBoundary()` de decimales) y `fhirviews_error_vista` al ejecutar
  cuando depende de los datos (una fecha sin hora frente a una fecha y
  hora, textos con caracteres que DuckDB pasa a mayúsculas de otra
  forma, `skip()` con un número negativo…).
- Nuevo argumento `diferido` de
  [`vista_ejecutar_duckdb()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md):
  con `diferido = TRUE` devuelve una tabla de dplyr (dbplyr) sobre la
  consulta, para filtrar y resumir en DuckDB y traer a R solo el
  resultado. dplyr y dbplyr se agregan a Suggests.
- Una columna sin tipo cuyos valores son todos números enteros llega a R
  como entero, como en
  [`vista_ejecutar()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md).

### Terminologías

- Nuevas funciones para trabajar con un servidor de terminología FHIR
  (por ejemplo, [tx.fhir.org](https://tx.fhir.org/r4) o un Snowstorm),
  con la misma conexión de
  [`fhir_conectar()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md),
  su token o su autenticación SMART on FHIR:
  - [`tx_expandir()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md):
    operación `ValueSet/$expand` con paginación (`offset` y `count`)
    para expansiones grandes; acepta la URL canónica del `ValueSet` o un
    `ValueSet` propio (lista, JSON o archivo) y devuelve un `data.frame`
    con `system`, `code`, `display` y `version`.
  - [`tx_buscar_codigo()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md):
    operación `CodeSystem/$lookup`, con el nombre, las designaciones y
    las propiedades del código.
  - [`tx_validar_codigo()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md):
    operación `ValueSet/$validate-code` para un vector de códigos.
- [`vista_con_valueset()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  agrega a un `ViewDefinition` los códigos de una expansión (como
  constantes y un `where`, o como columna lógica), de modo que un
  indicador definido con un `ValueSet` se calcula con
  [`vista_ejecutar()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  o
  [`vista_ejecutar_duckdb()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  sin red. La forma de la condición mantiene la expresión corta con
  miles de códigos.
- Nueva sección sobre terminologías en la viñeta *Servidores reales y
  grandes volúmenes*.

### Catálogo de vistas para salud pública

- Nuevas
  [`vista_catalogo()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  y
  [`vista_plantilla()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md):
  una biblioteca de `ViewDefinition` listos para usar (JSON estándar de
  SQL on FHIR en `inst/vistas`) con las tablas más comunes en vigilancia
  y salud pública: `pacientes` (sexo, nacimiento, fallecimiento, cantón
  y provincia de residencia), `signos_vitales` (una fila por medición,
  con la presión sistólica y diastólica separadas), `diagnosticos`
  (CIE-10 y SNOMED CT), `notificacion_obligatoria` (dengue, malaria y
  tuberculosis por defecto, con la lista de categorías CIE-10 como
  constante), `inmunizaciones`, `encuentros` y `medicamentos`. Todas
  usan `getResourceKey()` y `getReferenceKey()` para unir las tablas, y
  dan los mismos resultados con
  [`vista_ejecutar()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  y
  [`vista_ejecutar_duckdb()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md).
- [`vista_plantilla()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  permite cambiar las constantes de una vista con el argumento
  `constantes`.

### Correcciones

- Las operaciones (`$expand`, `$lookup`, `$everything`, `$export`…) con
  parámetros de búsqueda se envían con el `$` sin codificar. Antes la
  URL se reconstruía con
  [`httr2::req_url_query()`](https://httr2.r-lib.org/reference/req_url.html)
  y, según la versión de libcurl, el `$` viajaba como `%24`, que
  servidores como tx.fhir.org rechazan con 404 (*Unknown operation*).

## fhirviews 0.2.0

Esta versión prepara fhirviews para servidores y volúmenes reales:
autenticación SMART on FHIR, exportación masiva con `$export` y un
segundo motor de vistas sobre DuckDB, entre 16 y 37 veces más rápido que
el motor V8 (un millón de pacientes en unos 5,5 segundos). No hay
cambios incompatibles.

### Autenticación SMART on FHIR

- [`fhir_conectar()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  tiene un nuevo argumento `autenticacion` para servidores protegidos
  con SMART on FHIR / OAuth2 (`token` sigue funcionando igual):
  - [`fhir_auth_cliente()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md):
    *client credentials* con secreto (HTTP Basic o en el cuerpo, según
    lo que admita el servidor).
  - [`fhir_auth_backend()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md):
    SMART Backend Services, con un JWT firmado (RS384 o ES384) a partir
    de una clave privada y su `kid`. Requiere los paquetes jose y
    openssl.
  - [`fhir_auth_interactiva()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md):
    *authorization code* con PKCE y lanzamiento *standalone* (`aud`),
    con inicio de sesión en el navegador.
- [`fhir_smart_configuracion()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  descubre el *token endpoint* y el *authorization endpoint* en
  `.well-known/smart-configuration` o, como respaldo, en las extensiones
  `oauth-uris` del `CapabilityStatement`.
- El token se pide en la primera petición, se renueva solo al expirar (y
  una vez más si el servidor lo rechaza con 401), solo se envía al
  servidor de la conexión y nunca se imprime, igual que el secreto y la
  clave.

### Exportación masiva (FHIR Bulk Data)

- [`fhir_exportar()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  implementa el cliente de [FHIR Bulk Data
  Access](https://hl7.org/fhir/uv/bulkdata/): inicia `$export` a nivel
  de sistema, de pacientes o de un `Group` (con `_type`, `_since` y
  `_typeFilter`), consulta el estado respetando `Retry-After` y
  mostrando `X-Progress`, y descarga los archivos NDJSON del manifiesto
  (con el token solo si `requiresAccessToken` lo pide y solo al mismo
  servidor). Devuelve las rutas por tipo de recurso, listas para
  [`vista_ejecutar()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md).
  Los `OperationOutcome` del manifiesto se descargan y se avisan.
- [`fhir_exportar_estado()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  y
  [`fhir_exportar_cancelar()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  para el modo asíncrono (`esperar = FALSE`).

### Motor DuckDB (experimental)

- Segundo motor de vistas:
  [`vista_sql()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  traduce un `ViewDefinition` a una consulta SQL de DuckDB y
  [`vista_ejecutar_duckdb()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  la ejecuta directamente sobre archivos NDJSON (también comprimidos o
  con comodines) o Parquet, sin cargar los recursos en R; con `tabla`,
  guarda el resultado en una base DuckDB en lugar de traerlo a R.
  Requiere duckdb 1.3.0 o posterior.
- Admite un subconjunto de FHIRPath: navegación, elementos de elección
  (`value`, `effective`, `onset`…), `where()`,
  [`exists()`](https://rdrr.io/r/base/exists.html), `empty()`,
  `first()`, `join()`, `ofType()`, `extension()`, `getResourceKey()`,
  `getReferenceKey()`, comparaciones, lógica y constantes. Lo que no
  puede traducir con certeza da un error de clase `fhirviews_error_sql`,
  nunca un resultado aproximado.
- Pasa las 133 pruebas *shareable* del banco oficial
  (`vista_conformidad(motor = "duckdb")`) y una prueba diferencial exige
  que dé las mismas tablas (valores y tipos) que
  [`vista_ejecutar()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  con las vistas de todas las viñetas.
- Rendimiento de punta a punta desde NDJSON: 250 000 pacientes en 1,7 s
  (62 s con el motor V8) y un millón en 5,5 s.

### Documentación

- Nueva viñeta *Servidores reales y grandes volúmenes*: autenticación
  SMART paso a paso, `$export` (con una exportación real contra el
  servidor de referencia de SMART Health IT) y el motor DuckDB.
- README con los nuevos casos de uso, la comparación de rendimiento
  entre motores y la comparación con pathling y fhircrackr; artículo
  *Cómo funciona por dentro* ampliado con las tres piezas nuevas.

### Pruebas

- La autenticación se verificó con un servidor SMART local que comprueba
  la firma de cada JWT con una implementación independiente (Python y
  PyJWT), incluidos la renovación del token, el reintento tras un 401 y
  el rechazo de credenciales o claves incorrectas.
- La exportación se verificó contra
  <https://bulk-data.smarthealthit.org>.
- El servidor simulado de las pruebas decodifica las URL, que según la
  versión de R y de curl llegan con `$` codificado como `%24`.

## fhirviews 0.1.0

- Primera versión.

### Correcciones de la auditoría técnica

- [`fhir_buscar()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  y
  [`fhir_everything()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  dejan de paginar (con un aviso) si el servidor repite un enlace
  [`next`](https://rdrr.io/r/base/Control.html), en lugar de entrar en
  un bucle infinito.
- [`fhir_crear()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  envía los Bundle `transaction` y `batch` a la base del servidor
  (`POST [base]`), que los procesa, en vez de guardarlos como un recurso
  Bundle.
- [`vista_validar()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  rechaza `column`, `select` y `unionAll` vacíos (antes `unionAll: []`
  daba un error poco claro) y las constantes con nombres reservados
  (`resource`, `rowIndex`…), que quedaban ocultas.
- Las vistas sobre recursos de varios tipos leídos de JSON o NDJSON ya
  no vuelven a convertirlos a JSON: unas 9 veces más rápidas.
- `type` ya no trunca ni convierte en `NA` en silencio: si un valor no
  es compatible, se avisa y se conserva. Las columnas sin `type` y sin
  valores toman el tipo del modelo de FHIR R4, de modo que la misma
  vista da siempre los mismos tipos.
- [`fhir_conectar()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  avisa si un token viajaría sin cifrar por http.
- [`fhir_recursos()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  informa claramente si un archivo no existe y acepta un vector con
  varias rutas de archivo.

### Cliente FHIR

- [`fhir_conectar()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md),
  [`fhir_buscar()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  (paginación automática por los enlaces
  [`next`](https://rdrr.io/r/base/Control.html)),
  [`fhir_leer()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md),
  [`fhir_crear()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md),
  [`fhir_actualizar()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md),
  [`fhir_borrar()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md),
  [`fhir_everything()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md),
  [`fhir_validar()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md),
  [`fhir_capacidades()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md),
  [`fhir_peticion()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md),
  [`fhir_ejecutar_texto()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  y
  [`fhir_disponible()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md),
  con httr2.
- `application/fhir+json`, token *bearer* (solo se envía al servidor de
  la conexión), reintentos ante 429/503 y errores legibles a partir del
  `OperationOutcome`, con una clase por código HTTP.
- [`fhir_peticion()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  devuelve un objeto `fhir_respuesta` que se imprime con el estado y el
  JSON con sangría, como Postman.

### Vistas SQL on FHIR

- [`vista_ejecutar()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  aplica un `ViewDefinition` a recursos (listas, Bundles, JSON, NDJSON o
  archivos `.ndjson.gz`) y devuelve un `data.frame`. Admite `select`
  anidados, `column` (`type`, `collection`), `forEach`, `forEachOrNull`,
  `repeat`, `unionAll`, `where`, `constant` y `%rowIndex`. Evalúa por
  lotes, con una llamada a FHIRPath por expresión y nivel.
- [`vista_validar()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md),
  [`vista_leer()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md),
  [`vista_crear()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md),
  [`vista_json()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md),
  [`vista_fhirpath()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md),
  [`fhir_recursos()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md),
  [`fhir_tabla()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  y
  [`fhir_vista()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  (descargar del servidor y aplicar la vista en un paso).
- FHIRPath con fhirpath.js 5.2.1 (HL7/fhirpath.js) en V8, con
  `getResourceKey()` y `getReferenceKey()`. La capa de FHIRPath está
  separada
  ([`fhirviews_motor()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md))
  para poder sustituirla por un motor en R.
- [`vista_conformidad()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  ejecuta el banco oficial de pruebas de SQL on FHIR (incluido; o el más
  reciente con `descargar = TRUE`) y genera el informe en el formato
  oficial. Pasan las 133 pruebas *shareable* y 7 de las 11
  experimentales.
- [`vista_duckdb()`](https://f-slg.github.io/fhirviews/reference/spanish_names.md)
  guarda vistas como tablas de DuckDB (o de otra conexión DBI) para
  consultarlas con SQL.

### RStudio

- El servidor se registra en el panel *Connections* (tipos de recurso,
  columnas, vista previa) y aparece en el diálogo *New Connection*.
- Addins *Ejecutar petición FHIR* y *Ejecutar ViewDefinition*.

### Datos y documentación

- Caso clínico ficticio del taller aprende-fhir
  (`inst/extdata/caso_clinico.ndjson`) y casos ficticios de dengue 2025
  por cantón (`inst/extdata/dengue_2025.ndjson.gz`).
- Viñetas *Primeros pasos con fhirviews*, *ViewDefinition en detalle* y
  *Tasas por cantón con FHIR y pobecu*.
