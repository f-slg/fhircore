# fhircore 0.1.0

Proposed first release; not yet submitted or published.

* Exact model edition inventory: a legacy DSTU1 index and metadata
  observed from six modern FHIR packages, including an experimental
  explicitly pinned R6 snapshot.
* Exact base datatype metadata across DSTU2, STU3, R4, R4B, R5 and
  the experimental R6 snapshot, using the same bounded, pinned reader as
  resource element metadata. Historical DSTU2 base types are explicitly
  classified; constrained aliases are not guessed.
* Offline, manifest-verified model import and bounded local element
  metadata access; exact structural comparisons with ambiguous groups
  retained.
* Selected R4 lexical identity and reference primitives; source- and
  release-scoped identity/history keys without patient matching.
* Byte-preserving SHA-256 fingerprints, source contract metadata and
  explicit loss ledgers without executing transformations.
* Reference checks: explicit `Reference.type` must agree with relative targets,
  also with versions. Malformed HTTP hosts and ports, malformed OIDs,
  backslashes and lists with unnamed elements are refused. A named scalar
  `"#"` is accepted as a reference to the container.
* Text that cannot be converted to UTF-8 is refused by
  `core_wire_fingerprint()`, also in a C locale.
* Loss reports accept choice elements such as `Observation.value[x]`.
* Element metadata is read by exact field name. A missing `name`, `min` or `max`
  is no longer taken from a longer name such as `nameReference` or
  `minValueInteger`.
* Synthetic offline tests, with separate official archive checks in
  development CI. No clinical or production conformance claims.
