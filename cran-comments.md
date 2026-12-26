# First-release preflight (proposed 0.1.0; NOT a submission)

This branch prepares a candidate only. Do not upload to CRAN before maintainer review and name/trademark clearance.

## Package and dependencies

Pure R implementation. Imports: digest, jsonlite. Suggests: testthat. These are standard CRAN packages. No GitHub-only R dependencies, native package code, external runtime services or model archives are required. The source inventory contains factual model/type names and digest metadata, not full HL7 definitions. Local model inspection requires user-supplied verified files. The official archive integration workflows are excluded from the source tarball and do not run in package examples/tests.

The single designated maintainer name and email in Authors@R are consistent with the existing public fhirviews CRAN record. LICENSE and original code ownership attribution agree. HL7-origin metadata is acknowledged separately; no third-party clinical terminology is bundled. A maintainer must confirm contact and contributor/right-holder information before submission.

## Test environments

Initial proposed-release preflight [51982024003](https://github.com/f-slg/fhircore/actions/runs/51982024003), exact commit ec56bb97be680c9c7f546db65575b2353b25f144: **4/4 check jobs successful** using Linux R-devel (2026-12-24 r91153) and R 4.6.2 on Linux, Windows and macOS. Each actual tarball passed `R CMD check --as-cran --no-manual` with 0 errors, 0 warnings, 2 notes: the expected new submission note and missing pandoc for top-level Markdown checks. R-devel installed synthetic fixtures with isolated network namespace: **447 passed, 0 failed/warnings/skipped**. Source sizes: 35,583–35,932 bytes; archive gate verified no model/schema archives or excluded development directories. The workflow now installs pandoc to remove the environment note and will rerun. The PDF manual is not rendered; no CRAN/WinBuilder/R-hub submission or package upload occurs.

Prior development-code (different version) evidence: [all three release R checks](https://github.com/f-slg/fhircore/actions/runs/51974683474), [all six exact official model metadata tests](https://github.com/f-slg/fhircore/actions/runs/51974683469), [both structural diff checks](https://github.com/f-slg/fhircore/actions/runs/51974683725).

## Outstanding submission gates

- Name screen PASS on 2026-12-26: no case-insensitive exact fhircore in CRAN current/archive or Bioconductor release/devel software, annotation and experiment package indices (same [preflight run](https://github.com/f-slg/fhircore/actions/runs/51982024003)). This is not a name reservation or legal clearance.
- Confirm express HL7 trademark permission applicable to this package's name. The [FHIR specification license](https://hl7.org/fhir/R4B/license.html) distinguishes open specification use from branding permission. No permission or endorsement is asserted by this branch. This is a release gate independently of technical CI.
- Maintainer approves release, version, legal attribution and final source tarball and repeats full final checks, with any remaining notes justified.
- No upload until explicit maintainer approval and the CRAN submission service is accepting submissions.

References: [CRAN checklist](https://cran.r-project.org/web/packages/submission_checklist.html), [CRAN policy](https://cran.r-project.org/web/packages/policies.html).
