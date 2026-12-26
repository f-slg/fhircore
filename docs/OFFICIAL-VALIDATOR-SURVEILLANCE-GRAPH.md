# Official offline R4 validator: coherent synthetic surveillance and immunization cohort

Observed [CI run 52003213281](https://github.com/f-slg/fhircore/actions/runs/52003213281), job 160788106273, exact tested commit `afc0e4bfc708881738e5a33929f17806f648e116`. All controls passed. This report is documentation-only after CI.

## Reproducible source

Reused exact synthetic fixture-generation block in [prior fhiretl HAPI cohort test](https://github.com/f-slg/fhiretl/blob/174c41f8fc84d1d39f9936d41e4bf85c83853313/tests/integration/hapi-surveillance.R), original HAPI run [51974335800](https://github.com/f-slg/fhiretl/actions/runs/51974335800). Pinned fhiretl source `174c41f8fc84d1d39f9936d41e4bf85c83853313`, fixture generator blob `923c131bd11a0eadb3d31e8fcb85ecd97bdef142`; exact extracted block SHA256 `a75ee81c08251be2031006d2345da4ea91eff57569db5f875d1aeb7643dacb0a`. Installed original fhirbuild `0b63846e376386d972b1b949d51a46e2ad242637` and fhirviews `672ada20e29a878cd34ea05a5efcc4d6674c1f09`. Fixed the otherwise random fictional marker for repeatability; no other field or mapping change. Re-generated NDJSON SHA256 `66336e050b945eb366fc3ada5d85b349d1a6afffca1e664bef8f2164cf47ba2c`.

Eight resource objects across five distinct types: three Patient, Encounter, Observation, DiagnosticReport, two Immunization (completed/not-done). Eight local references; no additional fabricated performer/organization/location or clinical codes. Prior synthetic eligibility denominator is not open-world disease incidence or treatment advice. Each generated standalone wire string was embedded unchanged inside a closed collection Bundle, with exact type/id RESTful fullUrl under the same synthetic base (see [R4 Bundle reference rules](https://hl7.org/fhir/R4/bundle.html#references)). No transaction executed. Negative controls change exactly one target field: missing Observation.code or nonexistent Observation.subject.

## Independent comparison

| Case | Errors | Warnings | Information | Unresolved refs |
|---|---:|---:|---:|---:|
| Three stand-alone Patients (sum) | 0 | 6 | 0 | 0 |
| Encounter | 1 | 1 | 0 | 1 |
| Observation | 2 | 2 | 0 | 2 |
| DiagnosticReport | 3 | 1 | 0 | 3 |
| Immunization completed | 1 | 1 | 0 | 1 |
| Immunization not-done | 1 | 1 | 0 | 1 |
| **Standalone total** | **8** | **12** | **0** | **8** |
| **Closed collection, same resources** | **0** | **12** | **0** | **0** |
| Closed, missing Observation.code | 1 | 12 | 1 | 0 |
| Closed, dangling patient reference | 1 | 12 | 1 | 1 |

All cases zero fatal. Eight standalone errors explicit unresolved local references, resolved by supplying actual existing resources in same closed collection, not by suppressing/downgrading errors. Closed positive warnings: eight narrative best-practice warnings, three undefined synthetic identifier-system URL warnings, one Observation performer best-practice warning. Negative missing code exact diagnostic minimum required 1 but found 0; negative dangling subject exact unresolved reference Patient/nonexistent-synthetic. No warnings removed.

Same official pinned Validator 7.0.11 exact JAR and five package graph, master archive files 14,976 unchanged and working non-index bytes unchanged. No terminology server and OS no-egress namespace separately verified in generator, compiler and Java runtime. Engine exit 0, no package resolution or live data. [Per-case fixture and raw outcome SHA256s](OFFICIAL-VALIDATOR-SURVEILLANCE-GRAPH.csv); exact raw 11 OperationOutcome bytes in run logs under RAW_OUTCOME_BASE64 + case, with complete issue reports. No separate large artifact upload. Logs retention follows GitHub policy.

This is a closed synthetic graph result for a single teaching case; not a general conformance or clinical validation claim, national profile, terminology completeness, production or institutional certification. No conclusions about all standalone R4 examples, other versions or public-health decisions. Main, runtime packages, releases and CRAN unchanged.
