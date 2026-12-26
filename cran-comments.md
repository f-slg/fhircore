# First-release preflight (proposed 0.1.0; NOT a submission)

This branch prepares a candidate only. Do not upload to CRAN before maintainer review and name/trademark clearance.

## Package and dependencies

Pure R implementation. Imports: digest, jsonlite. Suggests: testthat. These are standard CRAN packages. No GitHub-only R dependencies, native package code, external runtime services or model archives are required. The source inventory contains factual model/type names and digest metadata, not full HL7 definitions. Local model inspection requires user-supplied verified files. The official archive integration workflows are excluded from the source tarball and do not run in package examples/tests.

The single designated maintainer name and email in Authors@R are consistent with the existing public fhirviews CRAN record. LICENSE and original code ownership attribution agree. HL7-origin metadata is acknowledged separately; no third-party clinical terminology is bundled. A maintainer must confirm contact and contributor/right-holder information before submission.

## Test environments

Initial proposed-release preflight [51982024003](https://github.com/f-slg/fhircore/actions/runs/51982024003), exact commit ec56bb97be680c9c7f546db65575b2353b25f144: **4/4 check jobs successful** using Linux R-devel (2026-12-24 r91153) and R 4.6.2 on Linux, Windows and macOS. Each actual tarball passed `R CMD check --as-cran --no-manual` with 0 errors, 0 warnings, 2 notes: the expected new submission note and missing pandoc for top-level Markdown checks. R-devel installed synthetic fixtures with isolated network namespace: **447 passed, 0 failed/warnings/skipped**. Source sizes: 35,583–35,932 bytes; archive gate verified no model/schema archives or excluded development directories. The workflow then installed pandoc and reran successfully.

Final proposed-release preflight [51982520510](https://github.com/f-slg/fhircore/actions/runs/51982520510), exact tested commit a93e04227ff6086804ff158f37e9ba713858b098: **5/5 workflow jobs successful**, including four actual source-tarball checks and the package-name screen. Every `R CMD check --as-cran --no-manual` run completed with **0 errors, 0 warnings, 1 NOTE** (`CRAN incoming feasibility`: New submission). The prior pandoc environment note was removed. The installed fixture suite was rerun in a network-isolated namespace on R-devel: **447 passed, 0 failed/warnings/skipped**.

| Runner | R | Source archive bytes | Errors / warnings / notes |
|---|---|---:|---|
| Linux | 4.6.2 | 35,817 | 0 / 0 / 1 |
| Linux | devel r91153 (2026-12-24) | 35,815 | 0 / 0 / 1 |
| macOS | 4.6.2 | 35,585 | 0 / 0 / 1 |
| Windows | 4.6.2 ucrt | 35,935 | 0 / 0 / 1 |

## Additional PDF and offline build preflight

- [First full check attempt 51983304274](https://github.com/f-slg/fhircore/actions/runs/51983304274), commit 49d24775a4e461f1e9ec44adde2b6fe56b1d2b55: source build completed in an isolated network namespace; source archive content gate passed. Archive 35,815 bytes, SHA-256 `cabe3a086a1083581afcb83d4978664986aeeb80d930e303ab17d13017979f4a`. Source checks including R syntax and examples completed before the PDF stage. The full check failed to render its PDF with TinyTeX-1 (TeX Live 2026); incoming feasibility was the expected New submission note, with additional environment/failed-render notes. The PDF had no valid output or digest.
- [Bounded remediation attempt 51983903350](https://github.com/f-slg/fhircore/actions/runs/51983903350), commit 79d8f5dc5dcfa285a2ccffd48b717a920213ef76: pinned TinyTeX-1 2026.12 installed; `makeindex` was absent. The explicit small `tlmgr install makeindex` failed with exit 255 because the TeX manager first requires a self-update. The run stopped before rendering, the full CRAN-mode check and the independent offline documentation-example step. The dedicated standalone offline examples test therefore remains pending, although package fixture testing and the complete no-manual CRAN-mode checks succeeded previously.

Next manual-validation runner: use a provisioned TeX distribution with a current package manager, index tool and HTML Tidy installed (or follow the official [r-lib TinyTeX action documentation](https://github.com/r-lib/actions/tree/v2/setup-tinytex) for its bounded package-manager update). Verify `Rd2pdf` from the actual unpacked source tarball with LaTeX diagnostics, then full R-devel `R CMD check --as-cran` without suppressing the manual and separate offline documentation examples. Do not interpret environmental dependency failure as proof of an Rd defect or as a successful PDF check. No further heavy TeX installation or artifact upload was attempted.

No CRAN/WinBuilder/R-hub submission or package upload occurred. This documentation-only follow-up changes only `cran-comments.md`, excluded from the source archive by `.Rbuildignore`.

Prior development-code (different version) evidence: [all three release R checks](https://github.com/f-slg/fhircore/actions/runs/51974683474), [all six exact official model metadata tests](https://github.com/f-slg/fhircore/actions/runs/51974683469), [both structural diff checks](https://github.com/f-slg/fhircore/actions/runs/51974683725).

## Outstanding submission gates

- Name screen PASS on 2026-12-26: no case-insensitive exact fhircore in CRAN current/archive or Bioconductor release/devel software, annotation and experiment package indices (initial and [final preflight run](https://github.com/f-slg/fhircore/actions/runs/51982520510)). This is not a name reservation or legal clearance.
- Confirm express HL7 trademark permission applicable to this package's name. The [FHIR specification license](https://hl7.org/fhir/R4B/license.html) distinguishes open specification use from branding permission. No permission or endorsement is asserted by this branch. This is a release gate independently of technical CI.
- Maintainer approves release, version, legal attribution and final source tarball and repeats full final checks, with any remaining notes justified.
- No upload until explicit maintainer approval and the CRAN submission service is accepting submissions.

References: [CRAN checklist](https://cran.r-project.org/web/packages/submission_checklist.html), [CRAN policy](https://cran.r-project.org/web/packages/policies.html).
