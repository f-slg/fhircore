\name{core_standard_registry}
\alias{core_standard_registry}
\alias{core_transform_contract}
\alias{core_identity_index}
\alias{core_reference_type}
\title{Pinned source contracts and bounded interoperability checks}
\usage{
core_standard_registry()
core_transform_contract(source_family, source_version, source_artifact,
                        target_version, mapping)
core_identity_index(resources, scope, version = "4.0.1")
core_reference_type(reference, expected_type, version = "4.0.1")
}
\arguments{
  \item{source_family}{Exact family as listed in the registry.}
  \item{source_version}{Exact version or edition.}
  \item{source_artifact}{Exact artifact from the registry; not a wildcard.}
  \item{target_version}{Exact FHIR target version.}
  \item{mapping}{Raw bytes or text describing the candidate mapping.}
  \item{resources}{List of resource lists with lexical identity fields.}
  \item{scope}{One opaque caller-supplied source scope per resource.
  Not a server URL or patient identifier.}
  \item{version}{Exact FHIR version, currently only R4 primitives.}
  \item{reference}{Bounded reference string or list.}
  \item{expected_type}{Expected lexical resource type name.}
}
\description{
  The registry identifies selected releases and three specific HL7 V3
  interactions. Its statuses describe only fhircore capabilities.
  Transform contracts contain metadata and a wire fingerprint; none
  execute conversions. A lexical reference type check is not resolution.
}
\value{
  The registry and scoped identity index return data frames.
  The index flags all repeated scope/local-key combinations without
  deleting or merging any row. A transform contract returns a list
  with an executable flag that is always false. The reference check
  returns lexical_match or unverified and errors for a mismatch.
}
\details{
  A local key is not a patient-matching identifier. Repeated identities
  can be legitimate resource histories. The caller must establish
  scope, authority and reconciliation policy. Hashes and identifiers
  are not anonymization. No conformance, schema, or clinical validation
  is provided, and no reference is fetched.
}
\examples{
core_standard_registry()
core_transform_contract("hl7v2", "2.5.1", "ER7", "4.0.1",
                        "synthetic mapping")
r <- list(resourceType = "Patient", id = "demo")
core_identity_index(list(r, r, r), c("siteA", "siteA", "siteB"))
core_reference_type("Patient/demo", "Patient")
core_reference_type("#contained", "Patient")
}
