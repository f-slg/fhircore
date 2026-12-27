\name{core_ig_catalog}
\alias{core_ig_catalog}
\alias{core_ig_roadmap}
\alias{core_ig_verify_manifests}
\title{Experimental offline implementation-guide metadata catalog}
\usage{
core_ig_catalog(include_ballot = FALSE)
core_ig_roadmap()
core_ig_verify_manifests(manifests, manifest_sha256, package_sha256,
                         include_ballot = FALSE)
}
\arguments{
\item{include_ballot}{Explicitly admit the catalogued prerelease row.}
\item{manifests}{List of 1 to 32 raw UTF-8 package.json byte vectors, each at most 64 KiB. No paths or URLs are read.}
\item{manifest_sha256}{Exact caller-approved lower-case sha256-prefixed raw manifest hashes, in input order.}
\item{package_sha256}{Caller-declared lower-case sha256-prefixed package archive hashes, in input order. Package bytes are not supplied or verified.}
}
\description{Selected public metadata for exact named guide releases; descriptive roadmap for accelerator programs without a selected guide. Verification compares literal package manifest name, version, canonical, and one FHIR base version with the curated catalog and checks raw manifest SHA-256. Metadata matching does not authenticate the publisher, verify archive contents, validate a profile, establish clinical conformance, or imply accelerator affiliation or endorsement. No download, extraction, terminology or network operation is performed.}
\value{Data frame of metadata rows; verification adds observed manifest and declared package hash, separate verification flags. Unlisted or mismatched metadata, duplicate guides and invalid literal input cause a redacted error.}
\examples{
core_ig_catalog()
core_ig_roadmap()
}
