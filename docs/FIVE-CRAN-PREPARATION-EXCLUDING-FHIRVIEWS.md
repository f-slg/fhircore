# Five proposed CRAN submissions — preparation only, fhirviews excluded

Observed 26 December 2026 (Ecuador time). This is a read-only release review. **Do not change, rebuild or submit fhirviews.** No submission, incoming upload, Winbuilder, CRAN contact, release/tag, main update or new CI was initiated by this checklist.

## 1. Names and current policy

Live official HTML package index link labels were screened by exact case-insensitive comparison against fhircore, fhirbuild, fhiretl, fhirstack, fhircdm. The current CRAN index also included the existing fhirviews as a positive reference control.

| Official source | Scope observed | Matches for five names |
|---|---|---:|
| [CRAN available packages by name](https://cran.r-project.org/web/packages/available_packages_by_name.html) | 26,230 links, fhirviews observed | 0 |
| [CRAN Archive](https://cran.r-project.org/src/contrib/Archive/) | 28,882 links | 0 |
| [Bioconductor 3.24 release package categories](https://bioconductor.org/packages/release/BiocViews.html) | 3,913 packages, 21,140 links | 0 |
| [Bioconductor 3.25 devel package categories](https://bioconductor.org/packages/3.25/BiocViews.html) | 3,883 packages, 21,078 links | 0 |

No case-insensitive collision **observed** at review time. This is not a name reservation, trademark clearance or assurance of later acceptance. Recheck immediately before actual authorized submission.

[CRAN Repository Policy revision 6985](https://cran.r-project.org/web/packages/policies.html), verified on the live official page, and [official submission checklist](https://cran.r-project.org/web/packages/submission_checklist.html) distinguish publication-quality source, clear rights and naming, portable source builds, standard repositories for strong dependencies, conditional handling of optional dependencies, current release compatibility, exact tarball check preferably against R-devel and explanatory remaining notes. Local or GitHub green tests are not CRAN acceptance.

## 2. Exact prepared source line (fhirviews 0.5.1 dependency only)

[Official published fhirviews page](https://cran.r-project.org/web/packages/fhirviews/index.html) reports version 0.5.1, published 23 December 2026. It is an **existing external dependency only** in this five-package scope. Do not assume the unsubmitted 0.6.0 candidate is available on CRAN; do not modify fhirviews to make these candidates pass.

| Package | Proposed version | Reviewed source pin | Source evidence |
|---|---|---|---|
| fhircore | 0.1.0 | af19c2e66c9910ada47d05b273dc464cea5b518f | Previously frozen ordinary tarball, 38,902 bytes |
| fhirbuild | 0.2.0 | 5daf912fe55df48e7f20b7c8cda103540d83495c | Previously frozen ordinary tarball, 54,448 bytes |
| fhiretl | 0.2.0 | c64693403fb1b0ef24b8477452f0848738b9a37e | Previously frozen ordinary tarball, 44,348 bytes |
| fhirstack | 0.1.0 | ff680e2f21cb4a786686018bcb8afc6644953da2 | Previously frozen ordinary tarball, 9,095 bytes |
| fhircdm | 0.1.0 | aaf0c1a7672cd38e1460ff1e8019e12d8b57bbba | Exact proposed DESCRIPTION verified; [candidate CI52034882223](https://github.com/f-slg/fhircdm/actions/runs/52034882223) in progress at this review; not part of prior freeze |

The four older tarballs are inside the [previous combined artifact](FINAL-FIVE-SOURCE-FREEZE.md) with exact hashes and are valid only as reviewed source bytes; that artifact also contains the out-of-scope views corrective candidate and was jointly smoke-tested against views0.6.0. It expires 9 Jan 2027 16:03 Ecuador. A new five-package archive (excluding fhirviews), fresh checks against the actual CRAN 0.5.1 dependency, and package-specific source manifests are distinct from that earlier evidence. Exact final candidates may advance on isolated branches; any changed source requires its own checks and manifest.

The prior [ETL corrective preflight](https://github.com/f-slg/fhiretl/blob/73e132247a8cb31866f1b2005ddea99211f11c0c/docs/STABLE-VIEWS060-PREFLIGHT.md) tested ordinary exact core/build/ETL sources against **actual published0.5.1** in separately installed library; R4 preview two resources and R5 restricted two-Patient structural preview/replay passed. Full --as-cran check ran in the 0.6.0 lane, not repeated for 0.5.1 there. [fhirstack exact release selector](https://github.com/f-slg/fhirstack/blob/ff680e2f21cb4a786686018bcb8afc6644953da2/R/release-compatibility.R) defaults to published0.5.1 and requires explicitly reviewed colleague versions/APIs. It contains a distinct optional 0.6.0 selector; don't advertise or require that candidate for a CRAN installation unless it is actually released. These are exact prior API and source compatibility facts, not new end-to-end 0.5.1 five-release checks.

## 3. Dependency and release order

All reviewed DESCRIPTION files declare R >=4.1.0, MIT + LICENSE, a single individual maintainer through Authors@R, and ordinary R source. No Python/Rust executable requirement or proprietary vocabulary in mandatory imports. Native demo and external server QA not part of normal installed/check work.

| Package | Mandatory Imports | Optional Suggests (relevant to release order) |
|---|---|---|
| fhircore | digest, jsonlite | testthat |
| fhircdm | digest, jsonlite | testthat |
| fhirbuild | fhirviews >=0.5.1, jsonlite | testthat, digest, xml2, fhircore >=0.1.0 |
| fhiretl | DBI, digest, fhirviews >=0.5.1, jsonlite, methods | optional fhirbuild >=0.2.0, fhircore >=0.1.0, mongolite, httr2, RSQLite, RJDBC >=0.2-10, rJava >=1.0-18, testthat |
| fhirstack | none | DBI, RSQLite, fhirviews, fhirbuild, fhiretl, fhircore |

**Recommended eventual submission order** (only with further explicit authorization and release gates met):
1. fhircore and fhircdm independent. fhircdm is a separately bounded six-table synthetic OMOP preview, not complete OMOP, PCORnet, real research or clinical conversion; first-release publication quality/nontrivial contribution still needs reviewer acceptance. Keep PCORnet development out of this stable candidate.
2. fhirbuild after fhircore accepted/available, using the already CRAN-published views0.5.1. If optional core absent, base API and checks must behave gracefully; use conditional examples/tests.
3. fhiretl after core/build available and prior release lane checked under installed standard repository versions. Optional backend clients and local fixtures conditional. No driver or clinical service required to execute ordinary checks.
4. fhirstack last, after all four companions in standard repos including existing views0.5.1. Optional companions and demo dependencies must remain conditional; do not turn the development six-project suite into package startup, installation or check. If suggesting unavailable packages, document their sources appropriately and explain optional use, never demand GitHub dev source for a CRAN release.

Do not submit five simultaneously just because local install ordering works; wait for predecessor decisions and verify live dependency availability. No release success guaranteed. Recheck role/copyright metadata, references, licenses of optional external artifacts and dependency versions; a no-endorsement statement does not grant trademark rights.

## 4. P0 / before any submission

- [ ] **Written product-name authorization from HL7 International** for all proposed names incorporating the FHIR mark (existing publication not proof of authorization). [Official FHIR R5 license/trademark section](https://hl7.org/fhir/R5/license.html) and [HL7 trademark guidance](https://info.hl7.org/hl7-trademark-guidelines) differentiate content licensing from branding and third-party rights. Maintainer must obtain written authorization or choose compliant alternatives before new product publication. National affiliate role, CC0 metadata or a disclaimer do not establish consent. No authority or contact asserted here.
- [ ] Maintainer personally confirms authority on behalf of credited contributors and copyright holders, maintainer email is usable, all original and third-party works have redistributable source/license and no restricted clinical vocabulary, credentials, patient records or unapproved assets in tarballs. Exact tar inventory and dependency license scan for final five; distinguish original MIT conditions from HL7 specification/third-party rights.
- [x] No observed case-insensitive collisions for the five names as above; recheck immediately before submission.
- [ ] Verify final exact ordinary source tarballs-only archive excludes fhirviews, no installed remote development metadata, no material changes beyond justified stable preflight.
- [ ] Exact current R-devel `R CMD check --as-cran` on each final archive, full documentation/manual and relevant major-platform checks, current repository dependency lane, standalone optional-dependency-absent check and full sequential compatibility when appropriate. Explain any unavoidable significant note. No expensive live-service/proprietary driver QA required for basic package check. Preserve full transitive dependency inventory, lock/restore and source/binary license/credential audit; previous scoped closure did not prove final reproducibility.
- [ ] Current CRAN policy, URLs, package title/description and copyright/source attribution; prepare accurate individual cran-comments and check results. Do not claim unsupported clinical conformance, production readiness, institutional certification or accelerator membership.
- [ ] Obtain explicit user authorization to submit the particular verified source; no automatic incoming upload, Winbuilder or correspondence. Sequential acceptance not assumed. Respect prior instruction to defer until after 7 January unless user changes it.

Further context: [six-package release boundary review](SIX-RELEASE-BOUNDARY-REVIEW.md). This review did not modify a runtime, fhirviews repo, main, pull requests, artifact or submitted package.
