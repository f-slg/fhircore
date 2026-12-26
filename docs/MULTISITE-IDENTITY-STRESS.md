# Ten simulated institutions — identity ledger stress (2026-12-26)

Exact tested candidate `05c2a73b8d82678a2fbaabf9ca66baee63d4e351`, test
commit `338f10d567ac759ef1d5a3575c160fa2ba7743e5`.
[One standard CI job #51987587355](https://github.com/f-slg/fhircore/actions/runs/51987587355)
passed. After dependency installation the three fresh R processes executed
unprivileged within a distinct network namespace, only loopback and no
IPv4/v6 routes. No official model archive downloads for this test.

All rows are generated synthetic Patient structures (not real patients).
Ten simulated institutions share the same local ID sets and deliberately
share fictional business identifier text; two FHIR release namespaces
(R4/R5) per institution/local ID. Each namespace has five revisions:
one duplicated known version, two other distinct known revisions and one
unknown version. The independent oracle is the generation rule, not
another invocation of the grouping implementation.

| Rows | Distinct logical keys | Distinct known version keys | Unknown version rows | Repeated known version rows | Ambiguous history rows | API time s | Fresh process time s | Peak RSS KiB |
|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 1,000 | 200 | 600 | 200 | 400 | 1,000 | 0.033 | 0.24 | 77,380 |
| 10,000 | 2,000 | 6,000 | 2,000 | 4,000 | 10,000 | 0.228 | 0.48 | 94,952 |
| 100,000 | 20,000 | 60,000 | 20,000 | 40,000 | 100,000 | 2.429 | 4.12 | 325,860 |

Exact row count, order, logical keys, version keys and flags matched
the oracle. Cross-source/cross-release flags on all rows; no implicit merge
or patient equivalence claim; shared fictional identifier values absent in
ledger. The 1,000-row size also passed fixed-seed permutation invariance,
malformed source scope, unsupported/legacy version, malformed IDs/history,
invalid/unknown scoped references, distinct historical reference scopes,
missing container context, decimal lexical wire SHA difference and
synthetic model-manifest/cache mutation/unknown-resource controls.

One run per size, not a statistical performance benchmark. API time excludes
input generation; process elapsed includes R startup/generation/checks.
Peak RSS includes resource inputs and output dataframe; resource bodies are
synthetic and intentionally small. No production throughput, clinical patient
matching, record equivalence, privacy compliance or distributed execution claim.
No PHI or large artifacts.
