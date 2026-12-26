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
