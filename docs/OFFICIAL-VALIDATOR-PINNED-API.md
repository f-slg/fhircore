# Official R4 validator 7.0.11: pinned-library replay, not CLI equivalence

The prior exact CLI replay [51986349377](https://github.com/f-slg/fhircore/actions/runs/51986349377) failed at engine initialization, not resource validation. All five locked archive hashes and exact official JAR SHA-256 had matched, and the network namespace correctly blocked resolution of unversioned `hl7.terminology#null`. The run also reported a mutation of the archived package's derived `.index.json`.

## Exact primary source diagnosis

- [ValidationService.java 7.0.11](https://github.com/hapifhir/org.hl7.fhir.core/blob/7.0.11/org.hl7.fhir.validation/src/main/java/org/hl7/fhir/validation/service/ValidationService.java#L741-L751) unconditionally loads generic `hl7.terminology` and (for R4) generic `hl7.fhir.uv.extensions` through the CLI orchestration, independently of selected exact versioned packages. [IgLoader.java](https://github.com/hapifhir/org.hl7.fhir.core/blob/7.0.11/org.hl7.fhir.validation/src/main/java/org/hl7/fhir/validation/IgLoader.java#L128-L164) delegates unresolved package sources to the package cache manager. No fictitious alias, placeholder terminology archive, master package download or unversioned resolution is allowed here.
- The public [ValidationEngineBuilder.fromSource](https://github.com/hapifhir/org.hl7.fhir.core/blob/7.0.11/org.hl7.fhir.validation/src/main/java/org/hl7/fhir/validation/ValidationEngine.java#L447-L501) provides an official programmatic entry point to the same validator engine, with explicit versioned THO and extension options. The public [validate testing entry point](https://github.com/hapifhir/org.hl7.fhir.core/blob/7.0.11/org.hl7.fhir.validation/src/main/java/org/hl7/fhir/validation/ValidationEngine.java#L659-L666) returns a genuine OperationOutcome. This isolated test uses that public API against the **same five byte-locked versioned packages** and exact JAR, with no patched validator or clinical logic. It does not claim that the CLI's unversioned master-package orchestration has been made offline-compatible.
- [NpmPackage.indexFolder](https://github.com/hapifhir/org.hl7.fhir.core/blob/7.0.11/org.hl7.fhir.utilities/src/main/java/org/hl7/fhir/utilities/npm/NpmPackage.java#L1010-L1044) rebuilds `.index.json` and `.index.db` as derived metadata. [BaseWorkerContext.connectToOidSource](https://github.com/hapifhir/org.hl7.fhir.core/blob/7.0.11/org.hl7.fhir.standalone/src/main/java/org/hl7/fhir/standalone/context/BaseWorkerContext.java) may derive `.oid-map-2.db`. The replay preserves an independent verified master and requires every original non-index file in the working cache to remain byte-identical. Only these exact derived names inside existing package folders and the documented top-level `packages.ini` may change/appear; new package directories, removed original files or other modified source bytes fail the gate. The verified master itself must remain unchanged.
- [ManagedWebAccess](https://github.com/hapifhir/org.hl7.fhir.core/blob/7.0.11/org.hl7.fhir.utilities/src/main/java/org/hl7/fhir/utilities/http/ManagedWebAccess.java) exposes the official prohibited web-access policy. The wrapper selects it, and the OS network namespace still enforces loopback-only/no routes before both compilation and validation. No remote terminology resolution. No new terminology archive or proprietary code set beyond the previously byte-locked five public HL7 packages is acquired.

The previously locked cache includes official core R4 4.0.1, XVER 0.1.0, THO R4 6.2.0, extension R4 5.4.1 and its THO R4 7.5.0 dependency. The official validator JAR SHA-256 is `db028266d7aab261abd72b586aa24e9846600e67f5337439d04a1e2d312ba4ec`. Observed archive hashes are reproducibility locks, not publisher signature attestations.

## Test scope

Compile the small wrapper against the verified official JAR in an isolated namespace, explicitly build R4 with versioned packages, disable terminology server, verify exact loaded package set before/after, run exactly the prior five synthetic fixtures (including the separate Parameters container without actual operation execution). Record actual OperationOutcome severities and negative-control locations; require two structural positives and two resource-level negative controls. No clinical validation, terminology-server conformance, profile/IG certification, production data, or server calls. Parameters is reported separately: generic base container validation cannot establish valid invocation of an actual operation. Delete all caches and outcomes after CI; no artifact publication. This is one bounded attempt with no fallback to network or unverified packages.


## Observed result (exact tested commit 4e7672cd0fb75234d18e3400642682df08a9fefc)

[Run 51999509811](https://github.com/f-slg/fhircore/actions/runs/51999509811), job 160776162524: the official library initialized and **engine process returned 0**, confirmed exact R4 4.0.1, all five exact versioned package IDs loaded and no terminology server. The compile and validation launches both verified a loopback-only network namespace without routes. The immutable master retained all 14,976 archived files; all original non-index working-copy bytes remained identical. There were only eight documented derived changes (package index JSON files and packages.ini). No generic unversioned master resolution or new archive was needed.

Actual machine-readable OperationOutcome severities:

| Synthetic control | fatal | error | warning | information | Independent finding |
|---|---:|---:|---:|---:|---|
| Patient | 0 | 0 | 2 | 0 | No resource error; synthetic identifier-system URL and narrative warnings |
| Observation | 0 | 1 | 3 | 0 | Standalone subject reference cannot be resolved; narrative, performer and effective time warnings |
| Parameters | 0 | 0 | 0 | 1 | Generic container produced informational All OK; no actual operation invoked or validated |
| Observation missing component code | 0 | 2 | 3 | 0 | Unresolved subject plus independently reported missing required component.code |
| Patient unknown field | 0 | 1 | 2 | 0 | Independently reported unknown property |

The CI gate is **RED**, specifically because the unchanged standalone Observation positive control emitted a referential error. This is an actual validator issue, not an initialization or package-cache failure. Both intentional structural negatives emitted the expected resource-level errors. Do not silently ignore the unresolved reference: a distinct closed synthetic Patient+Observation Bundle or explicitly supplied local reference fixture would be a separate future control. The original outcomes remain as observed. No terminology server, clinical conformance, operation-level Parameters approval or certification is inferred. No additional attempt was made.

A documentation-only follow-up records this result without changing the tested Java/Python suite. The exact tested program remains at the commit above.
