# Roadmap: evidence before capability claims

Current baseline: 0.1.0 in preparation: R4 primitives plus local model metadata. No clinical workflow or
FHIR server conformance certification is implied.

## Gates

1. **Stabilize portable contracts.** Run package checks on three platforms;
   document input and output schemas, deterministic error codes, and
   backwards-compatible revision policy.
2. **Adopt common primitives.** Prepare independent compatibility PRs in
   fhirbuild, fhiretl and fhirviews, preserving existing entry points.
   Begin with references and provenance; add fhircore as a dependency only
   after published compatibility tests on each consumer's real entry point.
3. **Model artifact registry.** Pin official StructureDefinition and
   terminology artifact versions and hashes, license notices and input
   manifests. Keep version-specific models separate. Verify reproducibility;
   fail on unknown or changed artifacts. Report resource-model coverage
   separately from profiles, invariants and terminology validation.
4. **Rust ER7 core.** Explore moving the fhirbuild tokenizer prototype into a
   single small shared crate after parity tests; no copied divergent engine.
   Require correct separators, field repetition, escapes, framing, charset
   and malformed input behavior, deterministic limits and redacted error paths.
   Keep R reference behavior as an oracle for differential tests; add a
   versioned adapter or optional Rust binding only with reproducible builds.
5. **Versioned mapping and validation.** HL7 v2 event-specific R4 mapping
   remains in fhirbuild; no automatic schema coercion. Use official
   v2-to-FHIR mappings, explicit unmapped classification and tests against
   isolated pinned validators. R6 snapshot work remains experimental until
   version-specific mappings and evidence exist.
6. **Integration and benchmarks.** Exercise the same synthetic workflows
   across package boundaries, supported engines and operating systems.
   Compare equivalent inputs/outputs and memory/latency, rather than
   extrapolating from microbenchmarks.

Security gates: no raw clinical data or secrets in examples, CI, logs or
loss reports; treat hashes as potentially sensitive; never infer a code
system or a resource identity from insufficient information. Keep network and
server write functions outside fhircore.
