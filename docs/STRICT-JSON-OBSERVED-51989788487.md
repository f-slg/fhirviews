# Observed bounded strict JSON input policy QA

[CI 51989788487](https://github.com/f-slg/fhirviews/actions/runs/51989788487)
succeeded (job 160745117380) on exact tested SHA `48e607453a0512864ef0a8245976af014c448962`,
derived only from PR49 candidate `672ada20e29a878cd34ea05a5efcc4d6674c1f09`.
First attempt 51989647274 failed installing malformed Rd markup, before tests;
corrected Rd in the tested SHA. Installed package and both source/test parse
passed; netns distinct, loopback-only, no IPv4/IPv6 routes, unprivileged R.
The dedicated testthat summary recorded 102 successful assertions, no
test failure, warning or skip; no broad package or CRAN check asserted here.

- Duplicate decoded member names rejected at top level, inside nested
  objects/arrays and for id vs escaped Unicode equivalent.
- Raw NUL midpoint/suffix and plain/gzip files rejected before parse;
  invalid UTF-8 and semantic escaped U+0000 rejected. Literal backslash-u0000
  preserved.
- Malformed or concatenated JSON, filename/URL interpretation from literal
  text, JSON string/array of paths and nonobject Bundle entry refused.
- Explicit local files, resource arrays, Bundle extraction, empty input and
  legal arrays with repeated field names in separate objects worked.
- Aggregate decompressed byte boundary and depth/limit failures tested.
- Unicode and 12.50/9007199254740993.01 exact wire lexemes preserved for
  character vector, NDJSON and gzip input. No arbitrary precision claim.
- Generic reader unchanged (still permissive duplicate input), version-neutral
  nonempty unknown resourceType accepted by new strict reader, by design.
  This is not a version-specific inventory, FHIR base/profile or clinical gate.

No package main/PR49 changes, external data or HAPI server, no artifacts.
The documentation commit records actual evidence from the tested SHA; it
does not change code or trigger another run.
