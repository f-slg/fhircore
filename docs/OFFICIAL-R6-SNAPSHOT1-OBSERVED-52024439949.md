# Official FHIR R6 snapshot1 Validator — bounded independent observation

**PASS**, [CI 52024439949](https://github.com/f-slg/fhircore/actions/runs/52024439949), job160856042440, exact QA-only commit `65d9b2d27068e4021894c302d771868f80d04430`. No change to the R package runtime, no main or release or CRAN submission.

## Release and execution evidence

- [HL7 published version directory](https://hl7.org/fhir/directory.html) marks `6.0.0-snapshot1` as R6 stable Sept 2026 development/snapshot; [exact specification](https://hl7.org/fhir/6.0.0-snapshot1/) is ballot material, **not final normative R6 release**. Individual resources may have normative status from previous releases. [Official downloads](https://hl7.org/fhir/6.0.0-snapshot1/downloads.html) specify core package `hl7.fhir.r6.core#6.0.0-snapshot1`.
- Upstream [7.0.0 release](https://github.com/hapifhir/org.hl7.fhir.core/releases/tag/7.0.0) explicitly introduced snapshot1 support. Exact [7.0.11 release jar](https://github.com/hapifhir/org.hl7.fhir.core/releases/tag/7.0.11) verified 207395201 bytes, SHA256 `db028266d7aab261abd72b586aa24e9846600e67f5337439d04a1e2d312ba4ec`. Actual official ValidationEngine public API (not CLI's unversioned package resolver) and no mock or changed validator logic. Java compile emitted deprecated API note, runtime emitted native access warning; both bounded run steps succeeded.
- Core archive hashes compared against prior recorded official registry observations (not signed publisher attestation). Exact package name/version/metadata/dependency closure/path/member bounds verified before isolated testing. No extra terminology packages or terminology server; network disabled at OS namespace and host policy. R source install, model diff, Java compile and validator process run in unprivileged distinct network namespace with only lo, no IPv4/6 routes.

| Official archive | Version | SHA256 | Use |
|---|---|---|---|
| hl7.fhir.r6.core |6.0.0-snapshot1|c67aad1c83851aa7702f10a210f9e0e2c9fb0a54dcd43fd0826296dc6a175f59| validator + R model |
| hl7.fhir.r5.core |5.0.0|74b27cd1bfce9e80eaceac431edf230b0945a443564fbf5512f82e5fa50a80d4| separate R model contrast, not validator cache |
| hl7.fhir.r4.core |4.0.1|b090bf929e1f665cf2c91583720849695bc38d2892a7c5037c56cb00817fb091| declared xver dependency cached, not loaded |
| hl7.fhir.xver-extensions |0.1.0|f3bb9fa2083402e88a02b41f433655274e8a1cca563211c8f7ba6fd0badf537a| automatically required by exact engine |

Actual engine version **6.0.0-snapshot1** and loaded Observation StructureDefinition version **6.0.0-snapshot1**, exact loaded packages before and after four cases: R6 core plus xver only. R4 core retained in dependency cache but **not loaded** as the model; R5 not in that cache. All 8189 original cache files preserved, only generated packages.ini added. No network fallback. This is not a public validation service.

## Four actual resource results

A deliberately small synthetic, nonclinical set; no references to real person, real coding vocabulary, national IG or transport. The positive Observation explicitly contains R6-added `statusReason` (text only, 0..1 CodeableConcept), verified in the exact core archive and absent in R5; see [HL7 Observation R6 changes](https://hl7.org/fhir/6.0.0-snapshot1/observation.html).

| Case | Errors | Fatal | Warnings | Actual result |
|---|---:|---:|---:|---|
| Patient, active true |0|0|1| accepted by bounded offline base validator; narrative warning |
| Observation with R6 statusReason, status final, code.text, integer value |0|0|5| accepted by bounded offline base validator; narrative/subject/performer/effective best-practice warnings |
| Patient with unknownField |1|0|1| rejected: unrecognized property |
| Observation without required code |1|0|5| rejected: code min 1 from exact R6 StructureDefinition |

No suppression of warnings or errors; exact fixture and OperationOutcome hashes in CI log. This is 2 positive and 2 negative **case-specific** tests, not 2 resource types fully validated or all R6 resources validated. Absence of terminology server limits terminology checks, and narrative/clinical correctness remains out of scope.

## Actual R package structural comparison

Exact `fhircore` 0.1.0 `af19c2e66c9910ada47d05b273dc464cea5b518f` installed inside isolation. Executed its unchanged tools/model_diff.R with both pinned local model manifests (R5 5.0.0→R6 6.0.0-snapshot1). It tests deterministic diff, row coverage and explicitly not validated/no semantic mapping inferred.

| Resource | Unchanged | Changed | Added | Removed | Ambiguous |
|---|---:|---:|---:|---:|---:|
| Patient |44|1|3|0|0|
| Observation |49|10|4|1|0|

Examples: Patient.id type_details changed, Patient.contact.role/additionalName/additionalAddress added; Observation.instantiates[x] removed; Observation.bodyStructure cardinality changed 0..1→0..*, reference targets/choice metadata changed. Separate exact snapshot comparison confirms new Observation.statusReason. These are structural metadata observations, not semantic migration rules.

**Limit:** This proves official validator execution and exact snapshot selection for four tiny synthetic cases, complementing existing R model metadata evidence (120 concrete types, 117 row resources and 3 special containers in that snapshot) but not converting those catalogue counts into validation coverage. No clinical, full terminology, national profile, certification, production or future final-R6 compatibility claim. Additional reference closure, profile and terminology gates require independent scoped evidence.
