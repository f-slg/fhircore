# Gravity SDOH Clinical Care 3.0.0 — public invariant and base differential PASS

[CI 52031314200](https://github.com/f-slg/fhircore/actions/runs/52031314200), job160878221501, exact QA-only `c6073b3ee34951a0d86530302e8dde052da7acaf`. Actual official R4 ValidationEngine plus official FHIRPath evaluating one exact published Gravity invariant. **Not full Gravity profile validation.** No package runtime, main, release or CRAN changes.

Prior [partial red observation](./GRAVITY-PUBLIC-INVARIANT-OBSERVED-52031109854.md) preserved: first compile failed, second actual FHIRPath true/false passed but both base results error on missing CodeSystem URL definitions. Final authorized bounded run stages only the two exact public guide-owned category CodeSystem resources, not whole IG packages. No licensed vocabulary, VSAC or external terminology service; no acceptance of UMLS license or other terms.

## Exact published source and observed fingerprints

[Gravity SDOH Clinical Care STU3 v3.0.0](https://hl7.org/fhir/us/sdoh-clinicalcare/3.0.0/en/) based on FHIR4.0.1; [ObservationAssessment profile](https://hl7.org/fhir/us/sdoh-clinicalcare/3.0.0/en/StructureDefinition-SDOHCC-ObservationAssessment.html), exact direct published JSON hash `2a5ec15dcfbffa127260a62ab5dd3e046bd70caa12ce7e1c5007cbb193879e74` (observed first run and pinned retry/final), source and version/canonical/severity matched both differential and snapshot. Rule `SDOH-Obs-4` requires US Core sdoh category; exact expression used verbatim by the actual FHIRPath engine. Not loaded as full profile; its US Core simple observation 7.0.0 base and IG dependencies intentionally not staged.

| Public category resource | Version | Publisher | Own code count | Exact observed SHA256 |
|---|---|---|---:|---|
| [US Core Category JSON](https://hl7.org/fhir/us/core/STU7/CodeSystem-us-core-category.json) |7.0.0|HL7 International / Cross-Group Projects|6|`4ced1d32cfda0e995ce6bab17bcbc8e9b125deea421bae14aa8bca5a80c38e9a`|
| [Gravity Temporary Codes JSON](https://hl7.org/fhir/us/sdoh-clinicalcare/3.0.0/en/CodeSystem-SDOHCC-CodeSystemTemporaryCodes.json) |3.0.0|HL7 International / Patient Care|58|`83f1ae33196865e6160860afd1405e805660e2bee2756a0802304f00345ffde2`|

Official versioned published HTTPS endpoints allowlisted, exact CodeSystem canonical, complete content/version, and fixture code presence verified; computed SHA256 independently rechecked in isolated Java before registration into exact base context. Both resources resolved again by exact version; these observations are hashes of published bytes, not publisher signatures. No other terminology resources loaded outside the official base packages. The exact same official Validator7.0.11 jar and base R4 core/xver SHA pins as prior run verified; context loaded exactly R4 core4.0.1 + xver0.1.0, no terminology server. Distinct non-egress namespace with lo only, zero routes; unchanged all 4752 original cache files except permitted derived indices, no extra package cache directories.

## Actual differential

Same two fixture wires/hashes as prior partial run. Fictional Observation status cancelled, dataAbsentReason not-performed, no actual subject or social risk assertion, no real patient. Public Gravity category `sdoh-category-unspecified` retained; only US Core `sdoh` category removed in negative control. Base validator is independent of separate exact published rule evaluation.

| Case | Base errors/fatal | Base warnings | Separate actual FHIRPath SDOH-Obs-4 |
|---|---:|---:|---|
| ContainsSdohCategory |0/0|4|true |
| MissingSdohCategory |0/0|4|false |

Four base warnings in each case remain (narrative, subject, performer, effective[x] best practices). No warning/severity filtering. Failure of the rule is a Gravity invariant-specific difference that base R4 accepts. This is not an emitted full Gravity profile OperationOutcome. Case fixture and outcome SHA hashes recorded in CI.

## Full-closure blocker remains

The [published STU3 ImplementationGuide dependency list](https://hl7.org/fhir/us/sdoh-clinicalcare/3.0.0/en/ImplementationGuide-hl7.fhir.us.sdoh-clinicalcare.html) includes `us.nlm.vsac#0.24.0` and transitive VSAC versions, US Core and further IG dependencies. [NLM licensing](https://www.nlm.nih.gov/vsac/support/authorguidelines/code-systems.html) requires UMLS license for VSAC code systems, and [FHIR Foundation package](https://www.fhir.org/packages/us.nlm.vsac/) is prebuilt VSAC contents. Their lawful exact versions must be supplied in an authorized environment before testing full closure; no workaround or synthetic value sets pretending to be real. This public-only invariant case proves neither full Gravity clinical profile constraints nor terminology set membership beyond local category definitions, actual risk screening/assessment, workflow/referral, country applicability, clinical validation or operational readiness. No additional tests or contacts.
