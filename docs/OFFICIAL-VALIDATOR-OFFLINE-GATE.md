# Official HL7 Validator offline acceptance gate (proposal; not executed)

Research date: 2026-12-26. This is an independent check of base resource
instances, not an implementation guide or clinical validation. It supplements
the verified [model metadata/diff audit](ALL-MODEL-DIFF-AUDIT.md); it does not
turn metadata coverage into conformance. No PHI, public endpoint, network
fallback, artifact upload, or production data.

## Fixed release and prerequisite

Official latest release on the research date:
[7.0.11, 25 December 2026](https://github.com/hapifhir/org.hl7.fhir.core/releases/tag/7.0.11).
The [published release asset metadata](https://github.com/hapifhir/org.hl7.fhir.core/releases/expanded_assets/7.0.11)
identifies a 198 MB JAR and SHA-256
`db028266d7aab261abd72b586aa24e9846600e67f5337439d04a1e2d312ba4ec`.
Fixed URL: https://github.com/hapifhir/org.hl7.fhir.core/releases/download/7.0.11/validator_cli.jar.
Signed asset also published; verify signature with independently trusted
official key, not only checksum, before institutional deployment.

The validator does **not** require only core definitions.
[Exact source, ValidationEngine](https://github.com/hapifhir/org.hl7.fhir.core/blob/7.0.11/org.hl7.fhir.validation/src/main/java/org/hl7/fhir/validation/ValidationEngine.java)
loads a cross-version extension package during context initialization.
[CommonPackages](https://github.com/hapifhir/org.hl7.fhir.core/blob/7.0.11/org.hl7.fhir.utilities/src/main/java/org/hl7/fhir/utilities/npm/CommonPackages.java)
pins `hl7.fhir.xver-extensions#0.1.0`; its
[registry entry](https://npm.fhir.org/packages/hl7.fhir.xver-extensions)
confirms a published package/signature. Its archive digest was not exposed
in accessible official metadata. Source also loads version-specific terminology
and extension packages when enabled; the release notes changed the default
extension release to 5.4.1. The no-terminology-server mode does not remove
these package initialization requirements. Do not warm caches with live
validation, allow arbitrary package resolution, or pretend that unavailable
terminology has been checked.

**Blocker:** no independently verified byte lock for all supplemental/transitive
cache packages, and exact snapshot support has not been demonstrated.
Consequently no JAR executed and no test runner invoked; no validation
success or failure for any fixture is asserted.

## Release matrix

Use the existing exact model archive and manifest checks in
`inst/extdata/model-observed-packages.csv`; no alias/latest/current tags.
The [official loader source](https://github.com/hapifhir/org.hl7.fhir.core/blob/7.0.11/org.hl7.fhir.validation/src/main/java/org/hl7/fhir/validation/ValidatorUtils.java)
branches for R2, R3, R4, R4B, R5, R6 (and separately R2B). This is
source-level availability, not runtime support for each pinned release. The
[HL7 CLI webinar](https://info.hl7.org/hubfs/FHIR%20Open%20Source%20Tooling%20Webinar%20Series/Open%20Source%20Tooling%20-%20FHIR%20Validator%2020241015%20David%20Otasek.pdf#page=69)
documents explicit version selection.

| Model | Package source | Patient | Observation | Qualification |
|---|---|---|---|---|
| DSTU1 0.0.82 | historical resource index | not attempted | not attempted | no identifiable DSTU1 loader; historical catalog only |
| DSTU2 1.0.2 | hl7.fhir.r2.core | not run | not run | offline dependency lock pending |
| STU3 3.0.2 | hl7.fhir.r3.core | not run | not run | offline dependency lock pending |
| R4 4.0.1 | hl7.fhir.r4.core | not run | not run | offline dependency lock pending |
| R4B 4.3.0 | hl7.fhir.r4b.core | not run | not run | offline dependency lock pending |
| R5 5.0.0 | hl7.fhir.r5.core | not run | not run | offline dependency lock pending |
| R6 6.0.0-snapshot1 | hl7.fhir.r6.core | not run | not run | experimental; exact package selection and model compatibility unverified |

## Reproducible future execution

1. On temporary standard Linux CI runner, download only the pinned official
   JAR above, under a 256 MiB cap; verify SHA before use. Obtain only published
   version-pinned HL7 package archives with independently trusted archive
   hashes and signed package verification where available. Verify exact package
   name/version, dependency closure, individual file SHA-256, member paths,
   member types, extraction size and package metadata against lock before
   extraction. Reject missing, unexpected, traversal/link members, version
   aliases or unresolved dependencies. Keep no cache in Git or CI artifacts.
   The dependency lock must cover all core packages, mandatory XVER, and
   any supplemental terminology/extensions the exact CLI selects. Existing
   fhircore core package lock is necessary but not sufficient.
2. Prepare **one fresh cache per model** from verified material only.
   Check Java version against official release requirements. Use a fresh HOME
   and Java user.home. Ensure no credentials, settings from personal HOME,
   shared package caches, proxies, network-access environment variables or
   unrelated files. Verify all files against final per-cache manifest before
   running. Each model cache contains its own exact core release plus locked
   dependency closure. Do not include any alternate core release except where
   explicitly required and proven loaded version still matches the target.
3. Generate synthetic fixtures using exact tested fhirbuild revision
   [aaf806d2fed32e33661aeb9c75aa7b5ccb1df7a3](https://github.com/f-slg/fhirbuild/commit/aaf806d2fed32e33661aeb9c75aa7b5ccb1df7a3):
   `tests/testthat/test-structural.R` for R4/R5 and
   `tests/testthat/test-multirelease-structural.R` for DSTU2, STU3, R4B and R6.
   Preserve the produced JSON bytes and per-fixture hashes. Use Patient and
   Observation positives as generated; add a proven invalid resource by dropping
   an exact required element from that release (use fhircore min cardinality).
   Also add an unknown-field mutation. Do not repair the positives silently.
   Each failure must remain visible and motivate separate remediation.
4. Use one network namespace without any interfaces except loopback, no default
   route, no egress and no endpoints. Verify namespace and routes before launch;
   abort if unshare is unavailable. Run Java unprivileged under e.g. a 120s
   per-case timeout and 3 GiB heap bound, with the verified local cache.
   Invocation template **not yet exercised** (one source per output):
   
   ```sh
   # Only after steps 1–3 passed; use exact absolute paths.
   java -Xmx3g -Duser.home="$isolated_home" -jar "$verified_jar" \
     "$synthetic_json" -version "$exact_release" -tx n/a \
     -output "$temporary_outcome_json"
   ```
   
   Capture exit status, stdout and stderr. Require selected core package ID,
   exact release and verified hash to match lock by initialization evidence;
   do not accept a generic R6, a substituted package or alias. Confirm no
   additional package files were downloaded or unexpectedly changed. Run
   R6 only when CLI selects that specific snapshot; otherwise report
   incompatible/unverified rather than quietly validate against a later R6.
5. Inspect machine-readable output as an OperationOutcome (or exact documented
   wrapper), not only exit code or a textual "success". Retain issue severities
   and diagnostic location for synthetic data. Distinguish:
   `pass_partial` (complete validation against exact pinned local base, no
   fatal/error), `resource_invalid` (complete validation with error/fatal),
   `dependency_blocked`, `version_mismatch`, `unsupported`,
   `timeout_or_engine_error`, `unknown_output`. Never count startup error
   as resource invalid. Positive success requires at least both Patient and
   Observation cases, and the negative controls must independently produce
   resource errors at expected locations. Warnings/information retained, not
   suppressed. A clean base validation does not establish semantic correctness,
   complete terminology checks, profile/IG conformance, interoperation or
   regulatory compliance. Report independent failures without normalization.
6. Emit only small summary (validator version/JAR SHA, exact model package
   and cache SHA, fixture SHA, issue counts and diagnostic categories, outcome
   and elapsed seconds); delete temporary caches and output files. No real
   health information, logs of real identifiers or remote terminology endpoint.
   If fixed artifacts cannot be verified, leave all affected releases pending.
