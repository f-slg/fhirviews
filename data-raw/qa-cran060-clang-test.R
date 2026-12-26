# Exact corrective package, not future strict candidate. No network.
suppressPackageStartupMessages(library(fhirviews))
stopifnot(as.character(packageVersion("fhirviews"))=="0.6.0",
          as.character(packageVersion("duckdb"))=="2.0.1")
cat("QA_RUNTIME,",R.version.string,",",R.version$platform,"\n",sep="")
# Genuine installed DuckDB default: no allow_extensions overrides or mocking.
local({
  con <- fhirviews:::conectar_duckdb()
  on.exit(DBI::dbDisconnect(con),add=TRUE)
  e <- tryCatch(DBI::dbExecute(con,"LOAD json"),error=identity)
  stopifnot(inherits(e,"error"),grepl("allow_extensions",conditionMessage(e),fixed=TRUE))
  cat("DUCKDB_DEFAULT_EXTENSION_DISABLED,TRUE\n")
  e2 <- tryCatch(fhirviews:::cargar_json_duckdb(con),error=identity)
  stopifnot(inherits(e2,"fhirviews_error"),
            grepl("allow_extensions",conditionMessage(e2),fixed=TRUE),
            grepl("V8",conditionMessage(e2),fixed=TRUE))
  cat("CORRECTIVE_DIAGNOSTIC,TRUE\n")
})
x <- view_run(list(list(resourceType="Patient",id="qa-patient")),view_create("Patient",c(patient_id="id")))
stopifnot(identical(x$patient_id,"qa-patient"))
cat("V8_FALLBACK,TRUE\n")
# Run two formerly failing test files and test-sql error regression with NOT_CRAN=true;
# genuine runtime capability gate must skip only extension-dependent cases.
stopifnot(identical(Sys.getenv("NOT_CRAN"),"true"))
testthat::test_local(".",filter="^(piloto|mapeo-laboratorio|sql)$",reporter="summary",stop_on_failure=TRUE)
