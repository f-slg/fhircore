# Development: additional flat R4 specification terminology

The official R4 CodeSystem pages for [ObservationStatus](https://hl7.org/fhir/R4/codesystem-observation-status.html) and [DiagnosticReportStatus](https://hl7.org/fhir/R4/codesystem-diagnostic-report-status.html) contain nested hierarchy levels. These are deliberately not accepted: flattening them would discard meaningful source structure. This change instead reviews [BundleType](https://hl7.org/fhir/R4/codesystem-bundle-type.html) and [ContactPointSystem](https://hl7.org/fhir/R4/codesystem-contact-point-system.html), with [matching explicit package-context whole-system set](https://hl7.org/fhir/R4/valueset-bundle-type.html) and [set](https://hl7.org/fhir/R4/valueset-contact-point-system.html) projections.

No relaxation in the original flat complete case-sensitive contract. All selected artifacts must pass the same exact source hash and local extraction rules as before. No source artifact is bundled, redistributed or fetched by installed R code. The R4 [license](https://hl7.org/fhir/R4/license.html) describes CC0 for specification material with distinct trademark and third-party IP terms; this development adapter neither includes third-party vocabularies nor claims endorsement or permission to brand a product. No mapping inferred from identical strings across systems; no general hierarchy, expansion, terminology server or clinical validity.

Opt-in audit replays all four positive selections and independently verifies raw member SHA, separate projection SHA, exact code enumeration against the fixed package, explicit version binding, case sensitivity and refusal of unknown versions and overlapping strings. Ordinary tests remain synthetic and offline.

## Observed exact replay

Runtime commit: `206954429cd5816adf2682d7371acd16062730a8` (development 0.1.0.9000). [GitHub Actions run 52022584442](https://github.com/f-slg/fhircore/actions/runs/52022584442), job 160850130798 succeeded. Ordinary R source check `--as-cran --no-manual`: 0 errors, 0 warnings, 0 notes. Audit and check used a distinct network namespace with loopback only and no IPv4/IPv6 routes. Official archive prefetch occurred before isolation; no artifact upload. Below are independently verified original and projected member hashes. These are observed hashes, not a publisher authenticity attestation. Actual source artifact status is preserved.

```text
R4_ARCHIVE sha256=b090bf929e1f665cf2c91583720849695bc38d2892a7c5037c56cb00817fb091 bytes=4531911
ARTIFACT package/CodeSystem-administrative-gender.json status=active raw=sha256:928e86ab4bd68d6c4d2a306f97b6c28f0ac5e5d11e1c1d5e7a72b96fa5cc3b7f projection=sha256:115765b8f660e6b711d1a6f12441134b6488b68be44f726e7f04b8651e67f517
ARTIFACT package/CodeSystem-encounter-status.json status=draft raw=sha256:a002d81b5713b8224dea019af6a1486ea530fe599da6e51db398ae716e549c16 projection=sha256:5fb9970f0b0a892a5815237cacc1b6a6d6e403f75c929a90b52812d4fa3ab52a
ARTIFACT package/CodeSystem-bundle-type.json status=active raw=sha256:5629eae6000cca500475fa09be2988e637f76057a66571b5ba29d266ccc2fb85 projection=sha256:3f09cbe0fd3d73e9b56b167c572d63c75ea22d416c902451079c2221fbfc033c
ARTIFACT package/CodeSystem-contact-point-system.json status=active raw=sha256:17a2d8eb9de00f42e218cee0fd76abd15dcb952a3d4f1e8fdcdbb7d72d9ad2ce projection=sha256:4e9dd4fba9dcec55f34f2a56d499fa1c914f2899b5e95c5b71841a644a087a8e
ARTIFACT package/ValueSet-administrative-gender.json status=active raw=sha256:1248d53011e8cea03b13904a1a2996dab7cc07a59b4988518edbe58306957f6f projection=sha256:9e40220556fb5cede27d579b50c60a04b64957acaa13435b4b9fc57529a04fae
ARTIFACT package/ValueSet-encounter-status.json status=draft raw=sha256:3c71eae5903cd69a822966154c79000c2b6400dd614553af1942d3af00ecf527 projection=sha256:8f2e7b26e4843528d20aa3f312b71be408970cef40ee317df1b965d00cadc2d0
ARTIFACT package/ValueSet-bundle-type.json status=active raw=sha256:ebfb2a5e4070a2c75b2d61eae46d0f4f7cdb806774a1d73c706a1a25d494eff9 projection=sha256:b884204a33f5fce10a1d38fce084adec41c7ee7e8b001ffe3b9d4afd1fcfe371
ARTIFACT package/ValueSet-contact-point-system.json status=active raw=sha256:3b468131a52e6f884fb7d5bb9d595a03eb28a8ef3b0f7f323e19e1d8a4d95b56 projection=sha256:ea5c7a3800f2ec240b13e79184abf8ee5f396177e1f3b926e1e16127ba00b69b
SYSTEM http://hl7.org/fhir/administrative-gender status=active exact_codes=4 case_invalid_and_version_unknown=PASS
SYSTEM http://hl7.org/fhir/encounter-status status=draft exact_codes=9 case_invalid_and_version_unknown=PASS
SYSTEM http://hl7.org/fhir/bundle-type status=active exact_codes=9 case_invalid_and_version_unknown=PASS
SYSTEM http://hl7.org/fhir/contact-point-system status=active exact_codes=7 case_invalid_and_version_unknown=PASS
OFFICIAL_R4_SPEC_PASS systems=4 valuesets=4 exact_codes=29 raw_projections=8 ledger_rows=73 context=sha256:2c331fe63b69087fd4395f4a17bfae749c3c60b15c6a06383b2c8ac16f2c030e
```

All 29 exact identities are present and members of their explicit matching set; version, uppercase, absent-code, duplicate selection, absent-map and overlapping lexical code controls passed. The hierarchical candidates were explicitly refused, not forced into this flat contract. Output is a development-only candidate; no merge, release, production or clinical claim.
