# Offline R4 terminology contract — development only

This opt-in metadata layer is an isolated development branch from reviewed
fhircore 0.1.0 source. No stable package, five-package freeze or CRAN
submission is changed.

## Explicit contract

Official R4 4.0.1 references: [CodeSystem](https://hl7.org/fhir/R4/codesystem.html),
[ValueSet](https://hl7.org/fhir/R4/valueset.html),
[ConceptMap](https://hl7.org/fhir/R4/conceptmap.html), and
[ConceptMapEquivalence](https://hl7.org/fhir/R4/valueset-concept-map-equivalence.html).
The API implements a narrow explicit subset, not the standard's full operations.

- Caller supplies authorized raw JSON/UTF-8 text, not URLs to fetch or a
  licensed vocabulary. No standard concept IDs or clinical assertions in tests.
- Every artifact has exact URL, business version and status. Code identity
  is (system URI, business version, code); no case folding, trimming or
  guessing a missing version. A different version is never silently selected.
- CodeSystem: only explicit `caseSensitive=true`, flat concepts and
  complete/fragment content accepted. Missing in complete = `invalid_code`;
  absent from fragment = `unknown_code`; missing exact system/version =
  `unknown_system_version`. Presence is an assertion in supplied bytes,
  not independent publisher trust.
- ValueSet: exact versioned explicit include/exclude tuples only; exclusions
  take precedence, including a valid empty effective set. For a known valid
  code, member/nonmember are TRUE/FALSE. Invalid or unverifiable code and
  unavailable set return NA, preserving the diagnostic distinction. No
  filters, imports, implicit whole-system expansion, expansion payload,
  inactive rules or locked dates. A referenced code contradicted by a
  complete supplied CodeSystem invalidates the handle.
- ConceptMap: exact explicit source and target systems/versions and R4
  equivalence. Unique verified target only for caller-declared
  `equal` or `equivalent`; otherwise no promoted output. Ambiguity (including
  exact duplicates), absence, unmatched, disjoint, other relationships,
  invalid/unknown source or target all refuse selection. Candidate rows
  preserve exact relationship evidence; no reverse map, contextual
  dependsOn/product, unmapped rules or inferred equivalence.
- No FHIR clinical/profile conformance, terminology-server operations,
  vocabulary licensing, code morphology or semantic normalization claims.

## Fictional example

```r
toy <- '{"resourceType":"CodeSystem","url":"https://example.invalid/toy",
"version":"1","status":"active","caseSensitive":true,"content":"complete",
"concept":[{"code":"ToyA","display":"Fictional label"}]}'
h <- core_terminology_open(code_systems=list(toy))
core_terminology_lookup(h,"https://example.invalid/toy","1","ToyA")
core_terminology_lookup(h,"https://example.invalid/toy","1","toya")
core_terminology_lookup(h,"https://example.invalid/toy","2","ToyA")
core_terminology_manifest(h)
```

The second code is invalid under this complete case-sensitive toy inventory;
the third lookup is unknown because that exact version was not supplied.

Upper bounds: 64 artifacts, 2 MiB each, 16 MiB aggregate; duplicate keys,
invalid JSON, NUL/null, unsupported fields and over-complex parsed documents
are rejected. SHA-256 hashes cover exact supplied bytes; the context manifest
orders exact artifact identities deterministically. These are integrity
identifiers, not proof of authorship or anonymization. The R handle is not a
sandbox; retain authorized artifacts and avoid patient data or licensed
vocabularies in tests. Metadata/status alone is not institutional approval.
