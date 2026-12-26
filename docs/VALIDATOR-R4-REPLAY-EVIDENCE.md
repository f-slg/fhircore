# Official Validator CLI 7.0.11 R4 replay — evidence (2026-12-26)

The final authorized discovery [run 51985678656](https://github.com/f-slg/fhircore/actions/runs/51985678656)
passed after allowing the exact verified HTTPS CDN redirect `packages-cdn.fhir.org`
from the official registry. Five-package manifest:
[validator-r4-observed-cache.json](validator-r4-observed-cache.json).
These are observed registry byte hashes, **not** publisher attestations. Exact
R4 4.0.1 archive hash matches the previous six-model audit. Extension package
5.4.1 declares THO R4 7.5.0 in addition to the tool's default 6.2.0.
Total 16,120,049 compressed bytes; all five archive fingerprints independently
reverified in both replay runs.

Official jar SHA verified:
`db028266d7aab261abd72b586aa24e9846600e67f5337439d04a1e2d312ba4ec`,
207,395,201 bytes. Java Temurin 25.0.5.1. Five packages, 14,976
regular files verified; safe extraction into temporary cache. No artifact
upload, no PHI and no user-system changes.

## Runtime outcome

- [First replay #51986111379](https://github.com/f-slg/fhircore/actions/runs/51986111379)
  stopped before Java validation when sysfs mount namespace exposed wrong
  namespace interface view.
- [Final replay #51986349377](https://github.com/f-slg/fhircore/actions/runs/51986349377)
  exact commit `4ba67d4fcd9d75687e2413d740513a92387146bc`, verifies distinct
  kernel network namespace through inode, only loopback through netlink, no
  IPv4/IPv6 routes. Java was run unprivileged with temporary HOME and no
  inherited credentials or external network access. The CLI itself reported:
  exact R4 from hl7.fhir.r4.core#4.0.1, THO R4 6.2.0 / 7.5.0, extensions
  5.4.1, 12,605 loaded resources, no terminology server.
- The CLI then attempted unversioned `hl7.terminology#null` resolution from
  package servers. The namespace prevented all requests from succeeding.
  Error: unable to load validationEngine; unable to resolve package id
  hl7.terminology#null. Exit 1. No OperationOutcome generated.
  Post-run integrity check additionally detected that the engine rewrote
  `hl7.fhir.r4.core#4.0.1/package/.index.json`. This is an index mutation
  in the disposable cache; original downloaded archive was already verified,
  no resource definition mutation was established.

| Case | Outcome |
|---|---|
| Patient synthetic (fhirbuild structural fixture) | initialization blocked, not validated |
| Observation synthetic (fhirbuild structural fixture) | not attempted |
| Parameters synthetic operation container | not attempted |
| Observation missing component.code | not attempted |
| Patient unknown field | not attempted |

No clinical or terminology conformance claim. No success/failure count of
resources is warranted. All other releases retain their previous pending status.

A future independent validation experiment must pin explicit generic
`hl7.terminology` and other dynamically loaded packages using the exact CLI
source and verified official release metadata; prevent arbitrary version
resolution. If index regeneration is required, use a disposable derived-cache
layer separate from immutable verified archive bytes, document exactly which
index metadata changed, and verify that all definition bytes remain exact.
R4 Parameters needs a proper operation context when checking operation-specific
profiles. Do not treat initialization failure as a resource rejection.
No further retries under the current bounded authorization.
