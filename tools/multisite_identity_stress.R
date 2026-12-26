# Deterministic identity ledger property gate; generated synthetic identities only.
library(fhircore)
args <- commandArgs(TRUE)
stopifnot(length(args)==1L, args %in% c("1000","10000","100000"))
n <- as.integer(args)
ids <- seq_len(n/100L)
rows <- expand.grid(rev=1:10, id=ids, facility=1:10, KEEP.OUT.ATTRS=FALSE)
stopifnot(nrow(rows)==n)
scope <- sprintf("demo-hospital-%02d",rows$facility)
local_id <- sprintf("syn-%04d",rows$id)
release <- ifelse(rows$rev<=5,"4.0.1","5.0.0")
history <- c("1","1","2",NA,"3","1","1","2",NA,"4")[rows$rev]
resources <- lapply(seq_len(n),function(i) {
  x <- list(resourceType="Patient",id=local_id[i],
    identifier=list(list(system="urn:synthetic:issuer",value="DEMO-SHARED-NOT-A-PERSON")))
  if (!is.na(history[i])) x$meta <- list(versionId=history[i])
  x
})
# Oracle uses the generation rule, not grouping operations from fhircore.
key <- paste(scope,release,paste0("Patient/",local_id),sep="|")
verkey <- ifelse(is.na(history),NA_character_,paste(key,"history",history,sep="|"))
before <- proc.time()[["elapsed"]]
y <- core_scoped_identity_ledger(resources,scope,release)
elapsed <- proc.time()[["elapsed"]]-before
stopifnot(
 nrow(y)==n, identical(y$row,seq_len(n)), identical(y$logical_key,key),
 identical(y$version_key,verkey), identical(y$resource_version_id,history),
 length(unique(y$logical_key))==n/5,
 length(unique(y$version_key[!is.na(y$version_key)]))==n*0.6,
 sum(is.na(y$version_key))==n*0.2,
 identical(y$repeated_known_resource_version,rows$rev %in% c(1L,2L,6L,7L)),
 sum(y$repeated_known_resource_version)==n*0.4,
 all(y$repeated_logical_identity), all(y$ambiguous_unknown_resource_version),
 all(y$cross_source_local_ambiguity), all(y$cross_release_local_ambiguity),
 !any(y$patient_equivalence_established),
 !any(grepl("DEMO-SHARED|synthetic:issuer",unlist(y)))
)
cat(sprintf("STRESS n=%d facilities=10 logical=%d known_versions=%d unknown_rows=%d duplicate_version_rows=%d ambiguous_rows=%d patient_equivalence=%d elapsed_seconds=%.3f\n",
 n,length(unique(y$logical_key)),length(unique(y$version_key[!is.na(y$version_key)])),
 sum(is.na(y$version_key)),sum(y$repeated_known_resource_version),
 sum(y$ambiguous_unknown_resource_version),sum(y$patient_equivalence_established),elapsed))
if (n==1000L) {
 # Permutation with fixed seed changes only row positions.
 set.seed(8675309); ix <- sample.int(n)
 z <- core_scoped_identity_ledger(resources[ix],scope[ix],release[ix])
 z <- z[order(ix),]; z$row <- seq_len(n); rownames(z) <- NULL
 stopifnot(identical(z,y))
 bad <- function(expr,pattern) {
   e <- tryCatch({force(expr);NULL},error=identity)
   stopifnot(inherits(e,"error"),grepl(pattern,conditionMessage(e),fixed=TRUE))
 }
 r <- resources[[1]]
 for (s in c("hospital|B","/hospital"," hospital","https://demo.invalid")) {
   bad(core_scoped_identity_ledger(list(r),s),"invalid_scoped_identity")
 }
 bad(core_scoped_identity_ledger(list(r),"demo","R4"),"unknown_or_unpinned_version")
 bad(core_scoped_identity_ledger(list(r),"demo","0.0.82"),"legacy_identity_unavailable")
 r2 <- r; r2$meta$versionId <- "invalid history"
 bad(core_scoped_identity_ledger(list(r2),"demo"),"invalid_resource_version")
 r2 <- r; r2$id <- "bad/id"
 bad(core_scoped_identity_ledger(list(r2),"demo"),"invalid_resource_identity")
 r2 <- r; r2$resourceType <- "InventedResource"
 bad(core_scoped_identity_ledger(list(r2),"demo"),"unknown_base_resource")
 bad(core_scoped_reference("Patient/abc","demo|a"),"invalid_source_scope")
 bad(core_scoped_reference("Patient/abc/_history/bad value","demo"),"invalid_reference")
 bad(core_scoped_reference("InventedResource/abc","demo"),"unknown_base_resource")
 bad(core_scoped_reference("Patient/abc","demo","5.0.0"),"capability_unavailable")
 stopifnot(!identical(core_scoped_reference("Patient/syn-0001/_history/1","demo-hospital-01")$version_key,
                     core_scoped_reference("Patient/syn-0001/_history/1","demo-hospital-02")$version_key))
 stopifnot(core_scoped_reference("#contained","demo")$resolution=="container_context_missing")
 stopifnot(core_wire_fingerprint('{"value":12.50}') != core_wire_fingerprint('{"value":12.5}'))
 # Synthetic schema manifest; no official archive or network required.
 d <- tempfile("identity-stress-model"); dir.create(d)
 jsonlite::write_json(list(name="hl7.fhir.r4.core",version="4.0.1",
  fhirVersions=list("4.0.1"),canonical="http://hl7.org/fhir",author="HL7 Inc"),
  file.path(d,"package.json"),auto_unbox=TRUE)
 path <- file.path(d,"StructureDefinition-Patient.json")
 model <- list(resourceType="StructureDefinition",id="Patient",type="Patient",
  url="http://hl7.org/fhir/StructureDefinition/Patient",publisher="HL7 International",
  fhirVersion="4.0.1",kind="resource",abstract=FALSE,derivation="specialization",
  snapshot=list(element=list(list(path="Patient",min=0L,max="*"),
    list(path="Patient.active",min=0L,max="1",type=list(list(code="boolean"))))))
 jsonlite::write_json(model,path,auto_unbox=TRUE)
 pin <- core_model_manifest(d)$fingerprint
 handle <- core_model_open(d,"4.0.1",pin,require_r4_count=FALSE)
 stopifnot(core_model_elements(handle,"Patient")$elements$path[2]=="Patient.active")
 bad(core_model_elements(handle,"InventedResource"),"unknown_base_resource")
 model$snapshot$element[[2]]$max <- "2"
 jsonlite::write_json(model,path,auto_unbox=TRUE)
 bad(core_model_elements(handle,"Patient"),"digest_mismatch")
 bad(core_model_open(d,"4.0.1",pin,require_r4_count=FALSE),"manifest_mismatch")
 unlink(d,recursive=TRUE)
 cat("CONTROLS passed permutation, malformed scopes/IDs/history/releases/references, unknown schema, pinned cached mutation, source fingerprint; no equivalence assertion\n")
}
