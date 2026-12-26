# All terminology artifacts are invented, unrelated to licensed vocabularies.
.term_json <- function(x) as.character(jsonlite::toJSON(x,auto_unbox=TRUE))
.term_cs <- function(url="https://example.invalid/cs/a",version="1",content="complete",
                     codes=c("A","a","B","C")) {
  list(resourceType="CodeSystem",url=url,version=version,status="active",
       caseSensitive=TRUE,content=content,
       concept=lapply(codes,function(code) list(code=code,display=paste("Toy",code))))
}
.term_vs <- function(url="https://example.invalid/vs/a",version="1",empty=FALSE) {
  inc<-list(system="https://example.invalid/cs/a",version="1",
            concept=list(list(code="A")))
  x<-list(resourceType="ValueSet",url=url,version=version,status="active",
      compose=list(include=list(inc)))
  if(empty) x$compose$exclude<-list(inc)
  x
}
.term_map <- function(targets=list(list(code="X",equivalence="equivalent")),
                      version="1",targetVersion="1") {
  list(resourceType="ConceptMap",url="https://example.invalid/cm/a",
       version=version,status="active",group=list(list(
       source="https://example.invalid/cs/a",sourceVersion="1",
       target="https://example.invalid/cs/b",targetVersion=targetVersion,
       element=list(list(code="A",target=targets)))))
}
.term_a <- "https://example.invalid/cs/a"
.term_b <- "https://example.invalid/cs/b"
.term_v <- "https://example.invalid/vs/a"
.term_m <- "https://example.invalid/cm/a"
.term_base <- function() list(.term_json(.term_cs()),
  .term_json(.term_cs(.term_b,codes=c("X","Y"))))
.term_map_call <- function(h,code="A",targetVersion="1",mapVersion="1") {
 core_terminology_map(h,.term_m,mapVersion,.term_a,"1",code,.term_b,targetVersion)
}

test_that("exact version/system/case identity and absent-code distinctions are preserved", {
 h<-core_terminology_open(list(.term_json(.term_cs()),
      .term_json(.term_cs(version="2",codes=c("Z"))),
      .term_json(.term_cs("https://example.invalid/cs/fragment",content="fragment",codes=c("A")))))
 expect_identical(core_terminology_lookup(h,.term_a,"1","A")$status,"present")
 expect_identical(core_terminology_lookup(h,.term_a,"1","a")$status,"present")
 expect_identical(core_terminology_lookup(h,.term_a,"1","a")$display,"Toy a")
 expect_false(core_terminology_lookup(h,.term_a,"2","A")$valid)
 expect_identical(core_terminology_lookup(h,.term_a,"2","A")$status,"invalid_code")
 expect_true(is.na(core_terminology_lookup(h,.term_a,"3","A")$valid))
 expect_identical(core_terminology_lookup(h,.term_a,"3","A")$status,"unknown_system_version")
 expect_identical(core_terminology_lookup(h,"https://example.invalid/cs/fragment","1","a")$status,"unknown_code")
 expect_true(is.na(core_terminology_lookup(h,"https://example.invalid/cs/fragment","1","a")$valid))
 expect_error(core_terminology_lookup(h,.term_a,"","A"),"invalid_identity")
 expect_error(core_terminology_lookup(h,.term_a,"1"," A"),"invalid_identity")
 expect_error(core_terminology_lookup(h,.term_a,"1",NA_character_),"invalid_identity")
 expect_error(core_terminology_open(version="5.0.0"),"unsupported_fhir_version")
 expect_error(core_terminology_open(list(.term_json(.term_cs(codes=c("A","A"))))),"duplicate_code")
 bad<-.term_cs();bad$caseSensitive<-FALSE
 expect_error(core_terminology_open(list(.term_json(bad))),"unsupported_codesystem_scope")
 bad<-.term_cs();bad$concept[[1]]$concept<-list(list(code="child"))
 expect_error(core_terminology_open(list(.term_json(bad))),"unsupported_field")
})

test_that("explicit ValueSet include/exclude, emptiness and unknown versus nonmember", {
 cs<-.term_json(.term_cs())
 h<-core_terminology_open(list(cs),list(.term_json(.term_vs()),.term_json(.term_vs(version="2",empty=TRUE))))
 expect_true(core_terminology_member(h,.term_v,"1",.term_a,"1","A")$membership)
 expect_false(core_terminology_member(h,.term_v,"1",.term_a,"1","a")$membership)
 expect_identical(core_terminology_member(h,.term_v,"1",.term_a,"1","a")$status,"not_member")
 empty<-core_terminology_member(h,.term_v,"2",.term_a,"1","A")
 expect_false(empty$membership);expect_identical(empty$explicit_member_count,0L)
 absent<-core_terminology_member(h,.term_v,"1",.term_a,"1","X")
 expect_identical(absent$status,"invalid_code");expect_true(is.na(absent$membership))
 wrong<-core_terminology_member(h,.term_v,"1",.term_a,"2","A")
 expect_identical(wrong$status,"unknown_system_version");expect_true(is.na(wrong$membership))
 expect_identical(core_terminology_member(h,.term_v,"9",.term_a,"1","A")$status,"unknown_valueset_version")
 unresolved<-core_terminology_open(value_sets=list(.term_json(.term_vs())))
 expect_true(is.na(core_terminology_member(unresolved,.term_v,"1",.term_a,"1","A")$membership))
 bad<-.term_vs();bad$compose$include[[1]]$concept[[1]]$code<-"Z"
 expect_error(core_terminology_open(list(cs),list(.term_json(bad))),"invalid_declared_code")
 bad<-.term_vs();bad$compose$include[[1]]$filter<-list(list(property="code",op="regex",value=".*"))
 expect_error(core_terminology_open(list(cs),list(.term_json(bad))),"unsupported_valueset_filter")
 bad<-.term_vs();bad$compose$include[[1]]$valueSet<-list(.term_v)
 expect_error(core_terminology_open(list(cs),list(.term_json(bad))),"unsupported_valueset_filter_or_import")
 bad<-.term_vs();bad$expansion<-list(total=1)
 expect_error(core_terminology_open(list(cs),list(.term_json(bad))),"unsupported_valueset_expansion")
 bad<-.term_vs();bad$compose$include[[1]]$concept<-NULL
 expect_error(core_terminology_open(list(cs),list(.term_json(bad))),"invalid_object")
})

test_that("explicit mappings never choose ambiguous, unmatched or non-equivalent targets", {
 cs<-.term_base()
 h<-core_terminology_open(cs,concept_maps=list(.term_json(.term_map())))
 q<-.term_map_call(h)
 expect_identical(q$status,"mapped_explicit");expect_identical(q$target_code,"X")
 expect_identical(q$equivalence,"equivalent")
 expect_identical(q$target_code_status,"present")
 expect_identical(.term_map_call(h,code="B")$status,"no_mapping")
 expect_identical(.term_map_call(h,code="Z")$status,"invalid_code")
 expect_identical(.term_map_call(h,mapVersion="2")$status,"unknown_map_version")
 expect_identical(.term_map_call(h,targetVersion="2")$status,"unknown_map_scope")
 for (targets in list(list(list(code="X",equivalence="equal"),list(code="X",equivalence="equal")),
                     list(list(code="X",equivalence="equal"),list(code="Y",equivalence="equivalent")))) {
   h<-core_terminology_open(cs,concept_maps=list(.term_json(.term_map(targets))))
   q<-.term_map_call(h);expect_identical(q$status,"ambiguous_mapping")
   expect_true(is.na(q$target_code));expect_equal(nrow(q$candidates),2L)
 }
 for (eq in c("wider","subsumes","relatedto","specializes","narrower","inexact","disjoint","unmatched")) {
   t<-list(equivalence=eq)
   if(eq!="unmatched") t$code<-"X"
   if(eq %in% c("narrower","inexact")) t$comment<-"Fictional comparison"
   h<-core_terminology_open(cs,concept_maps=list(.term_json(.term_map(list(t)))))
   q<-.term_map_call(h);expect_identical(q$equivalence,eq)
   expect_true(is.na(q$target_code));expect_true(q$status %in% c("no_mapping","relationship_not_exact"))
 }
 empty<-.term_map();empty$group[[1]]$element[[1]]$target<-NULL
 h<-core_terminology_open(cs,concept_maps=list(.term_json(empty)))
 expect_identical(.term_map_call(h)$status,"no_target_declared")
 h<-core_terminology_open(cs[1],concept_maps=list(.term_json(.term_map())))
 expect_identical(.term_map_call(h)$status,"target_not_verified")
 expect_true(is.na(.term_map_call(h)$target_code))
 bad<-.term_map();bad$group[[1]]$element[[1]]$target[[1]]$dependsOn<-list(list(property=.term_v,value="toy"))
 expect_error(core_terminology_open(cs,concept_maps=list(.term_json(bad))),"unsupported_context_mapping")
 bad<-.term_map();bad$group[[1]]$unmapped<-list(mode="provided")
 expect_error(core_terminology_open(cs,concept_maps=list(.term_json(bad))),"unsupported_unmapped_rule")
 bad<-.term_map();bad$group[[1]]$element[[1]]$target[[1]]$code<-NULL
 expect_error(core_terminology_open(cs,concept_maps=list(.term_json(bad))),"missing_target_code")
 bad<-.term_map();bad$group[[1]]$element[[1]]$target[[1]]$code<-"MISSING"
 expect_error(core_terminology_open(cs,concept_maps=list(.term_json(bad))),"invalid_declared_code")
})

test_that("original bytes, artifact identity and input bounds remain explicit", {
 cs<-.term_base()
 h<-core_terminology_open(cs)
 h2<-core_terminology_open(rev(cs))
 m<-core_terminology_manifest(h)
 expect_identical(m,core_terminology_manifest(h2))
 expect_identical(m$artifacts$fingerprint[m$artifacts$url==.term_a],core_wire_fingerprint(cs[[1]]))
 h3<-core_terminology_open(list(paste0(cs[[1]]," "),cs[[2]]))
 expect_false(identical(m$context_fingerprint,core_terminology_manifest(h3)$context_fingerprint))
 expect_error(core_terminology_open(list(cs[[1]],cs[[1]])),"duplicate_artifact")
 expect_error(core_terminology_open(list(.term_cs())),"invalid_or_oversize_json")
 expect_error(core_terminology_open(list(paste0('{"resourceType":"CodeSystem","resourceType":"CodeSystem"}'))),"invalid_object")
 expect_error(core_terminology_open(list(charToRaw(paste(rep("x",2*1024^2+1),collapse="")))),"invalid_or_oversize_json")
 expect_error(core_terminology_open(rep(list(cs[[1]]),65)),"invalid_or_many_artifacts")
 expect_error(core_terminology_lookup(list(),.term_a,"1","A"),"invalid_handle")
})
