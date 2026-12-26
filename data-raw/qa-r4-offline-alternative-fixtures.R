# Alternative bounded fixtures with declared R4 sources. Never alter original evidence.
suppressPackageStartupMessages(library(fhirviews))
stopifnot(as.character(packageVersion("fhirviews")) == "0.6.0.9000")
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
  cat("ALTERNATIVE_RESULT,", paste(c(type,variant,status,result,sum(sev == "fatal"),sum(sev == "error"),sum(sev == "warning"),sum(sev == "information")),collapse=","), "\n", sep = "")
  errors <- if(outcome) Filter(function(i) identical(i$severity,"fatal") || identical(i$severity,"error"),body$issue) else list()
  for(i in errors) cat("ALTERNATIVE_ISSUE,", paste(c(type,variant,i$severity,safe_issue_code(i),safe_path(i),reason(i)),collapse=","), "\n", sep="")
  list(status=status, result=result, fatal=sum(sev=="fatal"), error=sum(sev=="error"))
}

pos <- check("Patient", '{"resourceType":"Patient","id":"qa-pos","active":true}', "control_positive")
neg <- check("Observation", '{"resourceType":"Observation","id":"qa-neg"}', "control_missing_required")
stopifnot(pos$result == "accepted", neg$result == "error")
# Synthetic requirements statements, not actual capability claims.
status <- "draft"
date <- "2026-01-01"
sys <- "http://hl7.org/fhir/administrative-gender"
png <- "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+aQm8AAAAASUVORK5CYII="
spec <- list(
 CapabilityStatement = list(
  constants = list(status=status,date=date,kind="requirements",description="Synthetic requirements only",
   fhirVersion="4.0.1","format[0]"="json","rest[0].mode"="server",
   "rest[0].resource[0].type"="Patient","rest[0].resource[0].interaction[0].code"="read"),
  expected = list(status=status,date=date,kind="requirements",description="Synthetic requirements only",
   fhirVersion="4.0.1",format=list("json"),rest=list(list(mode="server",
   resource=list(list(type="Patient",interaction=list(list(code="read")))))))),
 TerminologyCapabilities = list(
  constants=list(status=status,date=date,kind="requirements",description="Synthetic terminology requirements only",
    "codeSystem[0].uri"=sys,"expansion.paging"=TRUE),
  expected=list(status=status,date=date,kind="requirements",description="Synthetic terminology requirements only",
    codeSystem=list(list(uri=sys)),expansion=list(paging=TRUE))),
 Media = list(
  constants=list(status="completed",height=1L,width=1L,"content.contentType"="image/png","content.data"=png),
  expected=list(status="completed",height=1L,width=1L,content=list(contentType="image/png",data=png))),
 ValueSet = list(
  constants=list(status=status,"compose.include[0].system"=sys,
    "compose.include[0].concept[0].code"="male","compose.include[0].concept[1].code"="female"),
  expected=list(status=status,compose=list(include=list(list(system=sys,concept=list(list(code="male"),list(code="female")))))))
)
for(type in names(spec)) {
 s <- spec[[type]]
 r <- tryCatch(fhir_from_table(data.frame(id="qa-alternative"),
      fhir_mapping(type,c(id="id"),constants=s$constants)), error=identity)
 if(inherits(r,"error")) {
   cat("ALTERNATIVE_LOCAL,",type,",construction_error,",class(r)[1],"\n",sep="")
   next
 }
 w <- wire(r)
 body <- jsonlite::fromJSON(w, simplifyVector=FALSE)
 if(!identical(body$resourceType,type) || !identical(body$id,"qa-alternative") ||
    !isTRUE(all.equal(body[names(s$expected)],s$expected,check.attributes=FALSE))) {
   cat("ALTERNATIVE_LOCAL,",type,",domain_fields_do_not_match\n",sep="")
   next
 }
 cat("ALTERNATIVE_LOCAL,",type,",constructed_fields_match\n",sep="")
 check(type,w,"new_synthetic")
}
# R4 Parameters is not persistent and specifically has no id/versionId/lastUpdated.
# It is not a row constructor: exercise generic read/write, then wrap as "resource".
params <- '{"resourceType":"Parameters","parameter":[{"name":"demo","valueString":"synthetic"}]}'
pw <- wire(fhir_resources(params))
stopifnot(identical(pw,params))
cat("ALTERNATIVE_LOCAL,Parameters,generic_payload_exact_no_id\n")
wrapper <- paste0('{"resourceType":"Parameters","parameter":[{"name":"resource","resource":',pw,
    '},{"name":"profile","valueUri":"http://hl7.org/fhir/StructureDefinition/Parameters"}]}')
check("Parameters",wrapper,"new_no_id_wrapped",wrapped=TRUE)
cat("Alternative fixture experiment complete; original outcomes remain unchanged.\n")
