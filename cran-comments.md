# First-release preflight (proposed 0.1.0; NOT a submission)

This isolated integrated candidate combines release-preflight commit `a93e04227ff6086804ff158f37e9ba713858b098` and six-release datatype code commit `970ca940f6e3b1ba58de8722de98bbb8967b83da`; both diverged from `05c2a73b8d82678a2fbaabf9ca66baee63d4e351`. Their changes are non-overlapping. This branch prepares a candidate only. Do not upload to CRAN before maintainer review and name/trademark clearance.

## Package and dependencies

Pure R implementation. Imports: digest, jsonlite. Suggests: testthat. These are standard CRAN packages. No GitHub-only R dependencies, native package code, external runtime services or model archives are required. The source inventory contains factual model/type names and digest metadata, not full HL7 definitions. Local model inspection requires user-supplied verified files. The official archive integration workflows are excluded from the source tarball and do not run in package examples/tests.

The single designated maintainer name and email in Authors@R are consistent with the existing public fhirviews CRAN record. LICENSE and original code ownership attribution agree. HL7-origin metadata is acknowledged separately; no third-party clinical terminology is bundled. A maintainer must confirm contact and contributor/right-holder information before submission.

## Test environments

Initial proposed-release preflight [51982024003](https://github.com/f-slg/fhircore/actions/runs/51982024003), exact commit ec56bb97be680c9c7f546db65575b2353b25f144: **4/4 check jobs successful** using Linux R-devel (2026-12-24 r91153) and R 4.6.2 on Linux, Windows and macOS. Each actual tarball passed `R CMD check --as-cran --no-manual` with 0 errors, 0 warnings, 2 notes: the expected new submission note and missing pandoc for top-level Markdown checks. R-devel installed synthetic fixtures with isolated network namespace: **447 passed, 0 failed/warnings/skipped**. Source sizes: 35,583–35,932 bytes; archive gate verified no model/schema archives or excluded development directories. The later [exact preflight 51982520510](https://github.com/f-slg/fhircore/actions/runs/51982520510) at `a93e04227ff6086804ff158f37e9ba713858b098` passed all four source-tarball checks with 0 errors, 0 warnings, 1 NOTE (New submission), and 447 installed offline assertions. That evidence predates the datatype addition. The separate full-PDF attempts did not succeed due to the TeX environment ([51983304274](https://github.com/f-slg/fhircore/actions/runs/51983304274), [51983903350](https://github.com/f-slg/fhircore/actions/runs/51983903350)); no PDF readiness is claimed. No upload to CRAN/WinBuilder/R-hub occurred.

Integrated code provenance: [six exact datatype audit 51990499620](https://github.com/f-slg/fhircore/actions/runs/51990499620) at `970ca940f6e3b1ba58de8722de98bbb8967b83da` passed R CMD check 0/0/0 and all six official model/manifest datatype audits. Integrated proposed-release offline source build/check and separate exact R4 regression are pending the new isolated CI. Existing dependent experimental packages pin older development source/version; compatibility with 0.1.0 requires independently tested migration.

Prior development-code (different version) evidence: [all three release R checks](https://github.com/f-slg/fhircore/actions/runs/51974683474), [all six exact official model metadata tests](https://github.com/f-slg/fhircore/actions/runs/51974683469), [both structural diff checks](https://github.com/f-slg/fhircore/actions/runs/51974683725).

## Outstanding submission gates

- Name screen PASS on 2026-12-26: no case-insensitive exact fhircore in CRAN current/archive or Bioconductor release/devel software, annotation and experiment package indices (same [preflight run](https://github.com/f-slg/fhircore/actions/runs/51982024003)). This is not a name reservation or legal clearance.
- Confirm express HL7 trademark permission applicable to this package's name. The [FHIR specification license](https://hl7.org/fhir/R4B/license.html) distinguishes open specification use from branding permission. No permission or endorsement is asserted by this branch. This is a release gate independently of technical CI.
- Maintainer approves release, version, legal attribution and final source tarball and repeats full final checks, with any remaining notes justified.
- No upload until explicit maintainer approval and the CRAN submission service is accepting submissions.

References: [CRAN checklist](https://cran.r-project.org/web/packages/submission_checklist.html), [CRAN policy](https://cran.r-project.org/web/packages/policies.html).
