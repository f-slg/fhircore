# Pinned base datatype introspection — R4 and R5

Exact tested code commit `2f0f2f057db5df6dc1033d7ec4aacde3f3bf5653`.
[Official definition audit CI run 51988918271](https://github.com/f-slg/fhircore/actions/runs/51988918271)
passed, including R CMD check 0 errors, 0 warnings, 0 notes. Both exact
published core archives matched the previously observed byte hash and
existing manifest, which already covers every flat StructureDefinition
JSON in the package. No schema redistribution.

The earlier diagnostic [run 51988448139](https://github.com/f-slg/fhircore/actions/runs/51988448139)
identified 128 instances of the exact datatype publisher string
`HL7 FHIR Standard`, with otherwise consistent version, type, canonical,
root and abstract flag. The scoped datatype gate allows this exact observed
publisher literal, not an arbitrary publisher; the resource gate is unchanged.

| Model | Datatype definitions | Concrete complex | Concrete primitive | Abstract | Element rows | Choice rows |
|---|---:|---:|---:|---:|---:|---:|
| 4.0.1 | 61 | 39 | 20 | 2 | 523 | 18 |
| 5.0.0 | 69 | 42 | 21 | 6 | 584 | 18 |

All identified datatype definitions including abstract metadata were checked
through the same pinned reader/cache, exact source fingerprint, manifest,
root path, cardinality and choice metadata. These counts are observed
catalogue rows from the fixed base models, not claims about constrained
profiles or nested construction. Nine specifically requested types
Identifier, HumanName, Coding, CodeableConcept, Quantity, Reference,
Period, Attachment and Address were present as concrete complex definitions
in both releases and individually logged with their source SHA.

## Exact observed datatype names
R4: Address,Age,Annotation,Attachment,BackboneElement,CodeableConcept,Coding,ContactDetail,ContactPoint,Contributor,Count,DataRequirement,Distance,Dosage,Duration,Element,ElementDefinition,Expression,Extension,HumanName,Identifier,MarketingStatus,Meta,Money,Narrative,ParameterDefinition,Period,Population,ProdCharacteristic,ProductShelfLife,Quantity,Range,Ratio,Reference,RelatedArtifact,SampledData,Signature,SubstanceAmount,Timing,TriggerDefinition,UsageContext,base64Binary,boolean,canonical,code,date,dateTime,decimal,id,instant,integer,markdown,oid,positiveInt,string,time,unsignedInt,uri,url,uuid,xhtml.

R5: Address,Age,Annotation,Attachment,Availability,BackboneElement,BackboneType,Base,CodeableConcept,CodeableReference,Coding,ContactDetail,ContactPoint,Contributor,Count,DataRequirement,DataType,Distance,Dosage,Duration,Element,ElementDefinition,Expression,ExtendedContactDetail,Extension,HumanName,Identifier,MarketingStatus,Meta,MonetaryComponent,Money,Narrative,ParameterDefinition,Period,PrimitiveType,ProductShelfLife,Quantity,Range,Ratio,RatioRange,Reference,RelatedArtifact,SampledData,Signature,Timing,TriggerDefinition,UsageContext,VirtualServiceDetail,base64Binary,boolean,canonical,code,date,dateTime,decimal,id,instant,integer,integer64,markdown,oid,positiveInt,string,time,unsignedInt,uri,url,uuid,xhtml.

## API contract

- `core_model_datatypes(handle)`: exact R4/R5-only catalogue with
  datatype, kind, abstract, category, source_file, fingerprint.
- `core_model_datatype_elements(handle, datatype, allow_abstract=FALSE)`:
  exact version, package ID, datatype, kind, abstract flag, category,
  canonical, fingerprint, manifest_fingerprint, profile/validation status,
  and same element table as the resource interface.
- Both APIs share the bounded cache and digest-checked byte reader with
  resource access. A source byte mutation fails even on cached lookup.
  No recursive interpretation or binding/invariant/profile validation.
  Unknown, resource-as-datatype, constrained profile or abstract-by-default
  requests fail. Older models remain explicitly unavailable through this gate.

No production, clinical conformance, terminology or construction claim.
