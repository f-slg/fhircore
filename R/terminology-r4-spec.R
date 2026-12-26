# Only selected public specification artifacts from the exact observed
# official R4 core archive. No network, no FHIR terminology service.
.core_r4spec_pin <- "b090bf929e1f665cf2c91583720849695bc38d2892a7c5037c56cb00817fb091"
.core_r4spec_approved <- c("administrative-gender","encounter-status","bundle-type","contact-point-system")
.core_r4spec_fail <- function(reason) .core_stop(paste0("fhircore_r4spec_",reason))

.core_r4spec_no_keys <- function(x,keys) {
  if (is.list(x)) {
    if (any(names(x) %in% keys)) .core_r4spec_fail("unsupported_modifier_or_extension")
    for (y in x) .core_r4spec_no_keys(y,keys)
  }
  invisible(TRUE)
}
.core_r4spec_extensions <- function(x,scope) {
  if (is.null(x)) return(character())
  root <- "http://hl7.org/fhir/StructureDefinition/"
  allowed <- if(scope=="artifact") c(
    "structuredefinition-wg"="valueCode",
    "structuredefinition-standards-status"="valueCode",
    "structuredefinition-fmm"="valueInteger",
    "structuredefinition-normative-version"="valueCode") else
    c("codesystem-concept-comments"="valueString")
  result <- vapply(.core_term_array(x,TRUE),function(e) {
    if (!.core_term_object(e) || !.core_term_uri(e$url) || !startsWith(e$url,root))
      .core_r4spec_fail("unsupported_extension")
    k <- substring(e$url,nchar(root)+1L)
    field <- unname(allowed[k])
    if (is.na(field) || !setequal(names(e),c("url",field)))
      .core_r4spec_fail("unsupported_extension")
    v <- e[[field]]
    ok <- if (field=="valueInteger") is.numeric(v) && length(v)==1L &&
      is.finite(v) && v%%1==0 else if (field=="valueString")
        .core_scalar_string(v) && validUTF8(enc2utf8(v)) else .core_term_code(v)
    if (!ok) .core_r4spec_fail("unsupported_extension_value")
    e$url
  },character(1))
  if(anyDuplicated(result)) .core_r4spec_fail("duplicate_extension")
  result
}
.core_r4spec_meta <- function(x,extra,required) {
  .core_r4spec_no_keys(x,c("modifierExtension","implicitRules"))
  omitted <- c("meta","text","identifier","contact","extension")
  .core_term_fields(x,c(.core_term_meta_fields,omitted,extra),required)
  # Only known presentation/provenance fields are projected away;
  # unrecognized nested extensions are never silently dropped.
  for (name in setdiff(intersect(names(x),omitted),"extension"))
    .core_r4spec_no_keys(x[[name]],c("extension","modifierExtension","implicitRules"))
  if (!is.null(x$meta)) {
    .core_term_fields(x$meta,c("lastUpdated","profile"))
    if (!is.null(x$meta$profile) &&
        !identical(unlist(x$meta$profile,use.names=FALSE),
          "http://hl7.org/fhir/StructureDefinition/shareablevalueset"))
      .core_r4spec_fail("unsupported_meta_profile")
  }
  if (!is.null(x$text)) .core_term_fields(x$text,c("status","div"),c("status","div"))
  ext <- .core_r4spec_extensions(x$extension,"artifact")
  retain <- x[intersect(names(x),.core_term_meta_fields)]
  ledger <- data.frame(path=intersect(names(x),setdiff(omitted,"extension")),
     action=rep("omitted_from_projection",length(intersect(names(x),setdiff(omitted,"extension")))),
     reason=rep("presentation_or_artifact_metadata_not_used_for_membership",
                length(intersect(names(x),setdiff(omitted,"extension")))),
     stringsAsFactors=FALSE)
  if(length(ext)) ledger<-rbind(ledger,data.frame(
    path=paste0("extension[",seq_along(ext)-1L,"]"),
    action="omitted_from_projection",reason="reviewed_documentation_extension_not_interpreted",
    stringsAsFactors=FALSE))
  list(retain=retain,ledger=ledger)
}
.core_r4spec_ledger <- function(path,action,reason) {
  data.frame(path=path,action=action,reason=reason,stringsAsFactors=FALSE)
}
.core_r4spec_codesystem <- function(x,bytes,expected_id,
    expected_system=paste0("http://hl7.org/fhir/",expected_id),
    expected_valueset=paste0("http://hl7.org/fhir/ValueSet/",expected_id)) {
  # No hierarchy, supplements, properties, filters or case semantics are
  # flattened away. Explicit list of accepted fields rejects them.
  m <- .core_r4spec_meta(x,c("caseSensitive","content","concept","count","valueSet"),
    c("resourceType","url","version","status","id","caseSensitive","content","concept","valueSet"))
  if (!identical(x$resourceType,"CodeSystem") || !identical(x$id,expected_id) ||
      !identical(x$url,expected_system) ||
      !identical(x$version,"4.0.1") || !identical(x$caseSensitive,TRUE) ||
      !identical(x$content,"complete") ||
      !identical(x$valueSet,expected_valueset))
    .core_r4spec_fail("unsupported_codesystem_identity_or_scope")
  concepts <- .core_term_array(x$concept,TRUE)
  ledger <- rbind(m$ledger,.core_r4spec_ledger("valueSet","omitted_from_projection",
                   "reciprocal_whole_system_link_verified_and_recorded"))
  for (i in seq_along(concepts)) {
    e<-concepts[[i]]
    .core_term_fields(e,c("code","display","definition","extension"),"code")
    # The only permitted per-concept extension is the documented comment,
    # not inactive/abstract/property or nested hierarchy semantics.
    ext<-.core_r4spec_extensions(e$extension,"concept")
    if(length(ext)) ledger<-rbind(ledger,.core_r4spec_ledger(
      paste0("concept[",i-1L,"].extension[",seq_along(ext)-1L,"]"),
      "omitted_from_projection","concept_comments_not_interpreted_for_membership"))
    concepts[[i]]<-e[intersect(names(e),c("code","display","definition"))]
  }
  out<-c(m$retain,list(caseSensitive=x$caseSensitive,content=x$content,concept=concepts))
  if(!is.null(x$count)) out$count<-x$count
  projected<-as.character(jsonlite::toJSON(out,auto_unbox=TRUE,digits=NA))
  # Existing exact contract remains the authority; no relaxation.
  parsed<-.core_term_codesystem(.core_term_parse(.core_term_bytes(projected)),
                              .core_term_bytes(projected))
  list(projected=projected,original=core_wire_fingerprint(bytes),
       parsed=parsed,id=expected_id,valueset=x$valueSet,
       ledger=ledger)
}
.core_r4spec_valueset <- function(x,bytes,cs,version_bindings) {
  m<-.core_r4spec_meta(x,c("immutable","compose"),
    c("resourceType","url","version","status","id","immutable","compose"))
  if (!identical(x$resourceType,"ValueSet") || !identical(x$id,cs$id) ||
      !identical(x$url,cs$valueset) || !identical(x$version,"4.0.1") ||
      !identical(x$immutable,TRUE)) .core_r4spec_fail("unsupported_valueset_identity_or_scope")
  # The reviewed source ValueSets define entire-system inclusion.
  # Refuse filtered, imported, exclusion or expansion data outright.
  .core_term_fields(x$compose,"include","include")
  includes<-.core_term_array(x$compose$include,TRUE)
  if(length(includes)!=1L) .core_r4spec_fail("unsupported_valueset_scope")
  one<-includes[[1L]]
  .core_term_fields(one,c("system","version"),"system")
  if(!identical(one$system,cs$parsed$url))
    .core_r4spec_fail("wrong_valueset_system")
  if(!is.null(one$version) && !identical(one$version,cs$parsed$version))
    .core_r4spec_fail("wrong_valueset_system_version")
  # Source includes are unversioned. Version is explicitly bound by the
  # caller to the reviewed exact local complete CodeSystem, never inferred
  # from ValueSet.version alone. Record this limited package-context expansion.
  chosen<-unname(version_bindings[one$system])
  if (length(chosen)!=1L || is.na(chosen) || !identical(chosen,cs$parsed$version))
    .core_r4spec_fail("explicit_version_binding_required")
  concepts<-lapply(seq_len(nrow(cs$parsed$codes)),function(i) {
    y<-list(code=cs$parsed$codes$code[i])
    if(!is.na(cs$parsed$codes$display[i])) y$display<-cs$parsed$codes$display[i]
    y
  })
  if(!length(concepts)) .core_r4spec_fail("empty_whole_system_not_supported")
  projected<-as.character(jsonlite::toJSON(c(m$retain,list(compose=list(include=list(
    list(system=one$system,version=chosen,concept=concepts))))),auto_unbox=TRUE,digits=NA))
  ledger<-rbind(m$ledger,
    .core_r4spec_ledger("immutable","omitted_from_projection","source_immutable_true_verified"),
    .core_r4spec_ledger("compose.include[0].version",
      if(is.null(one$version)) "explicit_package_context_binding" else "preserved",
      "caller_approved_exact_local_codesystem_business_version"),
    .core_r4spec_ledger("compose.include[0].concept","explicit_enumeration",
                       "whole_flat_complete_local_codesystem_no_external_expansion"))
  # Check projected bytes under the unchanged general contract.
  parsed<-.core_term_valueset(.core_term_parse(.core_term_bytes(projected)),
                           .core_term_bytes(projected))
  list(projected=projected,original=core_wire_fingerprint(bytes),parsed=parsed,ledger=ledger)
}
.core_r4spec_archive <- function(archive,members,root) {
  if(!.core_scalar_string(archive) || !file.exists(archive) ||
     dir.exists(archive) || (!is.na(Sys.readlink(archive)) && nzchar(Sys.readlink(archive))))
    .core_r4spec_fail("invalid_local_archive")
  info<-file.info(archive)
  if(is.na(info$size) || info$size!=4531911L) .core_r4spec_fail("archive_size_mismatch")
  local<-file.path(root,"verified-package.tgz")
  if(!file.copy(archive,local) ||
    !identical(digest::digest(file=local,algo="sha256"),.core_r4spec_pin))
    .core_r4spec_fail("archive_digest_mismatch")
  # Only the exact hash-matched known archive is ever passed to the internal
  # tar reader, and only literal selected member names are extracted.
  names<-utils::untar(local,list=TRUE,tar="internal")
  if(any(vapply(members,function(m)sum(names==m)!=1L,logical(1))))
    .core_r4spec_fail("missing_or_duplicate_member")
  selected<-file.path(root,"selected");dir.create(selected)
  utils::untar(local,files=members,exdir=selected,tar="internal")
  files<-file.path(selected,members)
  size<-file.info(files)$size
  real<-normalizePath(files,winslash="/",mustWork=FALSE)
  expected_dir<-normalizePath(file.path(selected,"package"),winslash="/",mustWork=FALSE)
  links<-Sys.readlink(files)
  if(anyNA(size) || any(size<1|size>2L*1024^2) ||
     any(dirname(real)!=expected_dir) || any(!is.na(links)&nzchar(links)) ||
     any(dir.exists(files))) .core_r4spec_fail("invalid_member")
  bytes<-lapply(seq_along(files),function(i) {
    x<-readBin(files[i],"raw",n=size[i]+1L)
    if(length(x)!=size[i]) .core_r4spec_fail("changed_member")
    x
  })
  names(bytes)<-members;bytes
}

core_terminology_r4_spec <- function(archive,systems,value_sets=character(),version_bindings=character()) {
  if (!is.character(systems) || !length(systems) || anyNA(systems) ||
      anyDuplicated(systems) || any(!systems %in% .core_r4spec_approved) ||
      !is.character(value_sets) || anyNA(value_sets) || anyDuplicated(value_sets) ||
      any(!value_sets %in% systems)) .core_r4spec_fail("unsupported_selection")
  allowed<-paste0("http://hl7.org/fhir/",value_sets)
  if (!is.character(version_bindings) || length(version_bindings)!=length(value_sets) ||
      (length(version_bindings) && (is.null(names(version_bindings)) ||
        anyNA(names(version_bindings)) || anyDuplicated(names(version_bindings)) ||
        anyNA(version_bindings) || !setequal(names(version_bindings),allowed) ||
        any(version_bindings!="4.0.1"))))
    .core_r4spec_fail("explicit_version_binding_required")
  root<-tempfile("fhircore-r4-spec-");dir.create(root,mode="0700")
  on.exit(unlink(root,recursive=TRUE),add=TRUE)
  cs_names<-paste0("package/CodeSystem-",systems,".json")
  vs_names<-if(length(value_sets)) paste0("package/ValueSet-",value_sets,".json") else character()
  bytes<-.core_r4spec_archive(archive,c(cs_names,vs_names),root)
  cs<-lapply(seq_along(systems),function(i) {
    b<-bytes[[cs_names[i]]]
    .core_r4spec_codesystem(.core_term_parse(b),b,systems[i])
  })
  names(cs)<-systems
  vs<-lapply(seq_along(value_sets),function(i) {
    b<-bytes[[vs_names[i]]]
    .core_r4spec_valueset(.core_term_parse(b),b,cs[[value_sets[i]]],version_bindings)
  })
  ctx<-core_terminology_open(lapply(cs,function(x)x$projected),
      lapply(vs,function(x)x$projected))
  all<-c(unname(cs),vs)
  artifact<-do.call(rbind,lapply(seq_along(all),function(i) {
    x<-all[[i]];p<-x$parsed
    data.frame(resource_type=p$kind,url=p$url,version=p$version,status=p$status,
      member=c(cs_names,vs_names)[i],original_fingerprint=x$original,
      projected_fingerprint=p$fingerprint,model_version="4.0.1",
      archive_sha256=.core_r4spec_pin,stringsAsFactors=FALSE)
  }))
  ledgers<-do.call(rbind,lapply(seq_along(all),function(i) {
    l<-all[[i]]$ledger
    data.frame(resource_type=rep(artifact$resource_type[i],nrow(l)),
      url=rep(artifact$url[i],nrow(l)),version=rep(artifact$version[i],nrow(l)),
      original_fingerprint=rep(artifact$original_fingerprint[i],nrow(l)),
      projected_fingerprint=rep(artifact$projected_fingerprint[i],nrow(l)),l,
      stringsAsFactors=FALSE)
  }))
  rownames(artifact)<-NULL;rownames(ledgers)<-NULL
  list(handle=ctx,model_package="hl7.fhir.r4.core",model_version="4.0.1",
       archive_sha256=.core_r4spec_pin,artifacts=artifact,projection_ledger=ledgers,
       manifest=core_terminology_manifest(ctx))
}
