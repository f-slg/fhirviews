strict_reason <- function(input, expected, ...) {
  e <- tryCatch(fhir_resources_strict(input, ...), error = identity)
  expect_s3_class(e, "fhirviews_error_json_strict")
  expect_identical(e$reason, expected)
  expect_false(grepl("first-secret|private-path", conditionMessage(e)))
}

test_that("strict JSON detects recursive duplicate member names without changing generic API", {
  cases <- c(
    '{"resourceType":"Patient","id":"first-secret","id":"last"}',
    '{"resourceType":"Patient","resourceType":"Observation","id":"a"}',
    '{"resourceType":"Patient","id":"a","gender":"male","gender":"female"}',
    '{"resourceType":"Observation","valueQuantity":{"value":12.50,"value":99.50}}',
    '{"resourceType":"Patient","name":[{"family":"a","family":"b"}]}',
    '{"resourceType":"Patient","id":"a","\\u0069d":"b"}',
    '[{"resourceType":"Patient","id":"a"},{"resourceType":"Patient","id":"a","id":"b"}]'
  )
  for (txt in cases) strict_reason(txt, "duplicate_member")
  expect_length(fhir_resources(cases[[1L]]), 1L) # deliberate backward compatibility
  expect_length(fhir_resources_strict('{"resourceType":"FutureResource","id":"a"}'), 1L)
  expect_length(fhir_resources_strict('{"resourceType":"Patient","id":"a","Id":"b"}'), 1L)
  expect_length(fhir_resources_strict('{"resourceType":"Patient","name":[{"family":"a"},{"family":"b"}]}'), 1L)
})

test_that("strict raw and file boundary refuses NUL suffix before parse", {
  txt <- '{"resourceType":"Patient","id":"qa-a"}'
  bytes <- c(charToRaw(txt), as.raw(0L), charToRaw("junk\n"))
  strict_reason(bytes, "raw_nul")
  mid <- c(charToRaw('{"resourceType":"Patient","id":"qa'), as.raw(0L), charToRaw('-a"}'))
  strict_reason(mid, "raw_nul")
  strict_reason(c(charToRaw('{"resourceType":"Patient","id":"'), as.raw(255L), charToRaw('"}')), "invalid_utf8")
  plain <- tempfile(fileext = ".ndjson")
  gzip <- tempfile(fileext = ".ndjson.gz")
  on.exit(unlink(c(plain,gzip)), add = TRUE)
  writeBin(bytes, plain)
  con <- gzfile(gzip,"wb");writeBin(bytes,con);close(con)
  strict_reason(plain, "raw_nul", source = "file")
  strict_reason(gzip, "raw_nul", source = "file")
  strict_reason('{"resourceType":"Patient","id":"\\u0000"}', "escaped_nul")
  # Escaped backslash before u0000 is literal text, not a NUL.
  allowed <- fhir_resources_strict('{"resourceType":"Patient","text":{"div":"\\\\u0000"}}')
  expect_identical(allowed[[1]]$text$div, "\\u0000")
})

test_that("strict mode cannot interpret literal paths or nested JSON strings as files", {
  p <- tempfile(fileext=".json"); on.exit(unlink(p),add=TRUE)
  writeLines('{"resourceType":"Patient","id":"qa-a"}',p)
  strict_reason(p,"invalid_json")
  strict_reason(as.character(jsonlite::toJSON(p,auto_unbox=TRUE)),"resource_object_required")
  nested <- as.character(jsonlite::toJSON(list(p),auto_unbox=TRUE))
  strict_reason(nested,"resource_object_required")
  strict_reason('{"resourceType":"Bundle","entry":[{"resource":"private-path"}]}',"resource_object_required")
  strict_reason('{}',"resource_object_required")
  strict_reason('{"resourceType":"Patient"}junk',"invalid_json")
  strict_reason('{"resourceType":"Patient"}{"resourceType":"Patient"}',"invalid_json")
  strict_reason("https://example.invalid/none.ndjson","local_file_required",source="file")
  expect_identical(fhir_resources_strict(p,source="file")[[1]]$id,"qa-a")
  expect_length(fhir_resources_strict("[]"),0L)
  expect_length(fhir_resources_strict(""),0L)
})

test_that("strict JSON only accepts UTF-16 escapes in well-formed pairs", {
  doc <- function(value) paste0('{"resourceType":"Patient","id":"', value, '"}')
  for (bad in c("\\ud800", "\\uDFFF", "\\uDBFF\\u1234", "\\uD800\\uD800",
                "\\uD800\\\\uDC00", "\\uDC00\\uD800", "\\ud800\\udc00\\udfff")) {
    strict_reason(doc(bad), "unpaired_surrogate")
  }
  strict_reason('{"resourceType":"Patient","\\uD800":"private-path"}',
                "unpaired_surrogate")
  strict_reason(doc("\\\\\\u0000"), "escaped_nul")
  valid <- c(doc("\\uD83d\\ude03"), doc("\\\\ud800"), doc("\\\\u0000"))
  x <- fhir_resources_strict(c("", valid[1], paste(valid[2:3], collapse = "\n")))
  expect_length(x, 3L)
  expect_identical(utf8ToInt(x[[1]]$id), 0x1f603L)
  expect_identical(x[[2]]$id, "\\ud800")
  expect_identical(x[[3]]$id, "\\u0000")
  expect_identical(attr(x, "fuente"), valid)
})

test_that("strict wire retains UTF-8 and exact decimal lexemes", {
  a <- '{"resourceType":"Observation","id":"qa-a","code":{"text":"Prueba-ñ-患者"},"valueQuantity":{"value":12.50}}'
  b <- '{"resourceType":"Observation","id":"qa-b","valueQuantity":{"value":9007199254740993.01}}'
  nd <- paste(a,b,sep="\n")
  p <- tempfile(fileext=".ndjson.gz")
  out <- tempfile(fileext=".ndjson")
  on.exit(unlink(c(p,out)),add=TRUE)
  con <- gzfile(p,"wb");writeBin(charToRaw(enc2utf8(nd)),con);close(con)
  for (r in list(fhir_resources_strict(c(a,b)),fhir_resources_strict(nd),
                 fhir_resources_strict(p,source="file"))) {
    expect_length(r,2L)
    unlink(out); fhir_write(r,out)
    expect_identical(enc2utf8(readLines(out,encoding="UTF-8")),enc2utf8(c(a,b)))
  }
  expect_length(fhir_resources_strict(charToRaw(enc2utf8(a))),1L)
  expect_length(fhir_resources_strict(p,source="file",max_bytes=nchar(enc2utf8(nd),type="bytes")),2L)
  strict_reason(p,"byte_limit",source="file",max_bytes=nchar(enc2utf8(nd),type="bytes")-1L)
  strict_reason(c(a,b),"byte_limit",max_bytes=nchar(enc2utf8(a),type="bytes"))
  strict_reason(a,"depth_limit",max_depth=1L)
  strict_reason(a,"invalid_limit",max_bytes=0L)
  strict_reason(a,"invalid_limit",max_depth=129L)
})

test_that("strict NDJSON rejects malformed and duplicate later lines, handles Bundle", {
  a <- '{"resourceType":"Patient","id":"a"}'
  strict_reason(paste(a,'{"resourceType":"Patient","id":"b","id":"c"}',sep="\n"),"duplicate_member")
  strict_reason(paste(a,'{"resourceType":',sep="\n"),"invalid_json")
  b <- '{"resourceType":"Bundle","type":"collection","entry":[{"resource":{"resourceType":"Patient","id":"a"}}]}'
  expect_identical(fhir_resources_strict(b)[[1]]$id,"a")
  expect_length(fhir_resources_strict(paste0("[",a,",",a,"]")),2L)
})

test_that("Spanish strict opt-in alias preserves result, refusal and default generic path", {
  x <- '{"resourceType":"Patient","id":"synthetic"}'
  expect_identical(fhir_recursos_estrictos(x), fhir_resources_strict(x))
  expect_identical(fhir_recursos_estrictos(charToRaw(x)), fhir_resources_strict(charToRaw(x)))
  p <- tempfile(fileext = ".json")
  on.exit(unlink(p),add=TRUE)
  writeLines(x,p)
  expect_identical(fhir_recursos_estrictos(p,origen="file"),
                   fhir_resources_strict(p,source="file"))
  bad <- '{"resourceType":"Patient","id":"a","id":"b"}'
  a <- tryCatch(fhir_recursos_estrictos(bad), error=identity)
  b <- tryCatch(fhir_resources_strict(bad), error=identity)
  expect_s3_class(a,"fhirviews_error_json_strict")
  expect_identical(a$reason,b$reason)
  expect_identical(a$input_index,b$input_index)
  expect_identical(fhir_recursos(bad),fhir_resources(bad))
  expect_length(fhir_recursos(bad),1L)
})
