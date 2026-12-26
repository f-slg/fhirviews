# Corrective fhirviews 0.6.0 CRAN readiness evidence (draft)

**Status:** prepared for maintainer review, not sent or submitted. The corrective response is due before **14 January 2027**, as communicated on 24 December 2026. This is the exact corrective runtime commit `364106e780db7719f5d8e84be09b21ceddd60be9`, not PR49 or the newer development candidate. Nothing in this documentation claims CRAN acceptance.

The accompanying [submission comments draft](CRAN060-SUBMISSION-COMMENTS-DRAFT.md) preserves the original maintainer's comments and explicitly adds independently observed results. Current top-level `cran-comments.md`, package code, version and main remain unchanged.

## Check evidence

| Check | Exact scope | Result |
|---|---|---|
| [51649719971](https://github.com/f-slg/fhirviews/actions/runs/51649719971) Ubuntu release R 4.6.2 | Corrective source | Status OK; 2108 PASS, 15 SKIP |
| Same run Windows R 4.6.2 UCRT | Corrective source | Status OK; 2104 PASS, 17 SKIP |
| Same run macOS Intel R 4.6.2 | Corrective source | Status OK; 2108 PASS, 15 SKIP |
| Same run Ubuntu R-devel r91143 | Corrective source | Status OK; 1712 PASS, 25 SKIP |
| Same run Ubuntu R 4.1.3 | Corrective source | 0 errors/warnings, 1 NOTE (suggested package 'duckdb' unavailable); 1712 PASS, 25 SKIP |
| [52002698442](https://github.com/f-slg/fhirviews/actions/runs/52002698442) R-devel r91158 / clang23.1.9 / libc++ | Corrective source with QA-only harness; Ubuntu, not CRAN Fedora | Actual default DuckDB2.0.1 extension refusal; corrective diagnostic and V8 fallback PASS; targeted 137 PASS, 3 capability SKIP (including both former failing tests), full as-CRAN 1719 PASS, 27 SKIP, 0 errors/warnings/notes |

Both prior CI and latest ABI approximation checks verify the same runtime, not a development expansion. The full ABI check was `--as-cran --no-manual`; incoming remote and system-clock checks disabled. No real external server or patient data. The [detailed ABI report](https://github.com/f-slg/fhirviews/blob/7b452313483916339249a2710e33bc6680bd190a/docs/CRAN060-CLANG-LIBCXX-OBSERVED-52002698442.md) records the exact image, dependency artifact hash and metadata discrepancy. This does not replace official Fedora checks.

## Final submission checklist (not performed in this task)

- [ ] Maintainer confirms this exact corrective version 0.6.0 is still the intended submission; ensure the CRAN queue/email does not already show acceptance or a pending identical upload.
- [ ] Assemble the final source archive from the unchanged corrective source only; if updating the top-level comments for submission, copy the draft separately under maintainer control. No development PRs. Verify source archive contents and SHA256.
- [ ] If the final archive differs from already tested runtime, record differences and repeat appropriate checks. Full manual PDF and remote incoming checks were not run in the independent ABI approximation.
- [ ] Review existing NOTE explanation and CRAN check page, including current package version/status. Confirm the formal submission mechanism in the [official checklist](https://cran.r-project.org/web/packages/submission_checklist.html). Only the maintainer should authorize upload and any correspondence.
- [ ] Track the correction deadline and obtain actual CRAN acknowledgement/acceptance. The evidence here does not establish either.

## Copyable short reply (draft, not sent)

**Subject:** Re: CRAN package fhirviews

Dear Professor Ripley and CRAN Team,

Thank you for the guidance. I have prepared the corrective release of fhirviews (0.6.0) with English messages in English locales, while preserving the original Spanish API, and addressed the DuckDB JSON extension issue reported on Fedora clang.

On the unchanged corrective source, checks on Windows, macOS Intel, Ubuntu release and R-devel completed without errors or warnings. The R 4.1 check had one NOTE because DuckDB was unavailable. In an independent R-devel/clang 23/libc++ Ubuntu container with DuckDB 2.0.1, the default extension refusal was reproduced, the corrective diagnostic and V8 fallback passed, and both formerly failing tests skipped on actual extension unavailability. The subsequent `R CMD check --as-cran --no-manual` completed with zero errors, warnings or notes. This is an ABI approximation, not the CRAN Fedora host.

The check evidence is available at:
https://github.com/f-slg/fhirviews/actions/runs/51649719971
https://github.com/f-slg/fhirviews/actions/runs/52002698442

I appreciate your time and will follow the corrective submission process.

Kind regards,  
Ronald Fabricio Salas Guerrero

---

If the maintainer has already submitted by the time this text is used, replace the last sentence with the verified submission status; do not claim it was accepted unless CRAN confirms it.
