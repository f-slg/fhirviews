# Strict JSON input policy (experimental PR49-only QA branch)

The exact integrated adversarial run
[51988951107](https://github.com/f-slg/fhirstack/actions/runs/51988951107)
showed duplicate member acceptance in the generic resource parser and
rejection by direct view projection. The ETL ingestion path committed
multiple ambiguous forms. This branch adds an explicit strict JSON reader
rather than changing the existing generic reader's multi-input behavior.
This is an opt-in JSON boundary, not a complete FHIR validation policy.

FHIR R4 [JSON §2.6.2](https://hl7.org/fhir/R4/json.html) requires unique
property names and UTF-8; strict reader checks both without assuming an R4
catalogue for every resource. A nonempty resourceType is a shape check only,
allowing other FHIR releases. Existing generic parser is unchanged. No
files or network interpreted in literal mode. Explicit file mode accepts
existing .json/.ndjson (and .gz) paths, scans bounded decompressed bytes for
NUL before text parsing, checks UTF-8, whole JSON and recursive duplicate
decoded member names. Escaped U+0000 is refused because R strings cannot
represent it; literal backslash-u0000 text is permitted.

```r
fhir_resources_strict('{"resourceType":"Patient","id":"synthetic"}')
fhir_resources_strict("synthetic.ndjson.gz", source="file", max_bytes=1048576)
```

Default 16 MiB aggregate decompressed text budget, maximum 64 MiB.
Max depth defaults 64, upper bound 128, checked after bounded parse;
not a complete resource exhaustion defense. Error contains reason and input
index, no raw input content/path. Simple unchanged resource and NDJSON
line source text retains numerical lexical forms; generic R numeric values
may round. Byte-identical Bundle flattening and arbitrary precision are
not guaranteed. Does not validate FHIR cardinalities, terminology, versions,
clinical profiles or production readiness. Synthetic tests only; no new HAPI
run or CRAN/main/PR49 release changes.

**Resumen español:** lector estricto opcional para JSON/NDJSON literal
o archivo local explícito, rechazo de claves duplicadas y bytes NUL, UTF-8
y límites de tamaño/profundidad. No sustituye la validación FHIR o perfiles.
