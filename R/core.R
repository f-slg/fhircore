# Development contract only: these are not general FHIR validators.

.core_scalar_string <- function(x) {
  is.character(x) && length(x) == 1L && !is.na(x) && nzchar(x)
}

.core_stop <- function(code) {
  stop(code, call. = FALSE)
}

.core_resource_type <- function(x) {
  .core_scalar_string(x) && grepl("^[A-Z][A-Za-z0-9]*\\z", x, perl = TRUE)
}

.core_id <- function(x) {
  .core_scalar_string(x) && grepl("^[A-Za-z0-9.-]{1,64}\\z", x, perl = TRUE)
}

core_versions <- function() {
  data.frame(
    release = c("DSTU1", "DSTU2", "STU3", "R4", "R4B", "R5", "R6"),
    version = c("0.0.82", "1.0.2", "3.0.2", "4.0.1", "4.3.0", "5.0.0", "6.0.0-snapshot1"),
    upstream_status = c(rep("published", 6L), "snapshot"),
    implementation = c("legacy_planned", "planned", "planned",
                       "partial_primitives", "planned", "planned",
                       "experimental_metadata_only"),
    implementation_scope = "primitive_gate_only",
    model_catalog_status = c("historical_index_only", rep("observed_archive_inventory", 5L),
                             "experimental_observed_archive_inventory"),
    element_introspection_status = c("unavailable_legacy_profile",
      rep("observed_pinned_local_definition", 5L), "experimental_observed_pinned_local_definition"),
    construction_status = "not_provided_by_fhircore",
    clinical_profile_validation_status = "not_provided_by_fhircore",
    specification = c("https://hl7.org/fhir/directory.html",
                      "https://hl7.org/fhir/DSTU2/",
                      "https://hl7.org/fhir/STU3/",
                      "https://hl7.org/fhir/R4/",
                      "https://hl7.org/fhir/R4B/",
                      "https://hl7.org/fhir/R5/",
                      "https://hl7.org/fhir/6.0.0-snapshot1/"),
    stringsAsFactors = FALSE
  )
}

core_capabilities <- function() {
  v <- core_versions()
  capabilities <- c("identity", "reference", "wire_fingerprint",
                    "provenance", "loss_report", "profile_validation",
                    "conversion", "hl7v2_parser")
  res <- expand.grid(
    version = v$version, capability = capabilities,
    stringsAsFactors = FALSE
  )
  res$available <- res$version == "4.0.1" &
    res$capability %in% c("identity", "reference", "wire_fingerprint",
                         "provenance", "loss_report")
  res$layer <- ifelse(res$capability %in% c("identity", "reference", "wire_fingerprint",
    "provenance", "loss_report"), "primitive", "unimplemented_operation")
  res$availability_scope <- ifelse(res$available, "R4_partial_primitive_only",
                                  "not_available_through_primitive_gate")
  res
}

core_require_version <- function(version = "4.0.1", capability = "identity") {
  if (!.core_scalar_string(version) ||
      !.core_scalar_string(capability)) {
    .core_stop("fhircore_invalid_version_or_capability")
  }
  registry <- core_versions()
  if (!(version %in% registry$version)) {
    .core_stop("fhircore_unknown_or_unpinned_version")
  }
  capabilities <- core_capabilities()
  known <- capabilities$capability == capability
  if (!any(known)) {
    .core_stop("fhircore_unknown_capability")
  }
  available <- capabilities$version == version & known &
    capabilities$available
  if (!any(available)) {
    .core_stop("fhircore_capability_unavailable_for_version")
  }
  invisible(version)
}

core_identity <- function(resource, version = "4.0.1") {
  core_require_version(version, "identity")
  if (!is.list(resource) || is.null(names(resource)) ||
      anyNA(names(resource)) || any(!nzchar(names(resource))) ||
      anyDuplicated(names(resource)) ||
      !.core_resource_type(resource[["resourceType"]]) ||
      !.core_id(resource[["id"]])) {
    .core_stop("fhircore_invalid_resource_identity")
  }
  resource_type <- resource[["resourceType"]]
  id <- resource[["id"]]
  list(
    version = version,
    resource_type = resource_type,
    id = id,
    local_key = paste(resource_type, id, sep = "/")
  )
}

.core_reference_result <- function(kind, type = NULL, id = NULL,
                                   version_id = NULL) {
  list(kind = kind, resource_type = type, id = id, version_id = version_id)
}

core_reference <- function(reference, version = "4.0.1") {
  core_require_version(version, "reference")
  if (is.list(reference)) {
    if (is.null(names(reference)) || anyNA(names(reference)) ||
        any(!nzchar(names(reference))) || anyDuplicated(names(reference))) {
      .core_stop("fhircore_invalid_reference")
    }
    if (!("reference" %in% names(reference))) {
      ident <- reference[["identifier"]]
      if (is.list(ident) && !is.null(names(ident)) &&
          !anyDuplicated(names(ident)) &&
          .core_scalar_string(ident[["value"]])) {
        return(.core_reference_result("logical_identifier"))
      }
      if (.core_scalar_string(reference[["display"]])) {
        return(.core_reference_result("display_only"))
      }
      .core_stop("fhircore_invalid_reference")
    }
    reference <- reference[["reference"]]
  }
  if (!.core_scalar_string(reference) ||
      grepl("[[:space:][:cntrl:]]", reference) ||
      grepl("\\", reference, fixed = TRUE)) {
    .core_stop("fhircore_invalid_reference")
  }
  if (identical(reference, "#")) {
    return(.core_reference_result("container"))
  }
  if (startsWith(reference, "#")) {
    id <- substring(reference, 2L)
    if (!.core_id(id)) .core_stop("fhircore_invalid_contained_reference")
    return(.core_reference_result("contained", id = id))
  }
  if (grepl("^urn:uuid:[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$",
            reference, ignore.case = TRUE)) {
    return(.core_reference_result("urn_uuid"))
  }
  if (grepl("^urn:oid:[0-9]+(\\.[0-9]+)+$", reference,
            ignore.case = TRUE)) {
    return(.core_reference_result("urn_oid"))
  }
  if (grepl("^https?://[^/?#]+([/?#].*)?$", reference,
            ignore.case = TRUE)) {
    # Keep absolute references distinct. The base and server cannot be inferred.
    authority <- sub("^https?://([^/?#]+).*$", "\\1", reference,
                     ignore.case = TRUE)
    if (grepl("@", authority, fixed = TRUE)) {
      .core_stop("fhircore_invalid_absolute_reference")
    }
    return(.core_reference_result("absolute_http"))
  }
  if (endsWith(reference, "/")) {
    .core_stop("fhircore_invalid_reference")
  }
  parts <- strsplit(reference, "/", fixed = TRUE)[[1L]]
  if (length(parts) == 2L && .core_resource_type(parts[[1L]]) &&
      .core_id(parts[[2L]])) {
    return(.core_reference_result("relative", parts[[1L]], parts[[2L]]))
  }
  if (length(parts) == 4L && .core_resource_type(parts[[1L]]) &&
      .core_id(parts[[2L]]) && identical(parts[[3L]], "_history") &&
      .core_id(parts[[4L]])) {
    return(.core_reference_result("relative_versioned", parts[[1L]],
                                  parts[[2L]], parts[[4L]]))
  }
  .core_stop("fhircore_unsupported_reference_syntax")
}

core_wire_fingerprint <- function(payload) {
  if (is.character(payload) && length(payload) == 1L &&
      !is.na(payload)) {
    if (identical(Encoding(payload), "bytes")) {
      .core_stop("fhircore_supply_raw_for_binary_payload")
    }
    payload <- charToRaw(enc2utf8(payload))
  }
  if (!is.raw(payload)) {
    .core_stop("fhircore_wire_payload_must_be_raw_or_text")
  }
  paste0("sha256:", digest::digest(payload, algo = "sha256", serialize = FALSE))
}

core_provenance <- function(payload, mapping, version = "4.0.1") {
  core_require_version(version, "provenance")
  list(
    contract = "fhircore/provenance/1",
    fhir_version = version,
    input_fingerprint = core_wire_fingerprint(payload),
    mapping_fingerprint = core_wire_fingerprint(mapping)
  )
}

core_loss_report <- function(path = character(), code = character(),
                             status = character()) {
  if (!is.character(path) || !is.character(code) || !is.character(status) ||
      length(path) != length(code) || length(code) != length(status) ||
      anyNA(path) || anyNA(code) || anyNA(status)) {
    .core_stop("fhircore_invalid_loss_report")
  }
  # A restricted field path grammar excludes string values and free-form text.
  # It does not prove that caller-supplied symbols contain no sensitive data.
  if (any(!grepl("^[A-Za-z_][A-Za-z0-9_]*(\\[[0-9]+\\])?(\\.[A-Za-z_][A-Za-z0-9_]*(\\[[0-9]+\\])?)*\\z",
                 path, perl = TRUE)) ||
      any(!grepl("^[a-z][a-z0-9_]{0,63}\\z", code, perl = TRUE)) ||
      any(!(status %in% c("preserved", "normalized", "unmapped", "lost")))) {
    .core_stop("fhircore_invalid_loss_report")
  }
  data.frame(path = path, code = code, status = status,
             stringsAsFactors = FALSE)
}

core_assert_no_reported_loss <- function(report) {
  if (!is.data.frame(report) ||
      !identical(names(report), c("path", "code", "status"))) {
    .core_stop("fhircore_invalid_loss_report")
  }
  checked <- core_loss_report(report$path, report$code, report$status)
  if (any(checked$status != "preserved")) {
    .core_stop("fhircore_non_preserved_fields_reported")
  }
  invisible(TRUE)
}
