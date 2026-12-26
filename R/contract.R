# Metadata and batch contracts, not message conversion or validation.

core_standard_registry <- function() {
  v2 <- c("2.3", "2.3.1", "2.4", "2.5", "2.5.1", "2.6", "2.7",
          "2.7.1", "2.8", "2.8.1", "2.8.2", "2.9", "2.9.1")
  v3 <- c("PRPA_IN201301UV02", "PRPA_IN201302UV02", "PRPA_IN201304UV02")
  fhir <- core_versions()
  data.frame(
    family = c(rep("hl7v2", length(v2)), "cda", rep("hl7v3", length(v3)),
               rep("fhir", nrow(fhir))),
    version = c(v2, "R2.0", rep("NE2008", length(v3)), fhir$version),
    artifact = c(rep("ER7", length(v2)), "ClinicalDocument", v3,
                 rep("Resource", nrow(fhir))),
    implementation = c(rep("planned", length(v2)), "planned",
                       rep("planned", length(v3)), fhir$implementation),
    conversion = FALSE,
    specification = c(rep(
      "https://dev3.hl7.org/implement/standards/product_brief.cfm?product_id=213",
      length(v2) - 2L),
      "https://dev3.hl7.org/implement/standards/product_brief.cfm?product_id=516",
      "https://dev3.hl7.org/implement/standards/product_brief.cfm?product_id=649",
      "https://hl7.org/cda/",
      rep("https://profiles.ihe.net/ITI/TF/Volume2/ch-Q.html", length(v3)),
      fhir$specification),
    stringsAsFactors = FALSE
  )
}

core_transform_contract <- function(source_family, source_version,
                                    source_artifact, target_version, mapping) {
  if (!all(vapply(list(source_family, source_version, source_artifact,
                       target_version), .core_scalar_string, logical(1)))) {
    .core_stop("fhircore_invalid_transform_contract")
  }
  registry <- core_standard_registry()
  source <- registry$family == source_family &
    registry$version == source_version & registry$artifact == source_artifact
  if (sum(source) != 1L) {
    .core_stop("fhircore_unknown_source_contract")
  }
  target <- registry$family == "fhir" & registry$version == target_version
  if (sum(target) != 1L) {
    .core_stop("fhircore_unknown_target_contract")
  }
  list(
    contract = "fhircore/transform/1",
    source_family = source_family, source_version = source_version,
    source_artifact = source_artifact, target_version = target_version,
    source_status = registry$implementation[source],
    target_status = registry$implementation[target],
    mapping_fingerprint = core_wire_fingerprint(mapping),
    executable = FALSE
  )
}

core_identity_index <- function(resources, scope, version = "4.0.1") {
  core_require_version(version, "identity")
  # Scope MUST be an opaque caller-chosen label, not a URL or patient id.
  if (!is.list(resources) || !is.character(scope) ||
      length(scope) != length(resources) || anyNA(scope) ||
      any(!grepl("^[A-Za-z][A-Za-z0-9._-]{0,63}\\z", scope, perl = TRUE))) {
    .core_stop("fhircore_invalid_identity_index")
  }
  identity <- lapply(resources, core_identity, version = version)
  keys <- unname(vapply(identity, function(x) x$local_key, character(1)))
  # Restricted scope and resource identity alphabets cannot contain "|".
  composite <- if (length(keys)) paste(scope, keys, sep = "|") else character()
  duplicate <- duplicated(composite) | duplicated(composite, fromLast = TRUE)
  data.frame(index = seq_along(resources), scope = scope,
             local_key = keys, duplicate = duplicate, stringsAsFactors = FALSE)
}

core_reference_type <- function(reference, expected_type, version = "4.0.1") {
  if (!.core_resource_type(expected_type)) {
    .core_stop("fhircore_invalid_expected_type")
  }
  parsed <- core_reference(reference, version)
  # Never claim that an absolute/contained/logical target has been resolved.
  if (is.null(parsed$resource_type)) return("unverified")
  if (!identical(parsed$resource_type, expected_type)) {
    .core_stop("fhircore_reference_type_mismatch")
  }
  "lexical_match"
}
