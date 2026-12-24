# RStudio addins

Functions called by the RStudio addins (*Addins* menu). There is no need
to call them directly.

## Usage

``` r
addin_request()

addin_view()
```

## Value

`NULL`, invisibly.

## Details

- *Run FHIR request*: takes the selected text (or the line of the
  cursor) and runs it with
  [`fhir_run_text()`](https://f-slg.github.io/fhirviews/reference/fhir_run_text.md)
  in the console.

- *Run ViewDefinition*: takes the selected JSON (or the open file), runs
  it against the active server with
  [`fhir_view()`](https://f-slg.github.io/fhirviews/reference/fhir_view.md)
  and opens the result. It downloads at most
  `getOption("fhirviews.addin_pages", 5)` pages.
