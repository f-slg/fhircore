# fhircore

**Version-aware metadata, identity and provenance for reproducible FHIR workflows in R.**

[Español](README.es.md) · [Architecture](docs/adr/0001-shared-core.md) · [Model inventory](docs/MODEL-INVENTORY.md) · [Institutional QA](docs/INSTITUTIONAL-QA.md) · [Roadmap](ROADMAP.md) · [Security](SECURITY.md)

[![MIT license](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE.md)
[![R](https://img.shields.io/badge/R-%E2%89%A5%204.1-276DC3.svg)](DESCRIPTION)
[![Development](https://img.shields.io/badge/status-development%20candidate-orange.svg)](https://github.com/f-slg/fhircore/pull/1)

`fhircore` is the independent foundation layer of the FHIR Stack for R. It separates the identity of a resource, the exact model edition and the provenance of transformation inputs from application-specific construction, analytics and transport.

> **Preflight edition `0.1.0` (not published).** The model APIs documented here were verified in candidate commit [`05c2a73`](https://github.com/f-slg/fhircore/tree/05c2a73b8d82678a2fbaabf9ca66baee63d4e351) in draft PR [#1](https://github.com/f-slg/fhircore/pull/1). The published repository's initial `main` contains the smaller R4 primitive package; the candidate's model and scoped-identity APIs are not in that initial revision. This preflight is not a certified validator, FHIR server, clinical patient-matching system, resource constructor or general version converter.

## Integrated proposed 0.1.0 candidate (no release)

The isolated [integrated candidate branch](https://github.com/f-slg/fhircore/tree/qa/integrated-core-release) combines the exact first-release metadata/preflight revision [a93e042](https://github.com/f-slg/fhircore/tree/a93e04227ff6086804ff158f37e9ba713858b098) and independently verified all-six datatype API revision [970ca940](https://github.com/f-slg/fhircore/tree/970ca940f6e3b1ba58de8722de98bbb8967b83da); their common ancestor is 05c2a73. This is not a CRAN submission, published package or compatibility claim for companion package pins. The [exact integrated commit af19c2e](https://github.com/f-slg/fhircore/tree/af19c2e66c9910ada47d05b273dc464cea5b518f) passed [offline proposed-release preflight](https://github.com/f-slg/fhircore/actions/runs/51994831272): R 4.1.3 and R-devel, 480 installed synthetic assertions in each lane, zero errors/warnings and one clock-verification NOTE in offline CRAN-mode checks. Remote incoming was explicitly disabled; the separate exact R4 model regression passed. The earlier installation examples below intentionally reproduce historical development revisions.

```r
remotes::install_github("f-slg/fhircore",
  ref = "af19c2e66c9910ada47d05b273dc464cea5b518f", upgrade = "never")
```
 Companion packages' existing development gates require their earlier exact versions until an independent integration test updates them.

The [exact datatype metadata audit](https://github.com/f-slg/fhircore/actions/runs/51990499620) at the development pin observed 351 version-specific base definitions and 2,963 element metadata rows: DSTU2 33/271, STU3 53/437, R4 61/523, R4B 63/525, R5 69/584, experimental R6 snapshot1 72/623. Counts include concrete/abstract and primitive/complex base definitions, not unique names across releases or validated instances. DSTU1 remains a historical resource index. DSTU2 normalizes source datatype kind via an explicit historical base-name registry and excludes constrained aliases rather than guessing them.

After obtaining and independently verifying the exact local model directory and manifest, the integrated candidate exposes both resource and datatype tables through a single pinned-reader handle:

```r
# h is a verified local handle from core_model_open(...).
core_model_datatypes(h)
core_model_datatype_elements(h, "HumanName")
```

Returned datatype metadata includes the exact source and manifest fingerprints, source kind, classification and base element paths, not datatype-value validation, terminology, semantic constraints or a profile/invariant engine. No FHIR model archives are included in the R source package, examples or ordinary checks.

## Contents

- [Architecture and responsibilities](#architecture-and-responsibilities)
- [Installation](#installation)
- [Coverage and verification](#coverage-and-verification)
- [Quick start](#quick-start-without-model-archives)
- [Pinned offline models](#pinned-offline-models)
- [Inspect and compare fields](#inspect-resource-fields-and-cardinalities)
- [Scoped identity and resource history](#scoped-identity-and-resource-history)
- [Wire bytes, transformation contracts and loss](#wire-bytes-transformation-contracts-and-loss)
- [Security and reproducibility](#security-and-reproducibility)

## Architecture and responsibilities

| Package | Designed responsibility |
|---|---|
| **fhircore** | Version and capability gates; base-model inventories and element metadata; exact structural diffs; scoped lexical identity/reference keys; byte fingerprints and explicit loss ledgers. |
| [fhirbuild](https://github.com/f-slg/fhirbuild) | Resource construction, graph preparation and explicitly scoped transformation adapters. |
| [fhirviews](https://github.com/f-slg/fhirviews) | FHIR client and analytics/portable ViewDefinitions. |
| [fhiretl](https://github.com/f-slg/fhiretl) | Bounded extraction, transformation, publication planning and recovery. |
| [fhirstack](https://github.com/f-slg/fhirstack) | Installation, compatibility checks and integrated workflow discovery. |

`fhircore` itself requires only R (>= 4.1), `digest` and `jsonlite`. It does not depend on the other four packages or access a FHIR endpoint. Shared-core adoption in the companion packages is staged in development branches; a green integration test for one exact combination does not make every current `main` mutually compatible. Pin the participating revisions. Keep the dependency graph acyclic and do not infer a new execution or validation engine inside fhircore.

## Installation

Use a pinned source revision to reproduce an experiment:

```r
install.packages("remotes")

# Development candidate with model, diff and scoped-identity APIs in this guide
remotes::install_github(
  "f-slg/fhircore",
  ref = "05c2a73b8d82678a2fbaabf9ca66baee63d4e351",
  upgrade = "never"
)
library(fhircore)
```

For the initial primitive-only revision on the repository's original main:

```r
remotes::install_github(
  "f-slg/fhircore",
  ref = "566d1e37f53fc86b8ea52c3c55ab63e4edc7099d",
  upgrade = "never"
)
```

Installing the R package may retrieve R dependencies, but it **does not fetch HL7 model archives or contact clinical systems**. The candidate examples below require the first pin. The release version number alone is not enough to distinguish development commits.

## Coverage and verification

The catalog, schema metadata, lexical checks and clinical conformance are different layers. Local model inspection requires an exact extracted package and a trusted manifest.

| Specification | Exact version | Concrete base snapshots read | Abstract bases | Element metadata rows |
|---|---|---:|---:|---:|
| [DSTU1](https://hl7.org/fhir/DSTU1/resourcelist.html) | `0.0.82` | 49 historical names, not imported | — | — |
| [DSTU2](https://hl7.org/fhir/DSTU2/) | `1.0.2` | 94 | 2 | 3,536 |
| [STU3](https://hl7.org/fhir/STU3/) | `3.0.2` | 117 | 2 | 5,260 |
| [R4](https://hl7.org/fhir/R4/) | `4.0.1` | 146 | 2 | 7,138 |
| [R4B](https://hl7.org/fhir/R4B/) | `4.3.0` | 141 | 2 | 7,246 |
| [R5](https://hl7.org/fhir/R5/) | `5.0.0` | 158 | 4 | 8,896 |
| [R6 snapshot1](https://hl7.org/fhir/6.0.0-snapshot1/) | `6.0.0-snapshot1` | 120 | 4 | 7,113 |
| **Total modern version-specific snapshots** | | **776** | **16** | **39,189** |

These are observed model metadata counts, **not** 776 distinct resource names or 39,189 clinical scenarios. R4 separates 143 row-resource candidates plus Bundle, Binary and Parameters (three special payloads). The classification describes inventory, not guaranteed downstream mapping support. DSTU1 uses a legacy historical index rather than a modern StructureDefinition package. The R6 snapshot is experimental, and its categorized index enumerates 120 concrete names despite prose stating 119; the observed archive set matches the enumeration. See the [inventory audit](docs/MODEL-INVENTORY.md) for release-specific exceptions and complete type sets.

| Capability | Candidate coverage |
|---|---|
| Recorded model catalog | Historical DSTU1 index; observed inventories for all six modern editions above. |
| Base resource element access and structural comparison | Pinned exact local modern models only; experimental for R6. |
| Original lexical identity/reference capability gate | Selected R4 primitives only (not complete R4 resource validation). |
| Scoped identity ledger | Lexical concrete-type membership against observed modern catalogs; no patient matching. |
| Scoped reference candidate keys | R4 reference classifier only; never resolution. |
| Resource construction, SQL-on-FHIR view validation, constrained-profile/terminology validation, general version conversion | **Not implemented by fhircore**. |

### Reproducible evidence

The exact candidate code revision was tested on December 26, 2026:

- [Official archive replay and element access, 6/6 jobs](https://github.com/f-slg/fhircore/actions/runs/51974683469): all 776 modern concrete snapshots, all 39,189 element metadata rows; checks archive/manifest hashes and exact inventory sets.
- [Official structural comparison, 2/2 jobs](https://github.com/f-slg/fhircore/actions/runs/51974683725): R4–R5 and DSTU2–STU3, including Patient and Observation, full structural row accounting and exact-name addition/removal tests.
- [R CMD check, 3/3 platforms](https://github.com/f-slg/fhircore/actions/runs/51974683474): Ubuntu, macOS and Windows. The separately [verified initial primitive revision](https://github.com/f-slg/fhircore/actions/runs/51967057617) also passed its matrix.

The repository preserves [observed resource names](inst/extdata/model-observed.csv), [archive hashes and selected-byte manifest hashes](inst/extdata/model-observed-packages.csv), and [tests](tests/testthat). These facts are not an independent clinical certification or publisher signature verification.

## Quick start without model archives

Classify a capability before using it. Exact strings are required; aliases such as `"R4"` are rejected by the primitive gate.

```r
library(fhircore)

core_versions()
core_capabilities()
core_model_releases()

# New layer matrix: don't mistake inventory coverage for execution support.
layers <- core_model_capabilities()
subset(layers, version == "5.0.0", select = c(capability, available, status))

core_require_version("4.0.1", "identity")
# core_require_version("5.0.0", "identity")  # unavailable

legacy <- core_dstu1_catalog()
nrow(legacy)  # 49 historical names, not imported schemas

r4_names <- core_observed_model_catalog("4.0.1")
table(r4_names$category)
# abstract: 2; row_resource: 143; special_payload: 3
head(subset(r4_names, !abstract))
```

The legacy `core_versions()$implementation` column describes only the original primitive gate. Read `implementation_scope` and the explicit `core_model_capabilities()` matrix for newer metadata layers.

## Pinned offline models

The importer intentionally does not download, unpack or trust a model archive by itself. It accepts the flat extracted `package/` directory containing `package.json` and `StructureDefinition-*.json`. Use the [HL7 package registry](https://packages2.fhir.org/) for the exact package ID/version listed by `core_model_releases()`; obtain it through an approved acquisition workflow, verify the archive digest and publisher provenance independently, and unpack it safely in an isolated directory. The observed repository locks are replay evidence, **not independent trust anchors**.

For reproducible local replay of the R4 inventory, use your already-reviewed model archive and extracted directory. Set `FHIRCORE_R4_ARCHIVE` and `FHIRCORE_R4_PACKAGE` to their local paths before running:

```r
locks <- read.csv(
  system.file("extdata", "model-observed-packages.csv",
              package = "fhircore", mustWork = TRUE),
  stringsAsFactors = FALSE
)
r4_lock <- locks[locks$version == "4.0.1", , drop = FALSE]

archive <- Sys.getenv("FHIRCORE_R4_ARCHIVE")
directory <- Sys.getenv("FHIRCORE_R4_PACKAGE")
stopifnot(file.exists(archive), dir.exists(directory))

# Replay against the recorded CI hashes; approve source trust separately.
stopifnot(
  identical(digest::digest(file = archive, algo = "sha256"),
            r4_lock$archive_sha256)
)
manifest <- core_model_manifest(directory)
stopifnot(identical(manifest$fingerprint, r4_lock$manifest_fingerprint))

inventory <- core_import_models(
  directory, version = "4.0.1",
  expected_manifest = r4_lock$manifest_fingerprint
)
inventory$counts
# concrete 146; row_resource 143; special_payload 3; abstract 2

# Regression check against recorded CI type names (not a separate authority).
recorded <- core_observed_model_catalog("4.0.1")
core_assert_model_inventory(
  inventory, recorded$resource_type[!recorded$abstract]
)
head(inventory$catalog[, c("resource_type", "category", "schema_available")])
```

For a deployment approval gate, replace the replay pins and expected names with independently approved inputs. Computing a manifest from an untrusted directory and immediately treating it as a trusted pin does not establish origin. A count check is not an exact resource-set check. The manifest covers selected files (not the entire archive); verify both when applicable.

## Inspect resource fields and cardinalities

After verifying the exact R4 directory above, open a local handle and inspect its base snapshots:

```r
r4 <- core_model_open(
  directory, "4.0.1", r4_lock$manifest_fingerprint,
  max_cached = 2L
)

patient <- core_model_elements(r4, "Patient")
patient$elements[patient$elements$path == "Patient.birthDate",
                 c("path", "min", "max", "choice", "type_codes")]

observation <- core_model_elements(r4, "Observation")
observation$elements[observation$elements$path == "Observation.value[x]",
                     c("path", "min", "max", "choice", "type_codes")]

core_model_cache_info(r4)
```

The element table preserves exact paths (including `[x]`), min/max cardinality, choice indicator, element IDs, slice names, type-code arrays, per-type profiles and target profiles, raw type details, content references and historical name/nameReference fields. Repeated schema paths remain separate rows. DSTU2's historical metadata is not fabricated into modern fields. Abstract models require an explicit `allow_abstract = TRUE`; constrained profiles and datatype definitions are not counted as concrete resources.

Inspection of a type or choice does not validate a value, FHIRPath invariant, reference resolution, terminology binding, clinical plausibility or instance profile.

### Compare exact releases

Verify R5 independently using the same archive+manifest replay procedure (version `5.0.0`). Set `FHIRCORE_R5_ARCHIVE` and `FHIRCORE_R5_PACKAGE` to that local archive and approved extracted directory:

```r
r5_lock <- locks[locks$version == "5.0.0", , drop = FALSE]
r5_archive <- Sys.getenv("FHIRCORE_R5_ARCHIVE")
r5_directory <- Sys.getenv("FHIRCORE_R5_PACKAGE")
stopifnot(file.exists(r5_archive), dir.exists(r5_directory))
stopifnot(identical(digest::digest(file = r5_archive, algo = "sha256"),
                    r5_lock$archive_sha256))

r5 <- core_model_open(r5_directory, "5.0.0",
                      r5_lock$manifest_fingerprint, max_cached = 2L)
delta <- core_model_diff(r4, r5, "Observation")
delta$resource_status
delta$counts
head(delta$changes[delta$changes$review_required,
                   c("path", "status", "left_min", "left_max",
                     "right_min", "right_max", "left_type_codes",
                     "right_type_codes", "changed_fields")])
```

A diff compares exact path/slice groups. Repeated groups pair only by unique matching modern element IDs; ambiguous rows are retained rather than matched by order. Exact resource names missing on one side are reported as added/removed, not guessed as renamed. Both complete element tables and source fingerprints remain available. A representation change is a mapping-review candidate, not proof of semantic incompatibility or actual transformation loss.

## Scoped identity and resource history

A FHIR local key is not a global person identity. The ledger retains source namespace, exact specification version, resource type/logical id and optional `meta.versionId` (resource history). It detects repeats and ambiguity without merging or dropping rows.

```r
p1 <- list(resourceType = "Patient", id = "123",
           meta = list(versionId = "1"))
p2 <- list(resourceType = "Patient", id = "123",
           meta = list(versionId = "2"))
unknown <- list(resourceType = "Patient", id = "123")

ledger <- core_scoped_identity_ledger(
  list(p1, p1, p2, p1, p1, unknown),
  source_scope = c("siteA", "siteA", "siteA", "siteB", "siteA", "siteA"),
  fhir_version = c("4.0.1", "4.0.1", "4.0.1",
                   "4.0.1", "5.0.0", "4.0.1")
)
ledger[, c("logical_key", "version_key", "repeated_known_resource_version",
           "ambiguous_unknown_resource_version", "cross_source_local_ambiguity",
           "cross_release_local_ambiguity")]

candidate <- core_scoped_reference("Patient/123/_history/1", "siteA")
candidate$version_key
# "siteA|4.0.1|Patient/123|history|1"
candidate$resolution
# "scoped_candidate_unresolved"

container <- list(resourceType = "Observation", id = "demo-obs",
                  meta = list(versionId = "1"))
core_scoped_reference("#part", "siteA", container = container)
```

A source label is an opaque trusted caller namespace, not a server URL or business identifier. It must be supplied per row. An unknown resource-history version stays `NA`. Contained-reference keys need an exact container history; absolute, UUID/OID URN and logical/display-only references never receive a guessed local key. The reference gate remains R4-only. The ledger supports modern catalog membership checks, but no comparison of business identifiers or patient equivalence is performed. Repeat keys may represent legitimate history/replay; reconcile under an authorized, independently validated policy.

The original primitive APIs continue to work for small R4 lexical examples:

```r
core_identity(p1)$local_key
core_reference("Observation/demo-obs/_history/1")
core_reference_type("Patient/123", "Patient")
```

## Wire bytes, transformation contracts and loss

Hashes identify exact raw wire bytes (or UTF-8-converted text), not normalized meaning. Never serialize a parsed R object and claim its hash represents the original wire payload.

```r
a <- charToRaw('{"value":0.50}')
b <- charToRaw('{"value":0.5}')
stopifnot(core_wire_fingerprint(a) != core_wire_fingerprint(b))
core_provenance(a, "synthetic-mapping-v1")

core_standard_registry()
contract <- core_transform_contract(
  source_family = "hl7v2", source_version = "2.5.1",
  source_artifact = "ER7", target_version = "4.0.1",
  mapping = "synthetic mapping review"
)
stopifnot(!contract$executable)

report <- core_loss_report(
  path = c("Patient.id", "Patient.name[0].family"),
  code = c("copied", "copied"),
  status = c("preserved", "preserved")
)
core_assert_no_reported_loss(report)

# This caller-reported normalization would fail the strict preservation gate.
review <- core_loss_report("Patient.name[0].family", "trimmed", "normalized")
# core_assert_no_reported_loss(review)
```

The source registry identifies selected exact HL7 v2 ER7 editions, CDA R2.0, specific V3 NE2008 interactions and FHIR releases. The transform contract fingerprints candidate mapping metadata; it **never executes** a transformation. Loss paths and machine codes contain no real values. Closed statuses are `preserved`, `normalized`, `unmapped` and `lost`. The strict gate rejects any reported non-preservation, including normalization. No losses reported is not independent evidence of correctness.

## Security and reproducibility

- Package input is a local extracted directory, not a URL or archive reader. Only selected flat files are read: 2–5,000 files, at most 16 MiB each and 512 MiB in aggregate. Selected symlinks, invalid filenames, mismatched package metadata or manifests fail closed. These are input-size bounds, not a heap or filesystem security sandbox.
- Selected byte hashes never normalize input. A single historical UTF-8 BOM is omitted only from the JSON parser view **after raw-byte hashing**; repeated BOM, embedded NUL and invalid UTF-8 fail. JSON is parsed as literal text.
- The local model handle keeps a bounded cache of 0–32 parsed definitions; it checks the current selected definition's digest even on cache hits. Do not treat a mutable R environment handle as a durable security-boundary format.
- Do not submit real clinical data in examples, logs or public issues. SHA-256 and lexical IDs are not anonymization. Protect approved model artifacts, input metadata, identity scopes and loss ledgers under the institution's access/retention policies.
- Verify actual model and R dependency pins with release-specific CI links. No large workflow artifacts or complete HL7 schemas are distributed with this package. Obtain official specifications and models under their applicable terms.

To reproduce package checks, use an isolated checkout at the candidate pin and run `R CMD build .` followed by `R CMD check --no-manual fhircore_0.1.0.tar.gz` with dependencies installed. The separate official archive [inventory workflow](.github/workflows/model-inventory.yaml) and [structural-diff workflow](.github/workflows/model-diff.yaml) document the auditable archive replay and exact-model verification. The [institutional QA plan](docs/INSTITUTIONAL-QA.md) records generated stress cases and outstanding gates.

## Contribute

See [CONTRIBUTING.md](CONTRIBUTING.md), [ROADMAP.md](ROADMAP.md), [SECURITY.md](SECURITY.md) and [CITATION.cff](CITATION.cff). Report reproducible issues with exact R/package/model versions, synthetic input and redacted error output. The package is distributed under the [MIT license](LICENSE.md); HL7 specifications/model artifacts remain subject to their own licensing terms. This R package is unrelated to the Android OpenSRP FHIR Core project.

Proposed first-release [preflight checklist](cran-comments.md): trademark/name/maintainer review remains required; no CRAN submission is implied. HL7 and FHIR are registered trademarks of Health Level Seven International; use does not constitute endorsement.
