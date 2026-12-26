\name{core_model_diff}
\alias{core_model_diff}
\title{Exact cross-version base model structural comparison}
\usage{
core_model_diff(left_handle, right_handle, resource_type,
                allow_abstract = FALSE)
}
\arguments{
  \item{left_handle,right_handle}{Two local verified model handles.}
  \item{resource_type}{Exact base resource type name in at least one catalog.}
  \item{allow_abstract}{Whether an explicitly requested abstract model may
  participate.}
}
\description{
  Compare element metadata in two already verified exact base model
  definitions. No schema fetching, rename inference, conversion, profile
  resolution, clinical validation or equivalence is performed.
}
\value{
  A list containing version, package, manifest and definition fingerprints,
  categories and abstract flags, resource-level status, summary counts,
  complete left and right element tables and per-row changes. The change table
  has exact path and slice, source/target row indices where present, added,
  removed, unchanged, changed or ambiguous statuses, cardinality and choice
  columns, left/right type-code arrays, changed field names and a review-required flag.
}
\details{
  Exact path plus modern slice name defines a candidate group. A single row
  on each side is compared exactly. Repeated path/slice groups are paired
  only by identical unique modern element ids. Other repeated rows are
  preserved separately, not paired by position or a possible rename.
  Legacy name and nameReference metadata are retained but not translated.
  Comparisons include type codes, profile/target arrays, raw type details,
  cardinalities, choice, element ids and content/name reference metadata.
  Type order and metadata representation changes can be reported as changed;
  that is not evidence of semantic incompatibility. A missing exact resource
  name is reported as added or removed, never as a renamed resource.
  Changes are review candidates for an explicit mapping and loss ledger.
  They do not prove actual data loss, preservation or clinical equivalence.
}
