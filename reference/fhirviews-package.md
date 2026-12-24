# fhirviews: HL7 FHIR client and SQL on FHIR view engine

Client for HL7 FHIR R4 servers and engine that converts FHIR resources
into tables following the SQL on FHIR specification (`ViewDefinition`).

## Details

### Parts of the package

- **FHIR client** (`fhir_*` functions): connect to a server, search with
  automatic paging, read, create, update, delete and run the
  `$everything`, `$validate` and `$export` (Bulk Data) operations.

- **Terminology** (`tx_*` functions): `$expand`, `$lookup` and
  `$validate-code`.

- **Views** (`view_*` functions): run a `ViewDefinition` on a list of
  resources, a Bundle or an NDJSON file and get a `data.frame`, with
  fhirpath.js or with DuckDB.

- **SQL to FHIR**:
  [`fhir_mapping()`](https://f-slg.github.io/fhirviews/reference/fhir_mapping.md),
  [`fhir_from_table()`](https://f-slg.github.io/fhirviews/reference/fhir_mapping.md)
  and
  [`fhir_from_sql()`](https://f-slg.github.io/fhirviews/reference/fhir_mapping.md)
  build Patient, Observation, Encounter, Condition, Immunization,
  Specimen and DiagnosticReport resources with explicit mappings.
  [`fhir_write()`](https://f-slg.github.io/fhirviews/reference/fhir_write.md)
  saves JSON or NDJSON.

FHIRPath expressions are evaluated with the `fhirpath.js` library
through the 'V8' package.

Every function also has a Spanish name; see
[spanish_names](https://f-slg.github.io/fhirviews/reference/spanish_names.md).

### Options

- `fhirviews.language`: language of the messages, `"en"` or `"es"`.
  Without this option, messages are in Spanish if R runs in Spanish and
  in English otherwise.

- `fhirviews.show_query`: error messages show the URL of the request
  without the values of the query (`identifier=***`), which may be
  patient data or credentials and end up in logs or screenshots; only
  control parameters such as `_count` are shown. With `TRUE` the full
  URL is shown, which is useful for debugging.

- `fhirviews.show_details`: with `TRUE`, HTTP errors and non-JSON
  responses include the content sent by the server. By default it is
  left out because it may contain patient data. The OperationOutcome is
  still available in the `outcome` field of the error condition.

- `fhirviews.engine`: FHIRPath engine (for now only `"v8"`).

- `fhirviews.sql_depth`: levels that `repeat` goes through in the DuckDB
  engine (12 by default).

- `fhirviews.addin_pages`: pages downloaded by the RStudio addin (5 by
  default).

The previous Spanish names of these options (`fhirviews.idioma`,
`fhirviews.mostrar_consulta`, `fhirviews.mostrar_detalles`,
`fhirviews.motor`, `fhirviews.sql_profundidad` and
`fhirviews.addin_paginas`) still work.

### Classes

Classes of objects and errors keep their original names, some of them in
Spanish, so that existing code that checks them does not break: for
example `fhir_conexion`, `fhir_recursos`, `fhir_vista`,
`fhirviews_error_http` or `fhirviews_error_vista`. All the errors raised
by the package have the class `fhirviews_error`.

### Known limitations

- JSON evaluation and writing keep the decimal literals of the source.
  Ordinary R numbers do not keep the scale; modifying the lists discards
  the original JSON. SQL decimal boundaries support static paths with
  explicit indices and scales from -18 to 8, without inferring the
  precision after operations or iterations.

- SQL to FHIR supports Patient, Observation, Encounter, Condition,
  Immunization, Specimen and DiagnosticReport, one row per resource,
  without automatic grouping or contained resources. The local checks do
  not replace the validation of profiles with
  [`fhir_validate()`](https://f-slg.github.io/fhirviews/reference/fhir_validate.md).

## See also

Useful links:

- <https://f-slg.github.io/fhirviews/>

- <https://github.com/f-slg/fhirviews>

- Report bugs at <https://github.com/f-slg/fhirviews/issues>

## Author

**Maintainer**: Ronald Fabricio Salas Guerrero
<fabriciosalasguerrero@gmail.com>
([ORCID](https://orcid.org/0000-0001-5077-1522)) \[copyright holder\]

Authors:

- Ronald Fabricio Salas Guerrero <fabriciosalasguerrero@gmail.com>
  ([ORCID](https://orcid.org/0000-0001-5077-1522)) \[copyright holder\]

Other contributors:

- National Library of Medicine (fhirpath.js and ucum-lhc libraries in
  inst/js) \[copyright holder\]

- Health Samurai (fhirpath.js library in inst/js) \[copyright holder\]

- The ANTLR Project (antlr4 runtime bundled in fhirpath.js) \[copyright
  holder\]

- Sasha Koss (date-fns library bundled in fhirpath.js) \[copyright
  holder\]

- Michael Mclaughlin (decimal.js library bundled in fhirpath.js)
  \[copyright holder\]

- Jos de Jong (lossless-json library in inst/js) \[copyright holder\]

- Health Level Seven International (FHIR R4 mapping metadata in
  inst/schema) \[copyright holder\]

- Regenstrief Institute, Inc. (UCUM table bundled in fhirpath.js)
  \[copyright holder\]

- SQL on FHIR project contributors (conformance test suite in
  inst/sof-tests) \[copyright holder\]
