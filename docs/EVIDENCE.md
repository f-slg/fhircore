# fhircore: technical evidence and the 0.1.0 candidate

[Back to the README](../README.md) · [Español](EVIDENCIA.md)

> **Read this first.** This page keeps, in full, the technical text that was in
> the README until December 31, 2026. It describes the separate **0.1.0
> candidate** (commit `af19c2e`) and other experimental branches. The functions
> `core_model_*`, `core_scoped_*`, `core_standard_registry()`,
> `core_transform_contract()`, `core_reference_type()`, `core_ig_*` and other
> functions that are not in the [README function table](../README.md#function-reference)
> **do not exist** in the 0.0.0.9000 version of this branch. CI runs and
> artifacts were recorded on the dates shown; they were not run again when
> the text was moved here.

**Version-aware metadata, identity and provenance for reproducible HL7® FHIR® workflows in R.**

[Español](EVIDENCIA.md) · [Architecture](adr/0001-shared-core.md) · [Model inventory](https://github.com/f-slg/fhircore/blob/af19c2e66c9910ada47d05b273dc464cea5b518f/docs/MODEL-INVENTORY.md) · [Institutional QA](https://github.com/f-slg/fhircore/blob/af19c2e66c9910ada47d05b273dc464cea5b518f/docs/INSTITUTIONAL-QA.md) · [Roadmap](../ROADMAP.md) · [Security](../SECURITY.md)

[![MIT license](https://img.shields.io/badge/license-MIT-blue.svg)](../LICENSE.md)
[![R](https://img.shields.io/badge/R-%E2%89%A5%204.1-276DC3.svg)](../DESCRIPTION)
[![Proposed stable](https://img.shields.io/badge/status-0.1.0%20candidate-orange.svg)](https://github.com/f-slg/fhircore/tree/af19c2e66c9910ada47d05b273dc464cea5b518f)
[![Initial source R-CMD-check](https://github.com/f-slg/fhircore/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/f-slg/fhircore/actions/runs/51967057617)

`fhircore` is the independent foundation layer of the FHIR Stack for R. It separates the identity of a resource, the exact model edition and the provenance of transformation inputs from application-specific construction, analytics and transport.

> **Status: proposed stable `0.1.0`, frozen and tested but not published.** The exact reviewed source is [`af19c2e`](https://github.com/f-slg/fhircore/tree/af19c2e66c9910ada47d05b273dc464cea5b518f). The default `main` branch still has the initial `0.0.0.9000` R4 primitive implementation [`566d1e3`](https://github.com/f-slg/fhircore/tree/566d1e37f53fc86b8ea52c3c55ab63e4edc7099d); this document describes the separately pinned candidate, not capabilities already in main. No package has been submitted to CRAN as part of this work. The candidate is not an HL7-certified validator, server, patient-master-index system, resource constructor or general version converter.

## Exact proposed stable 0.1.0 candidate

The [integrated source](https://github.com/f-slg/fhircore/tree/af19c2e66c9910ada47d05b273dc464cea5b518f) combines the first-release preflight and the verified six-release datatype API. The [final five-package source freeze](https://github.com/f-slg/fhircore/blob/15a62bd873aeeb05802432095187d4ba5b30c99a/docs/FINAL-FIVE-SOURCE-FREEZE.md) and [immutable source-commit/size/SHA-256 manifest](https://github.com/f-slg/fhircore/blob/15a62bd873aeeb05802432095187d4ba5b30c99a/docs/FINAL-FIVE-SOURCE-FREEZE.csv) record successful ordinary source builds, offline installation and explicit synthetic R4/R5 compatibility smoke tests under a verified no-egress namespace ([run 52006642444](https://github.com/f-slg/fhircore/actions/runs/52006642444)). The staged fhircore source tarball was 38,902 bytes, 40 members, SHA-256 `a3f638b4817c7412055a6c7b4552639491fc1fa7fb77de21fe1d27bb2a6d5c5d`. A later rebuild may differ at the byte level because archive timestamps may change.

The final tested combination is fhirviews 0.6.0, fhircore 0.1.0, fhirbuild 0.2.0, fhiretl 0.2.0 and fhirstack 0.1.0 at exact pins in that immutable manifest. The [staged source artifact](https://github.com/f-slg/fhircore/actions/runs/52006642444/artifacts/17935057207) expires January 9, 2027 at 21:03:22 UTC. It is not a GitHub release or CRAN submission; the durable manifest remains available after expiry. Compatibility was explicitly demonstrated for the frozen combination and synthetic paths, not every `main` branch, every resource field, every FHIR release or clinical deployment.

## Contents

- [Architecture and responsibilities](#architecture-and-responsibilities)
- [Installation](#installation)
- [Coverage and verification](#coverage-and-verification)
- [Separate development and independent verification](#development-and-independent-verification-separate-from-the-frozen-source)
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
| [fhircdm](https://github.com/f-slg/fhircdm) | Independent experimental FHIR-to-CDM previews (selected OMOP and PCORnet shapes), not part of the frozen five-source release. |

`fhircore` itself requires only R (>= 4.1), `digest` and `jsonlite`. It does not depend on the other five projects or access a FHIR endpoint. Shared-core adoption has been verified in the final pinned five-package source combination above; a green integration test for one exact combination does not make every branch mutually compatible. Pin the participating revisions. Keep the dependency graph acyclic and do not infer a new execution or validation engine inside fhircore.

## Installation

Use a pinned source revision to reproduce an experiment:

```r
install.packages("remotes")

# Exact proposed stable candidate; model, datatype and scoped-identity APIs
remotes::install_github(
  "f-slg/fhircore",
  ref = "af19c2e66c9910ada47d05b273dc464cea5b518f",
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

Installing the R package may retrieve R dependencies, but it **does not fetch HL7 model archives or contact clinical systems**. The candidate examples below require the first pin; check `packageVersion("fhircore")` returns `0.1.0`. Installing without a `ref` currently installs the smaller original main. The release version number alone is not enough to distinguish development commits.

## Coverage and verification

The catalog, schema metadata, lexical checks and clinical conformance are different layers. Local model inspection requires an exact extracted package and a trusted manifest.

| Specification | Exact version | Concrete resource snapshots | Abstract resource bases | Concrete element rows | Base datatype definitions | Datatype element rows |
|---|---|---:|---:|---:|---:|---:|
| [DSTU1](https://hl7.org/fhir/DSTU1/resourcelist.html) | `0.0.82` | 49 historical names, not imported | — | — | — | — |
| [DSTU2](https://hl7.org/fhir/DSTU2/) | `1.0.2` | 94 | 2 | 3,536 | 33 | 271 |
| [STU3](https://hl7.org/fhir/STU3/) | `3.0.2` | 117 | 2 | 5,260 | 53 | 437 |
| [R4](https://hl7.org/fhir/R4/) | `4.0.1` | 146 | 2 | 7,138 | 61 | 523 |
| [R4B](https://hl7.org/fhir/R4B/) | `4.3.0` | 141 | 2 | 7,246 | 63 | 525 |
| [R5](https://hl7.org/fhir/R5/) | `5.0.0` | 158 | 4 | 8,896 | 69 | 584 |
| [R6 snapshot1](https://hl7.org/fhir/6.0.0-snapshot1/) | `6.0.0-snapshot1` | 120 | 4 | 7,113 | 72 | 623 |
| **Total modern version-specific snapshots** | | **776** | **16** | **39,189** | **351** | **2,963** |

These are observed version-specific metadata counts, **not** 776 distinct resource names, 351 distinct datatype names or 39,189 clinical scenarios. Datatype counts include concrete/abstract and primitive/complex definitions; DSTU2 has only identifiable unconstrained historical base definitions, not constrained aliases. R4 separates 143 row-resource candidates plus Bundle, Binary and Parameters (three special payloads). The classification describes inventory, not guaranteed downstream mapping support. DSTU1 uses a legacy historical index rather than a modern StructureDefinition package. The R6 snapshot is experimental, and its categorized index enumerates 120 concrete names despite prose stating 119; the observed archive set matches the enumeration. See the [inventory audit](https://github.com/f-slg/fhircore/blob/af19c2e66c9910ada47d05b273dc464cea5b518f/docs/MODEL-INVENTORY.md) for release-specific exceptions and complete type sets.

| Capability | Candidate coverage |
|---|---|
| Recorded model catalog | Historical DSTU1 index; observed inventories for all six modern editions above. |
| Base resource element access and structural comparison | Pinned exact local modern models only; experimental for R6. |
| Base datatype introspection | Same six pinned editions; DSTU2 explicit historical classification and R6 experimental. No value validation. |
| Original lexical identity/reference capability gate | Selected R4 primitives only (not complete R4 resource validation). |
| Scoped identity ledger | Lexical concrete-type membership against observed modern catalogs; no patient matching. |
| Scoped reference candidate keys | R4 reference classifier only; never resolution. |
| Resource construction, SQL-on-FHIR view validation, constrained-profile/terminology validation, general version conversion | **Not implemented by fhircore**. |

### Reproducible evidence

Evidence from separate, scoped tests (December 26, 2026):

| Gate | Observed scope |
|---|---|
| [Initial source](https://github.com/f-slg/fhircore/actions/runs/51967057617) and [candidate resource matrix](https://github.com/f-slg/fhircore/actions/runs/51974683469) | Initial R4 primitives; six exact resource-package replays, inventory and local metadata checks. |
| [Full model/diff audit](https://github.com/f-slg/fhircore/actions/runs/51982562000) | 776 concrete and 16 abstract snapshots; 39,395 element rows including abstract rows; 572 common-resource comparisons across five adjacent editions. Deterministic replay; no semantic mapping inference. |
| [Six-release datatype audit](https://github.com/f-slg/fhircore/actions/runs/51990499620) | 351 version-specific base datatype definitions and 2,963 element rows. |
| [Multisite identity stress](https://github.com/f-slg/fhircore/actions/runs/51987587355) | 100,000 small synthetic ledger rows from ten simulated facilities, 20,000 logical source/version keys, 60,000 distinct known revision keys, 40,000 duplicate-known rows, 20,000 rows with unknown revision; no patient-equivalence claims. |
| [Development R CMD check](https://github.com/f-slg/fhircore/actions/runs/51974683474) | Linux, Windows and macOS at the earlier development pin. |
| [Exact 0.1.0 Windows/macOS source checks](https://github.com/f-slg/fhircore/actions/runs/51998902392) | R 4.6.2 release, `--as-cran --no-manual`: zero errors/warnings/notes per job; incoming remote checks disabled. |
| [Exact 0.1.0 reference manual](https://github.com/f-slg/fhircore/actions/runs/52002107650) | 12-page PDF, 106,415 bytes, index and selected API text verified, no PDF in source tarball. Separate gate, not a full manual-bearing package check. |
| [Final exact five-source freeze](https://github.com/f-slg/fhircore/actions/runs/52006642444) | Ordinary source builds and installations, fresh R library, explicit version gate and synthetic local R4/R5 compatibility smoke; no network writes. |

The immutable candidate contains the [observed resource names](https://github.com/f-slg/fhircore/blob/af19c2e66c9910ada47d05b273dc464cea5b518f/inst/extdata/model-observed.csv), [archive hashes and selected-byte manifest hashes](https://github.com/f-slg/fhircore/blob/af19c2e66c9910ada47d05b273dc464cea5b518f/inst/extdata/model-observed-packages.csv), [tests](https://github.com/f-slg/fhircore/tree/af19c2e66c9910ada47d05b273dc464cea5b518f/tests/testthat) and [model inventory evidence](https://github.com/f-slg/fhircore/blob/af19c2e66c9910ada47d05b273dc464cea5b518f/docs/MODEL-INVENTORY.md). These hashes attest to observed/replayed bytes, not a publisher's independent signature or an institutional accreditation.

### Independent official validator observations (not fhircore validation)

An independently staged **HL7 FHIR Validator CLI 7.0.11**, fixed JAR SHA-256 `db028266d7aab261abd72b586aa24e9846600e67f5337439d04a1e2d312ba4ec`, was exercised on a separate QA branch, with pinned exact R4 local model/cache packages, no terminology service and verified OS no-egress isolation. It is not embedded, invoked or implemented by fhircore.

- [146-case diagnostic inventory](https://github.com/f-slg/fhircore/blob/d05d96dac2b83f350d8f138b1a23ec57ac0c0cb1/docs/OFFICIAL-VALIDATOR-R4-ALL-146.md): one actual OperationOutcome for every concrete R4 type with fixed selected fixtures; **59 had no fatal/error, 87 had errors**, 485 errors and 526 warnings overall. All cases retained; no error suppression. This is coverage of one selected payload per type, not acceptance of every type or field combination.
- [Closed synthetic surveillance graph](https://github.com/f-slg/fhircore/blob/91a0542995a73aee53b9041e7f0f817c70019352/docs/OFFICIAL-VALIDATOR-SURVEILLANCE-GRAPH.md): eight resources spanning five types; standalone evaluation had eight unresolved-reference errors, the same objects in a closed collection had **0 errors and 12 warnings**, and two negative controls failed for missing required Observation.code and a dangling reference. The warnings were retained. No transaction was executed.

These scoped independent outcomes demonstrate diagnostics and the importance of appropriate reference context. They do not establish full international/national profile conformance, clinical correctness, regulatory readiness, complete terminology checking or production security. A green diagnostic workflow can intentionally include failing input fixtures.

## Development and independent verification, separate from the frozen source

As of December 26, 2026, the family contains **six R projects**. The first five exact source archives are staged, not submitted, and fhircdm is a sixth experimental package. See the [six-package release boundaries](https://github.com/f-slg/fhircore/blob/docs/six-release-boundary/docs/SIX-RELEASE-BOUNDARY-REVIEW.md) and [latest consolidated six-project candidate regression](https://github.com/f-slg/fhirstack/blob/73822a6be6e7a4b105c7e419ef3f144c3c7cb3c9/benchmarks/SIX-PROJECT-FHIRCDM-CONSOLIDATION-OBSERVED.md) ([CI 52031657764](https://github.com/f-slg/fhirstack/actions/runs/52031657764)). The older [draft PR #1](https://github.com/f-slg/fhircore/pull/1) has its own historical head `05c2a73b8d82678a2fbaabf9ca66baee63d4e351`; none of the later experimental branches below is implied to be merged into that PR, main, or the frozen candidate.

| Separate exact experimental/QA evidence | Observed scope, not a stable feature |
|---|---|
| [Public R4 terminology projection](https://github.com/f-slg/fhircore/blob/d186d1dc6c1a3b57b7234d3dffaba287d7d4cfdf/docs/EXPANDED-FLAT-R4-TERMINOLOGY.md), runtime `206954429cd5816adf2682d7371acd16062730a8` ([52022584442](https://github.com/f-slg/fhircore/actions/runs/52022584442)) | Four exact flat specification CodeSystems and four matching ValueSets; 29 public code identities, eight raw/projection pins, exact version and case membership. Draft status retained for EncounterStatus. No clinical vocabulary, general hierarchy/expansion, remote terminology or clinical validity claim. |
| [Offline IG metadata catalog](https://github.com/f-slg/fhircore/blob/8bfcbbd0d46d4783d2fd988311c7c934d3fa0c56/docs/IG-CATALOG-OFFLINE-EVIDENCE.md), runtime `2dfa0c0e9d15e1a745ac4dcf4dcf3bc8d4bfa819` ([52030387508](https://github.com/f-slg/fhircore/actions/runs/52030387508)) | Eight exact published guide metadata rows: Helios Query/Bulk (informative), Vulcan RWD/OMOP, CARIN Blue Button, CodeX mCODE, Gravity SDOH and Da Vinci PAS (trial-use); explicit historical OMOP ballot option; Caliper/FAST descriptive roadmap only. 60 assertions and R CMD check OK. Caller-supplied raw package.json identity and approved byte hash checked; package archive digest is a caller claim, **archive bytes and publisher authenticity are not verified**. No packages or terminology downloaded, no IG conformance. |
| [Gravity public single-rule differential](https://github.com/f-slg/fhircore/blob/054a9fe3bd3d477f9f969976cb555002b550f2b7/docs/GRAVITY-PUBLIC-INVARIANT-FINAL-52031314200.md) ([52031314200](https://github.com/f-slg/fhircore/actions/runs/52031314200)) | Exact published SDOH-Obs-4 invariant, Gravity 3.0.0, actual FHIRPath true/false on two synthetic cases; both base R4 cases have 0 errors and 4 warnings. Full IG/dependency closure and licensed VSAC vocabulary deliberately not staged; no risk-assessment or clinical validation. |
| [Independent R4 strict-gap and priority wire replay](https://github.com/f-slg/fhircore/blob/f596be16c7dbefd27a98e021f5aef8b4c508281e/docs/OFFICIAL-VALIDATOR-R4-STRICT-GAPS.md) ([52026585999](https://github.com/f-slg/fhircore/actions/runs/52026585999)) | 7/8 gap fixtures and 7/11 selected wire fixtures zero error/fatal; 23 errors overall (22 unresolved references, one terminology); all retained. Exact inputs from earlier 146-case inventory. |
| [Independent official R5 cohort](https://github.com/f-slg/fhircore/blob/6f5c97886241d370ba016c260da3f91d7c5179c5/docs/OFFICIAL-VALIDATOR-R5-COHORT.md) ([52024633832](https://github.com/f-slg/fhircore/actions/runs/52024633832)) and [generated R5 ADT wire](https://github.com/f-slg/fhircore/blob/a03d61e6cce1d93f563e06036418ee12c4b1c922/docs/OFFICIAL-VALIDATOR-R5-ADT-WIRE.md) ([52025221925](https://github.com/f-slg/fhircore/actions/runs/52025221925)) | Closed synthetic 8-resource cohort 0 errors/10 warnings; missing code, dangling reference and invalid uppercase status controls fail. One separately generated Patient/Encounter ADT graph 0 errors/4 warnings, dangling negative 1 error. Not all 158 R5 resources clinically validated. |
| [Official R6 snapshot1 bounded observation](https://github.com/f-slg/fhircore/blob/358bac6e4e57a9353c4386bc5e1e365d1b6549c0/docs/OFFICIAL-R6-SNAPSHOT1-OBSERVED-52024439949.md) ([52024439949](https://github.com/f-slg/fhircore/actions/runs/52024439949)) | Exact nonfinal snapshot selected, Patient and Observation (R6-specific statusReason) two positive fixtures; unknown field and missing required code each produce an error. Metadata comparison R5→R6 separate; no all-120 conformance or future final R6 claim. |

All validator cases use exact pinned official 7.0.11 in isolated QA without a live terminology service, retain diagnostics and do not execute clinical transactions. These outcomes are **not implemented as general fhircore runtime validators**. See individual evidence for exact source and dependency hashes, case/diagnostic counts and unresolved checks. No government certification, HL7 endorsement, CRAN submission or production readiness implied. The new experimental code pins are not the frozen 0.1.0 release contract; keep installation lanes distinct.

For the opt-in IG catalog only, use the separate development pin:

```r
remotes::install_github("f-slg/fhircore",
  ref = "2dfa0c0e9d15e1a745ac4dcf4dcf3bc8d4bfa819", upgrade = "never")
library(fhircore)
core_ig_catalog()               # 8 published metadata entries
core_ig_catalog(include_ballot = TRUE)  # 9 with the historical ballot
core_ig_roadmap()               # Caliper and FAST descriptions only
```

The separate `core_ig_verify_manifests()` accepts bounded raw manifest byte vectors and explicit caller-approved manifest SHA-256 values plus reported archive SHA-256 claims. It checks metadata and the manifest hash only, rejecting malformed, duplicate, unlisted, wrong-base or mismatched input. No path, URL or download operation is provided.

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

### Inspect base datatypes

The same local manifest and bounded handle provide datatype metadata. This does not interpret values, restrictions or terminology.

```r
types <- core_model_datatypes(r4)
subset(types, datatype %in% c("Identifier", "HumanName", "Quantity"))

human_name <- core_model_datatype_elements(r4, "HumanName")
head(human_name$elements[, c("path", "min", "max", "type_codes")])
human_name[c("version", "kind", "source_kind", "classification",
             "fingerprint", "manifest_fingerprint", "validation")]
```

The normalized `kind` and raw `source_kind` are separate. DSTU2 uses an explicit historical base-name registry for `kind=datatype` and retains typeless values rather than inventing codes. Historical constrained definitions such as code/Age are not classified as unconstrained base datatypes. For modern editions, declared base specialization kind is retained. Unknown types, resources passed to the datatype API, and constrained profiles fail closed; abstract access requires explicit opt-in. Both resource and datatype queries share the bounded digest-checked reader.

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
- Verify actual model and R dependency pins with release-specific CI links. No complete HL7 schemas are distributed with this package. Verification artifacts are separate from the source distribution. Obtain official specifications and models under their applicable terms.

To reproduce package checks, use an isolated checkout at the candidate pin and run `R CMD build .` followed by `R CMD check --no-manual fhircore_0.1.0.tar.gz` with dependencies installed. The separate official archive [inventory workflow](https://github.com/f-slg/fhircore/blob/af19c2e66c9910ada47d05b273dc464cea5b518f/.github/workflows/model-inventory.yaml) and [structural-diff workflow](https://github.com/f-slg/fhircore/blob/af19c2e66c9910ada47d05b273dc464cea5b518f/.github/workflows/model-diff.yaml) document the auditable archive replay and exact-model verification. The [institutional QA plan](https://github.com/f-slg/fhircore/blob/af19c2e66c9910ada47d05b273dc464cea5b518f/docs/INSTITUTIONAL-QA.md) records generated stress cases and outstanding gates.

## Contribute

See [CONTRIBUTING.md](../CONTRIBUTING.md), [ROADMAP.md](../ROADMAP.md), [SECURITY.md](../SECURITY.md) and [CITATION.cff](../CITATION.cff). Report reproducible issues with exact R/package/model versions, synthetic input and redacted error output. The package is distributed under the [MIT license](../LICENSE.md); The MIT license covers original software/documentation; included FHIR names and release metadata are attributed to Health Level Seven International's CC0 specification metadata. Other HL7 specification/model artifacts remain subject to their own applicable terms. This R package is unrelated to the Android OpenSRP FHIR Core project.

Proposed first-release [preflight checklist](https://github.com/f-slg/fhircore/blob/af19c2e66c9910ada47d05b273dc464cea5b518f/cran-comments.md): written permission for the proposed package naming/branding (HL7/FHIR trademark review) and remaining maintainer release checks are pending; no CRAN submission, release/tag or acceptance is implied. HL7® and FHIR® are registered trademarks of Health Level Seven International; use does not constitute endorsement.
