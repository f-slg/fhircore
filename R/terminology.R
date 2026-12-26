# Offline, explicit R4 terminology subset. Not a FHIR terminology server.
# Caller-supplied JSON bytes and authorization are required; never fetch a URL.

.core_term_fail <- function(reason) .core_stop(paste0("fhircore_terminology_",reason))
.core_term_object <- function(x) {
  is.list(x) && !is.null(names(x)) && length(x)>0L &&
    !anyNA(names(x)) && all(nzchar(names(x))) && !anyDuplicated(names(x))
}
.core_term_fields <- function(x,allowed,required=character()) {
  if (!.core_term_object(x) || !all(required %in% names(x)))
    .core_term_fail("invalid_object")
  if (any(!names(x) %in% allowed)) .core_term_fail("unsupported_field")
  invisible(TRUE)
}
.core_term_array <- function(x,required=FALSE) {
  if (is.null(x) && !required) return(list())
  if (!is.list(x) || !is.null(names(x)) || !length(x))
    .core_term_fail("invalid_array")
  x
}
.core_term_string <- function(x) {
  .core_scalar_string(x) && validUTF8(enc2utf8(x)) &&
    !grepl("[[:cntrl:]]|^[[:space:]]|[[:space:]]$",x,perl=TRUE)
}
.core_term_uri <- function(x) {
  .core_term_string(x) &&
    grepl("^[A-Za-z][A-Za-z0-9+.-]*:[^[:space:]|]+\\z",x,perl=TRUE)
}
.core_term_code <- function(x) {
  .core_term_string(x) && grepl("^[^[:space:]]+( [^[:space:]]+)*\\z",x,perl=TRUE)
}
.core_term_identity <- function(system,version,code=NULL,with_code=FALSE) {
  if (!.core_term_uri(system) || !.core_term_string(version) ||
      (with_code && !.core_term_code(code))) .core_term_fail("invalid_identity")
  invisible(TRUE)
}
.core_term_bytes <- function(x) {
  if (is.character(x) && length(x)==1L && !is.na(x) &&
      !identical(Encoding(x),"bytes")) x <- charToRaw(enc2utf8(x))
  if (!is.raw(x) || !length(x) || length(x)>2L*1024^2)
    .core_term_fail("invalid_or_oversize_json")
  x
}
.core_term_parse <- function(bytes) {
  if (any(bytes==as.raw(0)) ||
      (length(bytes)>=3L && identical(bytes[1:3],as.raw(c(239,187,191)))))
    .core_term_fail("invalid_encoding")
  view <- tryCatch(rawToChar(bytes),error=function(e) .core_term_fail("invalid_encoding"))
  if (!validUTF8(view)) .core_term_fail("invalid_encoding")
  Encoding(view) <- "UTF-8"
  x <- tryCatch(jsonlite::parse_json(view,simplifyVector=FALSE),
                error=function(e) .core_term_fail("invalid_json"))
  # Reject duplicate keys recursively and bound parsed complexity.
  nodes <- 0L
  walk <- function(y,depth=0L) {
    nodes <<- nodes+1L
    if (nodes>100000L || depth>32L) .core_term_fail("json_complexity_limit")
    if (is.null(y)) .core_term_fail("null_json_not_supported")
    if (is.list(y)) {
      if (!is.null(names(y)) && (!.core_term_object(y))) .core_term_fail("invalid_object")
      for (z in y) walk(z,depth+1L)
    }
    invisible(TRUE)
  }
  walk(x)
  if (!.core_term_object(x)) .core_term_fail("invalid_object")
  x
}
.core_term_meta_fields <- c("resourceType","url","version","status","id","name",
                           "title","description","publisher","copyright","experimental",
                           "date","language","purpose")
.core_term_header <- function(x,kind,extra,bytes) {
  .core_term_fields(x,c(.core_term_meta_fields,extra),
                    c("resourceType","url","version","status"))
  if (!identical(x$resourceType,kind) ||
      !.core_term_string(x$status) ||
      !(x$status %in% c("draft","active","retired","unknown")))
    .core_term_fail("wrong_resource_or_status")
  .core_term_identity(x$url,x$version)
  list(kind=kind,url=x$url,version=x$version,status=x$status,
       fingerprint=core_wire_fingerprint(bytes))
}
.core_term_codesystem <- function(x,bytes) {
  out <- .core_term_header(x,"CodeSystem",c("caseSensitive","content","concept","count"),bytes)
  # An absent/false case-sensitivity declaration cannot justify a negative
  # result under this deliberately case-exact, flat metadata contract.
  if (!identical(x$caseSensitive,TRUE) ||
      !.core_term_string(x$content) ||
      !(x$content %in% c("complete","fragment")))
    .core_term_fail("unsupported_codesystem_scope")
  concepts <- .core_term_array(x$concept)
  entries <- lapply(concepts,function(y) {
    .core_term_fields(y,c("code","display","definition"),"code")
    if (!.core_term_code(y$code) ||
        (!is.null(y$display) && !.core_term_string(y$display)))
      .core_term_fail("invalid_concept")
    list(code=y$code,display=if (is.null(y$display)) NA_character_ else y$display)
  })
  # Duplicate exact codes are invalid even if their displays agree.
  codes <- vapply(entries,function(y)y$code,character(1))
  if (anyDuplicated(codes)) .core_term_fail("duplicate_code")
  if (!is.null(x$count) && (!is.numeric(x$count) || length(x$count)!=1L ||
      !is.finite(x$count) || x$count<0 || x$count%%1!=0 ||
      (x$content=="complete" && x$count!=length(codes)) ||
      (x$content=="fragment" && x$count<length(codes))))
    .core_term_fail("invalid_codesystem_count")
  out$content <- x$content
  out$codes <- data.frame(code=codes,
    display=vapply(entries,function(y)y$display,character(1)),stringsAsFactors=FALSE)
  out
}
.core_term_empty_tuples <- function() {
  data.frame(system=character(),version=character(),code=character(),stringsAsFactors=FALSE)
}
.core_term_tuples <- function(x,required) {
  groups <- .core_term_array(x,required)
  if (!length(groups)) return(.core_term_empty_tuples())
  rows <- lapply(groups,function(g) {
    # Only exact concept enumeration. No whole-system, filter, import or
    # implicit version expansion; no inactive/lockedDate interpretation.
    if (.core_term_object(g) && any(c("filter","valueSet") %in% names(g)))
      .core_term_fail("unsupported_valueset_filter_or_import")
    .core_term_fields(g,c("system","version","concept"),c("system","version","concept"))
    .core_term_identity(g$system,g$version)
    code <- vapply(.core_term_array(g$concept,TRUE),function(z) {
      .core_term_fields(z,c("code","display"),"code")
      if (!.core_term_code(z$code)) .core_term_fail("invalid_concept")
      z$code
    },character(1))
    if (anyDuplicated(code)) .core_term_fail("duplicate_valueset_code")
    data.frame(system=g$system,version=g$version,code=code,stringsAsFactors=FALSE)
  })
  # Set union of explicit tuples across includes is deliberate, never a
  # case-folded, display-based or unversioned merge.
  unique(do.call(rbind,rows))
}
.core_term_tuple_key <- function(x) {
  encode <- function(v) paste0(nchar(enc2utf8(v),type="bytes"),":",v)
  if (!nrow(x)) return(character())
  paste0(encode(x$system),encode(x$version),encode(x$code))
}
.core_term_valueset <- function(x,bytes) {
  if ("expansion" %in% names(x)) .core_term_fail("unsupported_valueset_expansion")
  out <- .core_term_header(x,"ValueSet","compose",bytes)
  .core_term_fields(x$compose,c("include","exclude"),"include")
  include <- .core_term_tuples(x$compose$include,TRUE)
  exclude <- .core_term_tuples(x$compose$exclude,FALSE)
  out$members <- include[!.core_term_tuple_key(include) %in% .core_term_tuple_key(exclude),,drop=FALSE]
  rownames(out$members)<-NULL
  out$include <- include
  out$exclude <- exclude
  out
}
.core_term_empty_maps <- function() {
  data.frame(source_system=character(),source_version=character(),source_code=character(),
    target_system=character(),target_version=character(),target_code=character(),
    equivalence=character(),stringsAsFactors=FALSE)
}
.core_term_conceptmap <- function(x,bytes) {
  # source[x]/target[x] ValueSet context and context-dependent maps are
  # deliberately outside this subset, not silently ignored.
  out <- .core_term_header(x,"ConceptMap","group",bytes)
  equivalences <- c("relatedto","equivalent","equal","wider","subsumes",
                    "narrower","specializes","inexact","unmatched","disjoint")
  groups <- .core_term_array(x$group)
  scopes <- list(); rows <- list()
  for (g in groups) {
    if (.core_term_object(g) && "unmapped" %in% names(g))
      .core_term_fail("unsupported_unmapped_rule")
    .core_term_fields(g,c("source","sourceVersion","target","targetVersion","element"),
                      c("source","sourceVersion","target","targetVersion","element"))
    .core_term_identity(g$source,g$sourceVersion)
    .core_term_identity(g$target,g$targetVersion)
    scopes[[length(scopes)+1L]] <- data.frame(source_system=g$source,source_version=g$sourceVersion,
      target_system=g$target,target_version=g$targetVersion,stringsAsFactors=FALSE)
    for (e in .core_term_array(g$element,TRUE)) {
      .core_term_fields(e,c("code","display","target"),"code")
      if (!.core_term_code(e$code)) .core_term_fail("invalid_concept")
      targets <- .core_term_array(e$target)
      if (!length(targets)) targets <- list(NULL)
      for (t in targets) {
        target_code <- NA_character_; eq <- NA_character_
        if (!is.null(t)) {
          if (.core_term_object(t) && any(c("dependsOn","product") %in% names(t)))
            .core_term_fail("unsupported_context_mapping")
          .core_term_fields(t,c("code","display","equivalence","comment"),"equivalence")
          if (!.core_term_string(t$equivalence) || !(t$equivalence %in% equivalences))
            .core_term_fail("invalid_equivalence")
          eq <- t$equivalence
          if (eq=="unmatched") {
            if (!is.null(t$code)) .core_term_fail("inconsistent_unmatched_code")
          } else {
            if (!.core_term_code(t$code)) .core_term_fail("missing_target_code")
            target_code <- t$code
          }
          if (eq %in% c("narrower","inexact") && !.core_term_string(t$comment))
            .core_term_fail("missing_mapping_comment")
        }
        rows[[length(rows)+1L]] <- data.frame(source_system=g$source,
          source_version=g$sourceVersion,source_code=e$code,target_system=g$target,
          target_version=g$targetVersion,target_code=target_code,equivalence=eq,
          stringsAsFactors=FALSE)
      }
    }
  }
  out$rows <- if(length(rows)) do.call(rbind,rows) else .core_term_empty_maps()
  out$scopes <- if(length(scopes)) unique(do.call(rbind,scopes)) else
    .core_term_empty_maps()[,c("source_system","source_version","target_system","target_version")]
  out
}
.core_term_find <- function(ctx,kind,url,version) {
  hit <- vapply(ctx$artifacts,function(a) identical(a$kind,kind) &&
                  identical(a$url,url) && identical(a$version,version),logical(1))
  if (!any(hit)) return(NULL)
  ctx$artifacts[[which(hit)]]
}
.core_term_handle <- function(ctx) {
  if (!is.environment(ctx) || !inherits(ctx,"fhircore_terminology_handle"))
    .core_term_fail("invalid_handle")
}
core_terminology_open <- function(code_systems=list(),value_sets=list(),concept_maps=list(),
                                  version="4.0.1") {
  if (!identical(version,"4.0.1")) .core_term_fail("unsupported_fhir_version")
  inputs <- list(code_systems,value_sets,concept_maps)
  if (!all(vapply(inputs,is.list,logical(1))) || sum(lengths(inputs))>64L)
    .core_term_fail("invalid_or_many_artifacts")
  groups <- lapply(inputs,function(g) lapply(g,.core_term_bytes))
  if (sum(vapply(unlist(groups,recursive=FALSE),length,numeric(1)))>16*1024^2)
    .core_term_fail("artifact_bytes_limit")
  funs <- list(.core_term_codesystem,.core_term_valueset,.core_term_conceptmap)
  artifacts <- list()
  for (i in seq_along(groups)) for (bytes in groups[[i]]) {
    a <- funs[[i]](.core_term_parse(bytes),bytes)
    if (any(vapply(artifacts,function(b) identical(a$kind,b$kind) &&
        identical(a$url,b$url) && identical(a$version,b$version),logical(1))))
      .core_term_fail("duplicate_artifact")
    artifacts[[length(artifacts)+1L]] <- a
  }
  ctx <- new.env(parent=emptyenv());ctx$version <- version;ctx$artifacts <- artifacts
  class(ctx)<-"fhircore_terminology_handle"
  # Reject known contradictory explicit memberships or map codes in complete
  # supplied code systems. Unknown dependencies are retained as unknown.
  for (a in artifacts) {
    tuples <- if (a$kind=="ValueSet") rbind(a$include,a$exclude) else
      if(a$kind=="ConceptMap") rbind(
        data.frame(system=a$rows$source_system,version=a$rows$source_version,code=a$rows$source_code),
        data.frame(system=a$rows$target_system,version=a$rows$target_version,code=a$rows$target_code)) else NULL
    if (!is.null(tuples)) for (i in which(!is.na(tuples$code))) {
      cs <- .core_term_find(ctx,"CodeSystem",tuples$system[i],tuples$version[i])
      if (!is.null(cs) && cs$content=="complete" && !(tuples$code[i] %in% cs$codes$code))
        .core_term_fail("invalid_declared_code")
    }
  }
  lockEnvironment(ctx,bindings=TRUE);ctx
}
core_terminology_manifest <- function(handle) {
  .core_term_handle(handle)
  if (length(handle$artifacts)) {
    a <- do.call(rbind,lapply(handle$artifacts,function(x)
      data.frame(kind=x$kind,url=x$url,version=x$version,status=x$status,
                 fingerprint=x$fingerprint,stringsAsFactors=FALSE)))
    a <- a[order(a$kind,a$url,a$version,method="radix"),,drop=FALSE]
    rownames(a)<-NULL
  } else a <- data.frame(kind=character(),url=character(),version=character(),
    status=character(),fingerprint=character(),stringsAsFactors=FALSE)
  # Hash fixed SHA-256 strings in canonical identity order; order independent.
  list(fhir_version=handle$version,artifacts=a,
       context_fingerprint=core_wire_fingerprint(paste0(
         "fhircore/terminology/1|",handle$version,"|",paste(a$fingerprint,collapse="\n"))))
}
core_terminology_lookup <- function(handle,system,version,code) {
  .core_term_handle(handle);.core_term_identity(system,version,code,TRUE)
  cs <- .core_term_find(handle,"CodeSystem",system,version)
  out <- list(system=system,version=version,code=code,status="unknown_system_version",
    valid=NA,display=NA_character_,codesystem_fingerprint=NA_character_)
  if (is.null(cs)) return(out)
  out$codesystem_fingerprint <- cs$fingerprint
  i <- match(code,cs$codes$code)
  if (!is.na(i)) {
    out$status<-"present";out$valid<-TRUE;out$display<-cs$codes$display[i]
  } else if (cs$content=="complete") {
    out$status<-"invalid_code";out$valid<-FALSE
  } else out$status<-"unknown_code"
  out
}
core_terminology_member <- function(handle,valueset_url,valueset_version,system,version,code) {
  .core_term_handle(handle);.core_term_identity(valueset_url,valueset_version)
  lookup <- core_terminology_lookup(handle,system,version,code)
  vs <- .core_term_find(handle,"ValueSet",valueset_url,valueset_version)
  out <- list(status="unknown_valueset_version",membership=NA,code_status=lookup$status,
    system=system,version=version,code=code,valueset_url=valueset_url,valueset_version=valueset_version,
    codesystem_fingerprint=lookup$codesystem_fingerprint,valueset_fingerprint=NA_character_,
    explicit_member_count=NA_integer_)
  if (is.null(vs)) return(out)
  out$valueset_fingerprint<-vs$fingerprint;out$explicit_member_count<-nrow(vs$members)
  if (!isTRUE(lookup$valid)) {out$status<-lookup$status;return(out)}
  m<-vs$members
  out$membership<-any(m$system==system & m$version==version & m$code==code)
  out$status<-if (out$membership) "member" else "not_member"
  out
}
core_terminology_map <- function(handle,map_url,map_version,source_system,source_version,
                                 source_code,target_system,target_version) {
  .core_term_handle(handle);.core_term_identity(map_url,map_version)
  .core_term_identity(target_system,target_version)
  source<-core_terminology_lookup(handle,source_system,source_version,source_code)
  cm<-.core_term_find(handle,"ConceptMap",map_url,map_version)
  out<-list(status="unknown_map_version",target_code=NA_character_,
    equivalence=NA_character_,candidates=.core_term_empty_maps(),
    source_code_status=source$status,target_code_status=NA_character_,
    source_identity=list(system=source_system,version=source_version,code=source_code),
    target_identity=list(system=target_system,version=target_version),
    source_fingerprint=source$codesystem_fingerprint,target_fingerprint=NA_character_,
    map_fingerprint=NA_character_)
  if (is.null(cm)) return(out)
  out$map_fingerprint<-cm$fingerprint
  if (!isTRUE(source$valid)) {out$status<-source$status;return(out)}
  scope <- function(x) x$source_system==source_system & x$source_version==source_version &
    x$target_system==target_system & x$target_version==target_version
  if (!any(scope(cm$scopes))) {out$status<-"unknown_map_scope";return(out)}
  out$candidates<-cm$rows[scope(cm$rows)&cm$rows$source_code==source_code,,drop=FALSE]
  if (!nrow(out$candidates)) {out$status<-"no_mapping";return(out)}
  # Preserve refusal evidence, including exact duplicate rows. Never select
  # a first target, rank relationships, infer equivalence or reverse a map.
  if (nrow(out$candidates)!=1L) {out$status<-"ambiguous_mapping";return(out)}
  candidate<-out$candidates[1L,];out$equivalence<-candidate$equivalence
  if (is.na(out$equivalence)) {out$status<-"no_target_declared";return(out)}
  if (out$equivalence %in% c("unmatched","disjoint")) {out$status<-"no_mapping";return(out)}
  if (!(out$equivalence %in% c("equal","equivalent"))) {
    out$status<-"relationship_not_exact";return(out)
  }
  target<-core_terminology_lookup(handle,target_system,target_version,candidate$target_code)
  out$target_code_status<-target$status;out$target_fingerprint<-target$codesystem_fingerprint
  if (!isTRUE(target$valid)) {out$status<-"target_not_verified";return(out)}
  out$status<-"mapped_explicit";out$target_code<-candidate$target_code
  out
}
