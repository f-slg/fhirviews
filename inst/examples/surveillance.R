# Reproducible demonstration with FICTITIOUS dengue data included in the package.
# Use: source(system.file("examples", "surveillance.R", package = "fhirviews"))
# Optional: Sys.setenv(FHIRVIEWS_DEMO_DIR = "/path/to/new-folder")
local({
  library(fhirviews)
  dir <- Sys.getenv("FHIRVIEWS_DEMO_DIR", unset = "")
  if (!nzchar(dir)) dir <- tempfile("fhirviews-surveillance-")
  if (file.exists(dir)) {
    stop("The output folder already exists; choose a new one.")
  }

  input <- system.file("extdata", "dengue_2025.ndjson.gz", package = "fhirviews")
  case_view <- view_template("notifiable_conditions")
  patient_view <- view_template("patients")
  cases <- view_run(input, case_view)
  patients <- view_run(input, patient_view)

  # One confirmed Condition event per row. Patients are not deduplicated.
  # The fictitious data use ICD-10 A90/A91; do not extrapolate to other codes.
  selected <- !is.na(cases$verification_status) &
    cases$verification_status == "confirmed" &
    !is.na(cases$icd10) & cases$icd10 %in% c("A90", "A91")
  confirmed <- cases[selected, , drop = FALSE]
  stopifnot(nrow(confirmed) > 0L, !anyNA(cases$id), !anyDuplicated(cases$id),
            !anyNA(patients$id), !anyDuplicated(patients$id))
  position <- match(confirmed$patient, patients$id)
  stopifnot(!anyNA(position))
  confirmed$province <- patients$province[position]
  confirmed$canton <- patients$canton[position]
  confirmed$dpa_code <- patients$dpa_code[position]
  stopifnot(!anyNA(confirmed[c("province", "canton", "dpa_code", "onset_date")]),
            all(grepl("^[0-9]{4}-[0-9]{2}-[0-9]{2}$", confirmed$onset_date)))

  by_canton <- stats::aggregate(
    list(cases = rep(1L, nrow(confirmed))),
    confirmed[c("dpa_code", "province", "canton")], sum
  )
  by_canton <- by_canton[order(by_canton$dpa_code), ]
  by_month <- stats::aggregate(
    list(cases = rep(1L, nrow(confirmed))),
    list(onset_month = substr(confirmed$onset_date, 1L, 7L)), sum
  )
  stopifnot(sum(by_canton$cases) == nrow(confirmed),
            sum(by_month$cases) == nrow(confirmed))
  checks <- data.frame(
    metric = c("input_events", "confirmed_events", "excluded_events",
               "patients", "cantons_with_events"),
    value = c(nrow(cases), nrow(confirmed), sum(!selected),
              nrow(patients), nrow(by_canton))
  )

  # Files are only written after checking relations and totals.
  if (!dir.create(dir, recursive = TRUE)) stop("Could not create the output.")
  csv <- function(x, name) utils::write.csv(
    x, file.path(dir, name), row.names = FALSE, na = "", fileEncoding = "UTF-8"
  )
  csv(confirmed, "confirmed_cases.csv")
  csv(by_canton, "summary_canton.csv")
  csv(by_month, "summary_month.csv")
  csv(checks, "checks.csv")
  writeLines(enc2utf8(view_json(case_view)),
             file.path(dir, "view_conditions.json"), useBytes = TRUE)
  writeLines(enc2utf8(view_json(patient_view)),
             file.path(dir, "view_patients.json"), useBytes = TRUE)
  writeLines(utils::capture.output(utils::sessionInfo()),
             file.path(dir, "sessionInfo.txt"))
  jsonlite::write_json(list(
    data = "FICTITIOUS: dengue_2025.ndjson.gz included in fhirviews",
    input_md5 = unname(tools::md5sum(input)),
    fhirviews_version = as.character(utils::packageVersion("fhirviews")),
    definition = "Condition events A90/A91 with confirmed verification",
    grouping_date = "onset_date (date of onset of the event)",
    unit = "events; not unique patients or population rates"
  ), file.path(dir, "provenance.json"), auto_unbox = TRUE, pretty = TRUE)
  print(checks, row.names = FALSE)
  cat("Output:", normalizePath(dir, winslash = "/"), "\n")
})
