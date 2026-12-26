\name{fhircore-primitives}
\alias{core_versions}
\alias{core_capabilities}
\alias{core_require_version}
\alias{core_identity}
\alias{core_reference}
\alias{core_wire_fingerprint}
\alias{core_provenance}
\alias{core_loss_report}
\alias{core_assert_no_reported_loss}
\title{Explicit version gates and shared interoperability primitives}
\description{
Development interfaces for selected FHIR R4 identity and reference syntax,
byte fingerprints, and metadata-only loss reporting. These functions are not a
FHIR server, resource constructor, profile validator or version converter.
}
\usage{
core_versions()

core_capabilities()

core_require_version(version = "4.0.1", capability = "identity")

core_identity(resource, version = "4.0.1")

core_reference(reference, version = "4.0.1")

core_wire_fingerprint(payload)

core_provenance(payload, mapping, version = "4.0.1")

core_loss_report(path = character(), code = character(),
  status = character())

core_assert_no_reported_loss(report)
}
\arguments{
  \item{version}{Exact FHIR specification version string. R4
    \code{"4.0.1"} is the only implemented primitive contract.
    The version registry also exposes separate observed model-catalog and element
    metadata layers; these do not alter the R4-only primitive gate.}
  \item{capability}{One named operation from \code{core_capabilities()}.}
  \item{resource}{A named list with resourceType and id scalar strings.}
  \item{reference}{A literal reference string, or a named list representing
    a subset of the Reference structure.}
  \item{payload, mapping}{Original raw bytes or a single UTF-8-convertible
    character string. Raw bytes are recommended when wire identity matters.}
  \item{path}{Character vector of schema-like element paths without values.}
  \item{code}{Character vector of restricted machine-readable reason codes.}
  \item{status}{Character vector of \code{"preserved"}, \code{"normalized"},
    \code{"unmapped"}, or \code{"lost"}. No recycling is performed.}
  \item{report}{A loss report data frame with the three expected columns.}
}
\details{
The identity key is local to a source and resource type, and must not be used
for globally matching patients. Resource type syntax is checked, but membership
in a resource registry, cardinalities, clinical meaning, and profile
conformance are not assessed. Reference classification does not resolve target
resources or contact a server. Absolute references remain separate rather
than being reduced to a local id. Identifier and display-only references are
not resolved. Not every possible URI syntax is implemented.

Fingerprints hash exact raw bytes or text converted to UTF-8. They do not
canonicalize JSON or round decimal literals. A list parsed from JSON does not
retain the original wire bytes. Both identifiers and fingerprints may be
sensitive even though no payload is returned in the provenance record.
Do not assume hashing creates anonymous data.

Loss reports record caller-supplied findings rather than independently
checking transformations. The strict gate rejects any reported non-preservation,
including normalization. An empty report means no reported changes, not proof
of semantic completeness. Use only schema paths and machine codes, not clinical
data or identifiers.
}
\value{
\code{core_versions()} and \code{core_capabilities()} return data frames.
The legacy implementation column refers exclusively to primitive support;
\code{core_model_capabilities()} separately describes catalog and element layers.
The original capability gate does not imply construction or validation;
\code{core_require_version()} invisibly returns the exact version or errors;
\code{core_identity()}, \code{core_reference()} and \code{core_provenance()}
return lists; \code{core_wire_fingerprint()} returns a SHA-256 string;
\code{core_loss_report()} returns a data frame; the strict gate invisibly
returns true or errors.
}
\examples{
core_versions()
core_identity(list(resourceType = "Patient", id = "synthetic-01"))
core_reference("Observation/demo/_history/2")
core_wire_fingerprint('{"value":0.50}')
core_provenance('{"value":0.50}', "mapping v1")
report <- core_loss_report("Patient.id", "copied", "preserved")
core_assert_no_reported_loss(report)
}
