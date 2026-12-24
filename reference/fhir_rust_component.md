# Optional Rust component to build FHIR R4 resources from SQL

Selects a local executable of the `fhirviews-rust-validator` component.
It is used through the `component` argument of
[`fhir_from_table()`](https://f-slg.github.io/fhirviews/reference/fhir_mapping.md)
or
[`fhir_from_sql()`](https://f-slg.github.io/fhirviews/reference/fhir_mapping.md).
It does not download, compile or install Rust or executables. The
installation and default use of fhirviews still rely on R.

## Usage

``` r
fhir_rust_component(binary, fallback = TRUE, timeout = 60L)
```

## Arguments

- binary:

  Path to the compiled executable of the component. The name of an
  executable in `PATH` is also accepted.

- fallback:

  Whether validation in R is allowed when the component cannot fulfil
  its contract; a warning is given in each affected call.

- timeout:

  Limit in whole seconds of each process, between 1 and 3600.

## Value

A component object (class `fhir_componente_rust`). The executable does
not run until a non-empty batch is built.

## Details

The component reviews structures that R has already built and typed. It
does not evaluate FHIRPath, does not convert FHIR versions and does not
replace
[`fhir_validate()`](https://f-slg.github.io/fhirviews/reference/fhir_validate.md).
The protocol is `fhirviews-r4-validator/1`. Capabilities, FHIR version,
schema identity and number of reviewed resources are checked. The plan
is prepared once per session and reused between calls.

When there is a data error, the R validator is used to give the same
diagnosis, class, row and field as the default constructor. If the
executable is missing, times out or gives an incompatible response,
`fallback = TRUE` gives a warning and validates the batch with R;
`FALSE` gives an error of class `fhirviews_error_componente`. A data
error does not trigger that fallback.

Communication uses local temporary files in a private folder, deleted at
the end. Resources are not sent over a network. Choose an executable you
trust: it runs with the permissions of the R process. The SQL query and
the result still live in memory.

## Examples

``` r
component <- fhir_rust_component("/path/to/fhirviews-rust-validator")
# fhir_from_table(data, mapping, component = component)
```
