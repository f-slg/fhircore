# First-release preflight (proposed 0.1.0; NOT a submission)

This isolated integrated candidate combines release-preflight commit `a93e04227ff6086804ff158f37e9ba713858b098` and six-release datatype code commit `970ca940f6e3b1ba58de8722de98bbb8967b83da`; both diverged from `05c2a73b8d82678a2fbaabf9ca66baee63d4e351`. Their changes are non-overlapping. This branch prepares a candidate only. Do not upload to CRAN before maintainer review and name/trademark clearance.

## Package and dependencies

Pure R implementation. Imports: digest, jsonlite. Suggests: testthat. These are standard CRAN packages. No GitHub-only R dependencies, native package code, external runtime services or model archives are required. The source inventory contains factual model/type names and digest metadata, not full HL7 definitions. Local model inspection requires user-supplied verified files. The official archive integration workflows are excluded from the source tarball and do not run in package examples/tests.

The single designated maintainer name and email in Authors@R are consistent with the existing public fhirviews CRAN record. LICENSE and original code ownership attribution agree. HL7-origin metadata is acknowledged separately; no third-party clinical terminology is bundled. A maintainer must confirm contact and contributor/right-holder information before submission.

## Test environments

Initial proposed-release preflight [51982024003](https://github.com/f-slg/fhircore/actions/runs/51982024003), exact commit ec56bb97be680c9c7f546db65575b2353b25f144: **4/4 check jobs successful** using Linux R-devel (2026-12-24 r91153) and R 4.6.2 on Linux, Windows and macOS. Each actual tarball passed `R CMD check --as-cran --no-manual` with 0 errors, 0 warnings, 2 notes: the expected new submission note and missing pandoc for top-level Markdown checks. R-devel installed synthetic fixtures with isolated network namespace: **447 passed, 0 failed/warnings/skipped**. Source sizes: 35,583–35,932 bytes; archive gate verified no model/schema archives or excluded development directories. The later [exact preflight 51982520510](https://github.com/f-slg/fhircore/actions/runs/51982520510) at `a93e04227ff6086804ff158f37e9ba713858b098` passed all four source-tarball checks with 0 errors, 0 warnings, 1 NOTE (New submission), and 447 installed offline assertions. That evidence predates the datatype addition. The separate full-PDF attempts did not succeed due to the TeX environment ([51983304274](https://github.com/f-slg/fhircore/actions/runs/51983304274), [51983903350](https://github.com/f-slg/fhircore/actions/runs/51983903350)); no PDF readiness is claimed. No upload to CRAN/WinBuilder/R-hub occurred.

Integrated code provenance: [six exact datatype audit 51990499620](https://github.com/f-slg/fhircore/actions/runs/51990499620) at `970ca940f6e3b1ba58de8722de98bbb8967b83da` passed R CMD check 0/0/0 and all six official model/manifest datatype audits. Integrated proposed release [51994831272](https://github.com/f-slg/fhircore/actions/runs/51994831272), exact tested commit `af19c2e66c9910ada47d05b273dc464cea5b518f`: 2/2 Linux jobs successful, using R 4.1.3 and R-devel r91153 (2026-12-24). Both actual source archives were built and installed in a network-isolated namespace after dependency preparation. Each installed test suite had **480 assertions passed, 0 failures/warnings/skips**, including synthetic datatype fixtures. Archive contents gate passed; no official model archives/schema JSON, CI, docs or tools included in the R source archives.

| R | Source bytes | Source archive SHA-256 | Offline CRAN-mode E/W/N |
|---|---:|---|---|
| 4.1.3 | 38,904 | `064700acedbd61e246c9c8988dfd0a5baafe03cf3b64594494c7043498502e31` | 0 / 0 / 1 |
| devel r91153 | 38,899 | `028fa9f65de4c69edf1a698d4779fce6987dee9cf11360529ac3e00a5cd8e379` | 0 / 0 / 1 |

The command was `R CMD check --as-cran --no-manual` in the offline network namespace, with remote incoming feasibility explicitly disabled (`_R_CHECK_CRAN_INCOMING_REMOTE_=false`). The only package-check NOTE was failure to verify current system time remotely; repository-index access warnings in the console were expected under isolation. Remote review, live clock verification, PDF manual and an online full incoming check for this new exact candidate have not been completed. Earlier cross-platform checks were on prior source revisions; they do not establish that this integrated revision has been checked on Windows or macOS.

The separate development-only exact R4 model acquisition verified observed archive SHA-256 `b090bf929e1f665cf2c91583720849695bc38d2892a7c5037c56cb00817fb091` and selected-file manifest `sha256:610c62e18e2a4b1fc332da171113c4a1556c9a64e3320711bc09bfb1e91a8245`. The installed R-devel package then passed an offline exact regression: 146 concrete resource names; 61 base datatype definitions (523 element rows and 18 choices); Patient.birthDate and HumanName.family metadata, synthetic scoped identity and history keys, and shared cache bound. Original all-six exact datatype audit evidence is on the development parent; only R4 official model regression was repeated on the integrated tarball. No model retrieval took place inside normal package tests/checks; the development fixture was removed afterward.

This documentation-only follow-up changes only README.md, README.es.md and cran-comments.md, all excluded from the source archive. Existing dependent experimental packages pin older development source/version; compatibility with 0.1.0 requires independently tested migration.

Prior development-code (different version) evidence: [all three release R checks](https://github.com/f-slg/fhircore/actions/runs/51974683474), [all six exact official model metadata tests](https://github.com/f-slg/fhircore/actions/runs/51974683469), [both structural diff checks](https://github.com/f-slg/fhircore/actions/runs/51974683725).

## Outstanding submission gates

- Name screen PASS on 2026-12-26: no case-insensitive exact fhircore in CRAN current/archive or Bioconductor release/devel software, annotation and experiment package indices (same [preflight run](https://github.com/f-slg/fhircore/actions/runs/51982024003)). This is not a name reservation or legal clearance.
- Confirm express HL7 trademark permission applicable to this package's name. The [FHIR specification license](https://hl7.org/fhir/R4B/license.html) distinguishes open specification use from branding permission. No permission or endorsement is asserted by this branch. This is a release gate independently of technical CI.
- Maintainer approves release, version, legal attribution and final source tarball and repeats full final checks, with any remaining notes justified.
- No upload until explicit maintainer approval and the CRAN submission service is accepting submissions.

References: [CRAN checklist](https://cran.r-project.org/web/packages/submission_checklist.html), [CRAN policy](https://cran.r-project.org/web/packages/policies.html).
