# fhircore

**A small, version-aware foundation for interoperable R healthcare workflows.**

[Español](README.es.md) · [Roadmap](ROADMAP.md) · [Architecture decision](docs/adr/0001-shared-core.md)

[![R-CMD-check](https://github.com/f-slg/fhircore/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/f-slg/fhircore/actions/workflows/R-CMD-check.yaml)
[![MIT license](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE.md)

**Development preview (0.0.0.9000).** This is an independent R package, not
a FHIR server, certified validator, resource constructor or general version
converter. It is unrelated to the Android OpenSRP FHIR Core project.

## Purpose

Separate common interoperability contracts from engines and deployment
side effects. Existing packages do not yet depend on fhircore.

| Layer | Responsibility |
|---|---|
| **fhircore** | Version gates, identity/reference primitives, wire identity and loss reporting. |
| [fhirviews](https://github.com/f-slg/fhirviews) | FHIR client, analytics, portable ViewDefinitions. |
| [fhirbuild](https://github.com/f-slg/fhirbuild) | Explicit resource construction and graph preparation. |
| [fhiretl](https://github.com/f-slg/fhiretl) | Staged extraction, transformation, publication and recovery. |
| fhirstack | Integrated installation, compatibility and workflow discoverability. |

Future adoption must be staged and retain backwards compatibility; no circular
dependency and no duplicated FHIRPath or resource schema engine.

## Install development source

```r
install.packages("remotes")
remotes::install_github("f-slg/fhircore")
library(fhircore)
```

## Exact versions, not assumptions

```r
core_versions()
core_capabilities()
core_require_version("4.0.1", "identity")
```

| Specification | Status in this development package |
|---|---|
| [FHIR R4 4.0.1](https://hl7.org/fhir/R4/) | Selected primitives only; not full R4 coverage. |
| [FHIR R4B 4.3.0](https://hl7.org/fhir/R4B/) | Planned; unavailable. |
| [FHIR R5 5.0.0](https://hl7.org/fhir/R5/) | Planned; unavailable. |
| [FHIR R6 6.0.0-snapshot1](https://hl7.org/fhir/6.0.0-snapshot1/) | September 2026 snapshot, registry metadata only; unavailable for execution. |

The gate rejects unpinned versions and unsupported capabilities rather than
substituting one version's schema for another. FHIR R6 is a moving specification
snapshot, not a stable released conversion target in this project.

## Synthetic example

```r
demo <- list(resourceType = "Patient", id = "synthetic-01")
identity <- core_identity(demo)
identity$local_key
# "Patient/synthetic-01"

core_reference("Observation/example/_history/2")
core_reference("#contained")
core_reference("https://synthetic.invalid/fhir/Patient/example")
```

The local key is **not** a global patient identity. The bounded reference
classifier distinguishes relative, historical, contained, container, UUID/OID
URN, absolute HTTP(S), logical and display-only references without resolving
targets. It does not certify that a resource type exists, that a reference
targets the right resource, or that a Bundle is clinically valid.

## Wire identity and explicit loss

```r
core_wire_fingerprint('{"value":0.50}') !=
  core_wire_fingerprint('{"value":0.5}')
# TRUE
core_provenance('{"value":0.50}', "synthetic-mapping-v1")
report <- core_loss_report("Patient.name[0].family", "copied", "preserved")
core_assert_no_reported_loss(report)
```

Exact raw bytes (or a text string converted to UTF-8) are hashed; the payload
is not parsed, normalized, or rounded. An R list is intentionally rejected
by the fingerprint function because it cannot recover original lexical decimal
precision. These hashes are integrity identifiers, not anonymization. Identifiers
and metadata may remain sensitive; use synthetic examples and authorized
environments only.

Loss reports record schema paths, machine codes and closed statuses
(`preserved`, `normalized`, `unmapped`, `lost`). They do not infer losses
or validate clinical significance. The strict gate rejects reported changes,
including normalization; no reported changes is not proof of semantic equivalence.

## Verification and next steps

Tests cover version gates, identity grammar, bounded reference classification,
SHA-256 fixtures, strict loss reporting, and metadata-only provenance. GitHub
Actions runs R package checks on Linux, Windows and macOS without uploading CI
artifacts. CI results determine the tested state; the initial source has
not undergone independent clinical or conformance validation.

See [the roadmap](ROADMAP.md) for pinned model artifacts, differential tests
and optional Rust ER7 parsing. No native or server write functionality
is implemented here.

### Institutional QA work in development

`core_standard_registry()` declares selected exact source editions and
artifacts, including HL7 v2 ER7, CDA R2.0 and specific V3 NE2008 interactions.
`core_transform_contract()` creates a metadata-only contract; it does not
convert data and never returns executable = TRUE. `core_identity_index()`
flags duplicate scoped local keys without resolving or merging patients;
`core_reference_type()` checks relative lexical types but cannot resolve
absolute, contained or logical references. See [institutional QA](docs/INSTITUTIONAL-QA.md)
for deterministic 1k/10k/100k workloads and outstanding evidence.

### Exact FHIR model inventory

`core_model_releases()` pins DSTU1 (legacy index), DSTU2, STU3, R4, R4B, R5,
and R6 snapshot1. `core_import_models()` reads trusted local exact-package
StructureDefinitions with a pinned byte manifest, separating abstract models
and 143 R4 row-resource candidates from Bundle, Parameters and Binary.
These are inventory contracts, not downstream support claims. Official archive discovery imported the six exact package versions; the observed concrete and abstract type catalogs and hash evidence are bundled separately from synthetic fixture tests. See
[model inventory](docs/MODEL-INVENTORY.md).

### Institutional identity scope

`core_scoped_identity_ledger()` retains opaque trusted source scope, exact
FHIR release, local resource key and optional history; flags repeat and
ambiguity without matching patients or dropping rows. `core_scoped_reference()`
produces R4 scoped unresolved candidates and requires exact container history
for stable contained keys. Absolute and logical identifiers remain unresolved.
See [institutional QA](docs/INSTITUTIONAL-QA.md).

`core_model_diff()` compares exact pinned base model paths, cardinalities,
choice/type metadata and repeated slices between versions, preserving
ambiguous rows. It supplies review candidates rather than mapping or
actual transformation-loss claims.
