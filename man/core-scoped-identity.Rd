\name{core_scoped_identity_ledger}
\alias{core_scoped_identity_ledger}
\alias{core_scoped_reference}
\title{Source- and version-scoped FHIR identity metadata}
\usage{
core_scoped_identity_ledger(resources, source_scope, fhir_version = "4.0.1")
core_scoped_reference(reference, source_scope, version = "4.0.1",
                      container = NULL)
}
\arguments{
  \item{resources}{List of resources with lexical resourceType and id.
  Optional meta.versionId is checked. No business identifiers are examined.}
  \item{source_scope}{One trusted opaque source namespace label per ledger row,
  or a single label for a reference; not a URL or person identifier.}
  \item{fhir_version}{Exact FHIR specification release per row, or a scalar
  release applied to all rows. Modern observed catalogs only.}
  \item{reference}{Bounded R4 Reference string or list.}
  \item{version}{Exact specification release for the original R4 reference gate.}
  \item{container}{Optional local container identity with meta.versionId.}
}
\description{
  Retains source namespace, exact FHIR release, resource type/id and
  optional resource history version. Detects repeated local logical keys,
  repeated known resource version keys and ambiguity when local keys repeat
  across namespaces or releases. Does not merge rows or identify patients.
}
\value{
  The ledger is a data frame with input row index, scoped keys and collision
  flags. The reference function returns a list describing scope and candidate
  keys or unresolved context; no resource is resolved. Unknown resource
  history is represented by NA and never fabricated.
}
\details{
  Caller must establish trusted source namespace and resource history
  semantics. The lexical ledger checks concrete membership in the observed
  release catalog and is not native clinical support for older/newer FHIR.
  Repetition can represent legitimate histories or replay, not proof of
  duplicate patients. Cross-source ambiguity only concerns identical local
  resource type/id; overlapping business identifiers are deliberately
  ignored, neither compared nor returned. A contained reference needs the
  exact container history identity for a stable contextual candidate.
  Absolute/URN/logical/display-only references never obtain a guessed key.
  The R4 reference classifier remains bounded and no network action occurs.
  Source labels, local ids and history keys can contain personal information;
  restrict handling, never log real patient rows, and do not treat as anonymous.
}
\examples{
p <- list(resourceType = "Patient", id = "123",
          meta = list(versionId = "1"))
core_scoped_identity_ledger(list(p,p,p), c("hospitalA","hospitalA","hospitalB"))
core_scoped_reference("Patient/123/_history/1", "hospitalA")
}
