# Six-package consolidation: release boundary review (read-only)

Observed 26 December 2026, Ecuador time. Evidence only; no submissions, new build, release, main edits or third-party contact. **Five staged source archives and one sixth experimental R package, not six CRAN-ready release artifacts.** Keep six repos; accelerator and CDM/schema work remains modular and experimental.

## Exact stable source line

| Package | Version | Exact frozen SHA | Boundary |
|---|---|---|---|
| fhirviews | 0.6.0 | 364106e780db7719f5d8e84be09b21ceddd60be9 | corrective candidate; CRAN currently 0.5.1 |
| fhircore | 0.1.0 | af19c2e66c9910ada47d05b273dc464cea5b518f | staged first release |
| fhirbuild | 0.2.0 | 5daf912fe55df48e7f20b7c8cda103540d83495c | staged source; native running optional/externally compiled |
| fhiretl | 0.2.0 | c64693403fb1b0ef24b8477452f0848738b9a37e | staged source; corrective release selector |
| fhirstack | 0.1.0 | ff680e2f21cb4a786686018bcb8afc6644953da2 | staged source; five-package release selector |

[Exact five-source freeze](FINAL-FIVE-SOURCE-FREEZE.md) / [manifest](FINAL-FIVE-SOURCE-FREEZE.csv), [CI52006642444](https://github.com/f-slg/fhircore/actions/runs/52006642444), [artifact17935057207](https://github.com/f-slg/fhircore/actions/runs/52006642444/artifacts/17935057207). Exact ZIP digest cca107dff4f2894a531320f595c576179fc12fa92e1af905263ec3571f6cd12f, 2,188,929 bytes, expires 9 Jan 2027 16:03 Ecuador (21:03 UTC). Signed-in users can download public repo artifact; retain local exact bytes before expiry if desired, since rebuilding may change hashes. Five ordinary source builds and install, no remote metadata, no embedded compiled executables or official model archives, small R4/R5 synthetic integration and explicit 0.6.0 release selector observed. No full final matrix/platform check claimed.

[Published CRAN fhirviews page](https://cran.r-project.org/web/packages/fhirviews/index.html) confirms version0.5.1, date23 Dec, correction deadline 14 Jan 2027. User request: wait until after 7 Jan, no submission yet. Priority is corrective fhirviews, not new experimental features.

## Sixth package (renamed)

[fhircdm](https://github.com/f-slg/fhircdm) main `0d66ca10e89b19af1ecf78bfab1589bd002f9951`, DESCRIPTION0.0.1.9000. [Comparison](https://github.com/f-slg/fhircdm/compare/52a6d2ef03e44245c74f479b1035c68e5a531dce...0d66ca10e89b19af1ecf78bfab1589bd002f9951) two docs-only commits (README.md and README.es.md), unchanged runtime from exact `52a6d2ef03e44245c74f479b1035c68e5a531dce`, [CI52030379091](https://github.com/f-slg/fhircdm/actions/runs/52030379091) ordinary package build/install, synthetic three-table API smoke and R CMD check --no-manual Status OK. Separate six-table dev `26580cdb901b7dd0202eab2d31550e70a3788236` (0.0.3.9000), [CI52030065349](https://github.com/f-slg/fhircdm/actions/runs/52030065349) rename parity 3/5/6 tables, 1,106 assertions 0 fail/warn/skip, Status OK. PCORnet dev0.0.4.9000 exact tested runtime `0a66fa65e572ab217c4df029e418a324745a6df1`, [CI52030664230](https://github.com/f-slg/fhircdm/actions/runs/52030664230) job160876093443, 61 new assertions reported, exact 24-field official demographic schema fingerprint sha256:e07f08a48e2b018f01034258f94e9e4b5d61c4293ab53893321e2c3a5f5af218, Status OK. Branch head `6a6afcf936efbb2be2a1ef34db476c416e26bfb4` is one docs-only commit after that runtime (verified comparison); not frozen. No sixth staged stable source tarball, package/version acceptance, or six-release installation closure. Do not promote old fhiromopflow signatures or other CDM previews as full research-ready conversion.

## Declared dependencies (exact DESCRIPTION review)

All six declare R >=4.1.0. Mandatory Imports:
- fhirviews: cli, httr2>=1.0.0, jsonlite, rlang, tools, V8. Optional DBI/dbplyr/dplyr/DuckDB>=1.5.5/httpuv/jose/knitr/openssl/rmarkdown/rstudioapi/RSQLite/testthat. V8 JS libraries and UCUM table are bundled with explicit copyright statements; do not confuse with licensed clinical vocabulary distribution.
- fhircore: digest, jsonlite; testthat optional.
- fhirbuild: fhirviews>=0.5.1, jsonlite; optional digest/xml2/fhircore>=0.1.0/testthat. Native demo executable not shipped/built; must not treat Rust proof as normal installed binary.
- fhiretl: DBI, digest, fhirviews>=0.5.1, jsonlite, methods; optional fhirbuild>=0.2.0, fhircore>=0.1.0, mongolite, httr2, RSQLite, RJDBC>=0.2-10, rJava>=1.0-18/testthat. Optional drivers/server credentials not bundled or required for ordinary check; loopback synthetic only. Oracle/other untested DBs not implied.
- fhirstack: no mandatory Imports; suggests DBI, RSQLite, fhirviews, fhirbuild, fhiretl, fhircore. Explicit five-package release gate; no sixth in stable manifest.
- fhircdm main and six-table dev: digest, jsonlite; testthat optional. PCORnet dev additionally suggests DBI, RSQLite. Synthetic custom concept IDs and DEMO systems only; actual OMOP vocabulary not supplied. Source tree has no bundled data archives/binaries or obvious credential files on inspected exact refs; no complete secret scanner, tar integrity or dependency closure audit for sixth performed.

The previous [environment closure](https://github.com/f-slg/fhirstack/blob/9d5635eeaf63837a1410521084a5c1781f710254/benchmarks/evidence/readiness-51974589409/README.md) documented 37/31 and 27/21 hard-closure/renv records and scoped core + digest + jsonlite restores in earlier lanes; neither full lane restore nor a final six-package SBOM. The final freeze proves exact *root source* pin and simultaneous installed ordinary workflow for five, not transitive binary/source hash closure. Source, native, DB server and independent validator QA must remain separate from normal CRAN checks.

## P0: before any submission

1. Resolve trademark consent **in writing** for product names, including existing published name and new fhircdm. [HL7 R5 license trademark section](https://hl7.org/fhir/R5/license.html) separates CC0 specification content from branding permission and third-party IP. A no-endorsement statement or affiliate leadership is not evidence of consent. Confirm authorization and proper copyright/third-party license inventory, especially fhirviews bundled JS/UCUM and any distribution of other schema/terminology. No external contact during this review.
2. Verify uniqueness of the five new names against current/past CRAN and Bioconductor immediately before upload and confirm single maintainer authority/contact and credited contributors. No name reservation or availability conclusion from mere absence of a URL. Preserve fhircdm neutral positioning; no official OMOP/HL7 implication.
3. Retain five exact source archives before expiry; after Jan7 and further explicit user approval, prioritize fhirviews correction before Jan14, with final checks/correction notes. Review current repository state before using artifacts. Sequentially core then build then ETL then stack as companion releases become available. The [CRAN policy](https://cran.r-project.org/web/packages/policies.html) requires strong dependencies in standard repositories and conditional unavailable Suggests; check release versions plus all relevant Suggested packages, document locations where needed (fhirstack companion sources particularly), never rely on dev GitHub versions for CRAN execution. The observed ordinary local compatibility smoke does not replace this repository-availability gate. Sixth remains research preview; no CRAN timeline.

## P1: before promotion / institutional claims

4. Repeat final exact archive `R CMD check --as-cran` with current R-devel/patched policy as appropriate, cross-platform/manual/URL checks and reverse dependencies; see [CRAN submission checklist](https://cran.r-project.org/web/packages/submission_checklist.html). Prior checks/manual PDFs and no-egress builds are useful evidence, not current incoming acceptance or all-platform final proof. Record exact pinned transitive source dependencies, restore whole lane from clean environment, SBOM/license/credential scan and platform/toolchain versions. Keep optional native and local database integration conditional, no bundled credentials/models/licensed vocabularies or test network dependence.
5. Stay within actual capabilities: structural inventories, exact subset construction, opaque CDA and scoped CDM preview are not clinical conformance. Separate experimental IG metadata, official validator findings, source engines and durable ledger branches; no production/government certification or broad comparative performance claims. Independent profiles/terminology, security review, least privilege, authorized synthetic-to-pilot governance, backup/recovery and operational readiness before real PHI. No new features required for this review.

No authorization inferred for submission, trademark outreach, release/tag/main promotion or production deployment.
