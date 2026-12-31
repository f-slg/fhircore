# Model inventory: exact version and provenance

This work supplies an explicit offline catalog importer, not a multi-version constructor or validator.

| Release | Exact edition | Core package |
|---|---|---|
| DSTU1 | 0.0.82 | Historical Profile index only; no modern importer |
| DSTU2 | 1.0.2 | hl7.fhir.r2.core |
| STU3 | 3.0.2 | hl7.fhir.r3.core |
| R4 | 4.0.1 | hl7.fhir.r4.core |
| R4B | 4.3.0 | hl7.fhir.r4b.core |
| R5 | 5.0.0 | hl7.fhir.r5.core |
| R6 | 6.0.0-snapshot1 | hl7.fhir.r6.core (experimental) |

Source [HL7 release directory](https://hl7.org/fhir/directory.html), [DSTU1
historical index](https://hl7.org/fhir/DSTU1/resourcelist.html), and exact
[HL7 registry R2](https://packages2.fhir.org/packages/hl7.fhir.r2.core),
[R3](https://packages2.fhir.org/packages/hl7.fhir.r3.core),
[R4](https://packages2.fhir.org/packages/hl7.fhir.r4.core),
[R4B](https://packages2.fhir.org/packages/hl7.fhir.r4b.core),
[R5](https://packages2.fhir.org/packages/hl7.fhir.r5.core),
[R6](https://packages2.fhir.org/packages/hl7.fhir.r6.core).
[DSTU2 Patient](https://hl7.org/fhir/DSTU2/patient.profile.json.html) uses
base/constrainedType rather than newer type/derivation, as illustrated by
[STU3 Patient](https://hl7.org/fhir/STU3/patient.profile.json.html).

The DSTU1 catalog transcribes 49 names with committee, informative and
parenthesized Binary annotations. No schema is imported from DSTU1.

## Local importer

Extract the package in an isolated directory after verifying its archive
digest (use an approved independent checksum or publisher signature).
The importer itself does not extract or fetch archives. It reads only flat
package.json and StructureDefinition JSON files from the specified directory,
bounds size and count, rejects symlinks and requires an exact manifest SHA-256.
A manifest calculated from the same untrusted bytes detects no upstream
tampering; independently verify origin and retain the approved manifest.

```r
library(fhircore)
# Use an independently approved manifest fingerprint:
inventory <- core_import_models("/approved/R4/package", "4.0.1",
                                 approved_manifest)
inventory$counts
core_assert_model_inventory(inventory, independent_expected_type_names)
```

R4 requires 146 concrete base definitions with 143 row-resource candidates
and three special payload types (Bundle, Parameters, Binary). Abstract types
are separate; restricted profiles and datatypes are excluded. Counts alone
cannot prove the exact resource set; independent expected inventory is required.
No downstream package support is inferred from a snapshot's existence.
For all versions, construction and view validation remain unverified.
Clinical profile validation is not implemented.

## Reproducible official archive evidence

The dedicated CI workflow runs a bounded discovery audit on this same-repository
draft branch, downloading six exact registry versions from
packages2.fhir.org, verifying internal metadata and logging observed archive
SHA-256, manifest hash, type names and abstract/concrete counts. No large CI
artifacts are uploaded. A discovery hash is not an independently approved pin.
Manual replay requires an independently approved JSON map of exact versions
to archive SHA-256 hashes. Download or schema mismatch must be treated as
pending or failed, never as successful import. R6 is a pinned snapshot only.

The registry listings and six actual imports are verified by the discovery run
[51968849718](https://github.com/f-slg/fhircore/actions/runs/51968849718),
including one retry for the transient R4B DNS failure. This is discovery
provenance, not independently authenticated publisher signing. The official package artifacts are not bundled or fetched on
installation. The strictest promotion gate is independent set comparison and
cross-package validation of resource-specific construction/views, followed by
independent HL7 profile and clinical validation.

## Observed exact inventories (2026-12-26)

| Release | Concrete | Row-resource candidates | Special payloads | Abstract |
|---|---:|---:|---:|---:|
| DSTU1 0.0.82 | 49 historical entries | not classified | Binary annotated | not imported |
| DSTU2 1.0.2 | 94 | 91 | 3 | 2 |
| STU3 3.0.2 | 117 | 114 | 3 | 2 |
| R4 4.0.1 | 146 | 143 | 3 | 2 |
| R4B 4.3.0 | 141 | 138 | 3 | 2 |
| R5 5.0.0 | 158 | 155 | 3 | 4 |
| R6 snapshot1 | 120 | 117 | 3 | 4 |

[Concrete and abstract type names](../inst/extdata/model-observed.csv) and
[observed archive and byte-manifest hashes with job IDs](../inst/extdata/model-observed-packages.csv)
are committed as factual evidence; no full schemas are bundled. Subsequent CI
replays use the observed archive hash and exact catalog set/classification;
manual strict mode takes independent pins. `core_observed_model_catalog()`
returns this recorded evidence, not schemas.

Cross-check method: compare the extracted concrete identifiers with the
linked type names in HL7's release resource-index pages:
[DSTU2](https://hl7.org/fhir/DSTU2/resourcelist.html),
[STU3](https://hl7.org/fhir/STU3/resourcelist.html),
[R4](https://hl7.org/fhir/R4/resourcelist.html),
[R4B](https://hl7.org/fhir/R4B/resourcelist.html),
[R5](https://hl7.org/fhir/R5/resourcelist.html),
[R6 snapshot1](https://hl7.org/fhir/6.0.0-snapshot1/resourcelist.html).
Names found in separate index sections count once; exclude heading labels and
abstract bases. DSTU2 index omits Account, separately confirmed in the exact
release [Account resource](https://hl7.org/fhir/DSTU2/account.html). STU3
Measure, MeasureReport, TestReport and TestScript and R4B ResearchDefinition,
ResearchElementDefinition were confirmed in the full index sections. R4 and
R5 concrete sets match the enumerated links. R6 page prose reports 119
resources but its categorized list enumerates 120 unique names; these 120
match the archive exactly, with no missing or extra concrete identifier.
This records the discrepancy, not a correction to HL7. Resource,
DomainResource, CanonicalResource and MetadataResource are abstract in
R5/R6 and are not counted as concrete.

### Adjacent version-set differences
These are name-set differences, not evidence that names correspond semantically.
An absent name may have moved to another package, been renamed, or been removed.

- **1.0.2 → 3.0.2** added (30): ActivityDefinition, AdverseEvent, CapabilityStatement, CareTeam, ChargeItem, CodeSystem, CompartmentDefinition, Consent, DeviceRequest, Endpoint, ExpansionProfile, GraphDefinition, GuidanceResponse, ImagingManifest, Library, Linkage, Measure, MeasureReport, MedicationRequest, MessageDefinition, PlanDefinition, PractitionerRole, RequestGroup, ResearchStudy, ResearchSubject, Sequence, ServiceDefinition, StructureMap, Task, TestReport; absent in later set (7): Conformance, DeviceUseRequest, DiagnosticOrder, ImagingObjectSelection, MedicationOrder, Order, OrderResponse.

- **3.0.2 → 4.0.1** added (42): BiologicallyDerivedProduct, BodyStructure, CatalogEntry, ChargeItemDefinition, CoverageEligibilityRequest, CoverageEligibilityResponse, DeviceDefinition, EffectEvidenceSynthesis, EventDefinition, Evidence, EvidenceVariable, ExampleScenario, ImmunizationEvaluation, InsurancePlan, Invoice, MedicationKnowledge, MedicinalProduct, MedicinalProductAuthorization, MedicinalProductContraindication, MedicinalProductIndication, MedicinalProductIngredient, MedicinalProductInteraction, MedicinalProductManufactured, MedicinalProductPackaged, MedicinalProductPharmaceutical, MedicinalProductUndesirableEffect, MolecularSequence, ObservationDefinition, OrganizationAffiliation, ResearchDefinition, ResearchElementDefinition, RiskEvidenceSynthesis, ServiceRequest, SpecimenDefinition, SubstanceNucleicAcid, SubstancePolymer, SubstanceProtein, SubstanceReferenceInformation, SubstanceSourceMaterial, SubstanceSpecification, TerminologyCapabilities, VerificationResult; absent in later set (13): BodySite, DataElement, DeviceComponent, EligibilityRequest, EligibilityResponse, ExpansionProfile, ImagingManifest, ProcedureRequest, ProcessRequest, ProcessResponse, ReferralRequest, Sequence, ServiceDefinition.

- **4.0.1 → 4.3.0** added (13): AdministrableProductDefinition, Citation, ClinicalUseDefinition, EvidenceReport, Ingredient, ManufacturedItemDefinition, MedicinalProductDefinition, NutritionProduct, PackagedProductDefinition, RegulatedAuthorization, SubscriptionStatus, SubscriptionTopic, SubstanceDefinition; absent in later set (18): EffectEvidenceSynthesis, MedicinalProduct, MedicinalProductAuthorization, MedicinalProductContraindication, MedicinalProductIndication, MedicinalProductIngredient, MedicinalProductInteraction, MedicinalProductManufactured, MedicinalProductPackaged, MedicinalProductPharmaceutical, MedicinalProductUndesirableEffect, RiskEvidenceSynthesis, SubstanceNucleicAcid, SubstancePolymer, SubstanceProtein, SubstanceReferenceInformation, SubstanceSourceMaterial, SubstanceSpecification.

- **4.3.0 → 5.0.0** added (24): ActorDefinition, ArtifactAssessment, BiologicallyDerivedProductDispense, ConditionDefinition, DeviceAssociation, DeviceDispense, DeviceUsage, EncounterHistory, FormularyItem, GenomicStudy, ImagingSelection, InventoryItem, InventoryReport, NutritionIntake, Permission, RequestOrchestration, Requirements, SubstanceNucleicAcid, SubstancePolymer, SubstanceProtein, SubstanceReferenceInformation, SubstanceSourceMaterial, TestPlan, Transport; absent in later set (7): CatalogEntry, DeviceUseStatement, DocumentManifest, Media, RequestGroup, ResearchDefinition, ResearchElementDefinition.

- **5.0.0 → 6.0.0-snapshot1** added (1): DeviceAlert; absent in later set (39): BiologicallyDerivedProductDispense, ChargeItem, ChargeItemDefinition, Citation, ClinicalImpression, ConditionDefinition, Contract, DeviceDispense, DeviceUsage, EncounterHistory, EnrollmentRequest, EnrollmentResponse, EvidenceReport, FormularyItem, GenomicStudy, GraphDefinition, ImmunizationEvaluation, ImmunizationRecommendation, InsurancePlan, InventoryItem, InventoryReport, Invoice, Linkage, MedicationKnowledge, MolecularSequence, Permission, StructureMap, SubstanceNucleicAcid, SubstancePolymer, SubstanceProtein, SubstanceReferenceInformation, SubstanceSourceMaterial, SupplyDelivery, SupplyRequest, TestPlan, TestReport, TestScript, Transport, VerificationResult.


## Shared element metadata provider

`core_model_open()` opens the exact verified local package and retains only
compact model metadata plus a bounded handle-local cache (0–32 parsed
definitions; default 8). `core_model_elements()` reads an exact base
resource by name, checks its current file digest even when the parsed value
is already cached, and returns version, source manifest and definition hashes,
abstract/special/row category and an element data frame. `core_model_cache_info()`
reports the number of cached entries. No system-wide cache, network, server
writes, or raw clinical data. The handle is for trusted local use, not a
security sandbox or durable serialization format.

Element metadata: original path, min/max, choice marker, element id, slice
name, type codes, per-type profile and target-profile arrays, raw type details,
contentReference, legacy name/nameReference. No path deduplication; DSTU2
missing modern identifiers remain missing. No constraint, profile, invariant,
terminology or choice-value semantics are executed. Consumers should implement
their own capability gates; fhirbuild remains independent pending migration
to the verified shared dependency.

The official archive CI replay attempts to read element snapshots for every
observed concrete resource of every edition, checks a small Patient and
Observation contract and logs aggregate counts. Success proves metadata
extraction only, not instance validation or clinical suitability.

### Verified element introspection evidence

[Official replay and element metadata CI run 51970815092](https://github.com/f-slg/fhircore/actions/runs/51970815092)
passed all six exact archive pin and catalog comparisons, and read every
concrete base snapshot, with a two-entry cache. Results:

| Release | Concrete snapshots read | Element metadata rows |
|---|---:|---:|
| DSTU2 | 94 | 3,536 |
| STU3 | 117 | 5,260 |
| R4 | 146 | 7,138 |
| R4B | 141 | 7,246 |
| R5 | 158 | 8,896 |
| R6 snapshot1 (experimental) | 120 | 7,113 |
| Total version-specific | 776 | 39,189 |

[R CMD check matrix 51970815101](https://github.com/f-slg/fhircore/actions/runs/51970815101)
passes Ubuntu, Windows, macOS for the same element API commit.
These are schema metadata rows, not 39,189 tested clinical scenarios.

`core_model_capabilities()` exposes separate per-version catalog,
introspection, primitive, construction, view-validation, clinical-profile
validation and conversion status. `core_versions()$implementation` retains
its historical **primitive-gate only** meaning and now has an explicit scope
column plus separate model-layer status fields. `core_capabilities()` still
gates only its original partial R4 primitive operations. In particular
R5/R6 local model access does not make their resource identity/Reference
primitive gates available, and no construction or clinical validation
capability is provided by fhircore.

### Historical UTF-8 BOM handling

Pinned DSTU2/STU3 files can contain a single leading UTF-8 BOM. Raw file
fingerprints and manifest SHA-256 remain calculated on the unchanged
bytes; the JSON parser view drops only one leading UTF-8 BOM after digest
verification. Repeated BOM, embedded NUL and non-UTF-8 byte sequences
fail closed before parsing. This avoids parser warnings without global
warning suppression or alteration of official archive fingerprints.

## Structural model comparison (development)

`core_model_diff(left_handle, right_handle, resource_type)` compares
exact verified base resource element metadata. It preserves both complete
element tables, exact source/target manifest and definition fingerprints,
abstract and special-payload categories; an exact resource name absent from
one release is added or removed, never inferred to be a rename.

Exact path and modern slice name are candidate-group identities. Each
unique pair is compared exactly; repeated path/slice groups can only be
paired by an identical unique element id. Remaining ambiguous rows are
preserved individually without positional matching. Changes include min/max,
choice flag, type codes, per-type profile/target values, raw type details,
element id and modern/legacy reference fields. Changed representation is
not proof of semantic incompatibility. No clinical equivalence is inferred.
A change row references the exact input element-table row indices so
mapping authors can review each difference explicitly.

This diff is a candidate review input for future fhirbuild transformation
profiles and the loss ledger, never a generated mapping or proof of
actual preservation/loss: actual source values, target constraints,
terminology and approved mapping decisions must be evaluated separately.
Choice paths such as value[x] remain literal schema paths and should not be
passed as instance-indexed loss ledger paths without explicit mapping.

The official structural diff CI downloads both exact pinned archive pairs
R4 4.0.1→R5 5.0.0 and DSTU2 1.0.2→STU3 3.0.2, checks archive and manifest
hashes, compares Patient and Observation with full row coverage, checks
historical Conformance removal and CapabilityStatement addition without
a rename inference. Only compact counts and selected structural rows
are logged. Independent publisher authenticity and clinical mapping
remain unverified.
