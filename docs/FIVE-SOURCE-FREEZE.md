# Five exact ordinary source packages staged — no CRAN submission

Observed [CI run 52004707913](https://github.com/f-slg/fhircore/actions/runs/52004707913), job 160792863318, exact tested QA commit `dc6c7b5b79e8fedf684659aaea49018d594caac3`. This report is documentation-only after CI. No main, package source, release, tag or CRAN submission changed.

## Frozen source artifact

[R CMD build source tarball set](https://github.com/f-slg/fhircore/actions/runs/52004707913/artifacts/17934108133) (GitHub Actions artifact ID 17934108133, 2,188,164 bytes, ZIP SHA256 `d4487ab8c8380fe6c25444d53a4abaf6685376228b2345222bf41669a53a4699`, expires 2026-12-29 20:33:45 UTC). This is a temporary artifact **in a public repository, accessible to signed-in GitHub users**, not a private delivery or publication release. Contains exactly five public pinned source tarballs, manifest.csv and smoke-results.txt; no private documents or credentials. Download and retain locally before expiry if exact bytes are wanted. Source SHA pins and hash manifest retained in this branch; future rebuilding can produce different archive bytes because of build timestamps.

| Package | Version | Bytes | SHA256 |
|---|---:|---:|---|
| fhirviews | 0.6.0 | 2,040,568 | `e616d34a63d8a87d05285bc811e544f1fd82b94a577e2fba9d4bb0cd7e3df4ce` |
| fhircore | 0.1.0 | 38,898 | `b79e728c4ca5b9551e9c9a9e4ba2b65ff6cd9ad775abc922911046f9da8ad4c0` |
| fhirbuild | 0.2.0 | 54,444 | `f613c98af5e134f3a3de95049a1212246fcc417c144a5c4193b9e3170a43226c` |
| fhiretl | 0.2.0 | 44,070 | `db0125a75c228a40a943dbbb3baf48786b80c7513c300a546f345987d42580e9` |
| fhirstack | 0.1.0 | 8,544 | `93ae27bfc673276fa72e2156ecc15a15bc614b272a73ea02f6ac0560745c0969` |

[Exact source commits and tar member manifest](FIVE-SOURCE-FREEZE.csv).

Linux R 4.6.2 actual runner. Dependencies and public Git checkouts staged before isolation; all five R CMD build and R CMD INSTALL operations and smoke under verified no-egress OS namespace, loopback only, no routes. fhirviews built all three vignette HTML files. Fresh ordinary install library, no Github RemoteSha/RemoteType in any installed DESCRIPTION. Tar audit checked explicit bounds, safe paths, regular files, no credential/hidden Git paths, no native executable magic or raw model archives; fhirviews already-public simulated dengue NDJSON gzip verified bounded resource IDs and fields, generated R vignette.rds metadata allowed only exact path and bounded serialized header. Existing source and JS metadata retained. This is a scoped packaging audit, not a universal privacy forensic assessment or license certification. The first run [52004481554](https://github.com/f-slg/fhircore/actions/runs/52004481554) stopped on ordinary R-generated vignette.rds gzip; one bounded retry permitted that exact serialized metadata path, with no package source changes.

## Ordinary installation pass, direct API smoke pass, strict family gate remains blocked

All five built and installed in exact target order. Direct synthetic smoke used fhircore identity, fhirbuild Patient mapping and graph writing, fhirviews ordinary resource read, fhirstack installed patient-id view and fhiretl in-memory SQLite first committed (2 rows) then unchanged repeat. No live data, no external service writes. However **unchanged fhirstack strict release compatibility gate rejects fhirviews 0.6.0**, because manifest intentionally pins published 0.5.1. The other three companion version metadata match. No gate changed, metadata fabricated, or full release compatibility attested. Exact releases need a separate controlled release-gate decision and validation after CRAN acceptance of fhirviews 0.6.0.

This run did not perform a complete R CMD check on the all-five source set, remote incoming checks, CRAN submission, CRAN publication, trademark permission, source package name reservation or platform matrix. Earlier preflights remain separate exact-pin evidence. A source tarball is prepared, not accepted or clinically certified. 
