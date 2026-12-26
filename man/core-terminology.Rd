\name{core_terminology_open}
\alias{core_terminology_open}
\alias{core_terminology_manifest}
\alias{core_terminology_lookup}
\alias{core_terminology_member}
\alias{core_terminology_map}
\title{Inspect caller-provided explicit R4 terminology offline}
\usage{
core_terminology_open(code_systems = list(), value_sets = list(),
  concept_maps = list(), version = "4.0.1")
core_terminology_manifest(handle)
core_terminology_lookup(handle, system, version, code)
core_terminology_member(handle, valueset_url, valueset_version,
  system, version, code)
core_terminology_map(handle, map_url, map_version, source_system,
  source_version, source_code, target_system, target_version)
}
\arguments{
\item{code_systems, value_sets, concept_maps}{Lists of raw JSON byte vectors
or scalar JSON text for exact caller-provided authorized artifacts.
Not resource lists, files, URLs to fetch, or packages.}
\item{version}{Exact FHIR edition for opening a handle; exact vocabulary
business version (not FHIR version) for code lookup and membership.}
\item{handle}{Local handle from core_terminology_open.}
\item{system, valueset_url, map_url, source_system, target_system}{Exact
canonical identity URI.}
\item{valueset_version, map_version, source_version, target_version}{Exact
artifact or code-system business version.}
\item{code, source_code}{Exact case-sensitive code string.}
}
\description{Inspects a deliberately restricted set of explicit,
versioned, caller-provided R4 terminology artifacts without network calls,
license acquisition, or vocabulary bundling. This is not a FHIR
terminology server, profile or clinical validator.}
\details{
  The scope is FHIR R4 4.0.1 only. All artifact URL and business versions
  must be explicit. Flat case-sensitive complete or fragment CodeSystems
  are supported. No concept properties, hierarchy, supplements or
  arbitrary extensions are interpreted. Present local code is distinguished
  from absent code in a declared complete system and unknown code in
  a fragment or unavailable version. These are supplied artifact assertions,
  not independent authenticity or clinical validity.

  A ValueSet must explicitly enumerate versioned system/code tuples in
  compose.include and optionally compose.exclude. Exclusion wins. No whole
  system, filter, imported ValueSet, expansion, inactive or locked-date
  semantics are inferred. Empty effective explicit sets are valid in this
  subset. Membership is unknown for an invalid/unverifiable code, not
  silently false; known valid codes are either members or nonmembers.
  Explicit references contradicting a supplied complete CodeSystem fail
  during opening.

  A ConceptMap must use explicit source/target systems and versions,
  source codes, target codes and R4 equivalence. No context dependencies,
  products, unmapped fallback, reverse mapping or source/target ValueSet
  context is supported. Duplicate or multiple candidate rows are ambiguous
  even if identical; no candidate is selected. Only a unique caller-declared
  equal/equivalent assertion with both codes present in supplied systems
  returns mapped_explicit and a target code. Other relationships, unknown
  targets, unmatched, disjoint and no mapping never select a target.
  A mapping assertion is not semantic/clinical validation. Status fields
  and original artifact SHA-256 hashes are retained, not normalized.

  Artifact input is bounded to 64 documents, 2 MiB per document and 16 MiB
  aggregate. A parsed complexity bound, duplicate-key rejection and
  strict field allowlists apply. Only raw UTF-8 or text converted to UTF-8
  is hashed; no trimming, case folding, inferred version, display matching,
  network, licensed code catalogue or guessed standard IDs. No real patient
  data should be supplied. The R handle is not a security boundary.
}
\value{The open function returns a local handle. Manifest returns an ordered
artifact table and deterministic context fingerprint. Lookup returns status,
valid (TRUE/FALSE/NA), display and code-system fingerprint. Member returns
status, membership (TRUE/FALSE/NA), code lookup status, explicit member count
and provenance. Map returns status, exact candidate rows and equivalence,
source/target/map fingerprints when available, and a target_code only for
a verified, unique explicit mapping assertion.}
\references{
\url{https://hl7.org/fhir/R4/codesystem.html}
\url{https://hl7.org/fhir/R4/valueset.html}
\url{https://hl7.org/fhir/R4/conceptmap.html}
\url{https://hl7.org/fhir/R4/valueset-concept-map-equivalence.html}
}
\examples{
toy <- '{"resourceType":"CodeSystem","url":"https://example.invalid/toy",
"version":"1","status":"active","caseSensitive":true,"content":"complete",
"concept":[{"code":"ToyA","display":"Fictional label"}]}'
h <- core_terminology_open(code_systems = list(toy))
core_terminology_lookup(h, "https://example.invalid/toy", "1", "ToyA")
core_terminology_manifest(h)
}
