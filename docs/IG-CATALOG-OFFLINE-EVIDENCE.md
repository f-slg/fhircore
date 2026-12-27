# Experimental accelerator implementation-guide catalog (offline)

Observed [CI 52030387508](https://github.com/f-slg/fhircore/actions/runs/52030387508), exact runtime `2dfa0c0e9d15e1a745ac4dcf4dcf3bc8d4bfa819` from `206954429cd5816adf2682d7371acd16062730a8`, job 160875164120. Linux no IPv4/IPv6 routes during installed API tests and R CMD check: 60 expectations, 0 fail/warn/skip; full check --no-manual Status OK.

The following are independent references to public HL7 guide metadata observed 26 December 2026, **not** normative certification, accelerator membership, complete accelerator inventory, or implementations. Eight published rows by default, one historical ballot row only by explicit opt-in. None asserts normative standard status.

| Accelerator | Exact package | Base | Status | Public source |
|---|---|---|---|---|
| Helios | hl7.fhir.us.ph-query#1.0.0 | 4.0.1 | Informative | [Informative 1](https://hl7.org/fhir/us/ph-query/INFORMATIVE1/en/) |
| Helios | hl7.fhir.us.ph-bulk-data#2.0.0 | 4.0.1 | Informative | [Informative 2](https://hl7.org/fhir/us/ph-bulk-data/INFORMATIVE2/en/) |
| Vulcan | hl7.fhir.uv.vulcan-rwd#1.0.0 | 4.0.1 | STU1 | [Downloads](https://hl7.org/fhir/uv/vulcan-rwd/downloads.html) |
| Vulcan | hl7.fhir.uv.omop#2.0.0 | 5.0.0 | STU1 | [Publication](https://hl7.org/fhir/uv/omop/2.0.0/) / [QA](https://hl7.org/fhir/uv/omop/qa.html) |
| Vulcan | hl7.fhir.uv.omop#2.0.0-ballot | 5.0.0 | STU1 ballot, historical prerelease | [Ballot](https://hl7.org/fhir/uv/omop/2.0.0-202609-ballot/en/UseCases.html) |
| CARIN | hl7.fhir.us.carin-bb#2.2.0 | 4.0.1 | STU2 | [Downloads](https://hl7.org/fhir/us/carin-bb/STU2.2/en/downloads.html) |
| CodeX | hl7.fhir.us.mcode#4.0.0 | 4.0.1 | STU4 | [STU4](https://hl7.org/fhir/us/mcode/STU4/index.html) |
| Gravity | hl7.fhir.us.sdoh-clinicalcare#3.0.0 | 4.0.1 | STU3 | [Publication](https://hl7.org/fhir/us/sdoh-clinicalcare/3.0.0/en/index.html) |
| Da Vinci | hl7.fhir.us.davinci-pas#2.2.1 | 4.0.1 | STU2 | [Publication](https://hl7.org/fhir/us/davinci-pas/2.2.1/en/) |

[Caliper](https://hl7news.hl7.org/2026/05/24/hl7launches-caliper-a-new-fhir-accelerator-to-advance-medical-device-interoperability/) and [FAST](https://blog.hl7.org/building-a-healthy-digital-future-with-hl7-fast-fhir-at-scale) are descriptive roadmap entries only, no guide identity selected. Existing FAST guides are not denied; no arbitrary guide selection claimed.

## APIs

- `core_ig_catalog(include_ballot=FALSE)`: returns a fresh data frame, exact package ID/version/FHIR base, base canonical and ImplementationGuide canonical, guide status and publication status, official reference; runtime_conformance false.
- `core_ig_roadmap()`: separate descriptive programs.
- `core_ig_verify_manifests(manifests, manifest_sha256, package_sha256, include_ballot=FALSE)`: 1–32 raw literal package.json byte vectors, max 64 KiB per manifest, exact approved raw manifest hashes, caller-supplied archive digest claims; exact name/version/canonical and one fhirVersions value. Additional manifest fields, including dependencies, are not interpreted. Duplicate guide identities and duplicate JSON object keys, oversized/deep/malformed inputs, stale hashes, unlisted guide/version, base mismatches, path/URL as input and unapproved ballot rejected. No partial output. Redacted errors. No arbitrary package download, expansion, archive extraction, path handling, profile validation, network or terminology operation. The tests used synthetic metadata manifests for all nine catalog identities, **not** downloaded publisher package manifests or archive bytes.

SHA verification is content integrity against a caller-approved pin, **not** publisher authenticity. Package archive SHA is only a caller assertion (`package_bytes_verified=FALSE`); no archive supplied and no license or trademark grant implied. US realm policy, profile/version dependencies, licensed terminologies, cross-version transforms and actual conformance must be handled separately. No default runtime changes, main merge, release or CRAN submission.
