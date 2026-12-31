# First-release preflight (proposed 0.1.0; NOT a submission)

Do not upload to CRAN before the maintainer approves the release and the
trademark question below is answered.

## Package and dependencies

Pure R. Imports: digest, jsonlite. Suggests: testthat. No native code, network
access or GitHub-only dependencies. The package ships type names and digest
metadata, not HL7 definitions; see `inst/COPYRIGHTS`.

## Source

This version joins candidate `af19c2e` with the later corrections of `main`
listed in NEWS. The CI runs cited in `docs/EVIDENCE.md` belong to the candidate
and do not cover this source.

## Test environments

- Local Linux, R release, `R CMD check --as-cran`: 1 NOTE (New submission).
- Local Linux, R-devel (2026-12-29 r91195), `R CMD check --as-cran --no-manual`
  without network access: Status OK. The CRAN incoming checks were disabled.
- GitHub Actions run 53011739370, R release on Ubuntu, Windows and macOS: OK.
- Not covered: a separate check with R 4.1, and R-devel on Windows and macOS.

R-devel changes daily: repeat the checks on the final source package just before
submission.

## Outstanding gates

- Written HL7 permission for the use of "FHIR" in the package name.
- Maintainer approval of the final source package and repeated checks.
