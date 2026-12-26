# fhirviews 0.6.0 corrective release freeze (local only; do not submit)

Prepared 26 December 2026. Priority correction deadline: **before 14 January 2027**. Candidate runtime fixed at `364106e780db7719f5d8e84be09b21ceddd60be9` (0.6.0). Published 0.5.1 and this corrective release are distinct from PR49 / 0.6.0.9000; no development code is to be incorporated. User has requested readiness **without sending CRAN**. This is a documented plan, not an executed tarball build, hash, new check, release, or approval.

## Freeze and build reproducibly in a private staging directory

Run from an authorized local checkout of fhirviews. The two R executables must point to current R release/patched (for build) and current R-devel (for final check). Use full dependencies from their appropriate standard repositories, record R/dependency versions, and allow no automatic model/terminology or executable downloads from package code. The published checks used the same runtime, not a yet-unbuilt final tarball.

```bash
set -euo pipefail
commit=364106e780db7719f5d8e84be09b21ceddd60be9
: "${R_RELEASE:?Set path to current release/patched R executable}"
: "${R_DEVEL:?Set path to current R-devel executable}"
git cat-file -e "$commit^{commit}"
test "$(git rev-parse "$commit^{commit}")" = "$commit"

stage="$(mktemp -d "${TMPDIR:-/tmp}/fhirviews-0.6.0.XXXXXX")"
mkdir "$stage/source" "$stage/output"
git archive --format=tar --prefix=fhirviews/ "$commit" |
  tar -xf - -C "$stage/source"
printf '%s\n' "$commit" > "$stage/output/SOURCE-COMMIT.txt"
"$R_RELEASE" --version > "$stage/output/R-build-version.txt"
"$R_DEVEL" --version > "$stage/output/R-check-version.txt"
export SOURCE_DATE_EPOCH="$(git show -s --format=%ct "$commit")"

# Confirm exact source, no dirty checkout files and correct package/version.
"$R_RELEASE" --vanilla --slave -e \
 'd <- read.dcf(commandArgs(TRUE)[[1]]); stopifnot(d[,"Package"]=="fhirviews",d[,"Version"]=="0.6.0")' \
 --args "$stage/source/fhirviews/DESCRIPTION"

cd "$stage/output"
"$R_RELEASE" CMD build "$stage/source/fhirviews" 2>&1 | tee build.log
test -f fhirviews_0.6.0.tar.gz
tar -tzf fhirviews_0.6.0.tar.gz > TAR-CONTENTS.txt
wc -c fhirviews_0.6.0.tar.gz > TAR-SIZE.txt
sha256sum fhirviews_0.6.0.tar.gz > SHA256SUMS
# Final archive, full check: no --no-manual, no remote-check suppression.
env -u _R_CHECK_CRAN_INCOMING_REMOTE_ -u _R_CHECK_SYSTEM_CLOCK_ \
  NOT_CRAN=false _R_CHECK_FORCE_SUGGESTS_=true \
  "$R_DEVEL" CMD check --as-cran fhirviews_0.6.0.tar.gz 2>&1 | tee check.log
sha256sum --check SHA256SUMS
printf 'Private staging directory: %s\n' "$stage"
```

On macOS without GNU sha256sum use `shasum -a 256` and `shasum -a 256 -c SHA256SUMS`. Keep the archive, hash, source commit, R versions, dependency manifest, build/check logs and content/size inventory together privately. The reproducible recipe pins source, but does not claim bit-identical rebuilt tarballs; the recorded hash is for the actual final archive. Inspect archive content and license inventory, verify no `docs/`, QA scripts, git data, secrets, PHI, executable binary, generated build products or unlicensed artifacts. The current `.Rbuildignore` excludes docs, CI and data-raw. Do not rebuild or substitute bytes after final validation; any material change requires a fresh hash and check. If a full check fails or a prerequisite is missing, stop rather than publish an incomplete archive.

## Release gates and current dispositions

| Gate | Evidence / action before eventual submission |
|---|---|
| Version and scope | PASS source identity: 0.6.0 increases published 0.5.1, no dev version. Keep PR49 and future five-package integration separate. Verify current published/queued version before proceeding (do not duplicate pending upload). |
| Cross-platform | [51649719971](https://github.com/f-slg/fhirviews/actions/runs/51649719971): exact corrective source Windows, macOS Intel, Linux release and R-devel Status OK; R4.1.3 note optional DuckDB unavailable. |
| Fedora-clang issue | [52002698442](https://github.com/f-slg/fhirviews/actions/runs/52002698442): real LLVM23/libc++ disabled DuckDB JSON, correct diagnostic + V8 fallback, both old cases skip by actual capability; 137 targeted positives and full --as-cran --no-manual 1719 PASS, 0 errors/warnings/notes. **Ubuntu approximation, not official Fedora host.** Technical reviewer must retain that distinction; official Fedora result is only available from CRAN's own check. |
| Exact final archive | OPEN: stages above not executed in this plan. Confirm hash, source content, build under current R release/patched; check same archive with current R-devel. Inspect tarball size/data/documentation limits. |
| Manual/PDF and remote incoming | OPEN on final archive: run full `R CMD check --as-cran` with PDF/LaTeX dependencies; remote incoming and clock checks enabled. If unavoidable notes, document exact cause; do not represent the previous offline --no-manual result as this gate. |
| Maintainer and copyright | Observed DESCRIPTION contains one `cre` maintainer (Ronald Fabricio Salas Guerrero) and `MIT + file LICENSE`, named `cph` roles; `inst/COPYRIGHTS` documents bundled fhirpath.js, lossless-json, UCUM, SQL-on-FHIR suite, derived R4 metadata and source/license links. Maintainer must verify contact, copyright/redistribution rights, third-party source reproducibility and license compliance; preserve attributions and flag changes. License rights do not establish trademark rights. |
| FHIR name and marks | OPEN until written permission is verified and retained privately. HL7 R4 license distinguishes specification reuse from product-name/domain branding; written consent for the latter is required. Confirm consent covers the exact package name, named maintainer/entity and use; no implication of HL7 endorsement. Affiliate membership or previously published package is not itself evidence of permission. No outreach initiated. |
| Reverse dependencies | Determine current CRAN reverse strong/Suggests dependencies; test affected packages on this candidate, especially any owned dependencies; if none, record query. Do not upload if a breaking change requires coordination. |
| Submission comments | Prepared [full comments draft](CRAN060-SUBMISSION-COMMENTS-DRAFT.md) and [evidence](CRAN060-RESUBMISSION-REVIEW.md). Check latest status/evidence, preserve maintainer-reported context and independent results. Current CRAN policy uses optional web-form comment for resubmission; the unsent email-style draft may be adapted to that field instead. **No submission, mail, Winbuilder, or other external upload now.** |
| Approval | OPEN: maintainer review of exact final archive, notes, and release rights; explicit later authorization required before upload. Completion of local checks is not CRAN acceptance. |

## Current policy sources

- [CRAN Repository Policy, revision 6985](https://cran.r-project.org/web/packages/policies.html): publication-quality packages, increasing update version, current release/patched source build, R-devel as-CRAN check, maintainership, perpetual distribution rights, trademark respect, portable code and reverse dependency checking. Normally use web submission, not separate email; avoid duplicate pending submissions. A correction request is a reason to handle the deadline distinctly from routine update cadence.
- [CRAN submission checklist](https://cran.r-project.org/web/packages/submission_checklist.html): full as-CRAN checks and meaningful DESCRIPTION/authorship.
- [CRAN check flavors](https://cran.r-project.org/web/checks/check_flavors.html) and [Fedora clang configuration](https://www.stats.ox.ac.uk/pub/bdr/Rconfig/r-devel-linux-x86_64-fedora-clang): distinguish official target from Ubuntu libc++ approximation.
- [HL7 FHIR R4 license and trademark section](https://hl7.org/fhir/R4/license.html): written branding permission distinct from reuse of specification materials.

This freeze is a private local preparation workflow only. No release tag, repository main change, upload or external contact has been made.
