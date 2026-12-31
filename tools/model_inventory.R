args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) == 2L)
library(fhircore)
manifest <- core_model_manifest(args[[1L]])
inventory <- core_import_models(args[[1L]], args[[2L]], manifest$fingerprint)
cat("manifest fingerprint: ", inventory$manifest_fingerprint, "\n", sep = "")
cat("inventory state: ", inventory$inventory_status, "\n", sep = "")
print(inventory$counts)
# Public standard type identifiers only. No data payloads or examples.
print(inventory$catalog[, c("resource_type","abstract","category")], row.names = FALSE)
expected <- core_observed_model_catalog(args[[2L]])
core_assert_model_inventory(inventory, expected$resource_type[!expected$abstract])
stopifnot(identical(inventory$catalog[, c("resource_type","abstract","category")],
                    expected[,c("resource_type","abstract","category")]))
cat("Exact observed catalog set and abstract/category classifications match.\n")
# Record selected definition fingerprints for downstream independent adapters.
for (name in c("Patient", "Observation", "CodeableConcept", "Attachment")) {
  file <- paste0("StructureDefinition-",name,".json")
  sha <- manifest$files$fingerprint[manifest$files$file == file]
  if (length(sha) == 1L) cat("Definition fingerprint ", file, " ", sha, "\n", sep="")
}
stopifnot(!inventory$conformance)

# Access all concrete base element snapshots from the verified archive.
# Only aggregate metadata counts are logged, never instance data.
handle <- core_model_open(args[[1L]], args[[2L]], manifest$fingerprint, max_cached=2L)
concrete <- inventory$catalog$resource_type[!inventory$catalog$abstract]
rows <- vapply(concrete, function(type) {
  x <- core_model_elements(handle,type)
  stopifnot(x$validation == "not_performed", x$profile == "base_definition_only",
            nrow(x$elements) > 0L, x$elements$path[[1L]] == type)
  nrow(x$elements)
}, integer(1))
patient <- core_model_elements(handle,"Patient")
observation <- core_model_elements(handle,"Observation")
stopifnot(any(patient$elements$path == "Patient.name"),
          any(observation$elements$path == "Observation.value[x]" & observation$elements$choice),
          core_model_cache_info(handle)$entries <= 2L)
cat("Pinned base-element access: concrete models=", length(rows),
    "; element rows=", sum(rows), "; cache entries=", core_model_cache_info(handle)$entries,
    "; no profile/clinical validation.\n", sep="")
