# Run from prototypes/vpd-public-health with fhirviews installed.
source("R/model.R",encoding="UTF-8")
x <- demo_cases(240L)
stopifnot(identical(x,demo_cases(240L)),nrow(x)==240L,!anyDuplicated(x$case_id))
r <- to_fhir(x)
types <- vapply(r,function(y)y$resourceType,character(1))
stopifnot(sum(types=="Patient")==240L,sum(types=="Condition")==240L)
a <- analytical_tables(r)
stopifnot(nrow(a)==nrow(x),setequal(a$id,x$case_id),!anyDuplicated(a$id))
i <- match(x$case_id,a$id)
stopifnot(identical(as.character(a$disease[i]),x$disease),
          identical(as.character(a$province[i]),x$province),
          identical(as.character(a$classification[i]),x$classification),
          identical(as.character(a$laboratory[i]),x$laboratory),
          identical(as.character(a$vaccine[i]),x$vaccine),
          identical(as.character(a$notification[i]),as.character(x$notification)),
          identical(as.character(a$investigation[i]),as.character(x$investigation)))
stopifnot(metrics(a)[["cases"]]==240L,metrics(a[FALSE,])[["cases"]]==0L)
stopifnot(is.na(metrics(a[FALSE,])[["timely"]]),quality(a)$count[1]==0)
# All laboratory pending: no Observation resources, retain all cases.
y <- x[1:3,]; y$laboratory <- "Pendiente"
b <- analytical_tables(to_fhir(y))
stopifnot(nrow(b)==3L,all(b$laboratory=="Pendiente"))
cat("Smoke checks passed\n")
