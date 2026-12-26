# Fabricated base definitions to exercise exact comparisons, never normative.
.diff_element <- function(path, min = 0L, max = "1", type = NULL,
                          id = path, slice = NULL, legacy = NULL,
                          content = NULL, old_content = NULL) {
  e <- list(path = path,min = min,max = max)
  if (!is.null(id)) e$id <- id
  if (!is.null(type)) e$type <- lapply(type, function(x) list(code=x))
  if (!is.null(slice)) e$sliceName <- slice
  if (!is.null(legacy)) e$name <- legacy
  if (!is.null(content)) e$contentReference <- content
  if (!is.null(old_content)) e$nameReference <- old_content
  e
}

.diff_fixture <- function(version, definitions) {
  d <- tempfile("diff-fixture-")
  dir.create(d)
  r <- core_model_releases()
  id <- r$package_id[match(version,r$version)]
  jsonlite::write_json(list(name=id,version=version,fhirVersions=list(version),
     canonical="http://hl7.org/fhir",author="HL7 Inc"),
     file.path(d,"package.json"),auto_unbox=TRUE)
  for (type in names(definitions)) {
    root <- .diff_element(type,max="*",id=if(version=="1.0.2") NULL else type)
    x <- list(resourceType="StructureDefinition",id=type,
        publisher="HL7 International",fhirVersion=version,kind="resource",
        url=paste0("http://hl7.org/fhir/StructureDefinition/",type),
        abstract=type=="Resource",snapshot=list(element=c(list(root),definitions[[type]])))
    if (version != "1.0.2") {
      x$type <- type
      if (type != "Resource") x$derivation <- "specialization"
    }
    jsonlite::write_json(x,file.path(d,paste0("StructureDefinition-",type,".json")),
                         auto_unbox=TRUE)
  }
  d
}

test_that("exact paths, choices and cardinalities diff without pairing ambiguous slices", {
  e <- .diff_element
  a_subject <- e("Observation.subject",type="Reference")
  a_subject$type[[1]]$targetProfile <- list("http://synthetic.invalid/Patient")
  b_subject <- a_subject
  b_subject$type[[1]]$targetProfile <- list("http://synthetic.invalid/Group")
  a <- list(e("Observation.status",type="code"),
    e("Observation.value[x]",type=c("Quantity","string")), a_subject,
    e("Observation.old",type="string"),
    e("Observation.component",slice="old",type="BackboneElement"),
    e("Observation.component",slice="shared",type="BackboneElement"),
    e("Observation.dup",id=NULL),e("Observation.dup",id=NULL),
    e("Observation.nested",id="Observation.nested:one"),
    e("Observation.nested",id="Observation.nested:two"))
  b <- list(e("Observation.status",min=1L,type="code"),
    e("Observation.value[x]",type=c("Quantity","CodeableConcept")), b_subject,
    e("Observation.new",type="string"),
    e("Observation.component",slice="new",type="BackboneElement"),
    e("Observation.component",slice="shared",type="BackboneElement"),
    e("Observation.dup",id=NULL),e("Observation.dup",id=NULL),
    e("Observation.nested",id="Observation.nested:two",max="*"),
    e("Observation.nested",id="Observation.nested:one"))
  d1 <- .diff_fixture("4.0.1",list(Observation=a,Bundle=list(),Resource=list()))
  d2 <- .diff_fixture("5.0.0",list(Observation=b,Bundle=list(),Resource=list()))
  on.exit(unlink(c(d1,d2),recursive=TRUE))
  L <- core_model_open(d1,"4.0.1",core_model_manifest(d1)$fingerprint,require_r4_count=FALSE)
  R <- core_model_open(d2,"5.0.0",core_model_manifest(d2)$fingerprint,require_r4_count=FALSE)
  diff <- core_model_diff(L,R,"Observation")
  x <- diff$changes
  expect_identical(diff$resource_status,"changed_structure")
  expect_false(diff$mapping_inferred)
  expect_false(diff$clinical_equivalence_established)
  expect_identical(diff$validation,"not_performed")
  expect_identical(diff$left$manifest_fingerprint,L$manifest_fingerprint)
  expect_identical(diff$right$manifest_fingerprint,R$manifest_fingerprint)
  expect_false(identical(diff$left$definition_fingerprint,diff$right$definition_fingerprint))
  # Each source/target element represented exactly once.
  expect_identical(sort(x$left_index[!is.na(x$left_index)]),seq_len(nrow(diff$left_elements)))
  expect_identical(sort(x$right_index[!is.na(x$right_index)]),seq_len(nrow(diff$right_elements)))
  q <- x[x$path=="Observation.status",]
  expect_identical(q$status,"changed")
  expect_identical(q$changed_fields[[1]],"min")
  expect_identical(q$left_min,0L)
  expect_identical(q$right_min,1L)
  val <- x[x$path=="Observation.value[x]",]
  expect_true(val$left_choice && val$right_choice)
  expect_true("type_codes" %in% val$changed_fields[[1]])
  subject <- x[x$path=="Observation.subject",]
  expect_true("target_profiles" %in% subject$changed_fields[[1]])
  expect_identical(x$status[x$path=="Observation.old"],"removed")
  expect_identical(x$status[x$path=="Observation.new"],"added")
  expect_identical(x$status[x$path=="Observation.component" & x$slice_name=="old"],"removed")
  expect_identical(x$status[x$path=="Observation.component" & x$slice_name=="new"],"added")
  dup <- x[x$path=="Observation.dup",]
  expect_identical(dup$status,rep("ambiguous",4L))
  expect_true(all(is.na(dup$left_index) | is.na(dup$right_index)))
  nested <- x[x$path=="Observation.nested",]
  expect_equal(sum(nested$status=="changed"),1L)
  expect_equal(sum(nested$status=="unchanged"),1L)
  expect_identical(core_model_diff(L,R,"Observation"),diff)
  expect_identical(core_model_diff(L,R,"Bundle")$left$category,"special_payload")
  expect_error(core_model_diff(L,R,"Resource"),"abstract_model_not_allowed")
  expect_true(core_model_diff(L,R,"Resource",TRUE)$right$abstract)
})

test_that("legacy model identity is compared structurally without inferred rename", {
  old <- list(.diff_element("Observation.reference",type="Reference",id=NULL,
                         legacy="legacyName",old_content="oldContent"))
  newer <- list(.diff_element("Observation.reference",type="Reference",
                           content="#Observation"))
  d1 <- .diff_fixture("1.0.2",list(Observation=old,Conformance=list()))
  d2 <- .diff_fixture("3.0.2",list(Observation=newer,CapabilityStatement=list()))
  on.exit(unlink(c(d1,d2),recursive=TRUE))
  L <- core_model_open(d1,"1.0.2",core_model_manifest(d1)$fingerprint)
  R <- core_model_open(d2,"3.0.2",core_model_manifest(d2)$fingerprint)
  diff <- core_model_diff(L,R,"Observation")
  row <- diff$changes[diff$changes$path=="Observation.reference",]
  expect_identical(row$status,"changed")
  expect_true(all(c("legacy_name","legacy_name_reference","content_reference",
                    "element_id") %in% row$changed_fields[[1]]))
  old_type <- core_model_diff(L,R,"Conformance")
  new_type <- core_model_diff(L,R,"CapabilityStatement")
  expect_identical(old_type$resource_status,"removed")
  expect_true(all(old_type$changes$status=="removed"))
  expect_identical(new_type$resource_status,"added")
  expect_true(all(new_type$changes$status=="added"))
  expect_false(old_type$mapping_inferred)
  expect_false(new_type$mapping_inferred)
  expect_error(core_model_diff(L,R,"UnknownResource"),"unknown_base_resource")
})
