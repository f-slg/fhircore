# Independently curated exact guide identities; not a package resolver.
core_ig_catalog <- function(include_ballot=FALSE) {
  if (!is.logical(include_ballot) || length(include_ballot)!=1L || is.na(include_ballot))
    stop("Invalid IG catalog selector.",call.=FALSE)
  x <- data.frame(
    accelerator=c("Helios","Helios","Vulcan","Vulcan","Vulcan","CARIN","CodeX","Gravity","Da Vinci"),
    package_id=c("hl7.fhir.us.ph-query","hl7.fhir.us.ph-bulk-data","hl7.fhir.uv.vulcan-rwd","hl7.fhir.uv.omop","hl7.fhir.uv.omop","hl7.fhir.us.carin-bb","hl7.fhir.us.mcode","hl7.fhir.us.sdoh-clinicalcare","hl7.fhir.us.davinci-pas"),
    version=c("1.0.0","2.0.0","1.0.0","2.0.0","2.0.0-ballot","2.2.0","4.0.0","3.0.0","2.2.1"),
    fhir_base=c("4.0.1","4.0.1","4.0.1","5.0.0","5.0.0","4.0.1","4.0.1","4.0.1","4.0.1"),
    canonical=c("http://hl7.org/fhir/us/ph-query","http://hl7.org/fhir/us/ph-bulk-data","http://hl7.org/fhir/uv/vulcan-rwd","http://hl7.org/fhir/uv/omop","http://hl7.org/fhir/uv/omop","http://hl7.org/fhir/us/carin-bb","http://hl7.org/fhir/us/mcode","http://hl7.org/fhir/us/sdoh-clinicalcare","http://hl7.org/fhir/us/davinci-pas"),
    standards_status=c("informative","informative","trial-use","trial-use","trial-use","trial-use","trial-use","trial-use","trial-use"),
    publication_status=c("published","published","published","published","ballot","published","published","published","published"),
    reference=c("https://hl7.org/fhir/us/ph-query/INFORMATIVE1/en/","https://hl7.org/fhir/us/ph-bulk-data/INFORMATIVE2/en/","https://hl7.org/fhir/uv/vulcan-rwd/downloads.html","https://hl7.org/fhir/uv/omop/2.0.0/","https://hl7.org/fhir/uv/omop/2.0.0-202609-ballot/en/UseCases.html","https://hl7.org/fhir/us/carin-bb/STU2.2/en/downloads.html","https://hl7.org/fhir/us/mcode/STU4/index.html","https://hl7.org/fhir/us/sdoh-clinicalcare/3.0.0/en/index.html","https://hl7.org/fhir/us/davinci-pas/2.2.1/en/"),stringsAsFactors=FALSE)
  x$implementation_guide_url <- paste0(x$canonical,"/ImplementationGuide/",x$package_id)
  x$runtime_conformance <- FALSE
  if(!include_ballot) x<-x[x$publication_status=="published",,drop=FALSE]
  rownames(x)<-NULL
  x
}
core_ig_roadmap <- function() {
  data.frame(accelerator=c("Caliper","FAST"),
    focus=c("Medical device data interoperability","Scalable interoperability infrastructure"),
    reference=c("https://hl7news.hl7.org/2026/05/24/hl7launches-caliper-a-new-fhir-accelerator-to-advance-medical-device-interoperability/",
      "https://blog.hl7.org/building-a-healthy-digital-future-with-hl7-fast-fhir-at-scale"),
    status="descriptive_only_no_package_selected",stringsAsFactors=FALSE)
}
.core_ig_fail <- function(code) {
  stop(structure(list(message="IG metadata contract refused input.",call=NULL,code=code),
    class=c("fhircore_ig_error","error","condition")))
}
.core_ig_text <- function(x) is.character(x) && length(x)==1L && !is.na(x) && nzchar(x)
.core_ig_pin <- function(x) .core_ig_text(x) && grepl("^sha256:[0-9a-f]{64}$",x)
.core_ig_decode <- function(bytes) {
  if(!is.raw(bytes) || !length(bytes) || length(bytes)>65536L || any(bytes==as.raw(0L)))
    .core_ig_fail("manifest_input")
  s<-tryCatch(rawToChar(bytes),error=function(e) .core_ig_fail("manifest_input"))
  if(is.na(iconv(s,from="UTF-8",to="UTF-8",sub=NA_character_)) ||
    !grepl("^\\s*\\{",s,perl=TRUE)) .core_ig_fail("manifest_input")
  Encoding(s)<-"UTF-8"
  # Bound structural nesting before parsing; skip quoted strings and escapes.
  chars<-as.integer(bytes); depth<-0L; quoted<-FALSE; escaped<-FALSE
  for(b in chars) {
    if(quoted) {
      if(escaped) escaped<-FALSE else if(b==92L) escaped<-TRUE else if(b==34L) quoted<-FALSE
    } else if(b==34L) quoted<-TRUE else if(b %in% c(123L,91L)) {
      depth<-depth+1L; if(depth>24L) .core_ig_fail("manifest_depth")
    } else if(b %in% c(125L,93L)) {depth<-depth-1L}
  }
  x<-tryCatch(jsonlite::fromJSON(s,simplifyVector=FALSE),error=function(e) .core_ig_fail("manifest_json"))
  inspect<-function(z) {
    if(!is.list(z)) return(invisible(NULL))
    n<-names(z)
    if(!is.null(n) && (anyDuplicated(n) || any(!nzchar(n)))) .core_ig_fail("manifest_duplicate_key")
    for(v in z) inspect(v)
    invisible(NULL)
  }
  inspect(x)
  if(!is.list(x) || is.null(names(x))) .core_ig_fail("manifest_object")
  x
}
core_ig_verify_manifests <- function(manifests, manifest_sha256, package_sha256,
                                     include_ballot=FALSE) {
  catalog<-core_ig_catalog(include_ballot)
  if(!is.list(manifests) || !length(manifests) || length(manifests)>32L ||
     !is.character(manifest_sha256) || !is.character(package_sha256) ||
     length(manifest_sha256)!=length(manifests) || length(package_sha256)!=length(manifests) ||
     any(!vapply(manifest_sha256,.core_ig_pin,logical(1))) ||
     any(!vapply(package_sha256,.core_ig_pin,logical(1))))
    .core_ig_fail("pin_contract")
  out<-vector("list",length(manifests))
  for(i in seq_along(manifests)) {
    bytes<-manifests[[i]]
    x<-.core_ig_decode(bytes)
    actual<-paste0("sha256:",digest::digest(bytes,algo="sha256",serialize=FALSE))
    if(!identical(actual,unname(manifest_sha256[[i]]))) .core_ig_fail("manifest_hash")
    if(!all(vapply(list(x$name,x$version,x$canonical),.core_ig_text,logical(1))) ||
       !is.list(x$fhirVersions) || length(x$fhirVersions)!=1L ||
       !is.null(names(x$fhirVersions)) || !.core_ig_text(x$fhirVersions[[1L]]))
      .core_ig_fail("manifest_identity")
    selected<-catalog[catalog$package_id==x$name & catalog$version==x$version,,drop=FALSE]
    if(nrow(selected)!=1L) .core_ig_fail("unlisted_guide")
    if(!identical(x$canonical,selected$canonical[[1L]]) ||
       !identical(x$fhirVersions[[1L]],selected$fhir_base[[1L]]))
      .core_ig_fail("manifest_mismatch")
    selected$manifest_sha256<-actual
    selected$package_sha256_claim<-unname(package_sha256[[i]])
    selected$manifest_bytes_verified<-TRUE
    selected$package_bytes_verified<-FALSE
    out[[i]]<-selected
  }
  out<-do.call(rbind,out)
  if(anyDuplicated(paste(out$package_id,out$version,sep="#"))) .core_ig_fail("duplicate_guide")
  rownames(out)<-NULL
  out
}
