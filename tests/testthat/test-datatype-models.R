# Fabricated schema-shaped fixtures only: not normative definitions.
.datatype_fixture <- function(version, types = c("Patient", "Bundle", "Parameters",
    "Binary", "Resource"), publisher = "HL7 Inc") {
  d <- tempfile("synthetic-core-")
  dir.create(d)
  package <- core_model_releases()
  id <- package$package_id[match(version, package$version)]
  jsonlite::write_json(list(name = id, version = version,
      fhirVersions = list(version), canonical = "http://hl7.org/fhir",
      author = publisher), file.path(d,"package.json"), auto_unbox = TRUE)
  for (type in types) {
    x <- list(resourceType = "StructureDefinition", id = type,
              url = paste0("http://hl7.org/fhir/StructureDefinition/", type),
              publisher = "Health Level Seven International (FHIR Infrastructure)",
              fhirVersion = version, kind = "resource", abstract = type %in% c("Resource", "DomainResource"),
              snapshot = list(element = list(list(path = type, min = 0L, max = "*"))))
    if (version != "1.0.2") {
      x$type <- type
      if (type != "Resource") x$derivation <- "specialization"
    }
    jsonlite::write_json(x, file.path(d,paste0("StructureDefinition-",type,".json")),
                         auto_unbox = TRUE)
  }
  d
}

test_that("base datatype metadata shares model pin and bounded reader",{
 d <- .datatype_fixture("4.0.1")
 on.exit(unlink(d,recursive=TRUE))
 make <- function(name,kind="complex-type",abstract=FALSE,derivation="specialization",publisher="HL7 FHIR Standard") {
  x <- list(resourceType="StructureDefinition",id=name,type=name,
    url=paste0("http://hl7.org/fhir/StructureDefinition/",name),
    publisher=publisher,fhirVersion="4.0.1",kind=kind,
    abstract=abstract,derivation=derivation,
    snapshot=list(element=list(list(path=name,min=0L,max="*"),
      list(path=paste0(name,".value[x]"),min=0L,max="1",
        type=list(list(code="string"),list(code="Coding"))))))
  jsonlite::write_json(x,file.path(d,paste0("StructureDefinition-",name,".json")),
    auto_unbox=TRUE)
 }
 make("Identifier");make("string","primitive-type");make("Element",abstract=TRUE)
 make("SimpleQuantity",derivation="constraint")
 pin <- core_model_manifest(d)$fingerprint
 h <- core_model_open(d,"4.0.1",pin,1L,FALSE)
 c <- core_model_datatypes(h)
 expect_setequal(c$datatype,c("Identifier","string","Element"))
 expect_false("SimpleQuantity" %in% c$datatype)
 out <- core_model_datatype_elements(h,"Identifier")
 expect_identical(out$manifest_fingerprint,pin)
 expect_identical(out$datatype,"Identifier")
 expect_identical(out$elements$type_codes[[2]],c("string","Coding"))
 expect_true(out$elements$choice[2])
 expect_identical(out$validation,"not_performed")
 expect_identical(core_model_datatype_elements(h,"Identifier"),out)
 core_model_elements(h,"Patient");expect_equal(core_model_cache_info(h)$entries,1L)
 expect_error(core_model_datatype_elements(h,"Patient"),"resource_not_datatype")
 expect_error(core_model_datatype_elements(h,"SimpleQuantity"),"unknown_base_datatype")
 expect_error(core_model_datatype_elements(h,"Element"),"abstract_model_not_allowed")
 expect_true(core_model_datatype_elements(h,"Element",TRUE)$abstract)
 expect_identical(core_model_datatype_elements(h,"string")$kind,"primitive-type")
 core_model_datatype_elements(h,"Identifier")
 p <- file.path(d,"StructureDefinition-Identifier.json")
 x <- jsonlite::read_json(p);x$snapshot$element[[2]]$max <- "*"
 jsonlite::write_json(x,p,auto_unbox=TRUE)
 expect_error(core_model_datatype_elements(h,"Identifier"),"digest_mismatch")
 make("Untrusted",publisher="Unrelated Publisher")
 expect_error(core_model_open(d,"4.0.1",core_model_manifest(d)$fingerprint,require_r4_count=FALSE),"invalid_base_datatype_metadata")
 old <- .datatype_fixture("3.0.2")
 on.exit(unlink(old,recursive=TRUE),add=TRUE)
 old_h <- core_model_open(old,"3.0.2",core_model_manifest(old)$fingerprint)
 expect_equal(nrow(core_model_datatypes(old_h)),0L)
 expect_error(core_model_datatype_elements(old_h,"Identifier"),"unknown_base_datatype")
})

test_that("DSTU2 source kind and historical primitive classification are explicit",{
 d <- .datatype_fixture("1.0.2")
 on.exit(unlink(d,recursive=TRUE))
 make <- function(name,constrained=NULL,root=name,abstract=FALSE) {
   x <- list(resourceType="StructureDefinition",id=name,
    url=paste0("http://hl7.org/fhir/StructureDefinition/",name),
    publisher="HL7 FHIR Standard",fhirVersion="1.0.2",kind="datatype",
    abstract=abstract,base="http://hl7.org/fhir/StructureDefinition/Element",
    snapshot=list(element=list(list(path=root,min=0L,max="*"),
      list(path=paste0(root,".value"),min=0L,max="1",
        type=list(list(extension=list(list(url="http://synthetic.invalid/meta"))))))))
   if (!is.null(constrained)) x$constrainedType <- constrained
   jsonlite::write_json(x,file.path(d,paste0("StructureDefinition-",name,".json")),auto_unbox=TRUE)
 }
 make("Identifier");make("string");make("code","string","string");make("Age","Quantity","Quantity")
 pin <- core_model_manifest(d)$fingerprint
 h <- core_model_open(d,"1.0.2",pin,max_cached=2L)
 cat <- core_model_datatypes(h)
 expect_setequal(cat$datatype,c("Identifier","string"))
 expect_true(all(cat$source_kind=="datatype"))
 x <- core_model_datatype_elements(h,"string")
 expect_identical(x$kind,"primitive-type")
 expect_identical(x$source_kind,"datatype")
 expect_identical(x$classification,"legacy_explicit_base_name_registry")
 expect_true(is.na(x$elements$type_codes[[2]][1]))
 expect_false(is.null(x$elements$type_details[[2]][[1]]$extension))
 expect_error(core_model_datatype_elements(h,"code"),"unknown_base_datatype")
 expect_error(core_model_datatype_elements(h,"Age"),"unknown_base_datatype")
 make("InventedDatatype")
 expect_error(core_model_open(d,"1.0.2",core_model_manifest(d)$fingerprint),
             "unidentified_legacy_base_datatype")
})
test_that("datatype availability is distinct from clinical validation",{
 x <- core_model_capabilities()
 d <- x[x$capability=="base_datatype_introspection",]
 expect_false(d$available[d$version=="0.0.82"])
 expect_true(all(d$available[d$version!="0.0.82"]))
 expect_match(d$status[d$version=="1.0.2"],"historical")
 expect_match(d$status[d$version=="6.0.0-snapshot1"],"experimental")
 expect_false(any(x$available[x$capability=="clinical_profile_validation"]))
})
