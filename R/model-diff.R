# Exact schema metadata comparisons, never a converter or mapping inference.

.core_diff_key <- function(x) {
  ifelse(is.na(x), "N", paste0("S", nchar(x, type = "bytes"), ":", x))
}

.core_diff_entry <- function(handle, resource_type, allow_abstract) {
  if (!inherits(handle, "fhircore_model_handle") || !is.environment(handle)) {
    .core_stop("fhircore_invalid_element_request")
  }
  if (!(resource_type %in% handle$catalog$resource_type)) return(NULL)
  core_model_elements(handle, resource_type, allow_abstract)
}

.core_diff_matches <- function(left, right) {
  # Length-prefixed key parts avoid delimiter collision and distinguish NA.
  key <- function(x) paste0(.core_diff_key(x$path), .core_diff_key(x$slice_name))
  lk <- if (is.null(left)) character() else key(left)
  rk <- if (is.null(right)) character() else key(right)
  out <- vector("list", length(lk) + length(rk))
  n <- 0L
  add <- function(i = NA_integer_, j = NA_integer_, status) {
    n <<- n + 1L
    out[[n]] <<- list(i = i, j = j, status = status)
  }
  for (k in unique(c(lk, rk))) {
    li <- which(lk == k)
    ri <- which(rk == k)
    if (!length(li)) {
      for (j in ri) add(j = j, status = "added")
    } else if (!length(ri)) {
      for (i in li) add(i = i, status = "removed")
    } else if (length(li) == 1L && length(ri) == 1L) {
      add(li, ri, "matched")
    } else {
      # For repeated path/slice groups, only exact, unique modern element
      # identifiers may disambiguate; legacy names are not translated.
      lid <- left$element_id[li]
      rid <- right$element_id[ri]
      for (id in intersect(lid[!is.na(lid)], rid[!is.na(rid)])) {
        a <- which(!is.na(lid) & lid == id)
        b <- which(!is.na(rid) & rid == id)
        if (length(a) == 1L && length(b) == 1L) {
          add(li[a], ri[b], "matched")
        }
      }
      # Track matches for only this group using exact row indices.
      group_matches <- out[seq_len(n)]
      matched_left <- vapply(group_matches, function(x) x$i, integer(1))
      matched_right <- vapply(group_matches, function(x) x$j, integer(1))
      li <- setdiff(li, matched_left)
      ri <- setdiff(ri, matched_right)
      # Remaining group is deliberately not paired by position or name.
      # If both sides remain, report each as ambiguous; if only one remains,
      # the exact path/slice multiplicity changed but no pair was invented.
      status_l <- if (length(ri)) "ambiguous" else "removed"
      status_r <- if (length(li)) "ambiguous" else "added"
      for (i in li) add(i = i, status = status_l)
      for (j in ri) add(j = j, status = status_r)
    }
  }
  out[seq_len(n)]
}

core_model_diff <- function(left_handle, right_handle, resource_type,
                            allow_abstract = FALSE) {
  if (!.core_resource_type(resource_type) ||
      !is.logical(allow_abstract) || length(allow_abstract) != 1L ||
      is.na(allow_abstract)) .core_stop("fhircore_invalid_model_diff_request")
  lhs <- .core_diff_entry(left_handle, resource_type, allow_abstract)
  rhs <- .core_diff_entry(right_handle, resource_type, allow_abstract)
  if (is.null(lhs) && is.null(rhs)) .core_stop("fhircore_unknown_base_resource")
  left <- if (is.null(lhs)) NULL else lhs$elements
  right <- if (is.null(rhs)) NULL else rhs$elements
  pairs <- .core_diff_matches(left, right)
  fields <- c("min","max","choice","type_codes","type_profiles","target_profiles",
              "type_details","element_id","legacy_name","content_reference",
              "legacy_name_reference")
  rows <- lapply(pairs, function(p) {
    i <- p$i
    j <- p$j
    status <- p$status
    modified <- character()
    if (status == "matched") {
      modified <- fields[vapply(fields, function(f) {
        !identical(left[[f]][[i]], right[[f]][[j]])
      }, logical(1))]
      status <- if (length(modified)) "changed" else "unchanged"
    }
    info <- if (!is.na(i)) left else right
    index <- if (!is.na(i)) i else j
    value <- function(table, row, col, default) {
      if (is.na(row)) default else table[[col]][[row]]
    }
    list(path = info$path[[index]], slice_name = info$slice_name[[index]],
      left_index = i, right_index = j, status = status,
      left_min = value(left,i,"min",NA_integer_), right_min = value(right,j,"min",NA_integer_),
      left_max = value(left,i,"max",NA_character_), right_max = value(right,j,"max",NA_character_),
      left_choice = value(left,i,"choice",NA), right_choice = value(right,j,"choice",NA),
      changed_fields = modified,
      review_required = status != "unchanged")
  })
  get <- function(field, mode) vapply(rows, function(x) x[[field]], mode)
  delta <- data.frame(path = get("path",character(1)), slice_name = get("slice_name",character(1)),
    left_index = get("left_index",integer(1)), right_index = get("right_index",integer(1)),
    status = get("status",character(1)),
    left_min = get("left_min",integer(1)), right_min = get("right_min",integer(1)),
    left_max = get("left_max",character(1)), right_max = get("right_max",character(1)),
    left_choice = get("left_choice",logical(1)), right_choice = get("right_choice",logical(1)),
    review_required = get("review_required",logical(1)), stringsAsFactors = FALSE)
  delta$changed_fields <- I(lapply(rows, function(x) x$changed_fields))
  delta$left_type_codes <- I(lapply(delta$left_index, function(i)
    if (is.na(i)) character() else left$type_codes[[i]]))
  delta$right_type_codes <- I(lapply(delta$right_index, function(i)
    if (is.na(i)) character() else right$type_codes[[i]]))
  meta <- function(handle, x) list(version = handle$version, package_id = handle$package_id,
    manifest_fingerprint = handle$manifest_fingerprint,
    definition_fingerprint = if (is.null(x)) NA_character_ else x$fingerprint,
    category = if (is.null(x)) NA_character_ else x$category,
    abstract = if (is.null(x)) NA else x$abstract)
  lmeta <- meta(left_handle, lhs)
  rmeta <- meta(right_handle, rhs)
  status <- if (is.null(lhs)) "added" else if (is.null(rhs)) "removed" else if (
    any(delta$review_required) || !identical(lmeta$category, rmeta$category) ||
    !identical(lmeta$abstract, rmeta$abstract)) "changed_structure" else "unchanged_structure"
  counts <- table(factor(delta$status,
                         levels = c("unchanged","changed","added","removed","ambiguous")))
  list(contract = "fhircore/model-diff/1",
    resource_type = resource_type, resource_status = status,
    left = lmeta, right = rmeta, changes = delta, counts = counts,
    left_elements = left, right_elements = right,
    mapping_inferred = FALSE, clinical_equivalence_established = FALSE,
    validation = "not_performed")
}
