# fhircore <img src="man/figures/logo.png" align="right" height="120" alt="fhircore hexagonal logo" />

**Basic building blocks for working with HL7® FHIR® data in R: check the version, identify resources, classify references, fingerprint the original data and record what changes when you transform it.**

[Español](README.es.md) · [Security](SECURITY.md) · [News](NEWS.md) · [Roadmap](ROADMAP.md) · [Architecture](docs/adr/0001-shared-core.md) · [Technical evidence](docs/EVIDENCE.md)

[![MIT license](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE.md)
[![R](https://img.shields.io/badge/R-%E2%89%A5%204.1-276DC3.svg)](DESCRIPTION)
[![R-CMD-check](https://github.com/f-slg/fhircore/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/f-slg/fhircore/actions/workflows/R-CMD-check.yaml)

> **Status: 0.1.0 in preparation. Not on CRAN.** Use it only with
> fictitious data. It is not a FHIR server, a certified validator, a patient
> index or a converter.

## Contents

- [What problem it solves](#what-problem-it-solves)
- [Minimum concepts](#minimum-concepts)
- [Installation](#installation)
- [First steps](#first-steps)
- [Full walkthrough](#full-walkthrough)
- [Function reference](#function-reference)
- [How it fits with the other packages](#how-it-fits-with-the-other-packages)
- [Input and output formats](#input-and-output-formats)
- [Common errors](#common-errors)
- [Frequently asked questions](#frequently-asked-questions)
- [Security, privacy and limits](#security-privacy-and-limits)
- [Status, versions and evidence](#status-versions-and-evidence)
- [Development and tests](#development-and-tests)
- [How to cite](#how-to-cite)
- [License and trademarks](#license-and-trademarks)

## What problem it solves

Imagine that a laboratory sends you a file with a person's weight. You read it in
R, turn it into a table and save it. A month later someone asks:

- Did the table come from this file or from another one that is almost the same?
- Did the file say `72.50` or `72.5`? They look the same, but the first one shows
  a measurement with two decimals.
- Which data in the file did not reach the table?
- Which patient did the measurement point to, and on which server?

`fhircore` gives you small functions to keep a record of those answers while you
work. It does not transform the data for you: it helps you record what came in,
what it was and what changed.

**Use it when:**

- you write a script or a package that reads FHIR R4 resources and you want it to
  fail early if it gets another version;
- you need the SHA-256 fingerprint of the bytes you received;
- you want to know what kind of reference you have before you try to follow it;
- you want an ordered list of the fields that were lost or changed.

**Do not use it to:**

- validate that a resource conforms to FHIR or to a national profile;
- search, read or save data on a server;
- decide whether two records belong to the same person;
- convert between FHIR versions or from HL7 v2;
- anonymize data.

## Minimum concepts

| Term | What it means here |
|---|---|
| **FHIR** | HL7 standard for exchanging health data. It is almost always written in JSON. |
| **R4** | FHIR version 4.0.1. It is the only one accepted by the functions that read identities and references. The [model functions](#models-comparison-and-identity-by-origin) also know other editions. |
| **Resource** | A FHIR record: a patient (`Patient`), a measurement (`Observation`), a visit (`Encounter`). |
| **`resourceType` and `id`** | The type and the identifier of the record within one server. Together they form a key such as `Patient/demo-p1`. |
| **Reference** | A link from one record to another. For example, the measurement points to `Patient/demo-p1`. |
| **Contained resource** | A record stored inside another one. It is linked with `#` and its id: `#med1`. |
| **Fingerprint (SHA-256)** | A code of 64 characters computed from the bytes. If one byte changes, the fingerprint changes. |
| **Provenance** | The record of which input and which rules were used. |
| **Capability** | A named operation, such as `identity` or `reference`, that may or may not be available for a FHIR version. |

## Installation

### What you need

| Requirement | Detail |
|---|---|
| R | 4.1.0 or later |
| R packages | `digest` and `jsonlite`, which are installed automatically |
| System | Linux, Windows or macOS. `fhircore` is written only in R and is not compiled. |
| Network | Only to install. No function in the package connects to the internet. |

On Linux, they may be installed from source. In that case you need a compiler
(on Debian and Ubuntu, the `r-base-dev` package). On Windows and macOS, CRAN
usually offers them already compiled.

### Install from GitHub

```r
install.packages("remotes")
remotes::install_github("f-slg/fhircore", upgrade = "never")
```

Several commits share the number 0.1.0 until it is published. If you want to repeat your work
later, write down the commit and use it when you install:

```r
remotes::install_github("f-slg/fhircore", ref = "<sha-of-the-commit>", upgrade = "never")
```

The walkthrough examples read JSON with `jsonlite`, which is installed with
`fhircore`.

### Check the installation

```r
library(fhircore)
packageVersion("fhircore")
core_wire_fingerprint("abc")
```

```text
[1] ‘0.1.0’
[1] "sha256:ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"
```

The fingerprint of `"abc"` is a well-known SHA-256 test value. If you see
`sha256:ba7816bf...`, everything works. For help, type `?core_reference`: the
basic functions share a single page. The model functions have their own.

## First steps

Copy and paste this block. All the data are made up.

```r
library(fhircore)

patient <- list(resourceType = "Patient", id = "demo-p1")

core_identity(patient)$local_key
core_reference("Patient/demo-p1")$kind
core_wire_fingerprint('{"value":0.50}') == core_wire_fingerprint('{"value":0.5}')
```

```text
[1] "Patient/demo-p1"
[1] "relative"
[1] FALSE
```

What you see:

1. `Patient/demo-p1` is the key of the record **within its server**.
2. `relative` says that the reference has the form `Type/id`, without a server
   address.
3. `FALSE` says that `0.50` and `0.5` are not the same bytes, even though the
   number has the same value.

## Full walkthrough

You are going to receive a fictitious weight measurement, turn it into a one-row
table and keep a record of what happened.

### Step 1. Check the version before you start

```r
core_require_version("4.0.1", "identity")
core_require_version("4.0.1", "reference")
```

Nothing is printed: that is correct. The function only speaks when something
fails. If you ask for a version that the package does not support, the script
stops:

```r
core_require_version("5.0.0", "identity")
```

```text
Error: fhircore_capability_unavailable_for_version
```

### Step 2. Keep the fingerprint of what you received

Here we simulate the laboratory file. The fingerprint is computed on the bytes of
the file, before interpreting it.

```r
file <- tempfile(fileext = ".json")
text <- paste0(
  '{"resourceType":"Observation","id":"demo-o1","status":"final",',
  '"subject":{"reference":"Patient/demo-p1"},',
  '"valueQuantity":{"value":72.50,"unit":"kg"}}'
)
writeBin(charToRaw(text), file)

bytes <- readBin(file, what = "raw", n = file.size(file))
fingerprint <- core_wire_fingerprint(bytes)
fingerprint
```

```text
[1] "sha256:03b1211be93305d1bf6d6de5e5edb541a8eb8bd9c7cfe689027d6db3f3d13787"
```

Do it in this order. If you read the JSON and write it again, you no longer have
the same bytes:

```r
resource <- jsonlite::fromJSON(rawToChar(bytes), simplifyVector = FALSE)
rewritten <- as.character(jsonlite::toJSON(resource, auto_unbox = TRUE))
rewritten
core_wire_fingerprint(rewritten) == fingerprint
```

```text
[1] "{\"resourceType\":\"Observation\",\"id\":\"demo-o1\",\"status\":\"final\",\"subject\":{\"reference\":\"Patient/demo-p1\"},\"valueQuantity\":{\"value\":72.5,\"unit\":\"kg\"}}"
[1] FALSE
```

Note that `72.50` became `72.5` when it went through R.

### Step 3. Identify the record

```r
identity_of <- core_identity(resource)
str(identity_of)
```

```text
List of 4
 $ version      : chr "4.0.1"
 $ resource_type: chr "Observation"
 $ id           : chr "demo-o1"
 $ local_key    : chr "Observation/demo-o1"
```

`local_key` distinguishes records within one server. Another hospital may also
have an `Observation/demo-o1` that has nothing to do with this one.

### Step 4. See what it points to

```r
link <- core_reference(resource$subject)
str(link)
```

```text
List of 4
 $ kind         : chr "relative"
 $ resource_type: chr "Patient"
 $ id           : chr "demo-p1"
 $ version_id   : NULL
```

The function classifies the link. It does not check that the patient exists.

With several references, you can make a table:

```r
links <- c("Patient/demo-p1", "Patient/demo-p1/_history/2", "#med1",
           "https://example.invalid/fhir/Patient/9")
kind <- vapply(links, function(x) core_reference(x)$kind, character(1))
data.frame(link = links, kind = unname(kind))
```

```text
                                    link               kind
1                        Patient/demo-p1           relative
2             Patient/demo-p1/_history/2 relative_versioned
3                                  #med1          contained
4 https://example.invalid/fhir/Patient/9      absolute_http
```

### Step 5. Do your transformation

This part is yours. `fhircore` neither does it nor supervises it.

```r
row <- data.frame(
  measurement = identity_of$local_key,
  patient     = paste(link$resource_type, link$id, sep = "/"),
  weight      = resource$valueQuantity$value
)
row
```

```text
          measurement         patient weight
1 Observation/demo-o1 Patient/demo-p1   72.5
```

### Step 6. Record what was preserved and what was not

Declare, field by field, what happened. The table has no column for the status or
for the unit, and the weight lost a trailing zero.

```r
report <- core_loss_report(
  path = c("Observation.id", "Observation.subject.reference",
           "Observation.valueQuantity.value", "Observation.valueQuantity.unit",
           "Observation.status"),
  code = c("copied", "copied", "decimal_scale_changed", "no_column", "no_column"),
  status = c("preserved", "preserved", "normalized", "unmapped", "unmapped")
)
report
```

```text
                             path                  code     status
1                  Observation.id                copied  preserved
2   Observation.subject.reference                copied  preserved
3 Observation.valueQuantity.value decimal_scale_changed normalized
4  Observation.valueQuantity.unit             no_column   unmapped
5              Observation.status             no_column   unmapped
```

### Step 7. Decide whether you can go on

`core_assert_no_reported_loss()` is a strict gate. It stops the process if any
field is not `preserved`, even if only its format changed.

```r
core_assert_no_reported_loss(report)
```

```text
Error: fhircore_non_preserved_fields_reported
```

See which rows cause it:

```r
report[report$status != "preserved", ]
```

```text
                             path                  code     status
3 Observation.valueQuantity.value decimal_scale_changed normalized
4  Observation.valueQuantity.unit             no_column   unmapped
5              Observation.status             no_column   unmapped
```

You decide: add columns for the unit and the status, keep the weight as text, or
accept the loss and leave it in writing. This package does not make that
decision.

### Step 8. Save the provenance

`mapping` is a text (or bytes) that describes your rules. The most useful choice
is the content of the script that did the transformation.

```r
provenance <- core_provenance(bytes, mapping = "weight-to-table v1")
str(provenance)
provenance$input_fingerprint == fingerprint

record <- list(provenance = provenance, report = report)
target <- tempfile(fileext = ".rds")
saveRDS(record, target)
identical(readRDS(target), record)
```

```text
List of 4
 $ contract           : chr "fhircore/provenance/1"
 $ fhir_version       : chr "4.0.1"
 $ input_fingerprint  : chr "sha256:03b1211be93305d1bf6d6de5e5edb541a8eb8bd9c7cfe689027d6db3f3d13787"
 $ mapping_fingerprint: chr "sha256:a78958cde7a127e32c2fa7c8214f19d392fb4cb2b44141c5132c44cdbbe112a9"
[1] TRUE
[1] TRUE
```

If someone questions the origin of the table tomorrow, compute the fingerprint of
the file again and compare it with `input_fingerprint`.

## Function reference

The package exports 28 functions. The nine basic ones are in this table. The other
19 are in [Models, comparison and identity by origin](#models-comparison-and-identity-by-origin).

| Function | What it is for | What it returns |
|---|---|---|
| [`core_versions()`](#core_versions) | See the FHIR versions the package knows | `data.frame` with 7 rows |
| [`core_capabilities()`](#core_capabilities) | See which operation is available in each version | `data.frame` with 56 rows |
| [`core_require_version()`](#core_require_version) | Stop the script if the version is not suitable | The version, without printing it |
| [`core_identity()`](#core_identity) | Get the type, id and key of a resource | List |
| [`core_reference()`](#core_reference) | Classify a reference | List |
| [`core_wire_fingerprint()`](#core_wire_fingerprint) | Compute the SHA-256 fingerprint | Text |
| [`core_provenance()`](#core_provenance) | Join the version, the input fingerprint and the rules fingerprint | List |
| [`core_loss_report()`](#core_loss_report) | Declare what happened to each field | `data.frame` |
| [`core_assert_no_reported_loss()`](#core_assert_no_reported_loss) | Stop the script if something was not preserved | `TRUE`, without printing it |

### `core_versions()`

It has no arguments. It lists the versions that the package recognizes.

```r
core_versions()[, c("release", "version", "upstream_status", "implementation")]
```

```text
  release         version upstream_status             implementation
1   DSTU1          0.0.82       published             legacy_planned
2   DSTU2           1.0.2       published                    planned
3    STU3           3.0.2       published                    planned
4      R4           4.0.1       published         partial_primitives
5     R4B           4.3.0       published                    planned
6      R5           5.0.0       published                    planned
7      R6 6.0.0-snapshot1        snapshot experimental_metadata_only
```

| Column | Content |
|---|---|
| `release` | Short name, from `DSTU1` to `R6` |
| `version` | Exact number. It is the value that `version` arguments accept |
| `upstream_status` | State of the specification: `published` or `snapshot` |
| `implementation` | What the package does with it. Only R4 has something done (`partial_primitives`) |
| `specification` | Address of the specification |
| The rest | What the package offers for models of that edition. It does not build resources or validate profiles in any |

### `core_capabilities()`

It has no arguments. It crosses the seven versions with eight operations. To see
only what works:

```r
capabilities <- core_capabilities()
subset(capabilities, available, c(version, capability, available))
unique(capabilities$capability[!capabilities$capability %in%
                                 capabilities$capability[capabilities$available]])
```

```text
   version       capability available
4    4.0.1         identity      TRUE
11   4.0.1        reference      TRUE
18   4.0.1 wire_fingerprint      TRUE
25   4.0.1       provenance      TRUE
32   4.0.1      loss_report      TRUE
[1] "profile_validation" "conversion"         "hl7v2_parser"
```

The last line shows the operations that are on the list but are **not
implemented** in any version.

### `core_require_version()`

| Argument | Accepts | Default |
|---|---|---|
| `version` | A text with the exact number: `"4.0.1"`. The short name `"R4"` is not valid | `"4.0.1"` |
| `capability` | One operation from `core_capabilities()` | `"identity"` |

It returns the version invisibly, or stops with an error.

```r
v <- core_require_version("4.0.1", "loss_report")
v
```

```text
[1] "4.0.1"
```

### `core_identity()`

| Argument | Accepts | Default |
|---|---|---|
| `resource` | A named list, such as the one from `jsonlite::fromJSON(x, simplifyVector = FALSE)`. It must have `resourceType` and `id` | Required |
| `version` | `"4.0.1"` | `"4.0.1"` |

It returns a list with `version`, `resource_type`, `id` and `local_key`.

Rules it checks:

- `resourceType` starts with a capital and has only unaccented letters and digits;
- `id` has 1 to 64 characters: unaccented letters, digits, dot and hyphen;
- every element of the list has a name and no name is repeated.

It does not check that the type exists in FHIR. This example passes, although
`Banana` is not a resource:

```r
core_identity(list(resourceType = "Banana", id = "demo-1"))$local_key
```

```text
[1] "Banana/demo-1"
```

### `core_reference()`

| Argument | Accepts | Default |
|---|---|---|
| `reference` | A text, such as `"Patient/demo-p1"`, or a list shaped like a FHIR `Reference` (`reference`, `type`, `identifier`, `display`) | Required |
| `version` | `"4.0.1"` | `"4.0.1"` |

It returns a list with `kind`, `resource_type`, `id` and `version_id`. Fields that
cannot be known are `NULL`.

| `kind` | Example | Data it fills in |
|---|---|---|
| `relative` | `Patient/demo-p1` | type and id |
| `relative_versioned` | `Patient/demo-p1/_history/2` | type, id and version |
| `contained` | `#med1` | id |
| `container` | `#` | none |
| `absolute_http` | `https://example.invalid/fhir/Patient/9` | none |
| `urn_uuid` | `urn:uuid:00000000-0000-0000-0000-000000000001` | none |
| `urn_oid` | `urn:oid:2.16.840.1` | none |
| `logical_identifier` | list with `identifier$value` and without `reference` | none |
| `display_only` | list that only has `display` | none |

```r
str(core_reference("Patient/demo-p1/_history/2"))
core_reference(list(identifier = list(value = "FICTITIOUS-001")))$kind
core_reference(list(display = "Example person"))$kind
```

```text
List of 4
 $ kind         : chr "relative_versioned"
 $ resource_type: chr "Patient"
 $ id           : chr "demo-p1"
 $ version_id   : chr "2"
[1] "logical_identifier"
[1] "display_only"
```

A full address is left undivided on purpose. The package cannot know whether that
server is yours, so it gives you neither a type nor an id:

```r
is.null(core_reference("https://example.invalid/fhir/Patient/9")$id)
```

```text
[1] TRUE
```

If the list includes `type`, it must match the type of a relative reference. The
name or its official address are both valid:

```r
core_reference(list(
  reference = "Patient/demo-p1",
  type = "http://hl7.org/fhir/StructureDefinition/Patient"
))$kind
```

```text
[1] "relative"
```

For absolute and contained references, `type` is not compared with the target.

### `core_wire_fingerprint()`

| Argument | Accepts | Default |
|---|---|---|
| `payload` | Bytes (`raw`) or a single text. Text is converted to UTF-8 | Required |

It returns `sha256:` followed by 64 characters. Use bytes whenever you can: then
the fingerprint does not depend on how you read the text.

```r
core_wire_fingerprint(charToRaw("abc")) == core_wire_fingerprint("abc")
```

```text
[1] TRUE
```

For a file, read its bytes with `readBin(file, "raw", n = file.size(file))`. If
you pass the path, you get the fingerprint of the name, not of the content.

### `core_provenance()`

| Argument | Accepts | Default |
|---|---|---|
| `payload` | Bytes or text of the input | Required |
| `mapping` | Bytes or text that describes your rules | Required |
| `version` | `"4.0.1"` | `"4.0.1"` |

It returns a list with `contract` (the name and number of the format of this
record), `fhir_version`, `input_fingerprint` and `mapping_fingerprint`. It does
not store a date, a user or the data. Add them yourself if you need them.

```r
names(core_provenance("input", "rules v1"))
```

```text
[1] "contract"            "fhir_version"        "input_fingerprint"
[4] "mapping_fingerprint"
```

### `core_loss_report()`

| Argument | Accepts | Default |
|---|---|---|
| `path` | Field paths, such as `"Patient.name[0].family"` or `"Observation.value[x]"` | `character()` |
| `code` | A short reason: starts with a lowercase letter, then lowercase letters, digits or `_`; at most 64 characters | `character()` |
| `status` | `"preserved"`, `"normalized"`, `"unmapped"` or `"lost"` | `character()` |

The three vectors must have the same length: values are not recycled. It returns a
`data.frame` with those three columns.

The package only fixes the names of the statuses. A practical way to use them:

| `status` | Use it when |
|---|---|
| `preserved` | The value arrived unchanged |
| `normalized` | It arrived, but its form changed: `72.50` became `72.5` |
| `unmapped` | It had no place in the target |
| `lost` | It had a place, but did not arrive |

Paths accept neither spaces nor free text. That lowers the risk of copying a
clinical value into the report, but does not remove it: do not write names or
identifiers in `path` or `code`.

### `core_assert_no_reported_loss()`

| Argument | Accepts | Default |
|---|---|---|
| `report` | A `data.frame` with the columns `path`, `code` and `status`, in that order | Required |

It returns `TRUE` invisibly if everything is `preserved`.

```r
ok <- core_assert_no_reported_loss(
  core_loss_report("Patient.id", "copied", "preserved")
)
ok
```

```text
[1] TRUE
```

An empty report also passes. That means "nobody declared changes", not "it was
checked that there are none":

```r
isTRUE(core_assert_no_reported_loss(core_loss_report()))
```

```text
[1] TRUE
```

### Models, comparison and identity by origin

These 19 functions were added in 0.1.0. They describe models and keys. None of
them builds resources, validates a record or converts between versions.

| Function | What it is for | What it needs |
|---|---|---|
| `core_model_releases()` | See the seven FHIR editions and their official package | Nothing |
| `core_observed_model_catalog(version)` | List the resource types of an edition | Nothing: the list comes with the package |
| `core_dstu1_catalog()` | List the types of the historical DSTU1 edition | Nothing |
| `core_model_capabilities()` | See which model operation is available in each edition | Nothing |
| `core_model_manifest(directory)` | Compute the fingerprint of a folder of official models | The official package, already unpacked |
| `core_import_models(directory, version, expected_manifest)` | Check the folder and list its resources and data types | The folder and its fingerprint |
| `core_assert_model_inventory(catalog, expected_types)` | Stop if the types are not the expected ones | The result of `core_import_models()` |
| `core_model_open(directory, version, expected_manifest)` | Open a folder to query it | The folder and its fingerprint |
| `core_model_elements(handle, resource_type)` | See the fields of a resource | An open model |
| `core_model_datatypes(handle)` | List the data types | An open model |
| `core_model_datatype_elements(handle, datatype)` | See the fields of a data type | An open model |
| `core_model_cache_info(handle)` | See how many definitions are kept in memory | An open model |
| `core_model_diff(left_handle, right_handle, resource_type)` | Compare a resource between two editions | Two open models |
| `core_scoped_identity_ledger(resources, source_scope)` | Give keys that include the origin and point out repeated ones | Resources and an origin for each one |
| `core_scoped_reference(reference, source_scope)` | The same for a reference (R4 only) | A reference and its origin |
| `core_identity_index(resources, scope)` | Find repeated keys within each origin (R4 only) | Resources and an origin for each one |
| `core_reference_type(reference, expected_type)` | Check that a relative reference points to the expected type | A reference |
| `core_standard_registry()` | See the HL7 formats that the package knows by name | Nothing |
| `core_transform_contract(...)` | Record source, target and fingerprint of some rules | Names from the registry. It does not run anything |

#### Which types exist

`core_identity()` accepts any well-formed name. To know whether the type exists,
check it against the catalogue:

```r
types <- core_observed_model_catalog("4.0.1")
table(types$category)
c("Patient", "Banana") %in% types$resource_type
```

```text

       abstract    row_resource special_payload
              2             143               3
[1]  TRUE FALSE
```

#### Reading an official model

The package does not include or download the HL7 definitions. Download the official
package of your edition from the address in `core_model_releases()$registry` and
unpack it. If you already use the HL7 tools, it is usually in `~/.fhir/packages`.

The first time, compute the fingerprint and **write it down**. Next times, pass the
one you wrote down: if a file changed, the function stops.

```r
folder <- "~/.fhir/packages/hl7.fhir.r4.core#4.0.1/package"
manifest <- core_model_manifest(path.expand(folder))
model <- core_model_open(path.expand(folder), "4.0.1", manifest$fingerprint)

patient <- core_model_elements(model, "Patient")$elements
nrow(patient)
patient[patient$path %in% c("Patient.birthDate", "Patient.deceased[x]"),
        c("path", "min", "max", "choice")]
patient$type_codes[[which(patient$path == "Patient.deceased[x]")]]
```

```text
[1] 45
                  path min max choice
15   Patient.birthDate   0   1  FALSE
16 Patient.deceased[x]   0   1   TRUE
[1] "boolean"  "dateTime"
```

With two editions open you can see how much a resource changed:

```r
folder5 <- path.expand("~/.fhir/packages/hl7.fhir.r5.core#5.0.0/package")
model5 <- core_model_open(folder5, "5.0.0", core_model_manifest(folder5)$fingerprint)
core_model_diff(model, model5, "Encounter")$counts
```

```text

unchanged   changed     added   removed ambiguous
       36         6        27        31         0
```

`changes` has one row per field. A removed field is not the same as a renamed one:
the function does not guess equivalences. `ambiguous` means it could not pair the
fields and you must look at them.

#### Data from several places

Two hospitals can use the same id for different people. The ledger adds the origin
to the key and warns you when the short key appears in more than one:

```r
p <- list(resourceType = "Patient", id = "1")
ledger <- core_scoped_identity_ledger(list(p, p), c("hospital-a", "hospital-b"))
ledger[, c("source_scope", "local_key", "logical_key")]
ledger$cross_source_local_ambiguity
```

```text
  source_scope local_key                logical_key
1   hospital-a Patient/1 hospital-a|4.0.1|Patient/1
2   hospital-b Patient/1 hospital-b|4.0.1|Patient/1
[1] TRUE TRUE
```

Use a neutral label as origin, never a patient's name or number.
`patient_equivalence_established` is always `FALSE`: the package does not decide
whether two records are the same person.

## How it fits with the other packages

The workflow, with what `fhircore` does and what you do:

```mermaid
flowchart LR
  A["Bytes received"] --> B["Fingerprint<br/>core_wire_fingerprint"]
  A --> C["Read the JSON<br/>(your code)"]
  C --> D["Identity and links<br/>core_identity, core_reference"]
  D --> E["Transform<br/>(your code)"]
  E --> F["Report of changes<br/>core_loss_report"]
  F --> G{"All preserved?"}
  B --> H["Provenance<br/>core_provenance"]
  G -->|yes| H
  G -->|no| I["Error: review"]
```

It is one of the seven independent packages of the same family:

| Package | What it is for |
|---|---|
| **fhircore** | Versions, identity, references, fingerprints and reports of changes |
| [fhirviews](https://github.com/f-slg/fhirviews) | FHIR client, tables with SQL on FHIR and construction of R4 resources |
| [fhirbuild](https://github.com/f-slg/fhirbuild) | Build linked R4 resources from several tables |
| [fhiretl](https://github.com/f-slg/fhiretl) | Load NDJSON into SQLite in a repeatable way |
| [fhirsafe](https://github.com/f-slg/fhirsafe) | Pseudonymize R4 resources and measure re-identification risk |
| [fhircdm](https://github.com/f-slg/fhircdm) | Experimental previews from FHIR to common data models, such as OMOP |
| [fhirstack](https://github.com/f-slg/fhirstack) | Check which packages of the family you have and whether they are compatible |

`fhircore` does not depend on any of the others. In this version, the others do
not depend on it either: using it as a common base is a plan, not something done.
The [architecture decision](docs/adr/0001-shared-core.md) explains why.

## Input and output formats

**Input.** A FHIR resource already read as an R list, or its original text or
bytes. This is the fragment from the walkthrough, exactly as it arrived:

```json
{"resourceType":"Observation","id":"demo-o1","status":"final","subject":{"reference":"Patient/demo-p1"},"valueQuantity":{"value":72.50,"unit":"kg"}}
```

**Output.** Ordinary R lists, texts and `data.frame` objects. The package does not
write files. If you want the provenance as JSON, convert it yourself:

```r
cat(jsonlite::toJSON(provenance, auto_unbox = TRUE, pretty = TRUE))
```

```text
{
  "contract": "fhircore/provenance/1",
  "fhir_version": "4.0.1",
  "input_fingerprint": "sha256:03b1211be93305d1bf6d6de5e5edb541a8eb8bd9c7cfe689027d6db3f3d13787",
  "mapping_fingerprint": "sha256:a78958cde7a127e32c2fa7c8214f19d392fb4cb2b44141c5132c44cdbbe112a9"
}
```

And the report of changes, as CSV:

```r
write.csv(report, row.names = FALSE)
```

```text
"path","code","status"
"Observation.id","copied","preserved"
"Observation.subject.reference","copied","preserved"
"Observation.valueQuantity.value","decimal_scale_changed","normalized"
"Observation.valueQuantity.unit","no_column","unmapped"
"Observation.status","no_column","unmapped"
```

## Common errors

The errors are fixed codes, so that a script can recognize them. They do not
include your data.

| Message | Cause | Solution |
|---|---|---|
| `fhircore_unknown_or_unpinned_version` | You wrote `"R4"` or another version that is not on the list | Use the exact number: `"4.0.1"` |
| `fhircore_capability_unavailable_for_version` | The version exists, but the operation is not implemented in it (for example, `"5.0.0"`) | Use `"4.0.1"` and an operation with `available = TRUE` |
| `fhircore_unknown_capability` | The name of the operation does not exist | Look it up in `core_capabilities()` |
| `fhircore_invalid_version_or_capability` | The argument is not a single text; for example, `4` instead of `"4.0.1"` | Pass a text in quotes |
| `fhircore_invalid_resource_identity` | `resourceType` or `id` is missing, the id is not text or has characters that are not allowed, or you passed the JSON without reading it | Read the JSON with `simplifyVector = FALSE` and check the id |
| `fhircore_unsupported_reference_syntax` | The reference has no known form: `"123"`, `"patient/1"` or a search such as `"Patient?identifier=1"` | Write `Type/id`, with an initial capital |
| `fhircore_invalid_reference` | It is empty, is `NA`, has spaces, ends in `/`, or the list has no useful data | Check the source value; set aside rows without a reference first |
| `fhircore_invalid_contained_reference` | The id after `#` has characters that are not allowed, such as `_` | Use letters, digits, dots or hyphens |
| `fhircore_invalid_absolute_reference` | The address carries a user and password, or a port outside 1 to 65535 | Remove the credentials and correct the port |
| `fhircore_invalid_reference_type` | `type` is empty, is not text or has spaces | Correct `type` or remove it from the list |
| `fhircore_reference_type_mismatch` | `type` says one thing and the reference another: `Device` and `Patient/1` | Find out which one is right; do not delete it without looking |
| `fhircore_wire_payload_must_be_raw_or_text` | You passed a list or several texts | Pass the original bytes or a single text |
| `fhircore_text_payload_not_convertible_supply_raw` | The text cannot be converted to UTF-8 | Read the file with `readBin()` and pass the bytes |
| `fhircore_supply_raw_for_binary_payload` | The text is marked as `bytes` in R | Pass the bytes (`raw`) |
| `fhircore_invalid_loss_report` | Vectors of different length, a status that does not exist, a code with capitals or spaces, or columns in another order | Compare with the rules of [`core_loss_report()`](#core_loss_report) |
| `fhircore_non_preserved_fields_reported` | The report has fields that are not `preserved` | Look at `report[report$status != "preserved", ]` and decide |

To go on with the other rows when one fails, capture the code:

```r
check <- function(x) {
  tryCatch(core_reference(x)$kind, error = function(e) conditionMessage(e))
}
vapply(c("Patient/demo-p1", "123", "Patient/demo p1"), check, character(1),
       USE.NAMES = FALSE)
```

```text
[1] "relative"
[2] "fhircore_unsupported_reference_syntax"
[3] "fhircore_invalid_reference"
```

## Frequently asked questions

**Does it validate my resources?**
No. It checks the form of a few items: type, id and references. To validate, use
the official HL7 validator or another one configured for your environment.

**Why does `core_reference()` not support R5?**
Because the identity and reference functions have only been written and tested for
R4. You can read and compare the R5 models. The package
prefers to stop rather than give you an untested result.

**Can I use `local_key` to join data from two hospitals?**
Not directly. `Patient/1` may exist in both and be different people. Use
`core_scoped_identity_ledger()`, which adds the origin to the key.

**Does the fingerprint protect the patient's identity?**
No. Anyone who has the same file, or can guess its content, gets the same
fingerprint. Treat it as potentially sensitive.

**Do two files with the same data have the same fingerprint?**
Only if they are equal byte by byte. A space, another field order or a final line
break changes it.

**Is the report of changes filled in automatically?**
No. It contains what you declare. If you forget a field, the package does not
notice.

**Does it connect to any server?**
No. Not even when it classifies an `https://` address.

**Is it related to the Android FHIR Core project?**
No. It is an R package independent of OpenSRP FHIR Core.

## Security, privacy and limits

- **Fictitious data only.** This is a development version, not approved for
  clinical or production use.
- **It does not anonymize.** Ids, keys and fingerprints may help to recognize
  someone. Protect provenance records as you would protect the data.
- **It does nothing on the network** and writes no files.
- **It checks form, not meaning.** `core_identity()` does not check that the
  resource type exists. No function checks required fields, codes or profiles.
- **It does not resolve references.** A `relative` reference may point to a record
  that does not exist.
- **The check of addresses is partial.** It looks at the server name and the port.
  It does not confirm that the whole address is valid or that there is a FHIR
  server. Domains with non-ASCII letters are rejected.
- **Reports of changes are declarations.** Having no declared losses does not
  prove that the transformation is correct.
- **The interface may change** before the first stable version.

Do not publish real data, passwords or private addresses in issues. To report a
security problem, read [SECURITY.md](SECURITY.md).

## Status, versions and evidence

| Version | Where it is | Situation |
|---|---|---|
| **0.1.0** | The code that comes with this README | In preparation. 28 functions |
| 0.0.0.9000 | Earlier commits | Development. Nine functions, R4 only |

No version has been submitted to CRAN. The 0.1.0 joins the
[`af19c2e`](https://github.com/f-slg/fhircore/tree/af19c2e66c9910ada47d05b273dc464cea5b518f)
candidate with later fixes. The figures and CI runs in
[docs/EVIDENCE.md](docs/EVIDENCE.md) belong to that candidate, without the fixes,
and prove nothing about other commits.

The changes in this version are in [NEWS.md](NEWS.md) and the plans in
[ROADMAP.md](ROADMAP.md).

## Development and tests

With the repository cloned, from the folder that contains it:

```sh
R CMD build fhircore
R CMD check --no-manual fhircore_0.1.0.tar.gz
```

You need `digest`, `jsonlite` and `testthat` (3.0.0 or later). The repository's GitHub Actions
workflow is configured to run the same check on Linux, Windows and macOS.

| Folder | Content |
|---|---|
| `R/core.R` | The nine basic functions |
| `R/model*.R` | Reading and comparison of models |
| `R/contract.R`, `R/scoped-identity.R` | Registry of formats and identity by origin |
| `tools/` | Checks with the official packages. Not installed |
| `tests/testthat/` | Tests with made-up data |
| `inst/examples/synthetic.R` | A short example that is installed with the package |
| `docs/` | Architecture and technical evidence |

To contribute, read [CONTRIBUTING.md](CONTRIBUTING.md). Open an issue with the
version, a fictitious input and what you expected. Add tests to every change.

## How to cite

Use the data in [CITATION.cff](CITATION.cff) and give the exact commit, because the
number 0.1.0 does not yet identify a single version:

> Salas Guerrero, R. F. *fhircore: Shared Version and Identity Primitives for FHIR
> Workflows*. R package, version 0.1.0, commit "sha".
> <https://github.com/f-slg/fhircore>

## License and trademarks

[MIT](LICENSE.md) for original software and documentation. Included FHIR names and
release metadata are attributed to Health Level Seven International's CC0
specification metadata. Other HL7 specification and model artifacts remain subject
to their own applicable terms.

HL7® and FHIR® are registered trademarks of Health Level Seven International; use
does not constitute endorsement, certification or affiliation. Written permission
for the proposed package naming and the remaining maintainer release checks are
pending ([preflight checklist](https://github.com/f-slg/fhircore/blob/af19c2e66c9910ada47d05b273dc464cea5b518f/cran-comments.md)).
