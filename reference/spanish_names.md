# Spanish names of the functions

The package was first published with Spanish names. They still work,
with the same behaviour, so existing code does not have to change. Each
one is equivalent to an English function, which has the full
documentation:

## Usage

``` r
fhir_auth_cliente(
  id,
  secreto,
  alcances = "system/*.read",
  url_token = NULL,
  envio = NULL
)

fhir_auth_backend(
  id,
  clave_privada,
  alcances = "system/*.read",
  kid = NULL,
  contrasena = NULL,
  url_token = NULL
)

fhir_auth_interactiva(
  id,
  alcances = c("openid", "fhirUser", "launch/patient", "patient/*.read"),
  secreto = NULL,
  url_autorizacion = NULL,
  url_token = NULL,
  redireccion = "http://localhost:1410/",
  cache_disco = FALSE
)

fhir_smart_configuracion(url, tiempo = 30)

fhir_exportar(
  con,
  nivel = c("sistema", "paciente", "grupo"),
  grupo = NULL,
  tipos = NULL,
  desde = NULL,
  filtros = NULL,
  carpeta = tempfile("fhir_export_"),
  esperar = TRUE,
  intervalo = NULL,
  max_espera = 3600,
  progreso = interactive()
)

fhir_exportar_estado(
  x,
  esperar = FALSE,
  descargar = TRUE,
  intervalo = NULL,
  max_espera = 3600,
  progreso = interactive()
)

fhir_exportar_cancelar(x)

vista_catalogo()

vista_plantilla(nombre, constantes = NULL)

fhir_conectar(
  url,
  token = NULL,
  cabeceras = list(),
  tiempo = 60,
  verificar = TRUE,
  panel = TRUE,
  autenticacion = NULL
)

fhir_disponible(url, tiempo = 5)

fhir_peticion(
  con,
  metodo = "GET",
  ruta = "",
  cuerpo = NULL,
  parametros = list(),
  cabeceras = list()
)

fhir_buscar(
  con,
  recurso,
  ...,
  parametros = list(),
  max_paginas = Inf,
  progreso = interactive()
)

fhir_leer(con, recurso, id = NULL, version = NULL, como_recursos = FALSE)

fhir_everything(
  con,
  recurso = "Patient",
  id,
  parametros = list(),
  max_paginas = Inf,
  progreso = interactive()
)

fhir_crear(con, recurso)

fhir_actualizar(con, recurso)

fhir_borrar(con, recurso, id = NULL)

fhir_validar(con, recurso, perfil = NULL)

fhir_capacidades(con)

fhir_componente_rust(binario, fallback = TRUE, tiempo = 60L)

vista_conformidad(
  archivos = NULL,
  descargar = FALSE,
  ref = "main",
  directorio = NULL,
  informe = NULL,
  motor = c("v8", "duckdb")
)

vista_duckdb(recursos, vistas, con_db = NULL, sobrescribir = TRUE)

fhir_mapa(
  recurso,
  campos = character(),
  constantes = list(),
  referencias = character()
)

fhir_desde_tabla(datos, mapa, componente = NULL)

fhir_desde_sql(con_db, sql, mapa, parametros = NULL, componente = NULL)

fhir_escribir(recursos, archivo, formato = c("ndjson", "json"))

vista_fhirpath(recursos, expresion, variables = list(), simplificar = TRUE)

fhirviews_motor()

fhirviews_version_fhirpath()

vista_ejecutar_lotes(
  archivos,
  vista,
  procesar,
  tamano_lote = 10000L,
  estricto = FALSE
)

fhir_recursos(x)

fhir_conexion_activa()

fhir_desconectar(con)

fhir_vista(
  con,
  vista,
  ...,
  parametros = list(),
  max_paginas = Inf,
  progreso = interactive()
)

fhir_ejecutar_texto(texto, con = fhir_conexion_activa())

addin_peticion()

addin_vista()

vista_sql(vista, desde = "recursos")

vista_ejecutar_duckdb(
  archivos,
  vista,
  con_db = NULL,
  tabla = NULL,
  diferido = FALSE
)

fhir_tabla(recursos, tipo = NULL, max_caracteres = 200L)

tx_expandir(
  con,
  valueset,
  filtro = NULL,
  max = Inf,
  tamano_pagina = 1000L,
  parametros = list()
)

tx_buscar_codigo(con, sistema, codigo, version = NULL, propiedades = NULL)

tx_validar_codigo(con, valueset, sistema, codigo, display = NULL, lote = TRUE)

vista_con_valueset(
  vista,
  expansion,
  ruta = "code.coding",
  nombre = "vs",
  columna = NULL
)

vista_validar(vista)

vista_leer(x, validar = TRUE)

vista_crear(
  recurso,
  columnas,
  por_cada = NULL,
  incluir_vacios = FALSE,
  columnas_recurso = c(id = "getResourceKey()"),
  where = NULL,
  constantes = NULL,
  nombre = NULL
)

vista_json(vista, bonito = TRUE)

vista_ejecutar(recursos, vista, validar = TRUE)
```

## Arguments

- id:

  Same argument as in the English function.

- secreto:

  Same as `secret` in the English function.

- alcances:

  Same as `scopes` in the English function.

- url_token:

  Same as `token_url` in the English function.

- envio:

  Same as `secret_in` in the English function.

- clave_privada:

  Same as `private_key` in the English function.

- kid:

  Same argument as in the English function.

- contrasena:

  Same as `password` in the English function.

- url_autorizacion:

  Same as `authorize_url` in the English function.

- redireccion:

  Same as `redirect_uri` in the English function.

- cache_disco:

  Same as `cache_disk` in the English function.

- url:

  Same argument as in the English function.

- tiempo:

  Same as `timeout` in the English function.

- con:

  Same argument as in the English function.

- nivel:

  Same as `level` in the English function.

- grupo:

  Same as `group` in the English function.

- tipos:

  Same as `types` in the English function.

- desde:

  Same as `since` in
  [`fhir_export()`](https://f-slg.github.io/fhirviews/reference/fhir_export.md)
  and `from` in
  [`view_sql()`](https://f-slg.github.io/fhirviews/reference/view_sql.md).

- filtros:

  Same as `type_filters` in the English function.

- carpeta:

  Same as `dir` in the English function.

- esperar:

  Same as `wait` in the English function.

- intervalo:

  Same as `interval` in the English function.

- max_espera:

  Same as `max_wait` in the English function.

- progreso:

  Same as `progress` in the English function.

- x:

  Same argument as in the English function.

- descargar:

  Same as `download` in the English function.

- nombre:

  Same as `name` in the English function.

- constantes:

  Same as `constants` in the English function.

- token:

  Same argument as in the English function.

- cabeceras:

  Same as `headers` in the English function.

- verificar:

  Same as `verify` in the English function.

- panel:

  Same as `pane` in the English function.

- autenticacion:

  Same as `auth` in the English function.

- metodo:

  Same as `method` in the English function.

- ruta:

  Same as `path` in the English function.

- cuerpo:

  Same as `body` in the English function.

- parametros:

  Same as `params` in the English function.

- recurso:

  Same as `resource` in the English function.

- ...:

  Same argument as in the English function.

- max_paginas:

  Same as `max_pages` in the English function.

- version:

  Same argument as in the English function.

- como_recursos:

  Same as `as_resources` in the English function.

- perfil:

  Same as `profile` in the English function.

- binario:

  Same as `binary` in the English function.

- fallback:

  Same argument as in the English function.

- archivos:

  Same as `files` in the English function.

- ref:

  Same argument as in the English function.

- directorio:

  Same as `dir` in the English function.

- informe:

  Same as `report` in the English function.

- motor:

  Same as `engine` in the English function.

- recursos:

  Same as `resources` in the English function.

- vistas:

  Same as `views` in the English function.

- con_db:

  Same argument as in the English function.

- sobrescribir:

  Same as `overwrite` in the English function.

- campos:

  Same as `fields` in the English function.

- referencias:

  Same as `references` in the English function.

- datos:

  Same as `data` in the English function.

- mapa:

  Same as `mapping` in the English function.

- componente:

  Same as `component` in the English function.

- sql:

  Same argument as in the English function.

- archivo:

  Same as `file` in the English function.

- formato:

  Same as `format` in the English function.

- expresion:

  Same as `expression` in the English function.

- variables:

  Same argument as in the English function.

- simplificar:

  Same as `simplify` in the English function.

- vista:

  Same as `view` in the English function.

- procesar:

  Same as `callback` in the English function.

- tamano_lote:

  Same as `batch_size` in the English function.

- estricto:

  Same as `strict` in the English function.

- texto:

  Same as `text` in the English function.

- tabla:

  Same as `table` in the English function.

- diferido:

  Same as `lazy` in the English function.

- tipo:

  Same as `type` in the English function.

- max_caracteres:

  Same as `max_chars` in the English function.

- valueset:

  Same argument as in the English function.

- filtro:

  Same as `filter` in the English function.

- max:

  Same argument as in the English function.

- tamano_pagina:

  Same as `page_size` in the English function.

- sistema:

  Same as `system` in the English function.

- codigo:

  Same as `code` in the English function.

- propiedades:

  Same as `properties` in the English function.

- display:

  Same argument as in the English function.

- lote:

  Same as `batch` in the English function.

- expansion:

  Same argument as in the English function.

- columna:

  Same as `column` in the English function.

- validar:

  Same as `validate` in the English function.

- columnas:

  Same as `columns` in the English function.

- por_cada:

  Same as `for_each` in the English function.

- incluir_vacios:

  Same as `keep_empty` in the English function.

- columnas_recurso:

  Same as `resource_columns` in the English function.

- where:

  Same argument as in the English function.

- bonito:

  Same as `pretty` in the English function.

## Value

The same as the equivalent English function, with Spanish column names.

## Details

|  |  |
|----|----|
| Spanish | English |
| `addin_peticion()` | [`addin_request()`](https://f-slg.github.io/fhirviews/reference/addin_request.md) |
| `addin_vista()` | [`addin_view()`](https://f-slg.github.io/fhirviews/reference/addin_request.md) |
| `fhir_actualizar()` | [`fhir_update()`](https://f-slg.github.io/fhirviews/reference/fhir_create.md) |
| `fhir_auth_backend()` | [`fhir_auth_backend_service()`](https://f-slg.github.io/fhirviews/reference/fhir_auth.md) |
| `fhir_auth_cliente()` | [`fhir_auth_client()`](https://f-slg.github.io/fhirviews/reference/fhir_auth.md) |
| `fhir_auth_interactiva()` | [`fhir_auth_interactive()`](https://f-slg.github.io/fhirviews/reference/fhir_auth.md) |
| `fhir_borrar()` | [`fhir_delete()`](https://f-slg.github.io/fhirviews/reference/fhir_create.md) |
| `fhir_buscar()` | [`fhir_search()`](https://f-slg.github.io/fhirviews/reference/fhir_search.md) |
| `fhir_capacidades()` | [`fhir_capabilities()`](https://f-slg.github.io/fhirviews/reference/fhir_capabilities.md) |
| `fhir_componente_rust()` | [`fhir_rust_component()`](https://f-slg.github.io/fhirviews/reference/fhir_rust_component.md) |
| `fhir_conectar()` | [`fhir_connect()`](https://f-slg.github.io/fhirviews/reference/fhir_connect.md) |
| `fhir_conexion_activa()` | [`fhir_active_connection()`](https://f-slg.github.io/fhirviews/reference/fhir_active_connection.md) |
| `fhir_crear()` | [`fhir_create()`](https://f-slg.github.io/fhirviews/reference/fhir_create.md) |
| `fhir_desconectar()` | [`fhir_disconnect()`](https://f-slg.github.io/fhirviews/reference/fhir_active_connection.md) |
| `fhir_desde_sql()` | [`fhir_from_sql()`](https://f-slg.github.io/fhirviews/reference/fhir_mapping.md) |
| `fhir_desde_tabla()` | [`fhir_from_table()`](https://f-slg.github.io/fhirviews/reference/fhir_mapping.md) |
| `fhir_disponible()` | [`fhir_available()`](https://f-slg.github.io/fhirviews/reference/fhir_available.md) |
| `fhir_ejecutar_texto()` | [`fhir_run_text()`](https://f-slg.github.io/fhirviews/reference/fhir_run_text.md) |
| `fhir_escribir()` | [`fhir_write()`](https://f-slg.github.io/fhirviews/reference/fhir_write.md) |
| `fhir_everything()` | [`fhir_get_everything()`](https://f-slg.github.io/fhirviews/reference/fhir_get_everything.md) |
| `fhir_exportar()` | [`fhir_export()`](https://f-slg.github.io/fhirviews/reference/fhir_export.md) |
| `fhir_exportar_cancelar()` | [`fhir_export_cancel()`](https://f-slg.github.io/fhirviews/reference/fhir_export.md) |
| `fhir_exportar_estado()` | [`fhir_export_status()`](https://f-slg.github.io/fhirviews/reference/fhir_export.md) |
| `fhir_leer()` | [`fhir_read()`](https://f-slg.github.io/fhirviews/reference/fhir_read.md) |
| `fhir_mapa()` | [`fhir_mapping()`](https://f-slg.github.io/fhirviews/reference/fhir_mapping.md) |
| `fhir_peticion()` | [`fhir_send_request()`](https://f-slg.github.io/fhirviews/reference/fhir_send_request.md) |
| `fhir_recursos()` | [`fhir_resources()`](https://f-slg.github.io/fhirviews/reference/fhir_resources.md) |
| `fhir_smart_configuracion()` | [`fhir_smart_configuration()`](https://f-slg.github.io/fhirviews/reference/fhir_smart_configuration.md) |
| `fhir_tabla()` | [`fhir_table()`](https://f-slg.github.io/fhirviews/reference/fhir_table.md) |
| `fhir_validar()` | [`fhir_validate()`](https://f-slg.github.io/fhirviews/reference/fhir_validate.md) |
| `fhir_vista()` | [`fhir_view()`](https://f-slg.github.io/fhirviews/reference/fhir_view.md) |
| `fhirviews_motor()` | [`fhirviews_engine()`](https://f-slg.github.io/fhirviews/reference/fhirviews_engine.md) |
| `fhirviews_version_fhirpath()` | [`fhirviews_fhirpath_version()`](https://f-slg.github.io/fhirviews/reference/fhirviews_engine.md) |
| `tx_buscar_codigo()` | [`tx_lookup()`](https://f-slg.github.io/fhirviews/reference/tx_lookup.md) |
| `tx_expandir()` | [`tx_expand()`](https://f-slg.github.io/fhirviews/reference/tx_expand.md) |
| `tx_validar_codigo()` | [`tx_validate_code()`](https://f-slg.github.io/fhirviews/reference/tx_validate_code.md) |
| `vista_catalogo()` | [`view_catalog()`](https://f-slg.github.io/fhirviews/reference/view_catalog.md) |
| `vista_con_valueset()` | [`view_with_valueset()`](https://f-slg.github.io/fhirviews/reference/view_with_valueset.md) |
| `vista_conformidad()` | [`view_conformance()`](https://f-slg.github.io/fhirviews/reference/view_conformance.md) |
| `vista_crear()` | [`view_create()`](https://f-slg.github.io/fhirviews/reference/view_create.md) |
| `vista_duckdb()` | [`view_duckdb()`](https://f-slg.github.io/fhirviews/reference/view_duckdb.md) |
| `vista_ejecutar()` | [`view_run()`](https://f-slg.github.io/fhirviews/reference/view_run.md) |
| `vista_ejecutar_duckdb()` | [`view_run_duckdb()`](https://f-slg.github.io/fhirviews/reference/view_run_duckdb.md) |
| `vista_ejecutar_lotes()` | [`view_run_batches()`](https://f-slg.github.io/fhirviews/reference/view_run_batches.md) |
| `vista_fhirpath()` | [`view_fhirpath()`](https://f-slg.github.io/fhirviews/reference/view_fhirpath.md) |
| `vista_json()` | [`view_json()`](https://f-slg.github.io/fhirviews/reference/view_json.md) |
| `vista_leer()` | [`view_read()`](https://f-slg.github.io/fhirviews/reference/view_read.md) |
| `vista_plantilla()` | [`view_template()`](https://f-slg.github.io/fhirviews/reference/view_template.md) |
| `vista_sql()` | [`view_sql()`](https://f-slg.github.io/fhirviews/reference/view_sql.md) |
| `vista_validar()` | [`view_validate()`](https://f-slg.github.io/fhirviews/reference/view_validate.md) |

The Spanish functions return Spanish column names (for example
`severidad` instead of `severity`), accept Spanish values
(`nivel = "paciente"` instead of `level = "patient"`,
`envio = "cabecera"` instead of `secret_in = "header"`) and use the
Spanish view templates (`vista_plantilla("pacientes")` instead of
`view_template("patients")`). Both sets of functions can be mixed:
connections, resources, views and mappings are the same objects.

## Examples

``` r
view <- vista_crear("Patient", c(sexo = "gender"))
vista_ejecutar(list(resourceType = "Patient", id = "p1", gender = "female"), view)
#>   id   sexo
#> 1 p1 female
```
