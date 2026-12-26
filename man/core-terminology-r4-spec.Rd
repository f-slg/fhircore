\name{core_terminology_r4_spec}
\alias{core_terminology_r4_spec}
\title{Project selected public R4 terminology from an exact local archive}
\usage{
core_terminology_r4_spec(archive, systems, value_sets = character(),
                         version_bindings = character())
}
\arguments{
\item{archive}{Caller-provided local hl7.fhir.r4.core version 4.0.1
archive. Must match the exact observed SHA-256 and size. No download.}
\item{systems}{Explicit selection from administrative-gender, encounter-status, bundle-type and contact-point-system.}
\item{value_sets}{Optional matching subset of those four whole-system ValueSets.}
\item{version_bindings}{Named character vector with a caller-approved exact
CodeSystem business version for each selected ValueSet. Names are exact
system URIs. No default inferred binding.}
}
\description{Reads selected, reviewed public FHIR specification artifacts
from a fixed local archive. Projects flat complete case-sensitive CodeSystems
and, only with explicit caller-approved exact version bindings, the matching
whole-system ValueSets into the existing offline explicit terminology
contract. No terminology service, automatic model download, licensed
vocabulary or clinical validation.}
\details{
  The exact observed archive hash is
  \code{b090bf929e1f665cf2c91583720849695bc38d2892a7c5037c56cb00817fb091}
  and size 4531911 bytes. The caller must independently authorize its source.
  The file is copied and verified before the internal tar reader sees it,
  and only fixed selected members in the verified archive are extracted in
  a temporary directory; this is not a general untrusted archive extractor.

  CodeSystem content, case sensitivity, original status, URL, version,
  codes and displays are preserved. Hierarchy, concept properties, modifiers,
  unknown extensions, supplements and filters are rejected rather than
  flattened. The narrow projection records omitted presentation/documentation
  metadata fields and comments. Usage notes may convey meanings not
  interpreted by this limited operation: this is not a lossless or
  semantics-preserving transformation of the entire resource.

  The matching public source ValueSets are immutable and declare entire
  CodeSystem inclusion without an explicit system version. They cannot be
  used by the ordinary explicit ValueSet contract unmodified. A caller must
  expressly bind each included system to its reviewed exact local
  CodeSystem business version 4.0.1. The adapter confirms reciprocal
  CodeSystem.valueSet identity; it enumerates every code in that complete,
  flat source with the explicit version. This is a frozen local
  package-context projection, not a general expansion, nor a claim about
  unversioned future membership. Original raw and projected hashes, model
  package identity, omitted fields and introduced explicit binding are
  recorded separately. Unsupported source structures fail closed.

  The source CodeSystem and ValueSet status (including draft status) is
  retained; membership is not proof of clinical appropriateness,
  publisher authenticity or institutional approval. No PHI.
}
\value{A list with local terminology handle, model_package, model_version,
archive_sha256, per-artifact identity/status/source member/original and
projected fingerprints, projection ledger, and terminology manifest.
Use core_terminology_lookup and core_terminology_member on the handle.
No artifact contents are redistributed.}
\references{
\url{https://hl7.org/fhir/R4/codesystem-administrative-gender.html}
\url{https://hl7.org/fhir/R4/valueset-administrative-gender.html}
\url{https://hl7.org/fhir/R4/codesystem-encounter-status.html}
\url{https://hl7.org/fhir/R4/valueset-encounter-status.html}
\url{https://hl7.org/fhir/R4/codesystem-bundle-type.html}
\url{https://hl7.org/fhir/R4/valueset-bundle-type.html}
\url{https://hl7.org/fhir/R4/codesystem-contact-point-system.html}
\url{https://hl7.org/fhir/R4/valueset-contact-point-system.html}
\url{https://hl7.org/fhir/R4/license.html}
}
