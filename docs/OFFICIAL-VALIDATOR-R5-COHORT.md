# Official offline R5 validator: coherent synthetic cohort

Observed exact replay [52024633832](https://github.com/f-slg/fhircore/actions/runs/52024633832), job 160856669450, runtime QA commit `1ee45fb4e8595e98ce38231e98e9aa0cbc4debe2`. Exact observed registry cache dependency closure [52024437770](https://github.com/f-slg/fhircore/actions/runs/52024437770), lock [validator-r5-observed-cache.json](validator-r5-observed-cache.json): 6 packages, 33,686,211 compressed bytes, 18,784 original files unchanged. Official Validator 7.0.11 JAR 207,395,201 bytes, SHA256 `db028266d7aab261abd72b586aa24e9846600e67f5337439d04a1e2d312ba4ec`. Exact R5 core archive SHA256 `74b27cd1bfce9e80eaceac431edf230b0945a443564fbf5512f82e5fa50a80d4` previously observed independently. The engine verified FHIR version **5.0.0** and exact 5 loaded packages (R5 core, xver extensions, R5 THO 6.2.0, R5 extensions 5.4.1, R5 THO 7.5.0). R4 core in the byte-locked cache is a dependency of xver, not an engine fallback or loaded core. Compiler and runtime used separately verified network isolation with only loopback and no routes, explicit no terminology server. Working non-index bytes unchanged, master files immutable. No automatic package resolver or external clinical vocabulary download.

## Graph and outcome

Eight fictional resources across five types, standalone and unchanged embedded in closed collection of same graph with REST-style fullUrl. No live data, no real patient IDs, no transaction executed. Synthetic labels are not clinical codes. R5-specific Encounter.class is an array of CodeableConcept; no assumption R4 resource wire is valid in R5.

| Case | Error | Warning | Info | Reference errors | Terminology errors |
|---|---:|---:|---:|---:|---:|
| PatientOne | 0 | 1 | 0 | 0 | 0 |
| PatientTwo | 0 | 1 | 0 | 0 | 0 |
| PatientThree | 0 | 1 | 0 | 0 | 0 |
| Encounter | 1 | 1 | 0 | 1 | 0 |
| Observation | 2 | 3 | 0 | 2 | 0 |
| DiagnosticReport | 3 | 1 | 0 | 3 | 0 |
| ImmunizationCompleted | 1 | 1 | 0 | 1 | 0 |
| ImmunizationNotDone | 1 | 1 | 0 | 1 | 0 |
| ClosedBundle | 0 | 10 | 0 | 0 | 0 |
| ControlMissingCode | 1 | 10 | 1 | 0 | 0 |
| ControlDangling | 1 | 10 | 1 | 1 | 0 |
| ControlUppercaseStatus | 2 | 10 | 1 | 0 | 2 |

All zero fatal. The eight standalone local references failed without their target context. Closed Bundle had **0 errors and 10 warnings**, eight narrative best-practice warnings and two Observation best-practice warnings (performer/effective time absent). All three deliberate negative controls trigger errors: removed required Observation.code; reference to absent fictional Patient; uppercase status not in the local required R5 ValueSet. The latter gives two validation diagnostics rather than two distinct conceptual errors. No severity suppressed or downgraded. Exact input and raw outcome hashes in [CSV](OFFICIAL-VALIDATOR-R5-COHORT.csv), complete issues and raw base64 OperationOutcome bytes in CI log. 

Reference and terminology labels are diagnostic classification hints, not separate validation engines. No broader code-system semantics, licensed vocabulary, national profile, clinical fitness, all-158 conformance, production readiness or HL7 endorsement is claimed. This independent synthetic graph is not a package-generated wire acceptance result. No merge/release/CRAN, no source changes to runtime packages, no artifact upload.
