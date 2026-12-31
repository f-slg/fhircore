# fhircore 0.0.0.9000

- Check explicit Reference.type against relative targets, including
  historical versions. Preserve absolute URLs as a separate classification.
- Refuse malformed HTTP authorities such as non-numeric or out-of-range
  ports. Accept a named scalar "#" as a reference to the container.
- Refuse text that cannot be converted to UTF-8. In a C locale,
  `core_wire_fingerprint()` hashed `<c3><a9>` instead of the original bytes.
- Accept choice elements such as `Observation.value[x]` in loss reports.
- Refuse malformed OIDs, absolute references without a host or with a
  backslash, and lists with unnamed elements.
- Give the documented error for text with invalid encoding.
- Add exact specification registry and R4-only capability gates.
- Add local identity and bounded reference classification.
- Add exact wire-byte SHA-256 fingerprints, a provenance contract and
  metadata-only transformation loss reports.
- Document version-specific model and Rust ER7 migration acceptance gates.
