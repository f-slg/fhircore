# Source-scoped metadata ledger, not a master patient index or resolver.

.core_namespace <- function(x) {
  is.character(x) && !anyNA(x) &&
    all(grepl("^[A-Za-z][A-Za-z0-9._-]{0,63}\\z", x, perl = TRUE))
}

.core_named_unique_list <- function(x) {
  is.list(x) && !is.null(names(x)) && !anyNA(names(x)) &&
    all(nzchar(names(x))) && !anyDuplicated(names(x))
}

.core_scoped_model_types <- function(version) {
  known <- core_model_releases()
  if (!.core_scalar_string(version) || !(version %in% known$version)) {
    .core_stop("fhircore_unknown_or_unpinned_version")
  }
  if (version == "0.0.82") .core_stop("fhircore_legacy_identity_unavailable")
  catalog <- core_observed_model_catalog(version)
  catalog$resource_type[!catalog$abstract]
}

.core_scoped_fields <- function(resource) {
  if (!.core_named_unique_list(resource) ||
      !.core_resource_type(resource[["resourceType"]]) ||
      !.core_id(resource[["id"]])) {
    .core_stop("fhircore_invalid_resource_identity")
  }
  version_id <- NA_character_
  if ("meta" %in% names(resource)) {
    meta <- resource[["meta"]]
    if (!(is.list(meta) && length(meta) == 0L) && !.core_named_unique_list(meta)) {
      .core_stop("fhircore_invalid_resource_version")
    }
    if ("versionId" %in% names(meta)) {
      version_id <- meta[["versionId"]]
      if (!.core_id(version_id)) .core_stop("fhircore_invalid_resource_version")
    }
  }
  list(type = resource[["resourceType"]], id = resource[["id"]],
       version_id = version_id)
}

.core_logical_key <- function(scope, fhir_version, local_key) {
  paste(scope, fhir_version, local_key, sep = "|")
}

.core_version_key <- function(logical_key, version_id) {
  paste(logical_key, "history", version_id, sep = "|")
}

.core_group_overlap <- function(key, value) {
  pairs <- unique(data.frame(key = key, value = value, stringsAsFactors = FALSE))
  key %in% pairs$key[duplicated(pairs$key)]
}

core_scoped_identity_ledger <- function(resources, source_scope,
                                        fhir_version = "4.0.1") {
  if (!is.list(resources) || is.data.frame(resources) ||
      !.core_namespace(source_scope) ||
      length(source_scope) != length(resources) ||
      !is.character(fhir_version) || anyNA(fhir_version) ||
      !(length(fhir_version) %in% c(1L, length(resources)))) {
    .core_stop("fhircore_invalid_scoped_identity_input")
  }
  # Check exact release even for an empty input with a scalar version.
  versions <- unique(fhir_version)
  types <- stats::setNames(lapply(versions, .core_scoped_model_types), versions)
  n <- length(resources)
  if (length(fhir_version) == 1L) fhir_version <- rep(fhir_version, n)
  fields <- lapply(resources, .core_scoped_fields)
  type <- unname(vapply(fields, function(x) x$type, character(1)))
  id <- unname(vapply(fields, function(x) x$id, character(1)))
  version_id <- unname(vapply(fields, function(x) x$version_id, character(1)))
  for (v in versions) {
    if (any(!type[fhir_version == v] %in% types[[v]])) {
      .core_stop("fhircore_unknown_base_resource")
    }
  }
  local <- if (n) paste(type, id, sep = "/") else character()
  logical_key <- if (n) .core_logical_key(source_scope, fhir_version, local)
                 else character()
  known_version <- !is.na(version_id)
  version_key <- rep(NA_character_, n)
  if (any(known_version)) {
    version_key[known_version] <- .core_version_key(logical_key[known_version],
                                                   version_id[known_version])
  }
  duplicate_logical <- duplicated(logical_key) | duplicated(logical_key, fromLast = TRUE)
  duplicate_known <- rep(FALSE, n)
  keys <- version_key[known_version]
  duplicate_known[known_version] <- duplicated(keys) | duplicated(keys, fromLast = TRUE)
  # Unknown resource histories cannot establish exact duplicate versions.
  unknown_conflict <- duplicate_logical & logical_key %in% logical_key[!known_version]
  data.frame(row = seq_along(resources), source_scope = source_scope,
    fhir_version = fhir_version, local_key = local, resource_version_id = version_id,
    logical_key = logical_key, version_key = version_key,
    repeated_logical_identity = duplicate_logical,
    repeated_known_resource_version = duplicate_known,
    ambiguous_unknown_resource_version = unknown_conflict,
    cross_source_local_ambiguity = .core_group_overlap(local, source_scope),
    cross_release_local_ambiguity = .core_group_overlap(local, fhir_version),
    patient_equivalence_established = rep(FALSE, n),
    stringsAsFactors = FALSE)
}

core_scoped_reference <- function(reference, source_scope, version = "4.0.1",
                                  container = NULL) {
  if (!.core_namespace(source_scope) || length(source_scope) != 1L) {
    .core_stop("fhircore_invalid_source_scope")
  }
  parsed <- core_reference(reference, version) # preserve original R4-only gate
  result <- list(kind = parsed$kind, source_scope = source_scope,
    fhir_version = version, logical_key = NA_character_,
    version_key = NA_character_, contained_key = NA_character_,
    container_logical_key = NA_character_, resolution = "unresolved",
    patient_equivalence_established = FALSE)
  if (parsed$kind %in% c("relative","relative_versioned")) {
    if (!(parsed$resource_type %in% .core_scoped_model_types(version))) {
      .core_stop("fhircore_unknown_base_resource")
    }
    local <- paste(parsed$resource_type, parsed$id, sep = "/")
    result$logical_key <- .core_logical_key(source_scope, version, local)
    if (parsed$kind == "relative_versioned") {
      result$version_key <- .core_version_key(result$logical_key, parsed$version_id)
    }
    result$resolution <- "scoped_candidate_unresolved"
  } else if (parsed$kind %in% c("contained","container")) {
    if (is.null(container)) {
      result$resolution <- "container_context_missing"
      return(result)
    }
    context <- core_scoped_identity_ledger(list(container), source_scope, version)
    result$container_logical_key <- context$logical_key[[1L]]
    if (is.na(context$version_key[[1L]])) {
      result$resolution <- "container_version_unknown"
      return(result)
    }
    result$resolution <- "contextual_candidate_unresolved"
    if (parsed$kind == "contained") {
      # Contained ids are scoped to the exact container history, not
      # top-level resource identity and never an inferred Patient type.
      result$contained_key <- paste(context$version_key[[1L]], "contained",
                                    parsed$id, sep = "|")
    } else {
      result$logical_key <- context$logical_key[[1L]]
      result$version_key <- context$version_key[[1L]]
    }
  }
  # Absolute, URN, logical identifier, display-only: no fabricated local keys.
  result
}
