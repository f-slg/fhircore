# Gravity SDOH Clinical Care STU3 public-only invariant — partial observed result

**Actual published invariant executed; full comparative gate RED**, [run 52031109854](https://github.com/f-slg/fhircore/actions/runs/52031109854), job160877551716, exact QA source `73c2a763398bb6a007ea08bdfc20b62688d3675b`. No FHIR package runtime/main/release/CRAN changes.

## Licensing boundary: full dependency closure not staged

[Published Gravity SDOH Clinical Care v3.0.0](https://hl7.org/fhir/us/sdoh-clinicalcare/3.0.0/en/) is STU3 R4, not blanket clinical/national interoperability certification. [Official ImplementationGuide dependencies](https://hl7.org/fhir/us/sdoh-clinicalcare/3.0.0/en/ImplementationGuide-hl7.fhir.us.sdoh-clinicalcare.html) include VSAC 0.24.0 and other transitive versions (0.19.0/0.18.0/0.11.0), US Core 7.0/6.1/3.1 and other dependencies. [NLM VSAC code systems](https://www.nlm.nih.gov/vsac/support/authorguidelines/code-systems.html) require UMLS licensing; [FHIR Foundation package](https://www.fhir.org/packages/us.nlm.vsac/) is pre-built VSAC contents. Full closure would require licensed terminology access and permitted use/redistribution. No VSAC or licensed terminology archive staged, no account/license accepted, no public CI workaround. Full Gravity profile validation **NOT performed**. To close, an authorized local environment with exact lawful versioned dependency and vocabulary artifacts is needed, explicitly pinned prior to offline evaluator runs.

## Exact public artifact and engine

Raw single [published public ObservationAssessment StructureDefinition](https://hl7.org/fhir/us/sdoh-clinicalcare/3.0.0/en/StructureDefinition-SDOHCC-ObservationAssessment.json), version 3.0.0 / FHIR4.0.1, canonical `http://hl7.org/fhir/us/sdoh-clinicalcare/StructureDefinition/SDOHCC-ObservationAssessment`, observed SHA256 `2a5ec15dcfbffa127260a62ab5dd3e046bd70caa12ce7e1c5007cbb193879e74`; verified identical bytes on second run. Exact source severity/error key SDOH-Obs-4, confirmed in both snapshot/differential. This is the profile definition only (not full IG package; not loaded as a profile context). Published baseDefinition US Core simple observation 7.0.0.
[Official base Validator7.0.11 jar](https://github.com/hapifhir/org.hl7.fhir.core/releases/tag/7.0.11) SHA256 db028266d7aab261abd72b586aa24e9846600e67f5337439d04a1e2d312ba4ec, exact official R4 core4.0.1 and mandatory xver0.1.0 previously observed archive hashes verified. Actual engine version R4.0.1, exact context loaded only core+xver; no terminology server, OS distinct loopback-only namespace, no routes. First [52031004155](https://github.com/f-slg/fhircore/actions/runs/52031004155) verified artifacts but stopped before validation due to Java import Base moved to native model package. First narrow retry fixed import and pinned exact profile bytes, no resource changes.

## Actual comparison

One intentionally fictional absent-result Observation, no subject or PHI and no inferred social risk. Two payloads differ only presence of US Core `sdoh` category; retained category `sdoh-category-unspecified` from [official Gravity public temporary CodeSystem](https://hl7.org/fhir/us/sdoh-clinicalcare/3.0.0/en/ValueSet-SDOHCC-ValueSetSDOHCategory.html). The literal unmodified published FHIRPath rule (source given above):

```
category.where(coding.where(system = 'http://hl7.org/fhir/us/core/CodeSystem/us-core-category' and code='sdoh').exists()).exists()
```

| Case | Official FHIRPath actual result | Base error | Base warnings |
|---|---|---:|---:|
| ContainsSdohCategory | true |2|6|
| MissingSdohCategory | false |1|5|

Both boolean singleton evaluations came from the actual official FHIRPath engine. **Neither base case passed**: errors are exclusively missing definitions for the two explicitly named public CodeSystem URLs, no other base structural errors. Warnings are missing local CodeSystem definition(s), unavailable validation, plus narrative/subject/performer/effective best-practice warnings. The comparative base gate correctly failed. No hidden severity suppression, fabricated terminology or fake profile claim. Exact raw case and operation-outcome hashes in CI log. A separate authorized public-only run could load these two exact published CodeSystem definitions with recorded hashes, keep same payloads and expression, and rerun base vs invariant; still not full IG validation because VSAC/other dependencies not loaded.

This is one observed public Gravity rule differential, not whole-resource/profile conformance, eligibility screening/diagnosis, national IG compliance or clinical validation. No actual patient or community record created; no new package.
