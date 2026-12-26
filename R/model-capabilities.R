# Explicit layer matrix. Version availability is scoped, not compliance.
core_model_capabilities <- function() {
  v <- core_versions()
  capabilities <- c("model_catalog", "base_element_introspection", "base_datatype_introspection", "structural_model_diff",
    "identity", "reference", "scoped_identity_ledger", "scoped_reference",
    "construction", "view_validation",
    "clinical_profile_validation", "conversion")
  out <- expand.grid(version = v$version, capability = capabilities,
                     stringsAsFactors = FALSE)
  out$available <- FALSE
  out$status <- "not_provided_by_fhircore"
  out$evidence <- NA_character_
  is_catalog <- out$capability == "model_catalog"
  legacy <- out$version == "0.0.82"
  experimental <- out$version == "6.0.0-snapshot1"
  out$available[is_catalog] <- TRUE
  out$status[is_catalog & legacy] <- "historical_index_only"
  out$status[is_catalog & !legacy & !experimental] <- "observed_archive_inventory"
  out$status[is_catalog & experimental] <- "experimental_observed_archive_inventory"
  out$evidence[is_catalog & legacy] <- "https://hl7.org/fhir/DSTU1/resourcelist.html"
  is_elements <- out$capability == "base_element_introspection"
  out$available[is_elements & !legacy] <- TRUE
  out$status[is_elements & legacy] <- "unavailable_legacy_profile"
  out$status[is_elements & !legacy & !experimental] <- "verified_pinned_local_definition_only"
  out$status[is_elements & experimental] <- "experimental_verified_pinned_local_definition_only"
  out$evidence[(is_catalog | is_elements) & !legacy] <-
    "https://github.com/f-slg/fhircore/actions/runs/51970815092"
  datatype <- out$capability == "base_datatype_introspection"
  modern <- out$version %in% c("1.0.2","3.0.2","4.0.1","4.3.0","5.0.0","6.0.0-snapshot1")
  out$available[datatype & modern] <- TRUE
  out$status[datatype & modern] <- "pinned_local_base_datatype_metadata_only"
  out$status[datatype & !modern] <- "unavailable_legacy_profile"
  out$status[datatype & out$version=="1.0.2"] <- "historical_identifiable_base_datatype_metadata_only"
  out$status[datatype & experimental] <- "experimental_pinned_local_base_datatype_metadata_only"
  primitive <- out$capability %in% c("identity","reference")
  r4 <- out$version == "4.0.1"
  out$available[primitive & r4] <- TRUE
  out$status[primitive & r4] <- "partial_lexical_R4_primitive_only"
  out$status[primitive & !r4] <- "not_available_through_primitive_gate"
  out$evidence[primitive & r4] <-
    "https://github.com/f-slg/fhircore/actions/runs/51970815101"
  diff <- out$capability == "structural_model_diff"
  out$available[diff & !legacy] <- TRUE
  out$status[diff & !legacy] <- "verified_local_pair_required_metadata_only"
  out$status[diff & experimental] <- "experimental_local_pair_required_metadata_only"
  out$status[diff & legacy] <- "unavailable_legacy_profile"
  scoped <- out$capability == "scoped_identity_ledger"
  scoped_ref <- out$capability == "scoped_reference"
  out$available[scoped & !legacy] <- TRUE
  out$status[scoped & !legacy] <- "scoped_lexical_catalog_metadata_only"
  out$status[scoped & experimental] <- "experimental_scoped_lexical_catalog_metadata_only"
  out$status[scoped & legacy] <- "unavailable_legacy_profile"
  out$available[scoped_ref & r4] <- TRUE
  out$status[scoped_ref & r4] <- "R4_scoped_candidate_unresolved_only"
  out$status[scoped_ref & !r4] <- "not_available_through_primitive_gate"
  out$scope <- ifelse(diff, "exact_pairwise_base_metadata_no_mapping",
    ifelse(scoped | scoped_ref, "metadata_keys_no_resolution_or_matching",
    ifelse(is_catalog, "resource_type_inventory_only",
    ifelse(is_elements, "local_exact_package_base_element_metadata_only",
      ifelse(primitive, "lexical_primitives_only", "no_operation_implemented")))))
  out$scope[datatype] <- "local_exact_package_base_datatype_metadata_only"
  out
}
