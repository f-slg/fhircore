# Actual pinned official R4 OperationOutcome → fhirbuild intake bridge

Observed [CI run 52011907950](https://github.com/f-slg/fhircore/actions/runs/52011907950), job 160816020963, exact tested QA program `b16e40be999d8e0eb1e2ffd11314a3f08babaa66`. This is a docs-only follow-up. Independent R intake code is unmodified exact candidate `3fbfc6d461e644f196fdaf40fd7b5631dece1b7f` ([fhirbuild intake contract](https://github.com/f-slg/fhirbuild/blob/3fbfc6d461e644f196fdaf40fd7b5631dece1b7f/docs/OFFLINE-OUTCOME-INTAKE.md)), fhircore `af19c2e66c9910ada47d05b273dc464cea5b518f`, fhirviews `8c5f4805699398f66080965fe4de7cf87510d8de`. Exact source checkouts installed. No runtime guard relaxed.

## Producer evidence and exact raw data

Reused original [two-resource closed synthetic collection](https://github.com/f-slg/fhircore/actions/runs/51999873395) with Patient/DEMO-P and Observation/DEMO-O. Good collection and missing-component-code control reproduce exact prior input bytes and SHA (asserted before validation); separate dangling reference control changes only subject to Patient/DEMO-MISSING. No other resource change. Prior original raw outcome bytes were not used; fresh exact official-engine results were generated. Their hashes differ from the previous run's outcome hashes, so this is a new evidence record with identical positive/required-negative input bytes and same severity behavior, not byte-identical prior output.

Official HL7 Validator 7.0.11 JAR SHA256 `db028266d7aab261abd72b586aa24e9846600e67f5337439d04a1e2d312ba4ec`, exact prior five-package cache lock (R4 core 4.0.1 plus pinned R4 terminology and extensions), package lock SHA256 `5b0faad0297e3fe7d61371d00b962bf40efafe18aea2579b3af6ca4a5ca5a482`. Actual extracted R4 file manifest verified via installed fhircore: `sha256:610c62e18e2a4b1fc332da171113c4a1556c9a64e3320711bc09bfb1e91a8245`. Immutable master bytes (14,976 archived files) and non-index working cache bytes unchanged; documented derived index mutations only. Official ManagedWebAccess prohibited, no terminology server; OS network isolation verified separately in R model check, Java compile, Java actual engine run and R intake (loopback only, no routes). Engine exit 0. Java runtime: OpenJDK Temurin 25.0.5.1+2-LTS.

Producer configuration descriptor includes actual Java runtime, exact JAR/lock/model pins, source/launcher hashes, observed package graph, JSON mode, heap and no-egress/terminology policy. Descriptor SHA-256 `a416fea6d25d9f98cf6baa2e4625d8ac95ea41bb2943dc98941c203d0fdf971b`. The QA producer creates a separate manifest approval list after engine, cache and control verification; consumer reads separate expected hashes, not recomputing them from the supplied manifest. This witnessed CI descriptor is caller-generated provenance, **not cryptographic independent execution attestation** or permission to use arbitrary external artifacts.

## Actual integration results

| Fixture | Fatal / error / warning / information | Literal graph | Intake state |
|---|---|---|---|
| Original closed Bundle | 0 / 0 / 5 / 0 | closed, local reference | review_warnings |
| Missing Observation.component.code | 0 / 1 / 5 / 0 | still closed, local reference | quarantine |
| Dangling Observation.subject | 0 / 1 / 5 / 0 | unresolved, missing reference | quarantine |

Required field control reports component.code minimum 1, found 0; dangling control reports unresolved Patient/DEMO-MISSING. Closed graph warnings retained: synthetic identifier system unavailable, two narrative best-practice, Observation performer and effective[x] best-practice. Exact parsed OperationOutcome, every issue, raw original bytes and severity counts match through R intake; no warning suppressed or severity downgraded. All three report caller_pinned_official_artifact_claim with execution_verified=FALSE, clinical_validation=FALSE and remote_writes=FALSE. The API checks evidence/graph but does not itself execute or attest a validator.

Four exact refusal checks passed using the original separately approved manifest SHA: stale input paired with original manifest, stale outcome, whitespace modification to outcome, whitespace modification to manifest. [Exact per-case input, outcome, manifest and configuration hashes](OFFICIAL-OUTCOME-INTAKE-BRIDGE.csv). CI logs retain RAW_INPUT_BASE64, RAW_OUTCOME_BASE64 and RAW_MANIFEST_BASE64 per case; decode and compare the hashes. No large artifact uploaded; retention follows GitHub policy.

First run [52011689859](https://github.com/f-slg/fhircore/actions/runs/52011689859) stopped before Java execution at the old closed-only input generator guard when constructing the intentionally dangling case, after actual model manifest passed. One bounded fixture-generation correction distinguished explicit negative subject; good and missing field prior input hashes remained equal and retry succeeded. No intake provenance or graph guard relaxation.

Only synthetic evidence; no live validation, production/clinical certification, terminology completeness, broad R4 conformance, other release, main merge, release tag or CRAN action. 
