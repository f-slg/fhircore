# ADR 0001 — A shared boundary, not another engine

Status: proposed, development baseline. Applies to fhircore's design; not a
claim that the companion packages have adopted it.

## Decision

Keep fhircore independent of all companion packages. Define a small explicit
contract for version/capability metadata, input identity, bounded reference
classification, provenance and loss reporting. It will never implicitly
perform network reads/writes, clinical transformation or profile resolution.
Do not migrate current code until the consuming packages have pinned,
reproducible equivalence tests. A shared R dependency does not replace
FHIRPath/V8, DuckDB or the resource mapping engine.

A model registry may eventually pin package artifacts from the official
FHIR distributions; a version string and specification URL are metadata,
not evidence of loaded schema validation. R4 is 4.0.1; R6 remains the
6.0.0-snapshot1 snapshot of September 2026. R4B and R5 are presently planned.
Treat conversion as an explicit mapping between exact source and target
models. Validate each target with its own validator and profiles.

## Native parser

fhirbuild is developing a bounded Rust ER7 tokenizer. The future shared crate
must have a single canonical home only after its API stabilizes. Proposed
intermediate representation:

- Versioned parser contract and declared character encoding;
- MSH-derived actual delimiters, segment/field/component/subcomponent and
  repetition indices;
- Raw input byte identity and typed parse findings, no clinical semantics;
- Explicit maximum bytes, segment/field counts, depth and unsupported escapes;
- Redacted diagnostics with structural locations, not raw message values.

Before moving it to fhircore, compare exact tokens and error categories against
a separate R reference implementation for synthetic ADT and ORU examples and
malformed, custom-delimiter, repeated, escaped, truncated and oversized cases.
Versioned output with exact bytes where needed avoids precision loss. Use
optional Rust bindings or standalone CLI only after evaluating reproducible
toolchain builds, CRAN portability and FFI memory-safety boundaries. If the
optional engine is unavailable, fail for that capability or use equivalent
R behavior explicitly; no silent change in semantics.

The tokenizer is not a mapping engine. Actual event-specific mapping and
resource graph construction remain in fhirbuild. Use the HL7
[v2-to-FHIR implementation guide](https://build.fhir.org/ig/HL7/v2-to-fhir/index.html)
for specific supported maps; its R4 mappings cannot be treated as R6
mappings. Report unmapped and normalized fields rather than guessing.

## Dependency direction

```mermaid
flowchart TD
  stack["fhirstack"] --> etl["fhiretl"]
  stack --> views["fhirviews"]
  stack --> build["fhirbuild"]
  etl -. "future adapters" .-> build
  etl -. "future client" .-> views
  build -. "future contracts" .-> core["fhircore"]
  views -. "future contracts" .-> core
  etl -. "future contracts" .-> core
```

Dotted edges are planned coupling, not implemented. Companions must never
be dependencies of fhircore. Keep installation compatibility and feature
reports exact, and retain the independent install path for all packages.
