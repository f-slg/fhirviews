# FHIRPath engine and version of fhirpath.js

fhirviews evaluates FHIRPath with an *engine*. For now the only one is
`"v8"`: the [fhirpath.js](https://github.com/HL7/fhirpath.js) library
run by the 'V8' package. The option `fhirviews.engine` is reserved to
choose other engines in the future.

## Usage

``` r
fhirviews_engine()

fhirviews_fhirpath_version()
```

## Value

`fhirviews_engine()` returns a list of class `fhirviews_engine` with the
engine (`engine`), the version of fhirpath.js (`fhirpath_js`) and that
of the JavaScript engine (`v8`), printed as a summary.
`fhirviews_fhirpath_version()` returns the version of fhirpath.js
included in the package, without starting V8.

## Examples

``` r
fhirviews_fhirpath_version()
#> [1] "5.2.2"
fhirviews_engine()
#> FHIRPath engine:   v8
#> fhirpath.js:       5.2.2
#> V8:                12.4.254.21
```
