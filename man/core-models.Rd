\name{core_model_releases}
\alias{core_model_releases}
\alias{core_model_manifest}
\alias{core_import_models}
\alias{core_assert_model_inventory}
\alias{core_dstu1_catalog}
\alias{core_observed_model_catalog}
\title{Offline inventory of versioned FHIR definitions}
\usage{
core_model_releases()
core_model_manifest(directory)
core_import_models(directory, version, expected_manifest,
                   require_r4_count = TRUE)
core_assert_model_inventory(catalog, expected_types)
core_dstu1_catalog()
core_observed_model_catalog(version)
}
\arguments{
  \item{directory}{Local, already extracted flat package directory containing
  package.json and StructureDefinition JSON files.}
  \item{version}{Exact FHIR version, not an alias.}
  \item{expected_manifest}{Trusted SHA-256 fingerprint of the selected exact
  file bytes, as computed by core_model_manifest.}
  \item{require_r4_count}{Require 146 concrete R4 models comprising 143 row
  resource types plus Bundle, Parameters and Binary. Disable only for fixture
  or deliberately incomplete inventory.}
  \item{catalog}{A result from core_import_models.}
  \item{expected_types}{Independent, exact concrete resource type inventory.}
}
\description{
  Identify exact FHIR packages and extract local base resource definitions.
  Abstract types are retained separately by annotation; constrained profiles
  and non-resource definitions are not counted as concrete base resources.
  DSTU1 is a historical index, not a StructureDefinition import.
}
\value{
  Release and legacy lookups return data frames. The observed model catalog
returns archived type-name evidence from a version-pinned discovery run;
it is not the actual schema or a validator. Manifest and import
  functions return lists containing metadata, hashes and catalog rows.
  The assertion checks exact concrete type membership and returns TRUE
  invisibly or raises an error.
}
\details{
  The manifest covers package.json and the selected flat StructureDefinition
  JSON files, not the complete archive. A locally calculated manifest alone
  does not establish authenticity: independently pin the archive digest or
  verify publisher provenance before trusting it. No network requests or
  archive extraction take place. The importer is not a JSON Schema compiler,
  full FHIR validator, constructor or clinical profile validator.
  Version-specific formats, publisher metadata and checksums must be verified
  against official archives before using the inventory in production.
}
\examples{
core_model_releases()
head(core_dstu1_catalog())
}
