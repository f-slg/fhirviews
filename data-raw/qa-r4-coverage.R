# Read-only candidate QA; run from the experimental branch root.
# No HTTP requests, FHIR writes, live data or optional native binary.
# Source compatibility: fhirviews PR #49 exact 672ada20... (0.6.0.9000).
suppressPackageStartupMessages(library(fhirviews))
stopifnot(as.character(packageVersion("fhirviews")) == "0.6.0.9000")
matrix <- read.csv("docs/QA-R4-COVERAGE-PR49.csv", stringsAsFactors = FALSE)
expected <- matrix$resource[matrix$PR49_row_constructor]
special <- matrix$resource[matrix$category == "special_payload"]
abstract <- matrix$resource[matrix$abstract]
types <- fhir_mapping_resources()
stopifnot(nrow(matrix) == 148L, sum(!matrix$abstract) == 146L,
          length(expected) == 143L, !anyDuplicated(expected),
          setequal(types$resource, expected),
          setequal(special, c("Binary", "Bundle", "Parameters")),
          setequal(abstract, c("DomainResource", "Resource")),
          identical(types$level[match(expected, types$resource)],
                    matrix$PR49_upstream_level[matrix$PR49_row_constructor]),
          sum(types$level == "verified") == 19L,
          sum(types$level == "general") == 124L)

fail_mapping <- function(expr, field = NULL) {
  x <- tryCatch(force(expr), error = identity)
  stopifnot(inherits(x, "fhirviews_error_mapeo"))
  if (!is.null(field)) stopifnot(identical(x$campo, field))
  invisible(TRUE)
}
fail_bundle <- function(expr) {
  x <- tryCatch(force(expr), error = identity)
  stopifnot(inherits(x, "fhirviews_error"))
  invisible(TRUE)
}
# Every declaration and top-level field list, with deliberately invalid common fields.
# An id-only map is a declaration smoke test, NOT a successful resource build.
for (type in expected) {
  m <- fhir_mapping(type, c(id = "id"))
  stopifnot(inherits(m, "fhir_mapa"))
  f <- fhir_mapping_fields(type, depth = 0)
  stopifnot(is.data.frame(f), sum(f$field == "id") == 1L,
            f$type[f$field == "id"] == "id",
            f$required[f$field == "id"])
  fail_mapping(fhir_mapping(type, c(id = "id", qaNotAFHIRField = "x")))
  fail_mapping(fhir_from_table(data.frame(id = "invalid id"), m), "id")
}
for (t in c(special, abstract)) fail_mapping(fhir_mapping(t, c(id = "id")))
cat("143/143 declarations, top-level id metadata, unknown-field and malformed-id rejection PASS; 3 special + 2 abstract row mapping rejection PASS\n")

# Existing official examples have been normalized by the upstream repository:
# narratives, primitive extensions, nulls and certain empty structures removed.
# Re-run exact expected JSON for this already checked subset; no download.
read_fixture_lines <- function() {
  stream <- gzfile("tests/testthat/ejemplos-r4.ndjson.gz", open = "rt")
  on.exit(close(stream), add = TRUE)
  readLines(stream, encoding = "UTF-8")
}
exact_json <- function(e) {
  targets <- unlist(e$destinos)
  contained_type <- grepl("^contained\\[[0-9]+\\]\\.resourceType$", targets)
  columns <- paste0("c", seq_along(targets))
  rows <- as.data.frame(stats::setNames(e$valores, columns))
  m <- fhir_mapping(e$recurso,
      fields = stats::setNames(columns[!contained_type], targets[!contained_type]),
      constants = stats::setNames(e$valores[contained_type], targets[contained_type]))
  resources <- fhir_from_table(rows, m)
  file <- tempfile(fileext = ".ndjson")
  on.exit(unlink(file), add = TRUE)
  fhir_write(resources, file)
  if (!identical(readLines(file, encoding = "UTF-8"), e$json))
    stop("Normalized fixture mismatch: ", e$archivo, call. = FALSE)
  e$recurso
}
fixtures <- read_fixture_lines()
# Bound the existing fixture suite; do not fetch any external resource or expand it.
stopifnot(length(fixtures) == 139L)
tested <- vapply(fixtures, function(line) exact_json(jsonlite::fromJSON(line,
                                                        simplifyVector = FALSE)), "")
expected_fixture <- matrix$resource[matrix$normalized_HL7_fixture_expected]
stopifnot(length(unique(tested)) == 135L, setequal(unique(tested), expected_fixture))
cat("139/139 exact normalized HL7 JSON fixture reconstructions; 135 distinct resource types PASS\n")

# The remaining 8 types had no usable bundled official fixture. Add bounded synthetic
# structural construction cases with domain-specific fields; not clinical data.
gap <- list(
  DeviceMetric = list(constants = list("type.text" = "synthetic metric", category = "measurement"),
                      expected = list(type = list(text = "synthetic metric"), category = "measurement")),
  DeviceUseStatement = list(constants = list(status = "active",
                     "subject.reference" = "Patient/demo-p1",
                     "device.reference" = "Device/demo-device1"),
                     expected = list(status = "active", subject = list(reference = "Patient/demo-p1"),
                                     device = list(reference = "Device/demo-device1"))),
  GuidanceResponse = list(constants = list(moduleUri = "https://example.invalid/demo-guidance",
                                          status = "success"),
                          expected = list(moduleUri = "https://example.invalid/demo-guidance",
                                          status = "success")),
  SubstanceNucleicAcid = list(constants = list("sequenceType.text" = "synthetic sequence",
                                               numberOfSubunits = 2L),
                             expected = list(sequenceType = list(text = "synthetic sequence"),
                                             numberOfSubunits = 2L)),
  SubstancePolymer = list(constants = list("class.text" = "synthetic polymer"),
                          expected = list(class = list(text = "synthetic polymer"))),
  SubstanceProtein = list(constants = list("sequenceType.text" = "synthetic protein",
                                          numberOfSubunits = 1L),
                          expected = list(sequenceType = list(text = "synthetic protein"),
                                          numberOfSubunits = 1L)),
  SubstanceReferenceInformation = list(constants = list(comment = "synthetic reference"),
                                       expected = list(comment = "synthetic reference")),
  SubstanceSourceMaterial = list(constants = list("sourceMaterialClass.text" = "synthetic material"),
                                  expected = list(sourceMaterialClass = list(text = "synthetic material")))
)
verify_gap <- function(type, spec) {
  m <- fhir_mapping(type, c(id = "id"), constants = spec$constants)
  rs <- fhir_from_table(data.frame(id = "qa-example"), m)
  stopifnot(length(rs) == 1L, identical(rs[[1]]$resourceType, type),
            identical(rs[[1]]$id, "qa-example"),
            isTRUE(all.equal(rs[[1]][names(spec$expected)], spec$expected,
                            check.attributes = FALSE)))
  file <- tempfile(fileext = ".ndjson")
  on.exit(unlink(file), add = TRUE)
  fhir_write(rs, file)
  back <- fhir_resources(file)
  stopifnot(length(back) == 1L, identical(back[[1]]$resourceType, type),
            identical(back[[1]]$id, "qa-example"),
            isTRUE(all.equal(back[[1]][names(spec$expected)], spec$expected,
                            check.attributes = FALSE)))
}
stopifnot(setequal(names(gap), matrix$resource[matrix$synthetic_gap_fixture]),
          !any(names(gap) %in% unique(tested)))
for (type in names(gap)) verify_gap(type, gap[[type]])
# Required object, wrong reference type and simultaneous choice negative cases.
fail_mapping(fhir_from_table(data.frame(id = "qa-example"),
    fhir_mapping("DeviceMetric", c(id = "id"), constants = list(category = "measurement"))))
fail_mapping(fhir_from_table(data.frame(id = "qa-example"),
    fhir_mapping("DeviceUseStatement", c(id = "id"), constants = list(status = "active",
                       "subject.reference" = "Organization/demo", "device.reference" = "Device/demo"))))
fail_mapping(fhir_from_table(data.frame(id = "qa-example"),
    fhir_mapping("GuidanceResponse", c(id = "id"), constants =
       list(moduleUri = "https://example.invalid/one", moduleCanonical = "https://example.invalid/two",
            status = "success"))))
cat("8/8 synthetic domain-field gap fixtures constructed/read back; 3 required/reference/choice negatives PASS\n")
stopifnot(setequal(c(unique(tested), names(gap)), expected))

# Bundle is a distinct explicit API, not a row constructor. Generic parser
# flattens a top-level Bundle. Verify both intentional representations.
p <- list(resourceType = "Patient", id = "qa-patient")
tx <- fhir_bundle(list(p), type = "transaction", method = "PUT")
stopifnot(length(tx) == 1L, identical(tx[[1]]$resourceType, "Bundle"),
          identical(tx[[1]]$type, "transaction"),
          identical(tx[[1]]$entry[[1]]$request, list(method = "PUT", url = "Patient/qa-patient")),
          identical(view_run(tx, view_create("Bundle", c(kind = "type")))$kind, "transaction"))
col <- fhir_bundle(list(p), type = "collection")
stopifnot(identical(col[[1]]$type, "collection"), is.null(col[[1]]$entry[[1]]$request))
fail_bundle(fhir_bundle(list(p,p), type = "transaction", method = "PUT"))
fail_bundle(fhir_bundle(list(list(resourceType = "Patient")), type = "transaction", method = "PUT"))

# Binary and Parameters are generic read/write/projection payloads only:
# no claim of specialized constructor, base64 validation or operation semantics.
special_rw <- function(text, type, result_path, result_value) {
  rs <- fhir_resources(text)
  stopifnot(length(rs) == 1L, identical(rs[[1]]$resourceType, type))
  tab <- view_run(rs, view_create(type, c(result = result_path)))
  stopifnot(nrow(tab) == 1L, identical(tab$result, result_value))
  file <- tempfile(fileext = ".ndjson")
  on.exit(unlink(file), add = TRUE)
  fhir_write(rs, file)
  stopifnot(identical(readLines(file, encoding = "UTF-8"), text))
  read <- fhir_resources(file)
  stopifnot(length(read) == 1L, identical(read[[1]], rs[[1]]))
}
special_rw('{"resourceType":"Binary","id":"qa-binary","contentType":"text/plain","data":"aGVsbG8="}',
           "Binary", "contentType", "text/plain")
special_rw('{"resourceType":"Parameters","id":"qa-parameters","parameter":[{"name":"demo","valueString":"synthetic"}]}',
           "Parameters", "parameter.name.first()", "demo")
cat("2 generic special payload read/write/view gates and Bundle collection/transaction + 2 negative cases PASS\n")
cat("143/143 row types have bounded local positive assembly evidence in this execution; 135 normalized examples + 8 synthetic local fixtures. No independent profile, terminology, clinical or server validation executed. Special payload paths explicitly separate.\n")
# Print only counts and names, no fixture values or resource JSON.
summary <- data.frame(resource = expected, upstream_level = types$level[match(expected, types$resource)],
                      normalized_fixture_count = as.integer(table(factor(tested, levels = expected))),
                      synthetic_gap = expected %in% names(gap),
                      local_gate = "PASS", stringsAsFactors = FALSE)
print(summary, row.names = FALSE)
