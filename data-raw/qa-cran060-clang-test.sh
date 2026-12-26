#!/usr/bin/env bash
set -euo pipefail
id
test "$(id -u)" != 0
export TZ=Europe/London
export NOT_CRAN=true
R CMD INSTALL .
Rscript --vanilla data-raw/qa-cran060-clang-test.R
# Ordinary as-CRAN policy: CRAN skips are evaluated under NOT_CRAN=false.
export NOT_CRAN=false
export _R_CHECK_CRAN_INCOMING_REMOTE_=false
export _R_CHECK_SYSTEM_CLOCK_=false
export _R_CHECK_FORCE_SUGGESTS_=true
R CMD build .
test -f fhirviews_0.6.0.tar.gz
status=0
R CMD check --as-cran --no-manual fhirviews_0.6.0.tar.gz || status=$?
cat fhirviews.Rcheck/00check.log
if test -f fhirviews.Rcheck/tests/testthat.Rout; then tail -n 90 fhirviews.Rcheck/tests/testthat.Rout; fi
if test -f fhirviews.Rcheck/tests/testthat.Rout.fail; then tail -n 90 fhirviews.Rcheck/tests/testthat.Rout.fail; fi
exit "$status"
