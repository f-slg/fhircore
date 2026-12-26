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

The registry listings are verified; actual imports are pending successful
runner results. The official package artifacts are not bundled or fetched on
installation. The strictest promotion gate is independent set comparison and
cross-package validation of resource-specific construction/views, followed by
independent HL7 profile and clinical validation.
