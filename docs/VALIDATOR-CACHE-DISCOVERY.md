# R4 official validator dependency discovery (blocked; 2026-12-26)

The exact Validator 7.0.11 source establishes
[THO 6.2.0 and extensions 5.4.1](https://github.com/hapifhir/org.hl7.fhir.core/blob/7.0.11/org.hl7.fhir.r5/src/main/java/org/hl7/fhir/r5/Constants.java)
and [mandatory XVER 0.1.0](https://github.com/hapifhir/org.hl7.fhir.core/blob/7.0.11/org.hl7.fhir.utilities/src/main/java/org/hl7/fhir/utilities/npm/CommonPackages.java).
Exact [version resolver source](https://github.com/hapifhir/org.hl7.fhir.core/blob/7.0.11/org.hl7.fhir.utilities/src/main/java/org/hl7/fhir/utilities/VersionUtilities.java)
maps the R6 release family to 6.0.0-snapshot1, but this has not been runtime-tested.

R4 discovery seeds were fixed to:
- hl7.fhir.r4.core#4.0.1 (existing byte SHA-256 checked)
- hl7.fhir.xver-extensions#0.1.0
- hl7.terminology.r4#6.2.0
- hl7.fhir.uv.extensions.r4#5.4.1

The discovery workflow permits 150 MiB total compressed data, at most 12
packages, bounded tar expansion and metadata only (no unpack or execute),
explicit version and official package namespace, no artifact upload.

Observed runs:
1. [51984424087](https://github.com/f-slg/fhircore/actions/runs/51984424087)
   failed R4 SHA check, with no redirect following, prior to parsing package.
2. [51984766904](https://github.com/f-slg/fhircore/actions/runs/51984766904)
   confirmed HTTP 302 to `packages-cdn.fhir.org`. The exact host was not on
   the predefined redirect allowlist, so the preflight correctly refused
   it before following. Official [package API documentation](https://packages2.fhir.org/packages/openapi)
   describes such storage redirects. This is not evidence of archive drift.
   No supplemental cache packages downloaded and no validator execution.
   Retry budget exhausted; no automatic retries or fallback.

Future work: establish the official CDN ownership via primary documentation;
obtain explicit bounded authorization before adding its exact hostname, while
retaining full byte SHA checks, final HTTP 200 and MIME/gzip checks. Only
after the exact recursive dependency closure is observed, save its archive
hashes as observations (not publisher attestations), verify independent
replays, and proceed with [the offline gate](OFFICIAL-VALIDATOR-OFFLINE-GATE.md).
No clinical conformance result is available for any release.
