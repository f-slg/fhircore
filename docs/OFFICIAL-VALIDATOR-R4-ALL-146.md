# Official offline R4 validator: full exact strict HAPI union diagnostic replay

**Observed:** [CI run 52002118686](https://github.com/f-slg/fhircore/actions/runs/52002118686), job 160784583228, exact program commit `4bfef52f44affaa81b0078ab5b347da10c907df6`. Successful CI indicates complete diagnostic inventory and control/cache/security gates, not acceptance of all resources.

## Exact source and boundaries

Reinstalled fhirviews exact QA commit `c67a755f20b5a90a57c071048d6730afb7a8d6b8`. Verified Git source commit and blobs for its coverage generator, strict HAPI selection, fixture gzip and expected coverage matrix. Extracted only the exact original pre-HTTP selector and strict wire round-trip gate (not a rewritten mapping or new fixture); ran under verified OS network isolation. Selected one payload per concrete R4 type (146 distinct). Prior [HAPI union run](https://github.com/f-slg/fhirviews/blob/351a4e70b89be012c5177ff15c9860fc2d7b8292/docs/STRICT-HAPI-UNION-OBSERVED-51998782973.md) accepted 145/146; Parameters operation wrapper was rejected at the operation level. Prior 20-case independent replay was preserved. All 20 overlapping case wire SHA256, complete outcome SHA256, and severity counts matched exactly in this new 146-case replay.

Official pinned Validator 7.0.11 JAR SHA256 `db028266d7aab261abd72b586aa24e9846600e67f5337439d04a1e2d312ba4ec`, same five-package lock and exact R4 version context as prior independent runs. Verified separate loopback-only namespaces, no IPv4/IPv6 routes or external terminology service, official ManagedWebAccess prohibited. Engine exit 0, positive and negative Patient controls passed. Master archive files 14,976 unchanged; working non-index bytes unchanged, only documented derived index bookkeeping. No real medical records, remote validation, resource write, clinical execution or licensed third-party terminology acquisition.

## Observed outcomes

| Origin | Cases | Zero fatal/error |
|---|---:|---:|
| Normalized upstream public HL7 | 120 | 34 |
| Synthetic domain | 8 | 7 |
| New synthetic alternatives | 14 | 14 |
| Synthetic Binary and Bundle | 2 | 2 |
| Synthetic TestScript alternative | 1 | 1 |
| Parameters wrapper | 1 | 1 |
| **Total** | **146** | **59** |

All 146 actual OperationOutcomes; 87 cases had one or more errors. Total 0 fatal, 485 error, 526 warning, 65 information. Literal error diagnostic groups: 305 unresolved references; 113 terminology hints; 54 expressly disallowed example URLs; 10 unresolved extensions; 3 other (Measure). These are text-based mutually exclusive error classification categories using documented precedence, not normative causality. 85 cases had unresolved-reference hints and 70 terminology hints across severities (can overlap). Full [per-type matrix](OFFICIAL-VALIDATOR-R4-ALL-146.csv) includes both fixture and raw outcome SHA256s and severity/code category counts. Two additional synthetic controls confirmed known Patient 0 error/fatal + 2 warnings and unknown property Patient 1 error, 0 fatal + 2 warnings.

Binary 0 error/fatal and 1 information; transaction Bundle payload 0 error/fatal and 1 warning; **no transaction executed**. Exact no-id Parameters operation-wrapper payload 0 fatal/error/warning and 2 information when validated as a generic resource: this does not reproduce execution semantics of HAPI's $validate operation, so HAPI's operation error remains unresolved and is not replaced by this result. No code was evaluated as a clinical process.

All 148 exact raw OperationOutcome JSON files, complete parsed diagnostic reports, matrix and summary preserved in [CI artifact](https://github.com/f-slg/fhircore/actions/runs/52002118686/artifacts/17932708560) (223,192 compressed bytes; artifact SHA256 `1be5b7e009b6912815a1a47bcacd614001986e156a6aceff2859c364871a03d4`; scheduled expiry 2027-01-25 20:12:05 UTC). No source payload uploaded by the artifact; source is reproducible from pinned public repository and manifest. This branch retains durable per-type matrix after artifact expiration. The exact original 20-case diagnostics remain in their own CI logs.

**Interpretation:** This is comprehensive *one-payload-per-concrete-R4-type diagnostic coverage*, not full validation of all field combinations or claims of clinical fitness. Differences reflect independently implemented engines, standalone resource contexts, missing reference graph, local terminology availability and example policy; preserve actual errors/warnings, do not downgrade or suppress. No clinical validity, national profile, R4 production, cross-version or certification claim. Main/package/release/CRAN unmodified.
