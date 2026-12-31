# CI-only exact R4 integrated package regression; never called by package checks.
library(fhircore)
args <- commandArgs(TRUE)
stopifnot(length(args)==1L,identical(as.character(packageVersion("fhircore")),"0.1.0"))
directory <- args[[1L]]
pins <- read.csv(system.file("extdata","model-observed-packages.csv",package="fhircore"))
pin <- pins$manifest_fingerprint[pins$version=="4.0.1"]
stopifnot(length(pin)==1L,identical(core_model_manifest(directory)$fingerprint,pin))
inventory <- core_import_models(directory,"4.0.1",pin)
recorded <- core_observed_model_catalog("4.0.1")
expected <- recorded$resource_type[!recorded$abstract]
core_assert_model_inventory(inventory,expected)
stopifnot(length(expected)==146L)
h <- core_model_open(directory,"4.0.1",pin,max_cached=2L)
patient <- core_model_elements(h,"Patient")
name <- core_model_datatype_elements(h,"HumanName")
p <- patient$elements[patient$elements$path=="Patient.birthDate",,drop=FALSE]
f <- name$elements[name$elements$path=="HumanName.family",,drop=FALSE]
stopifnot(nrow(p)==1L,p$min==0L,p$max=="1",identical(p$type_codes[[1]],"date"),
  nrow(f)==1L,f$max=="1",identical(f$type_codes[[1]],"string"),
  identical(patient$manifest_fingerprint,pin),identical(name$manifest_fingerprint,pin),
  identical(name$validation,"not_performed"),core_model_cache_info(h)$entries<=2L)
d <- core_model_datatypes(h)
stopifnot(nrow(d)==61L,
          identical(name$fingerprint,d$fingerprint[match("HumanName",d$datatype)]))
r <- list(resourceType="Patient",id="DEMO-p",meta=list(versionId="1"))
same <- core_scoped_identity_ledger(list(r,r,r),c("demoA","demoA","demoB"),
                                   fhir_version="4.0.1")
stopifnot(nrow(same)==3L,
  identical(same$logical_key[[1]],same$logical_key[[2]]),
  !identical(same$logical_key[[1]],same$logical_key[[3]]),
  identical(same$version_key[[1]],same$version_key[[2]]))
cat("Exact R4 integrated 0.1.0 regression: PASS; 146 concrete resource names, 61 datatype definitions, Patient/HumanName field metadata, synthetic scoped identity and history, shared cache bound.\n")
