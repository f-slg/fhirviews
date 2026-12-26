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
# Use the same distinct alternative fixtures that earned previous union acceptance.
# No fixture is rewritten merely to obtain a successful result in this run.
capture_alternative <- function(type,text,variant,wrapped=FALSE) {
  selected[[type]] <<- list(text=text,origin=variant,wrapped=wrapped)
}
local({
check <- capture_alternative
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
   stop("Prior exact alternative failed local assembly")
 }
 w <- wire(r)
 body <- jsonlite::fromJSON(w, simplifyVector=FALSE)
 if(!identical(body$resourceType,type) || !identical(body$id,"qa-alternative") ||
    !isTRUE(all.equal(body[names(s$expected)],s$expected,check.attributes=FALSE))) {
   cat("ALTERNATIVE_LOCAL,",type,",domain_fields_do_not_match\n",sep="")
   stop("Prior exact alternative failed local assembly")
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

})
local({
check <- capture_alternative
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
stopifnot(length(spec)==11L); spec$TestScript <- NULL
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
  stop("Prior exact remaining fixture failed local assembly")
 }
 w <- wire(r); body <- jsonlite::fromJSON(w,simplifyVector=FALSE)
 full_expected <- c(list(resourceType=type,id=id),expected)
 if(!isTRUE(all.equal(sorted(body),sorted(full_expected),check.attributes=FALSE))) {
  cat("REMAINING_LOCAL,",type,",domain_fields_do_not_match\n",sep="")
  stop("Prior exact remaining fixture failed local assembly")
 }
 cat("REMAINING_LOCAL,",type,",constructed_fields_match\n",sep="")
 check(type,w,"new_synthetic")
}

})
local({
check <- capture_alternative
# Exact reproduction of the failed alternative (missing required warningOnly).
id <- "qa-remaining"
common <- list(url=paste0("https://example.invalid/fhir/TestScript/",id),
  name="QaTestScript",status="draft","test[0].name"="CheckResponse")
negative <- c(common,list("test[0].action[0].assert.responseCode"="200"))
build <- function(cst) fhir_from_table(data.frame(id=id),
      fhir_mapping("TestScript",c(id="id"),constants=cst))
record_negative <- function(cst, label) {
  e <- tryCatch(build(cst),error=identity)
  stopifnot(inherits(e,"fhirviews_error_mapeo"))
  # This condition concerns only this fixed, synthetic mapping.
  campo <- if(is.null(e$campo)) "-" else as.character(e$campo)
  cat("TESTSCRIPT_NEGATIVE,",label,",",class(e)[1],",",campo,"\n",sep="")
  cat("TESTSCRIPT_CONDITION,",label,",",gsub("[\r\n]+"," ",conditionMessage(e)),"\n",sep="")
  invisible(e)
}
record_negative(negative,"missing_warningOnly")
# A complete non-executed test plan: GET metadata then assert status 200.
# R4 contentReference to setup.action.operation / assert imposes inherited
# mandatory booleans encodeRequestUrl and warningOnly.
proper <- c(common,list("test[0].action[0].operation.method"="get",
  "test[0].action[0].operation.url"="metadata",
  "test[0].action[0].operation.encodeRequestUrl"=TRUE,
  "test[0].action[1].assert.responseCode"="200",
  "test[0].action[1].assert.warningOnly"=FALSE))
record_negative(proper[names(proper)!="test[0].action[0].operation.encodeRequestUrl"],"missing_encodeRequestUrl")
r <- build(proper); w <- wire(r)
actual <- jsonlite::fromJSON(w,simplifyVector=FALSE)
expected <- list(resourceType="TestScript",id=id,url=common$url,name=common$name,status="draft",
  test=list(list(name="CheckResponse",action=list(
    list(operation=list(method="get",url="metadata",encodeRequestUrl=TRUE)),
    list(assert=list(responseCode="200",warningOnly=FALSE))))))
sorted <- function(x) {
 if(!is.list(x)) return(x)
 if(!is.null(names(x))) x <- x[sort(names(x))]
 lapply(x,sorted)
}
stopifnot(isTRUE(all.equal(sorted(actual),sorted(expected),check.attributes=FALSE)))
cat("TESTSCRIPT_LOCAL,positive,constructed_fields_match\n")
check("TestScript",w,"new_complete_setup_and_assert")

})
stopifnot(length(selected) == 146L,
  setequal(names(selected), matrix$resource[!matrix$abstract]),
  sum(vapply(selected,function(x) identical(x$origin,"new_synthetic"),logical(1)))==14L,
  identical(selected$Parameters$wrapped,TRUE),
  identical(selected$TestScript$origin,"new_complete_setup_and_assert"))
# Explicit strict input boundary rechecked for each exact outbound resource.
# Bundle and Parameters operation envelope are special payloads; no flattening equality claim.
for(type in names(selected)) {
  input <- selected[[type]]$text
  strict <- fhir_resources_strict(input)
  stopifnot(length(strict)>0L)
  if(!type %in% c("Bundle","Parameters")) stopifnot(identical(wire(strict),input))
}
cat("STRICT_WIRE_GATE,146,all_parsed,ordinary_and_Binary_exact\n")
# Never print full OperationOutcome messages, references, payload or server logs.
# Category flags are diagnostic hints based on server messages, not proof of cause.
# FHIR R4 specifies that 4xx/5xx means validation could not be performed;
# retain server severity counts for those responses, but classify as not_validated.
counts <- function(type, text, origin, wrapped=FALSE) {
  resource <- jsonlite::fromJSON(text, simplifyVector = FALSE)
  stopifnot(identical(resource$resourceType, type))
  declarations <- length(resource$meta$profile)
  request <- req(paste0("/", type, "/$validate"))
  if (!wrapped) request <- req_url_query(request, profile = paste0("http://hl7.org/fhir/StructureDefinition/", type))
  response <- tryCatch(request |>
    req_headers(Accept = "application/fhir+json") |>
    req_body_raw(charToRaw(enc2utf8(text)), type = "application/fhir+json") |>
    req_perform(), error = function(e) NULL)
  status <- if (is.null(response)) 0L else resp_status(response)
  body <- if (is.null(response)) NULL else
    tryCatch(resp_body_json(response, simplifyVector = FALSE), error = function(e) NULL)
  outcome <- identical(body$resourceType, "OperationOutcome") && length(body$issue) > 0
  severity <- if (outcome) vapply(body$issue, function(i) if (is.null(i$severity)) "" else i$severity, "") else character()
  valid_severity <- length(severity) > 0L && all(severity %in% c("fatal","error","warning","information"))
  fatal <- sum(severity == "fatal"); error <- sum(severity == "error")
  warning <- sum(severity == "warning"); information <- sum(severity == "information")
  evidence <- if (status != 200L || !outcome || !valid_severity) "not_validated" else
    if (fatal + error > 0L) "error" else "accepted"
  msgs <- if (outcome) vapply(body$issue, function(i) paste(i$code, i$diagnostics, i$details$text, collapse = " "), "") else character()
  terminology <- any(grepl("terminolog|code ?system|value ?set|code not found|unknown code|unable to validate code|unknown code system|no content", msgs, ignore.case = TRUE))
  profile <- any(grepl("profile.*(unknown|not found|not available|unable|cannot)|unknown.*profile|could not resolve.*profile", msgs, ignore.case = TRUE))
  structure <- any(grepl("cardinality|required|minimum|maximum|invariant|element.*(unknown|not found)|constraint", msgs, ignore.case = TRUE))
  reference <- any(grepl("reference.*(resolve|unknown|not found|invalid)|cannot resolve", msgs, ignore.case = TRUE))
  safe_codes <- c("invalid","structure","required","value","invariant","security","login","unknown","expired","forbidden","suppressed","processing","not-supported","duplicate","multiple-matches","not-found","deleted","too-long","code-invalid","extension","too-costly","business-rule","conflict","transient","lock-error","no-store","exception","timeout","incomplete","throttled","informational")
  codes <- if (outcome) unique(vapply(body$issue, function(i) if (!is.null(i$code) && i$code %in% safe_codes) i$code else "other", "")) else character()
  data.frame(type, origin, status, evidence, fatal, error, warning, information, declarations,
             terminology, profile, structure, reference,
             issue_codes = if(length(codes)) paste(sort(codes), collapse = ";") else "-")
}
emit <- function(row) cat("VALIDATE_ROW,", paste(unlist(row), collapse = ","), "\n", sep = "")
# Positive and negative controls verify a functioning endpoint, not an HTTP-only pass.
positive <- counts("Patient", '{"resourceType":"Patient","id":"qa-pos","active":true}', "control_positive")
negative <- counts("Observation", '{"resourceType":"Observation","id":"qa-neg"}', "control_missing_required")
emit(positive); emit(negative)
if (positive$evidence != "accepted" ||
    !(negative$evidence == "error" || (negative$status == 422L && negative$error + negative$fatal > 0L)))
  stop("Validator controls failed; all 146 unassessed, no conformance results.")
started <- proc.time()[["elapsed"]]
results <- list()
for (type in sort(names(selected))) {
  if (proc.time()[["elapsed"]] - started > 650) {
    row <- data.frame(type, origin = selected[[type]]$origin, status = 0L, evidence = "not_attempted_budget",
      fatal = NA_integer_, error = NA_integer_, warning = NA_integer_, information = NA_integer_,
      declarations = NA_integer_, terminology = NA, profile = NA, structure = NA, reference = NA, issue_codes = "-")
  } else {
    spec <- selected[[type]]
    row <- counts(type, spec$text, spec$origin, wrapped=isTRUE(spec$wrapped))
  }
  emit(row)
  results[[type]] <- row
}
result <- do.call(rbind, results)
stopifnot(nrow(result) == 146L, !anyDuplicated(result$type))
cat("VALIDATE_SUMMARY\n")
print(table(result$evidence))
cat("Outcome acceptance is restricted to HTTP 200 without error/fatal; warnings and offline gaps remain. No clinical, national profile or production claims.\n")
