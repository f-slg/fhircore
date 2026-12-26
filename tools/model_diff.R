args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) == 4L)
library(fhircore)
observed <- utils::read.csv(system.file("extdata", "model-observed-packages.csv",
                           package = "fhircore", mustWork=TRUE))
pin <- function(ver) {
  out <- observed$manifest_fingerprint[observed$version == ver]
  stopifnot(length(out)==1L)
  out
}
left <- core_model_open(args[1],args[2],pin(args[2]),max_cached=2L)
right <- core_model_open(args[3],args[4],pin(args[4]),max_cached=2L)
for (resource in c("Patient","Observation")) {
  d <- core_model_diff(left,right,resource)
  stopifnot(identical(d,core_model_diff(left,right,resource)),
    identical(sort(d$changes$left_index[!is.na(d$changes$left_index)]),
              seq_len(nrow(d$left_elements))),
    identical(sort(d$changes$right_index[!is.na(d$changes$right_index)]),
              seq_len(nrow(d$right_elements))),
    any(d$changes$review_required), !d$mapping_inferred,
    !d$clinical_equivalence_established, d$validation=="not_performed")
  cat("Official structural diff ", args[2], " -> ", args[4], " ", resource,
      "\nleft definition ",d$left$definition_fingerprint,
      "\nright definition ",d$right$definition_fingerprint,"\n",sep="")
  print(d$counts)
  # Print a small subset only; no raw instance data or full schema artifacts.
  changes <- d$changes[d$changes$review_required,]
  summary <- changes[,c("path","slice_name","status","left_min","left_max","right_min","right_max")]
  summary$changed_fields <- vapply(changes$changed_fields,paste,character(1),collapse=",")
  print(utils::head(summary,10L),row.names=FALSE)
}
if (args[2]=="1.0.2" && args[4]=="3.0.2") {
  conformance <- core_model_diff(left,right,"Conformance")
  capability <- core_model_diff(left,right,"CapabilityStatement")
  stopifnot(conformance$resource_status=="removed", capability$resource_status=="added",
            !conformance$mapping_inferred,!capability$mapping_inferred)
  cat("Historical exact-name contrast: Conformance removed; CapabilityStatement added; no inferred rename.\n")
}
