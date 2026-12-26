\name{core_model_capabilities}
\alias{core_model_capabilities}
\title{Separate version-layer capabilities and observed evidence}
\usage{core_model_capabilities()}
\description{
  Makes explicit the difference between a historical or observed catalog,
  base StructureDefinition element introspection, partial lexical R4
  primitives, resource construction, view validation, clinical profile
  validation, conversion and scoped identity/reference metadata.
}
\value{
  A data frame with exact version, capability, available flag, scoped status,
  evidence URL (where applicable) and scope. Availability means only the
  named layer; it never implies conformance, production readiness,
  full primitives, construction, validation or clinical suitability.
}
\details{
  The catalog is available as a historical DSTU1 index or recorded official
  package discovery. Base element access requires an exact local verified
  package and its trusted manifest. R6 is experimental and pinned to the
  specific snapshot. The original core_capabilities and core_require_version
  remain a separate primitive gate, with only selected R4 primitives.
}
\examples{
core_model_capabilities()
}
