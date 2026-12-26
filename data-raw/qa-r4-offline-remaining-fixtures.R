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
  cat("REMAINING_RESULT,", paste(c(type,variant,status,result,sum(sev == "fatal"),sum(sev == "error"),sum(sev == "warning"),sum(sev == "information")),collapse=","), "\n", sep = "")
  errors <- if(outcome) Filter(function(i) identical(i$severity,"fatal") || identical(i$severity,"error"),body$issue) else list()
  for(i in errors) cat("REMAINING_ISSUE,", paste(c(type,variant,i$severity,safe_issue_code(i),safe_path(i),reason(i)),collapse=","), "\n", sep="")
  list(status=status, result=result, fatal=sum(sev=="fatal"), error=sum(sev=="error"))
}

pos <- check("Patient", '{"resourceType":"Patient","id":"qa-pos","active":true}', "control_positive")
neg <- check("Observation", '{"resourceType":"Observation","id":"qa-neg"}', "control_missing_required")
stopifnot(pos$result == "accepted", neg$result == "error")

# All fixtures are distinct alternatives with no clinical dosing, calculations
# or implied runnable clinical behavior. Canonical URLs below identify synthetic
# artifacts themselves only. References are contained or public standard codes.
status <- "draft"; date <- "2026-01-01"
id <- "qa-remaining"
spec <- list(
 ImplementationGuide=list(url=paste0("https://example.invalid/fhir/ImplementationGuide/",id),
   name="QaGuide",status=status,packageId="invalid.example.qa",fhirVersion=list("4.0.1")),
 Library=list(name="QaLibrary",status=status,
   type=list(coding=list(list(system="http://terminology.hl7.org/CodeSystem/library-type",code="asset-collection"))),
   content=list(list(contentType="text/plain",data="aGVsbG8="))),
 MeasureReport=list(status="complete",type="data-collection",measure="#qa-measure",
   period=list(start="2026-01-01",end="2026-01-02"),
   contained=list(list(resourceType="Measure",id="qa-measure",name="QaMeasure",status=status))),
 Medication=list(status="active",code=list(text="Synthetic medication identity; not for clinical use")),
 MedicationStatement=list(status="unknown",medicationCodeableConcept=list(text="Synthetic medication identity; not for clinical use"),
   subject=list(reference="#qa-subject"),contained=list(list(resourceType="Patient",id="qa-subject",active=TRUE))),
 MessageDefinition=list(name="QaMessage",status=status,date=date,
   eventCoding=list(system="http://terminology.hl7.org/CodeSystem/v2-0003",code="A01"),category="notification"),
 Questionnaire=list(name="QaQuestionnaire",status=status,
   item=list(list(linkId="qa-item",text="Synthetic test question",type="string"))),
 RequestGroup=list(status=status,intent="proposal",action=list(list(title="Synthetic option",resource=list(reference="#qa-task"))),
   contained=list(list(resourceType="Task",id="qa-task",status=status,intent="option"))),
 StructureMap=list(url=paste0("https://example.invalid/fhir/StructureMap/",id),name="QaCopyId",status=status,
   group=list(list(name="copyId",typeMode="none",
     input=list(list(name="src",type="Patient",mode="source"),list(name="tgt",type="Patient",mode="target")),
     rule=list(list(name="idCopy",source=list(list(context="src",element="id",variable="v")),
       target=list(list(context="tgt",contextType="variable",element="id",transform="copy",
         parameter=list(list(valueId="v"))))))))),
 TestScript=list(url=paste0("https://example.invalid/fhir/TestScript/",id),name="QaTestScript",status=status,
   test=list(list(name="CheckResponse",action=list(list(assert=list(responseCode="200")))))),
 VisionPrescription=list(status=status,created=date,dateWritten=date,
   patient=list(reference="#qa-patient"),prescriber=list(reference="#qa-practitioner"),
   contained=list(list(resourceType="Patient",id="qa-patient",active=TRUE),
                  list(resourceType="Practitioner",id="qa-practitioner",active=TRUE)),
   lensSpecification=list(list(product=list(coding=list(list(system="http://terminology.hl7.org/CodeSystem/ex-visionprescriptionproduct",code="lens"))),eye="right")))
)
stopifnot(length(spec)==11L)
# Derive public mapping constants from explicit expected JSON tree; no raw
# resource bypass. Candidate must assemble nested objects and ordered arrays.
flatten <- function(x, path = "") {
 if(!is.list(x)) return(stats::setNames(list(x),path))
 out <- list()
 if(is.null(names(x))) {
  for(i in seq_along(x)) out <- c(out,flatten(x[[i]],paste0(path,"[",i-1L,"]")))
 } else {
  for(n in names(x)) out <- c(out,flatten(x[[n]],if(nzchar(path)) paste0(path,".",n) else n))
 }
 out
}
sorted <- function(x) {
 if(!is.list(x)) return(x)
 if(!is.null(names(x))) x <- x[sort(names(x))]
 lapply(x,sorted)
}
for(type in names(spec)) {
 expected <- spec[[type]]
 r <- tryCatch(fhir_from_table(data.frame(id=id),
     fhir_mapping(type,c(id="id"),constants=flatten(expected))),error=identity)
 if(inherits(r,"error")) {
  cat("REMAINING_LOCAL,",type,",construction_error,",class(r)[1],"\n",sep="")
  next
 }
 w <- wire(r); body <- jsonlite::fromJSON(w,simplifyVector=FALSE)
 full_expected <- c(list(resourceType=type,id=id),expected)
 if(!isTRUE(all.equal(sorted(body),sorted(full_expected),check.attributes=FALSE))) {
  cat("REMAINING_LOCAL,",type,",domain_fields_do_not_match\n",sep="")
  next
 }
 cat("REMAINING_LOCAL,",type,",constructed_fields_match\n",sep="")
 check(type,w,"new_synthetic")
}
# Parameters already received the correct no-id wrapped operation input in
# run 51983897685; one error remained. No redundant retries, no false green.
cat("Remaining 11 ordinary alternatives complete. Parameters remains unresolved; see prior wrapped operation evidence.\n")
