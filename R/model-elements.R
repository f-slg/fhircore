# Element access uses the pinned local model catalog as authority.
# No schema fetching, profile resolution, constructors, or clinical validation.

core_model_open <- function(directory, version, expected_manifest,
                            max_cached = 8L, require_r4_count = TRUE) {
  if (!is.numeric(max_cached) || length(max_cached) != 1L ||
      is.na(max_cached) || !is.finite(max_cached) || max_cached %% 1 != 0 ||
      max_cached < 0L || max_cached > 32L) {
    .core_stop("fhircore_invalid_model_cache_limit")
  }
  inventory <- core_import_models(directory, version, expected_manifest,
                                  require_r4_count)
  # Only compact metadata lives in the handle; full model bytes are
  # discarded on return from the importer. Cache is bounded by count.
  handle <- new.env(parent = emptyenv())
  handle$directory <- normalizePath(directory, winslash = "/", mustWork = TRUE)
  handle$catalog <- inventory$catalog
  handle$datatypes <- inventory$datatypes
  handle$version <- inventory$version
  handle$package_id <- inventory$package_id
  handle$manifest_fingerprint <- inventory$manifest_fingerprint
  handle$max_cached <- as.integer(max_cached)
  handle$cache <- new.env(parent = emptyenv())
  handle$cache$order <- character()
  class(handle) <- "fhircore_model_handle"
  lockEnvironment(handle, bindings = TRUE)
  handle
}

.core_model_read_pinned <- function(directory, file, fingerprint) {
  if (!.core_scalar_string(file) ||
      !grepl("^StructureDefinition-[A-Za-z0-9._-]+\\.json\\z", file, perl = TRUE)) {
    .core_stop("fhircore_invalid_model_file")
  }
  path <- file.path(directory, file)
  info <- file.info(path)
  link <- Sys.readlink(path)
  real <- normalizePath(path, winslash = "/", mustWork = FALSE)
  if (is.na(info$size) || is.na(info$isdir) || info$isdir ||
      (!is.na(link) && nzchar(link)) || dirname(real) != directory ||
      info$size < 1L || info$size > 16 * 1024^2) {
    .core_stop("fhircore_invalid_or_oversize_model_files")
  }
  bytes <- readBin(path, "raw", n = info$size + 1L)
  if (length(bytes) != info$size ||
      !identical(core_wire_fingerprint(bytes), fingerprint)) {
    .core_stop("fhircore_model_file_digest_mismatch")
  }
  bytes
}

.core_optional_string <- function(x) {
  if (is.null(x)) return(NA_character_)
  if (!.core_scalar_string(x)) .core_stop("fhircore_invalid_element_metadata")
  x
}

.core_optional_strings <- function(x) {
  if (is.null(x) || length(x) == 0L) return(character())
  out <- unname(unlist(x, use.names = FALSE))
  if (!is.character(out) || anyNA(out) || any(!nzchar(out))) {
    .core_stop("fhircore_invalid_element_metadata")
  }
  out
}

.core_element_row <- function(el) {
  if (!is.list(el) || !.core_scalar_string(el[["path"]]) ||
      !is.numeric(el[["min"]]) || length(el[["min"]]) != 1L || is.na(el[["min"]]) ||
      !is.finite(el[["min"]]) || el[["min"]] < 0 || el[["min"]] %% 1 != 0 ||
      el[["min"]] > .Machine$integer.max ||
      !.core_scalar_string(el[["max"]]) ||
      !grepl("^(\\*|0|[1-9][0-9]*)\\z", el[["max"]], perl = TRUE) ||
      (el[["max"]] != "*" && as.numeric(el[["max"]]) < el[["min"]])) {
    .core_stop("fhircore_invalid_element_cardinality")
  }
  type <- el[["type"]]
  if (is.null(type)) type <- list()
  if (!is.list(type) || !all(vapply(type, is.list, logical(1)))) {
    .core_stop("fhircore_invalid_element_type")
  }
  # Some versions describe content/name references instead of type codes.
  # A type with no code is retained in type_details, not invented.
  codes <- unname(vapply(type, function(t) .core_optional_string(t[["code"]]),
                         character(1)))
  profiles <- unname(lapply(type, function(t) .core_optional_strings(t[["profile"]])))
  targets <- unname(lapply(type, function(t) .core_optional_strings(t[["targetProfile"]])))
  list(path = el[["path"]], min = as.integer(el[["min"]]), max = el[["max"]],
       element_id = .core_optional_string(el[["id"]]),
       slice_name = .core_optional_string(el[["sliceName"]]),
       legacy_name = .core_optional_string(el[["name"]]),
       choice = endsWith(el[["path"]], "[x]"), type_codes = codes,
       type_profiles = profiles, target_profiles = targets,
       type_details = type,
       content_reference = .core_optional_string(el[["contentReference"]]),
       legacy_name_reference = .core_optional_string(el[["nameReference"]]))
}

.core_element_table <- function(def) {
  rows <- lapply(def[["snapshot"]][["element"]], .core_element_row)
  # Never deduplicate path: slices can share the same path.
  chr <- function(name) vapply(rows, function(x) x[[name]], character(1))
  out <- data.frame(path = chr("path"),
    min = vapply(rows, function(x) x$min, integer(1)),
    max = chr("max"), element_id = chr("element_id"), slice_name = chr("slice_name"),
    legacy_name = chr("legacy_name"),
    choice = vapply(rows, function(x) x$choice, logical(1)),
    content_reference = chr("content_reference"),
    legacy_name_reference = chr("legacy_name_reference"),
    stringsAsFactors = FALSE)
  for (name in c("type_codes","type_profiles","target_profiles","type_details")) {
    out[[name]] <- I(lapply(rows, function(x) x[[name]]))
  }
  out
}

core_model_elements <- function(handle, resource_type, allow_abstract = FALSE) {
  if (!inherits(handle, "fhircore_model_handle") || !is.environment(handle) ||
      !.core_resource_type(resource_type) ||
      !is.logical(allow_abstract) || length(allow_abstract) != 1L ||
      is.na(allow_abstract)) .core_stop("fhircore_invalid_element_request")
  row <- match(resource_type, handle$catalog$resource_type)
  if (is.na(row)) .core_stop("fhircore_unknown_base_resource")
  entry <- handle$catalog[row, , drop = FALSE]
  if (entry$abstract && !allow_abstract) {
    .core_stop("fhircore_abstract_model_not_allowed")
  }
  .core_model_entry_elements(handle,entry,resource_type,FALSE)
}

core_model_datatypes <- function(handle) {
  if (!inherits(handle,"fhircore_model_handle") || !is.environment(handle)) {
    .core_stop("fhircore_invalid_element_request")
  }
  if (!(handle$version %in% c("1.0.2","3.0.2","4.0.1","4.3.0","5.0.0","6.0.0-snapshot1"))) {
    .core_stop("fhircore_datatype_introspection_unavailable_for_version")
  }
  handle$datatypes
}

core_model_datatype_elements <- function(handle,datatype,allow_abstract=FALSE) {
  catalog <- core_model_datatypes(handle)
  if (!.core_datatype_name(datatype) || !is.logical(allow_abstract) ||
      length(allow_abstract)!=1L || is.na(allow_abstract))
    .core_stop("fhircore_invalid_element_request")
  if (datatype %in% handle$catalog$resource_type)
    .core_stop("fhircore_resource_not_datatype")
  row <- match(datatype,catalog$datatype)
  if (is.na(row)) .core_stop("fhircore_unknown_base_datatype")
  entry <- catalog[row,,drop=FALSE]
  if (entry$abstract && !allow_abstract)
    .core_stop("fhircore_abstract_model_not_allowed")
  .core_model_entry_elements(handle,entry,datatype,TRUE)
}

.core_model_entry_elements <- function(handle,entry,name,is_datatype) {
  # Always verify raw bytes, even on cache hits; same reader and LRU.
  bytes <- .core_model_read_pinned(handle$directory,entry$source_file,entry$fingerprint)
  key <- entry$fingerprint
  cache <- handle$cache
  if (exists(key,envir=cache,inherits=FALSE)) {
    cache$order <- c(setdiff(cache$order,key),key)
    return(get(key,envir=cache,inherits=FALSE))
  }
  def <- .core_model_json(bytes)
  result <- list(version=handle$version,package_id=handle$package_id)
  if (is_datatype) {
    result$datatype <- name
    result$kind <- entry$kind
    result$source_kind <- entry$source_kind
    result$classification <- entry$classification
  } else {
    result$resource_type <- name
  }
  result <- c(result,list(abstract=entry$abstract,category=entry$category,
    canonical=def[["url"]],fingerprint=key,manifest_fingerprint=handle$manifest_fingerprint,
    profile="base_definition_only",validation="not_performed",elements=.core_element_table(def)))
  if (handle$max_cached>0L) {
    assign(key,result,envir=cache)
    cache$order <- c(cache$order,key)
    while (length(cache$order)>handle$max_cached) {
      rm(list=cache$order[[1L]],envir=cache)
      cache$order <- cache$order[-1L]
    }
  }
  result
}

core_model_cache_info <- function(handle) {
  if (!inherits(handle, "fhircore_model_handle") || !is.environment(handle)) {
    .core_stop("fhircore_invalid_element_request")
  }
  list(entries = length(handle$cache$order), limit = handle$max_cached,
       manifest_fingerprint = handle$manifest_fingerprint)
}
