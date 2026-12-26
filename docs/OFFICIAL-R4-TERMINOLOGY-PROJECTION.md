# Exact public R4 terminology projection — experimental development

Verified [run 52019376948](https://github.com/f-slg/fhircore/actions/runs/52019376948),
job 160839901842 at code pin `429a67d2ad7d8d9bf42ba85bcd0937fdb763a607`.
Development only, based on fhircore 0.1.0.9000. Source package
`hl7.fhir.r4.core#4.0.1`, exact official archive
SHA-256 `b090bf929e1f665cf2c91583720849695bc38d2892a7c5037c56cb00817fb091`
and size 4,531,911 bytes independently matched prior observations.
No vocabulary archive is redistributed.

The archive stage fetched only the fixed public model package from the
official registry and its explicitly allowed CDN; the R adapter then
independently verifies the copied local archive and selectively reads
four fixed members before opening a local terminology handle. R source
check and official QA ran inside a verified loopback-only network namespace,
no IPv4/v6 routes, unprivileged. Ordinary tests remained fictional:
28 projection expectations, existing terminology tests and complete source
check `--as-cran --no-manual` 0 errors/warnings/notes. No term server.

## Exact source versus projected hashes

| Selected public package member | Original status | Original fingerprint | Projected fingerprint |
|---|---|---|---|
| package/CodeSystem-administrative-gender.json | active | `sha256:928e86ab4bd68d6c4d2a306f97b6c28f0ac5e5d11e1c1d5e7a72b96fa5cc3b7f` | `sha256:115765b8f660e6b711d1a6f12441134b6488b68be44f726e7f04b8651e67f517` |
| package/CodeSystem-encounter-status.json | draft | `sha256:a002d81b5713b8224dea019af6a1486ea530fe599da6e51db398ae716e549c16` | `sha256:5fb9970f0b0a892a5815237cacc1b6a6d6e403f75c929a90b52812d4fa3ab52a` |
| package/ValueSet-administrative-gender.json | active | `sha256:1248d53011e8cea03b13904a1a2996dab7cc07a59b4988518edbe58306957f6f` | `sha256:9e40220556fb5cede27d579b50c60a04b64957acaa13435b4b9fc57529a04fae` |
| package/ValueSet-encounter-status.json | draft | `sha256:3c71eae5903cd69a822966154c79000c2b6400dd614553af1942d3af00ecf527` | `sha256:8f2e7b26e4843528d20aa3f312b71be408970cef40ee317df1b965d00cadc2d0` |

Context fingerprint `sha256:76d59c587c023daf2920eb6494880b9663a7237ee86c5fd22ddf7c84b177f979`,
37 projection ledger rows. Independently obtained member hashes matched
returned raw provenance. The projected artifacts have different hashes
by design. Both CodeSystems declare complete, case-sensitive, flat
concepts. The encounter-status source status is **draft**, not promoted
to active.

## Scope of evidence

- [Administrative gender](https://hl7.org/fhir/R4/codesystem-administrative-gender.html)
  (4 exact codes) and [encounter status](https://hl7.org/fhir/R4/codesystem-encounter-status.html)
  (9 exact codes). All 13 codes present and member in their explicitly
  bound projected sets; the actual code `unknown` is present, as distinct
  from lookup status unknown. Wrong case invalid; unavailable version unknown.
- [AdministrativeGender ValueSet](https://hl7.org/fhir/R4/valueset-administrative-gender.html)
  and [EncounterStatus ValueSet](https://hl7.org/fhir/R4/valueset-encounter-status.html)
  declare entire-system inclusion and their published expansions document
  exact 4.0.1. The archive ValueSet includes omit system version (verified
  in source bytes). This adapter does **not** reinterpret unversioned
  membership generally. It requires an explicit caller-supplied exact
  business version binding to the known complete flat CodeSystem from
  the same pinned archive; reciprocal CodeSystem.valueSet identity and
  immutable ValueSet flag are verified. It records the introduced binding
  and enumeration separately. No binding means refusal, and absent ValueSet
  selection remains unknown rather than guessed.
- Omissions are reviewed documentation and artifact metadata not used by
  this narrow membership operation, e.g. workgroup/standards-status
  extensions, comments, narrative, identifiers, metadata and contact.
  The original raw artifact hash and omitted-path reasons are retained.
  This is not a semantic equivalence or lossless projection assertion.
  Unknown extensions/modifiers, hierarchy, properties, supplements,
  filters, exclusions in the selected whole-system source or expansion
  payloads are outside this adapter and fail closed.
- Lookup/membership only. No mappings, clinical profile/terminology
  completeness, authorization or national conformance claim. No SNOMED,
  LOINC, RxNorm or other licensed vocabulary downloaded, parsed or bundled.
  No real data, remote term calls, tag, release or CRAN operation.

## Usage

```r
systems <- c("administrative-gender", "encounter-status")
bindings <- setNames(rep("4.0.1", 2L),
                     paste0("http://hl7.org/fhir/", systems))
# archive is your verified, authorized local fixed model package.
result <- core_terminology_r4_spec(archive, systems,
           value_sets = systems, version_bindings = bindings)
result$artifacts
result$projection_ledger
core_terminology_lookup(result$handle,
                         "http://hl7.org/fhir/encounter-status",
                         "4.0.1", "in-progress")
core_terminology_member(result$handle,
  "http://hl7.org/fhir/ValueSet/encounter-status", "4.0.1",
  "http://hl7.org/fhir/encounter-status", "4.0.1", "in-progress")
```

See installed help `?core_terminology_r4_spec` for scope and input bounds.
The raw code and artifact metadata is derived from the public HL7
specification; no source JSON is bundled with the software.
