# Official R4 Validator: closed synthetic collection Bundle control

Prior [pinned-library replay 51999509811](https://github.com/f-slg/fhircore/actions/runs/51999509811) at exact commit `4e7672cd0fb75234d18e3400642682df08a9fefc` initialized the official Validator 7.0.11 engine offline and reported genuine OperationOutcomes. It intentionally failed the standalone Observation positive gate because its subject `Patient/DEMO-P` could not be resolved. [Original observations](OFFICIAL-VALIDATOR-PINNED-API.md) remain unchanged, including the generic Parameters informational success (not a validated actual operation invocation; independent HAPI operation handling can differ).

This separate bounded control places the **same** prior synthetic Patient and Observation resources in a R4 collection Bundle, retaining the Observation relative reference exactly. The negative is the same collection using the original Observation with component.code removed. No repair to the original standalone fixture is made.

Official [FHIR R4 Bundle resource identity/reference resolution](https://hl7.org/fhir/R4/bundle.html#references) explains that a relative Type/id reference can be expanded using the RESTful entry fullUrl root. The two unique absolute fullUrls share the synthetic `https://example.invalid/fhir/` root, with exact Patient and Observation types and IDs. Both entries contain resources, consistent with a collection. No actual URL is contacted, no transaction performed, and no reference suppression/downgrade or artificial resolver/cache resource is added.

Same verified five-package master bytes, same official JAR SHA-256, same no-terminology-server setting, same checked namespace and ManagedWebAccess prohibition, same strict package/derived-index guard and independent source hashes as prior replay. Only the two closed-Bundle cases run in this branch. The positive must have no fatal/error or unresolved subject diagnostic; the negative must have an independently reported missing component-code error and no unresolved subject diagnostic. All actual warnings remain visible. One bounded execution, no fallback. No clinical certification or model/operation-profile guarantee.


## Observed result (exact tested commit accac67a29b9a84cd4c9aacd2ecf48dca400e627)

[CI run 51999873395](https://github.com/f-slg/fhircore/actions/runs/51999873395), job 160777332923: **PASS**. Official validator library engine exited 0; selected R4 4.0.1 and all five exact pinned packages, no terminology server. Both compile and validation used the verified loopback-only namespace; original master 14,976 files and all original non-index working bytes were unchanged. Eight documented derived package-index/cache metadata changes only.

| Closed collection fixture | fatal | error | warning | information | Finding |
|---|---:|---:|---:|---:|---|
| Patient + Observation | 0 | 0 | 5 | 0 | Relative subject reference resolves locally; no resource errors. |
| Same collection, Observation missing component.code | 0 | 1 | 5 | 0 | Exact required component.code error; subject resolves locally. |

The five warnings in each fixture are preserved: unknown synthetic identifier-system URL, narrative best-practice warnings for Patient and Observation, and Observation performer/effective-time recommendations. No unresolved subject diagnostic occurred in either fixture. The earlier standalone Observation error remains an accurate independent test of incomplete local reference context; the earlier generic Parameters result remains distinct from actual operation-level validation. No clinical certification, profile/terminology-server conformance or live interoperation is implied.

Synthetic positive fixture SHA-256 `ef8f398fa8bb9f69a24b7991404a1c5ab95ee59a2673ee2424e12acc30758311`, outcome `7fd412b356ecedac35cf80a6cbb3eb2a1c5b42817f9be167cf7bf773d7ef10f9`. Synthetic negative fixture SHA-256 `0857e2d5c72ed7ff888a8116eb6fdfd06a30fbb5e91efdb18f4f63b75278244f`, outcome `13975d493f20d0b2d69db4a320ec40a5ce1b0e47bb9c601b0171652ffa31dbc4`. This documentation-only follow-up does not change the tested program or launch another run.
