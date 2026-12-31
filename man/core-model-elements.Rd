\name{core_model_open}
\alias{core_model_open}
\alias{core_model_elements}
\alias{core_model_cache_info}
\title{Read pinned base model element metadata from local definitions}
\usage{
core_model_open(directory, version, expected_manifest,
                max_cached = 8L, require_r4_count = TRUE)
core_model_elements(handle, resource_type, allow_abstract = FALSE)
core_model_cache_info(handle)
}
\arguments{
  \item{directory}{Local extracted flat FHIR package directory.}
  \item{version}{Exact supported catalog edition.}
  \item{expected_manifest}{Independently approved SHA-256 manifest string.}
  \item{max_cached}{Maximum parsed element tables cached per handle, from 0 to 32.}
  \item{require_r4_count}{Whether to enforce the complete R4 inventory count.}
  \item{handle}{Local handle from core_model_open.}
  \item{resource_type}{Exact base resource type in the pinned model.}
  \item{allow_abstract}{Allow an explicitly requested abstract base model.}
}
\description{
  Opens the offline model inventory; reads element metadata on demand from
  exact local StructureDefinition bytes. No resource validation or conversion
  takes place. The model handle stores metadata and a bounded parsed cache
  rather than a permanent copy of all raw definitions.
}
\value{
  The open function returns a local environment handle (not a security
  boundary or serialized model format). The element function returns
  version, package, resource type, abstract and category flags, canonical
  and source fingerprints, base-profile status and an element data frame.
  The cache-info function reports its count limit and manifest fingerprint.
}
\details{
  Each row retains path, minimum, maximum, choice marker, element identifier,
  slice name, legacy name, type codes, profiles and targets grouped by type,
  raw type details and modern/legacy reference metadata. Missing modern
  fields in DSTU2 remain missing; name and nameReference are preserved
  as historical fields rather than fabricated modern identifiers. Paths
  are not deduplicated because sliced elements can share paths.
  No constrained profile, terminology, invariant, content-reference or
  choice-value semantics are resolved here. Current selected file bytes
  are fingerprint checked on every access, including cache hits.
  Cache belongs to a handle and is bounded, not a global store.
}
