\name{core_model_datatypes}
\alias{core_model_datatypes}
\alias{core_model_datatype_elements}
\title{Inspect exact local R4 and R5 base datatype definitions}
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
resources and constrained profiles. Currently gated to R4 and R5.}
\value{The catalogue returns datatype, kind, abstract flag, category, source
filename and fingerprint. The element function returns version, package ID,
datatype, kind, abstract/category, canonical URL, exact source and manifest
fingerprints and an element table with the same columns as
\code{core_model_elements}.}
\details{No profile selection, nested value construction, FHIRPath invariant
evaluation, terminology binding validation or clinical conformance. Selected
raw bytes are checked on every access even on a cache hit. Both resource
and datatype requests share the same bounded cache within the handle.}
