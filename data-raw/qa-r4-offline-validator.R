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
# Never print full OperationOutcome messages, references, payload or server logs.
# Category flags are diagnostic hints based on server messages, not proof of cause.
# FHIR R4 specifies that 4xx/5xx means validation could not be performed;
# retain server severity counts for those responses, but classify as not_validated.
counts <- function(type, text, origin) {
  resource <- jsonlite::fromJSON(text, simplifyVector = FALSE)
  stopifnot(identical(resource$resourceType, type))
  declarations <- length(resource$meta$profile)
  response <- tryCatch(req(paste0("/", type, "/$validate")) |>
    req_url_query(profile = paste0("http://hl7.org/fhir/StructureDefinition/", type)) |>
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
  if (proc.time()[["elapsed"]] - started > 420) {
    row <- data.frame(type, origin = selected[[type]]$origin, status = 0L, evidence = "not_attempted_budget",
      fatal = NA_integer_, error = NA_integer_, warning = NA_integer_, information = NA_integer_,
      declarations = NA_integer_, terminology = NA, profile = NA, structure = NA, reference = NA, issue_codes = "-")
  } else {
    spec <- selected[[type]]
    row <- counts(type, spec$text, spec$origin)
  }
  emit(row)
  results[[type]] <- row
}
result <- do.call(rbind, results)
stopifnot(nrow(result) == 146L, !anyDuplicated(result$type))
cat("VALIDATE_SUMMARY\n")
print(table(result$evidence))
cat("Outcome acceptance is restricted to HTTP 200 without error/fatal; warnings and offline gaps remain. No clinical, national profile or production claims.\n")
