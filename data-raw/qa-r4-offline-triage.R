# Execute only against the freshly isolated, pinned test container.
# First rerun the exact local fixture audit, which defines gap fixtures and Bundle.
source("data-raw/qa-r4-coverage.R", local = TRUE)
library(httr2)
host <- Sys.getenv("QA_HAPI_HOST")
stopifnot(grepl("^(172\\.(1[6-9]|2[0-9]|3[01])|192\\.168|10\\.[0-9]{1,3})\\.[0-9]{1,3}\\.[0-9]{1,3}$", host))
url <- paste0("http://", host, ":8080/fhir")
# Requests cannot follow a redirect or use proxies, including environment proxies.
req <- function(path) request(paste0(url, path)) |>
  req_options(followlocation = FALSE, proxy = "", noproxy = "*") |>
  req_timeout(8) |> req_error(is_error = function(resp) FALSE)
metadata <- req("/metadata") |> req_perform()
stopifnot(resp_status(metadata) == 200L,
  identical(resp_body_json(metadata, simplifyVector = FALSE)$fhirVersion, "4.0.1"))
# Write exact output of the installed candidate to a private temporary file.
wire <- function(rs) {
  f <- tempfile(fileext = ".ndjson")
  on.exit(unlink(f), add = TRUE)
  fhir_write(rs, f)
  s <- readLines(f, encoding = "UTF-8")
  stopifnot(length(s) == 1L)
  s
}
selected <- list()
# The first normalized fixture in bundled order for each of the 135 types.
for (line in fixtures) {
  e <- jsonlite::fromJSON(line, simplifyVector = FALSE)
  if (!is.null(selected[[e$recurso]])) next
  targets <- unlist(e$destinos)
  contained_type <- grepl("^contained\\[[0-9]+\\]\\.resourceType$", targets)
  columns <- paste0("c", seq_along(targets))
  rows <- as.data.frame(stats::setNames(e$valores, columns))
  m <- fhir_mapping(e$recurso,
      fields = stats::setNames(columns[!contained_type], targets[!contained_type]),
      constants = stats::setNames(e$valores[contained_type], targets[contained_type]))
  s <- wire(fhir_from_table(rows, m))
  stopifnot(identical(s, e$json))
  selected[[e$recurso]] <- list(text = s, origin = "normalized_HL7")
}
for (type in names(gap)) {
  m <- fhir_mapping(type, c(id = "id"), constants = gap[[type]]$constants)
  selected[[type]] <- list(text = wire(fhir_from_table(data.frame(id = "qa-example"), m)),
                           origin = "synthetic_domain")
}
selected$Binary <- list(text = wire(fhir_resources('{"resourceType":"Binary","id":"qa-binary","contentType":"text/plain","data":"aGVsbG8="}')), origin = "synthetic_special")
selected$Parameters <- list(text = wire(fhir_resources('{"resourceType":"Parameters","id":"qa-parameters","parameter":[{"name":"demo","valueString":"synthetic"}]}')), origin = "synthetic_special")
selected$Bundle <- list(text = wire(tx), origin = "synthetic_special")
stopifnot(length(selected) == 146L, setequal(names(selected), matrix$resource[!matrix$abstract]))

# Triage only the 16 types that failed or were not validated in the earlier run.
prior <- read.csv("docs/QA-R4-OFFLINE-OBSERVED-51983010872.csv", stringsAsFactors = FALSE)
target <- prior$resource[prior$validator_evidence != "accepted"]
stopifnot(length(target) == 16L, "Parameters" %in% target)
original <- list()
for (line in fixtures) {
  e <- jsonlite::fromJSON(line, simplifyVector = FALSE)
  if (!e$recurso %in% target || !is.null(original[[e$recurso]])) next
  original[[e$recurso]] <- e$json
}
original$Parameters <- '{"resourceType":"Parameters","id":"qa-parameters","parameter":[{"name":"demo","valueString":"synthetic"}]}'
stopifnot(setequal(names(original), target))
safe_path <- function(i) {
  p <- unlist(c(i$expression, i$location), use.names = FALSE)
  p <- p[grepl("^[A-Za-z][A-Za-z0-9]*(\\[[0-9]+\\])?(\\.[A-Za-z][A-Za-z0-9]*(\\[[0-9]+\\])?)*$", p)]
  if (!length(p)) "-" else paste(unique(p), collapse = ";")
}
safe_issue_code <- function(i) {
  c <- i$code
  if (is.null(c) || !c %in% c("invalid","structure","required","value","invariant","security","unknown","processing","not-supported","not-found","code-invalid","extension","business-rule","exception","timeout","incomplete","informational")) "other" else c
}
# Safe diagnostic classification for every issue: no copied values, URLs,
# resource ids, narrative content or arbitrary diagnostic text.
reason <- function(i) {
  msg <- paste(i$diagnostics, i$details$text, collapse = " ")
  tags <- c(
    unknown_profile = "profile.*(unknown|not found|not available|unable|cannot)|unknown.*profile|could not resolve.*profile",
    terminology_unavailable = "unknown code system|could not find code system|code system.*(not found|not supported|not known)|unable to validate code|no terminology|terminology.*(not available|unable|failed|not supported)|not able to validate",
    terminology_binding = "value ?set|code ?system|terminolog|not in.*value set|code not found|unknown code",
    cardinality_minimum = "minimum required|minimum cardinality|at least [0-9]+|must have at least|minimum of [0-9]+",
    cardinality_maximum = "maximum allowed|maximum cardinality|at most [0-9]+|maximum of [0-9]+",
    required_missing = "required.*(missing|not found)|missing.*required|required element",
    invariant = "invariant|constraint|rule.*violat",
    unknown_element = "unknown element|unrecognized element|unknown property|unrecognized property",
    reference = "reference.*(resolve|unknown|not found|invalid)|cannot resolve",
    type = "wrong type|invalid type|incorrect type|type mismatch",
    narrative = "narrative",
    operation_parameter = "operation.*parameter|parameter.*resource|resource parameter",
    unsupported = "not supported|not implemented|unsupported"
  )
  hits <- names(tags)[vapply(tags, function(x) grepl(x, msg, ignore.case = TRUE), logical(1))]
  if(length(hits)) paste(hits, collapse = ";") else "unclassified_redacted"
}
# Use the exact raw bytes for both variants, plus one separate Parameters wrapper
# using the standard operation input parameter "resource".
check <- function(type, text, variant, wrapped = FALSE) {
  request <- req(paste0("/", type, "/$validate"))
  if (!wrapped) request <- req_url_query(request, profile = paste0("http://hl7.org/fhir/StructureDefinition/", type))
  response <- tryCatch(request |> req_headers(Accept = "application/fhir+json") |>
    req_body_raw(charToRaw(enc2utf8(text)), type = "application/fhir+json") |>
    req_perform(), error = function(e) NULL)
  status <- if (is.null(response)) 0L else resp_status(response)
  body <- if (is.null(response)) NULL else tryCatch(resp_body_json(response, simplifyVector = FALSE), error = function(e) NULL)
  outcome <- identical(body$resourceType, "OperationOutcome") && length(body$issue) > 0L
  sev <- if(outcome) vapply(body$issue, function(i) if(is.null(i$severity) || !i$severity %in% c("fatal","error","warning","information")) "unknown" else i$severity, "") else character()
  ok <- status == 200L && outcome && length(sev) > 0L && !any(sev == "unknown")
  result <- if (!ok) "not_validated" else if(any(sev %in% c("fatal","error"))) "error" else "accepted"
  cat("TRIAGE_RESULT,", paste(c(type,variant,status,result,sum(sev == "fatal"),sum(sev == "error"),sum(sev == "warning"),sum(sev == "information")),collapse=","), "\n", sep = "")
  errors <- if(outcome) Filter(function(i) identical(i$severity,"fatal") || identical(i$severity,"error"),body$issue) else list()
  for(i in errors) cat("TRIAGE_ISSUE,", paste(c(type,variant,i$severity,safe_issue_code(i),safe_path(i),reason(i)),collapse=","), "\n", sep="")
  list(status=status, result=result, fatal=sum(sev=="fatal"), error=sum(sev=="error"))
}
for (type in target) {
  stopifnot(identical(original[[type]], selected[[type]]$text))
  a <- check(type, original[[type]], "original_normalized")
  b <- check(type, selected[[type]]$text, "reconstructed")
  cat("TRIAGE_EQUAL,", type, ",byte_identical,", identical(a,b), "\n", sep="")
}
wrapper <- paste0('{"resourceType":"Parameters","parameter":[{"name":"resource","resource":',
    selected$Parameters$text,
    '},{"name":"profile","valueUri":"http://hl7.org/fhir/StructureDefinition/Parameters"}]}')
check("Parameters", wrapper, "wrapped_operation_input", wrapped=TRUE)
cat("No corrected clinical fixture fabricated. Triage only: exact equality establishes no constructor drift for these examples; diagnosis remains bounded by offline HAPI.\n")
