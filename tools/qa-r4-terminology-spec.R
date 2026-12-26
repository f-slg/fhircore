library(fhircore)
args<-commandArgs(TRUE)
stopifnot(length(args)==2L)
archive<-args[1L]
observed<-jsonlite::read_json(args[2L],simplifyVector=FALSE)
ids<-c("administrative-gender","encounter-status","bundle-type","contact-point-system")
uris<-paste0("http://hl7.org/fhir/",ids)
bindings<-setNames(rep("4.0.1",length(ids)),uris)
out<-core_terminology_r4_spec(archive,systems=ids,value_sets=ids,version_bindings=bindings)
stopifnot(out$model_package=="hl7.fhir.r4.core",out$model_version=="4.0.1",
 out$archive_sha256=="b090bf929e1f665cf2c91583720849695bc38d2892a7c5037c56cb00817fb091",
 nrow(out$artifacts)==8L)
for(i in seq_len(nrow(out$artifacts))) {
 a<-out$artifacts[i,];o<-observed[[a$member]]
 stopifnot(a$original_fingerprint==o$fingerprint,a$url==o$url,
           a$version==o$version,a$status==o$status,a$resource_type==o$kind)
 row<-out$manifest$artifacts[out$manifest$artifacts$url==a$url &
   out$manifest$artifacts$version==a$version,,drop=FALSE]
 stopifnot(nrow(row)==1L,row$fingerprint==a$projected_fingerprint,
          a$original_fingerprint!=a$projected_fingerprint)
 cat(sprintf("ARTIFACT %s status=%s raw=%s projection=%s\n",a$member,a$status,
     a$original_fingerprint,a$projected_fingerprint))
}
expected<-list(c("male","female","other","unknown"),
 c("planned","arrived","triaged","in-progress","onleave","finished","cancelled","entered-in-error","unknown"),
 c("document","message","transaction","transaction-response","batch","batch-response","history","searchset","collection"),
 c("phone","fax","email","pager","url","sms","other"))
for(i in seq_along(ids)) {
  sys<-uris[i];vs<-paste0("http://hl7.org/fhir/ValueSet/",ids[i])
  cs_source<-observed[[paste0("package/CodeSystem-",ids[i],".json")]]
  vs_source<-observed[[paste0("package/ValueSet-",ids[i],".json")]]
  stopifnot(identical(unlist(cs_source$codes,use.names=FALSE),expected[[i]]),
   cs_source$content=="complete",isTRUE(cs_source$caseSensitive),
   length(vs_source$compose$include)==1L,
   is.null(vs_source$compose$include[[1L]]$version),
   identical(vs_source$compose$include[[1L]]$system,sys))
  for(code in expected[[i]]) {
    l<-core_terminology_lookup(out$handle,sys,"4.0.1",code)
    m<-core_terminology_member(out$handle,vs,"4.0.1",sys,"4.0.1",code)
    stopifnot(isTRUE(l$valid),l$status=="present",isTRUE(m$membership),
      m$status=="member",m$explicit_member_count==length(expected[[i]]))
  }
  bad<-toupper(expected[[i]][1L])
  stopifnot(core_terminology_lookup(out$handle,sys,"4.0.1",bad)$status=="invalid_code",
   core_terminology_lookup(out$handle,sys,"5.0.0",expected[[i]][1L])$status=="unknown_system_version",
   is.na(core_terminology_member(out$handle,vs,"5.0.0",sys,"4.0.1",expected[[i]][1L])$membership),
   core_terminology_lookup(out$handle,sys,"4.0.1","unknown")$status==
     if("unknown" %in% expected[[i]]) "present" else "invalid_code")
  cat(sprintf("SYSTEM %s status=%s exact_codes=%d case_invalid_and_version_unknown=PASS\n",sys,cs_source$status,length(expected[[i]])))
}
stopifnot(sum(out$projection_ledger$action=="explicit_package_context_binding")==4L,
          sum(out$projection_ledger$action=="explicit_enumeration")==4L)
no_vs<-core_terminology_r4_spec(archive,systems=ids)
stopifnot(nrow(no_vs$artifacts)==4L,core_terminology_member(no_vs$handle,
 "http://hl7.org/fhir/ValueSet/administrative-gender","4.0.1",uris[1],"4.0.1","male")$status=="unknown_valueset_version")
e<-tryCatch({core_terminology_r4_spec(archive,systems=ids,value_sets=ids);NULL},error=identity)
stopifnot(inherits(e,"error"),grepl("explicit_version_binding_required",conditionMessage(e),fixed=TRUE))
# Same lexical code under distinct systems does not establish equivalence.
stopifnot(core_terminology_lookup(out$handle,uris[1],"4.0.1","other")$status=="present",
 core_terminology_lookup(out$handle,uris[4],"4.0.1","other")$status=="present",
 !isTRUE(core_terminology_member(out$handle,paste0("http://hl7.org/fhir/ValueSet/",ids[1]),
  "4.0.1",uris[4],"4.0.1","other")$membership),
 core_terminology_map(out$handle,"https://example.invalid/missing","4.0.1",
  uris[1],"4.0.1","other",uris[4],"4.0.1")$status=="unknown_map_version")
cat("PROJECTION_LEDGER\n");print(out$projection_ledger[,c("resource_type","url","path","action","reason")],row.names=FALSE)
cat(sprintf("OFFICIAL_R4_SPEC_PASS systems=4 valuesets=4 exact_codes=29 raw_projections=8 ledger_rows=%d context=%s\n",
 nrow(out$projection_ledger),out$manifest$context_fingerprint))
