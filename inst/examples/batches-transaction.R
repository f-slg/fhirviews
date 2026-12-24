# FICTITIOUS data. Requires DBI and duckdb. Does not connect to any server.
# source(system.file("examples", "batches-transaction.R", package = "fhirviews"))
local({
  library(fhirviews)
  run <- function() {
    file <- system.file("extdata", "caso_clinico.ndjson", package = "fhirviews")
    view <- view_read(list(resource = "Observation", where = list(
      list(path = "value.ofType(Quantity).exists()")), select = list(list(column = list(
        list(name = "id", path = "getResourceKey()", type = "id"),
        list(name = "value", path = "value.ofType(Quantity).value", type = "decimal")
      )))))
    # Temporary in-memory database with a previous result that a failure must keep.
    db <- view_duckdb(file, list(results = view))
    on.exit(DBI::dbDisconnect(db), add = TRUE)
    before <- DBI::dbReadTable(db, "results")
    load <- function(fail = FALSE) DBI::dbWithTransaction(db, {
      # Replacing the whole set inside the same transaction avoids duplicates when
      # the load is repeated. Do not use it on a table that is not yours.
      DBI::dbExecute(db, "DELETE FROM results")
      view_run_batches(file, view, function(table, batch) {
        DBI::dbAppendTable(db, "results", table)
        if (fail && nrow(table) > 0L) stop("Simulated failure of the destination")
      }, batch_size = 10, strict = TRUE)
    })
    failure <- tryCatch(load(TRUE), fhirviews_error_lotes = identity)
    stopifnot(inherits(failure, "fhirviews_error_lotes"),
              identical(DBI::dbReadTable(db, "results"), before))
    # Retry the whole load with the same input and view.
    load()
    load()
    after <- DBI::dbReadTable(db, "results")
    sorted <- function(x) {
      x <- x[order(x$id), , drop = FALSE]
      rownames(x) <- NULL
      x
    }
    stopifnot(identical(sorted(after), sorted(before)))
    cat("Rollback checked; two full loads kept", nrow(after),
        "rows without duplicates.\n")
  }
  run()
})
