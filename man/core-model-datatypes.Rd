\name{core_model_datatypes}
\alias{core_model_datatypes}
\alias{core_model_datatype_elements}
\title{Inspect exact local versioned base datatype definitions}
\usage{
core_model_datatypes(handle)
core_model_datatype_elements(handle, datatype, allow_abstract = FALSE)
}
\arguments{
\item{handle}{Local model handle returned by core_model_open.}
\item{datatype}{Exact base datatype name, including lowercase primitive names.}
\item{allow_abstract}{Whether to permit an explicitly named abstract datatype.}
}
\description{Reads the same fingerprint-pinned StructureDefinitions as the
resource API, but distinguishes base primitive and complex datatypes from
resources and constrained profiles. Available for pinned DSTU2, STU3, R4, R4B, R5 and experimental R6 snapshot1; DSTU1 remains historical index only.}
\value{The catalogue returns datatype, kind, abstract flag, category, source
filename, fingerprint, source kind and classification evidence. The element function returns version, package ID,
datatype, normalized and source kind, classification, abstract/category, canonical URL, exact source and manifest
fingerprints and an element table with the same columns as
\code{core_model_elements}.}
\details{DSTU2 has kind datatype and no modern type/derivation fields for
unconstrained definitions. Explicit historical names categorize the base
primitives and complex types, without fabricating a type code for typeless
value elements. Restricted historical definitions with constrainedType
(including certain named primitive restrictions and Quantity specializations)
are excluded from this base-definition API. R6 snapshot1 is experimental.
No profile selection, nested value construction, FHIRPath invariant
evaluation, terminology binding validation or clinical conformance. Selected
raw bytes are checked on every access even on a cache hit. Both resource
and datatype requests share the same bounded cache within the handle.}
