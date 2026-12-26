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
  cat("TESTSCRIPT_RESULT,", paste(c(type,variant,status,result,sum(sev == "fatal"),sum(sev == "error"),sum(sev == "warning"),sum(sev == "information")),collapse=","), "\n", sep = "")
  errors <- if(outcome) Filter(function(i) identical(i$severity,"fatal") || identical(i$severity,"error"),body$issue) else list()
  for(i in errors) cat("TESTSCRIPT_ISSUE,", paste(c(type,variant,i$severity,safe_issue_code(i),safe_path(i),reason(i)),collapse=","), "\n", sep="")
  list(status=status, result=result, fatal=sum(sev=="fatal"), error=sum(sev=="error"))
}

pos <- check("Patient", '{"resourceType":"Patient","id":"qa-pos","active":true}', "control_positive")
neg <- check("Observation", '{"resourceType":"Observation","id":"qa-neg"}', "control_missing_required")
stopifnot(pos$result == "accepted", neg$result == "error")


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
cat("No TestScript operations executed. Only schema/profile validation on the local synthetic input.\n")
