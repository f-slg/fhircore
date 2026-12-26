# Official offline R4 validator: 20 clinically diverse public examples

**Observed run:** [52001753440](https://github.com/f-slg/fhircore/actions/runs/52001753440), job 160783401053, exact tested commit `d66bbd8c7122c5aedad764a213ea8d1ff9a202f5`. This report is documentation-only after CI. PASS signifies experiment completion, cache integrity and positive/negative control behavior, **not** passing every resource.

## Provenance and isolation

Exact first normalized public HL7 R4 example for each of 20 preselected resource types from [fhirviews strict HAPI union](https://github.com/f-slg/fhirviews/blob/351a4e70b89be012c5177ff15c9860fc2d7b8292/docs/STRICT-HAPI-UNION-OBSERVED-51998782973.md). That independent HAPI run documented exact construction/wire equality for ordinary types and accepted all these selected fixtures. Source commit `c67a755f20b5a90a57c071048d6730afb7a8d6b8`, corpus file `tests/testthat/ejemplos-r4.ndjson.gz`, Git blob `543c036394ff891183367b024ff5f7301a64623b`, SHA256 `3e95e0a5f84da0aa820be0cb79b21a8ffcfbea59b47aad5025c0e39e41817cc3`. Original upstream examples: [HL7 R4 examples](https://hl7.org/fhir/R4/downloads.html), normalized by fhirviews; not original unmodified upstream files. Exact normalized wire string bytes (no reconstructed serialization); no new example download or patient records. Per-case source filename, line index, wire and raw outcome hashes in [matrix](OFFICIAL-VALIDATOR-R4-CLINICAL-20.csv).

Identical pinned official Validator 7.0.11 API and JAR SHA256 `db028266d7aab261abd72b586aa24e9846600e67f5337439d04a1e2d312ba4ec` with exact five package graph as [closed synthetic Bundle](OFFICIAL-VALIDATOR-CLOSED-BUNDLE.md). No terminology server; both compile and Java runtime in verified loopback-only OS network namespace, no routes, official ManagedWebAccess prohibited. Source setup downloads only exact pins; no clinical data, external validation requests, or licensed third-party terminology acquisition. Engine exit 0; verified 14,976 unchanged immutable archived files and working non-index bytes. Derived index bookkeeping only.

## Observed outcomes (20 ordinary cases, 2 separately defined synthetic controls)

| Metric | Result |
|---|---:|
| Attempted / actual OperationOutcome | 20 / 20 |
| Zero fatal/error | 3 |
| At least one error | 17 |
| Fatal / error / warning / information | 0 / 88 / 62 / 11 |
| Cases with unresolved-reference diagnostic hint | 17 |
| Cases with terminology diagnostic hint | 12 |

Device, Organization and Practitioner had zero fatal/error (warnings retained). Error issue counts: 73 explicit unresolved reference; 12 explicit example URL not permitted; 2 example extensions unavailable; 1 terminology error (Immunization unknown code 'partial' in the loaded immunization-subpotent-reason CodeSystem). These categories account for all 88 errors, based on literal observed diagnostics, not normative causality. Warning/information hints may overlap. Synthetic positive Patient: 0 fatal/0 error/2 warning. Synthetic negative unknown Patient property: 0 fatal/1 error/2 warning. Controls passed. The earlier standalone Observation failure and closed-graph success are separate observations, not overwritten.

The complete raw OperationOutcome bytes for all 22 inputs are preserved in the exact run's stdout as `RAW_OUTCOME_BASE64 <case> <base64>`, with `OUTCOME_REPORT` covering all issues and SHA256. Decode locally from the pinned run log and verify its hash; retention follows GitHub log policy. No large artifact uploaded; source fixtures stay in their existing repository. Exact selected fixture bytes can be recreated from pinned corpus and CSV. 

**Interpretation:** HAPI accepted these 20 normalized fixtures, while the official offline engine raises more stringent standalone context errors. Neither equivalence nor global invalidity is established. Do not suppress unresolved references, substitute mock terminology, mutate sample identifiers, or describe warning-only results as clinical validity. A separately designed closed synthetic graph and formal profile validation would be different experiments. No claim for remaining 126 types, national profiles, clinical correctness, other FHIR releases, live interoperability or certification. Main/package/releases/CRAN unchanged.
