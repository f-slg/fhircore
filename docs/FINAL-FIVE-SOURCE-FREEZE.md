# FINAL five exact stable R source tarballs staged — not submitted

**Supersedes the earlier pre-freeze** ([prior freeze](FIVE-SOURCE-FREEZE.md)), because the exact stable fhiretl and fhirstack corrective release contracts are now tested together with fhirviews 0.6.0. Observed [CI run 52006642444](https://github.com/f-slg/fhircore/actions/runs/52006642444), job 160799054151, exact program commit `5c2d9659b8dbe228b134ca7348b3252c552ebf36`, success. Documentation-only follow-up.

## Final source artifact

[Download final staged source packages](https://github.com/f-slg/fhircore/actions/runs/52006642444/artifacts/17935057207): GitHub Actions artifact 17935057207, 2,188,929 bytes, ZIP SHA256 `cca107dff4f2894a531320f595c576179fc12fa92e1af905263ec3571f6cd12f`. Expires **2027-01-09 21:03:22 UTC / 16:03:22 Ecuador time**. This is a short-lived artifact in a public repository (accessible to signed-in GitHub users), containing ONLY the five ordinary source tarballs and manifest.csv from already-public exact pins. No source release, tag, CRAN submission, acceptance, remote incoming checks or external communications. Download locally if exact frozen bytes are to be retained; re-building from pins may change archive timestamps and SHA values.

| Package | Version | Bytes | SHA256 |
|---|---:|---:|---|
| fhirviews | 0.6.0 | 2,040,560 | `1f70beba95470bdb3f9649100ebe5ab482f18effd631a884bc518f9de6d644d1` |
| fhircore | 0.1.0 | 38,902 | `a3f638b4817c7412055a6c7b4552639491fc1fa7fb77de21fe1d27bb2a6d5c5d` |
| fhirbuild | 0.2.0 | 54,448 | `e5b874b442ad0d084f02b663e1bfae479a87f464b50429561096f253068e4947` |
| fhiretl | 0.2.0 | 44,348 | `2d94a0b64a9d3b118edd5e4d0f788d45d4d80f2fe571ca29f5afd8632879677a` |
| fhirstack | 0.1.0 | 9,095 | `0e618046466934b84b3a5ca48be0f100e3ee14537e1808eb70fd46b79a39e83d` |

[Durable exact source commit/size/hash manifest](FINAL-FIVE-SOURCE-FREEZE.csv).

## Build, packaging integrity and actual final compatibility

Linux R 4.6.2. Exact pinned source checkouts and dependencies/model packages staged beforehand; all five source tarballs built with ordinary R CMD build (fhirviews three vignette HTML documents), installed in a fresh ordinary library, all without RemoteSha/GithubSHA1/RemoteType. Tar audit passed finite member/byte bounds, safe paths, no native executable magic, raw model/archive packages, secret/hidden Git paths or embedded QA harness. Exact already-public synthetic dengue fixture checked bounded primitive fields and IDs, generated R vignette metadata allowed only exact bounded R serialization. No external data or records. Two exact public model archives verified by SHA and extracted locally using pinned core helper outside ordinary build/smoke; archives deleted, model metadata not bundled into tarballs or artifact. Build/install/smoke ran within verified OS no-egress namespace, loopback only, no routes.

Final exact source pins:
- fhirviews `364106e780db7719f5d8e84be09b21ceddd60be9`
- fhircore `af19c2e66c9910ada47d05b273dc464cea5b518f`
- fhirbuild `5daf912fe55df48e7f20b7c8cda103540d83495c`
- fhiretl `c64693403fb1b0ef24b8477452f0848738b9a37e`
- fhirstack `ff680e2f21cb4a786686018bcb8afc6644953da2`

Explicit `stack_release_check(strict=TRUE,capabilities=TRUE,fhirviews_version="0.6.0")` returned TRUE with all four companion versions and API capabilities matched. Default published 0.5.1 gate remains unchanged and returns false when 0.6.0 is installed; it is intentionally not silently widened. Explicit `stack_release_demo(run=TRUE,directory_r4=...,fhirviews_version="0.6.0")` produced R4 model fingerprint `sha256:610c62e18e2a4b1fc332da171113c4a1556c9a64e3320711bc09bfb1e91a8245`, inventory 146 concrete (143 ordinary, 3 special, 2 abstract excluded), two synthetic Patient rows, SQLite first committed and repeat unchanged, no remote writes. Separate R5 ETL structural preview uses exact version vector with fhirviews 0.6.0, exact local R5 manifest `sha256:f5f9b92e2c9556f82891795bf0d18b870019a4e296ea8b3d456efd440f95b2e1`, two synthetic Patients and identical replay, old-version mismatch refused, no clinical validation attempted. Actual final smoke logs are successful; an independent earlier coexistence run [52006110891](https://github.com/f-slg/fhirstack/actions/runs/52006110891) used the same runtime pins (QA-only changes) and also passed.

**Scope:** This final artifact verifies ordinary source builds, contents, declared version/API compatibility and two tiny synthetic end-to-end tests. It is not a repeat of full all-platform CRAN checks or proof of clinical validation, terminology/profile completeness, security/institutional certification, trademark permission or public package acceptance. Prior exact source checks remain separate evidence. Do not send, release or submit any package without the user's later explicit instruction.
