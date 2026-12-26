# Institutional verification plan (development; not production accreditation)

The branch contains no real patient records. The 1k/10k/100k workloads are
deterministically generated synthetic populations with stable exact counts.
The number of generated cases is not a measure of clinical correctness.

| Workload per n | Expected condition |
|---|---|
| n unique identity rows; n + 2n/10 scoped rows | Duplicate flags exactly 2n/10; no row dropped |
| n normal, n historical, n expected-type mismatches, n absolute references | Lexical match/history retained; mismatch errors; absolute unresolved |
| n malformed IDs | Stable error code, no raw input |
| 3n wire fingerprints, n provenance rows | Decimal spelling and raw/UTF-8 equivalence retained; exact hash-only metadata |
| n loss rows | Exactly n/4 of each status; non-preserved strict refusal |

R CMD check sets n=10,000 on Ubuntu and n=1,000 on macOS/Windows.
Local bounded manual test (requires R, digest, testthat, package install):

```r
Sys.setenv(FHIRCORE_STRESS_N = "100000")
testthat::test_local(".", filter = "stress")
```

No high-volume CI artifacts, no messages or egress, no server writes.
Measure elapsed time and peak memory separately in an authorized environment;
do not infer throughput from case counts. The tests are not yet performance SLA evidence.

## Source standard registry and contract semantics

- HL7 v2: selected exact editions 2.3–2.9.1; ER7 scope only. A registered row
  does not promise that parser, event, code set, profile, acknowledgement, escape,
  or repetition semantics are implemented. All v2 rows planned.
- CDA R2.0: ClinicalDocument metadata; CDA templates, narrative, digital
  signatures, nullFlavor and document context require separate verification.
- HL7 v3: NE2008 specific ITI-44 interactions PRPA_IN201301UV02,
  PRPA_IN201302UV02, PRPA_IN201304UV02; not general V3 support.
- FHIR R4 primitives only; R4B/R5 planned; R6 pinned experimental metadata.
- A transform contract specifies a known source artifact, exact FHIR version
  and mapping byte fingerprint. All contracts have executable = FALSE.
  This is not a conversion or claim of losslessness.

References: [HL7 v2 catalog](https://dev3.hl7.org/implement/standards/product_brief.cfm?product_id=213),
[v2.9](https://dev3.hl7.org/implement/standards/product_brief.cfm?product_id=516),
[v2.9.1](https://dev3.hl7.org/implement/standards/product_brief.cfm?product_id=649),
[CDA R2.0](https://hl7.org/cda/),
[IHE V3 interaction schemas](https://profiles.ihe.net/ITI/TF/Volume2/ch-Q.html),
[IHE ITI-44](https://profiles.ihe.net/ITI/TF/Volume2/ITI-44.html).
The registry names releases; local normative artifacts, checksums and exact
profile/event maps must be pinned and verified before implementation.

## Release gates still required for institutional piloting

- Traceable exact versions and source fingerprints; reproducible mapping,
  explicit unknown fields, nullFlavor/primitive extensions, date/time and decimals.
- Security review on real deployment: authorized identity scopes, consent and
  minimum necessary policy, role access, encryption, rotation, audit retention,
  data residency, revocation, incident response and independent penetration tests.
- Payload/parser limits, dependency provenance and independent code review;
  hostile XML and ER7 corpus in the actual parser. No untrusted fixture retrieval.
- Differential validation against independent HL7 validators and version-specific
  implementation guides; profile, terminology and clinical use-case validation.
- Cross-package end-to-end and failure/recovery tests with synthetic fixtures,
  then explicitly authorized de-identified or representative data in isolation.
  No clinical assurance and no government endorsement.

Metadata, hashes, scope labels and lexical identifiers can still be personal or
linkable data. Do not log raw payloads or claim anonymization. Test diagnostics
are deliberately fixed error codes. Reject free-form loss-report values;
restricted field-name grammar is not a redaction algorithm.
