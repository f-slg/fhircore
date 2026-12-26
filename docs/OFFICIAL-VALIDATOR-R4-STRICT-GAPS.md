# Official validator exact strict R4 gap and priority wire replay

Observed [CI 52026585999](https://github.com/f-slg/fhircore/actions/runs/52026585999), job 160862881113, exact tested QA commit `4df2b90e0a5e5ff5574d5410011925a6a0320754`. Installed fhirviews strict candidate `8c5f4805699398f66080965fe4de7cf87510d8de` declared version 0.6.0.9000. Exact coverage source Git blob `a64c14674d4157c2d81d8f25a27defd7f02a827a` and normalized fixture gzip blob `543c036394ff891183367b024ff5f7301a64623b` checked. Extracted exact eight gap specifications (asserted equality to pinned file) and first normalized example for each selected priority type. Reconstructed via installed fhir_mapping/fhir_from_table/fhir_write, checked strict reader/writer exact JSON equality, preserved line payload bytes (not trailing NDJSON delimiter). All 11 input SHA256s match prior 146-case inventory; none were rewritten for acceptance. No full corpus rerun.

Pinned official Validator 7.0.11, exact R4 4.0.1, five-package cache from prior successful replay, separate generator/compiler/engine isolation with only loopback and no routes. No external terminology server, licensed vocabulary fetch, live data, or PHI. Positive Patient and negative unknown-field control both worked, official engine exit zero.

| Case | Error | Warning | Info | Reference errors | Terminology errors |
|---|---:|---:|---:|---:|---:|
| Condition | 3 | 1 | 1 | 3 | 0 |
| DeviceMetric | 0 | 1 | 0 | 0 | 0 |
| DeviceUseStatement | 2 | 1 | 0 | 2 | 0 |
| Encounter | 11 | 2 | 0 | 11 | 0 |
| GuidanceResponse | 0 | 2 | 0 | 0 | 0 |
| Immunization | 7 | 3 | 0 | 6 | 1 |
| SubstanceNucleicAcid | 0 | 1 | 0 | 0 | 0 |
| SubstancePolymer | 0 | 1 | 0 | 0 | 0 |
| SubstanceProtein | 0 | 1 | 0 | 0 | 0 |
| SubstanceReferenceInformation | 0 | 1 | 0 | 0 | 0 |
| SubstanceSourceMaterial | 0 | 1 | 0 | 0 | 0 |
| ControlPatient | 0 | 2 | 0 | 0 | 0 |
| ControlUnknownField | 1 | 2 | 0 | 0 | 0 |

**7/8 gap types** zero error/fatal. DeviceUseStatement has two errors: missing target Patient and Device resources. The original fixture provides only references, not authentic target objects: this audit does not fabricate targets or suppress unresolved-reference errors. GuidanceResponse has a warning for its intentionally fictional module URL and a narrative warning. Five Substance gap fixtures and DeviceMetric each retain a narrative warning.

Three priority normalized examples still have errors: Condition 3 reference, Encounter 11 reference and Immunization 6 reference + 1 terminology error (unknown code in the pinned immunization subpotent-reason CodeSystem). Immunization also warns that an OID CodeSystem is absent and UCUM validation is unavailable offline; these are not the same as invalid code. No clinical/terminology meaning is inferred and no normalization that alters the published source was performed.

All 11 raw input SHA256s equal those in the previous 146 matrix. Error/warning/information/fatal counts and error-category counts match; raw OperationOutcome SHA256s do **not** match the prior run, so raw outcome byte reproducibility is not asserted. Exact new and previous digests are separately preserved; no causal claim about byte differences. Complete actual issues and raw OperationOutcome bytes in CI logs, per-case hashes and counts in [CSV](OFFICIAL-VALIDATOR-R4-STRICT-GAPS.csv). No full 11-case conformance claim: 7/11 zero error/fatal, 23 errors overall (22 unresolved references, one terminology), 15 warnings. This is bounded base-model diagnostic evidence, not profile or clinical validation, national certification, or a release. Main, package metadata, tags, CRAN unchanged.
