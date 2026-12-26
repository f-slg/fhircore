# Fabricated schema-shaped fixtures only: not normative definitions.
.model_fixture <- function(version, types = c("Patient", "Bundle", "Parameters",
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

test_that("model inventory is version-pinned, explicit, and only metadata", {
  r <- core_model_releases()
  expect_identical(r$version, c("0.0.82","1.0.2","3.0.2","4.0.1","4.3.0",
                                "5.0.0","6.0.0-snapshot1"))
  expect_identical(r$package_id[4L], "hl7.fhir.r4.core")
  expect_true(is.na(r$package_id[1L]))
  legacy <- core_dstu1_catalog()
  expect_false(any(legacy$schema_available))
  expect_equal(nrow(legacy), 49L)
  expect_identical(legacy$annotation[legacy$resource_type == "ConceptMap"],
                   "informative")
  expect_identical(legacy$annotation[legacy$resource_type == "DeviceObservationReport"],
                   "for_committee")
  for (version in r$version[-1L]) {
    d <- .model_fixture(version)
    manifest <- core_model_manifest(d)
    catalog <- core_import_models(d, version, manifest$fingerprint,
                                   require_r4_count = FALSE)
    expect_equal(unname(catalog$counts), c(4,1,3,1))
    expect_true(core_assert_model_inventory(catalog,
                              c("Patient","Binary","Bundle","Parameters")))
    expect_true(all(catalog$catalog$schema_available))
    expect_true(all(catalog$catalog$construction_support == "unverified"))
    expect_false(any(catalog$catalog$clinical_profile_validation))
    expect_false(catalog$conformance)
    expect_error(core_assert_model_inventory(catalog, "Patient"), "inventory_mismatch")
    unlink(d, recursive = TRUE)
  }
})

test_that("digest, wrong publisher, non-base profiles, and counts fail closed", {
  d <- .model_fixture("4.0.1")
  on.exit(unlink(d, recursive = TRUE))
  manifest <- core_model_manifest(d)
  expect_error(core_import_models(d, "4.0.1", manifest$fingerprint),
               "r4_inventory_count_mismatch")
  expect_error(core_import_models(d, "0.0.82", manifest$fingerprint),
               "legacy_profile_unavailable")
  expect_error(core_import_models(d, "R4", manifest$fingerprint),
               "unknown_or_unpinned")
  expect_error(core_import_models(d, "5.0.0", manifest$fingerprint),
               "wrong_model_package_metadata")
  expect_error(core_import_models(d, "4.0.1", paste0("sha256:",strrep("0",64))),
               "manifest_mismatch")
  file <- file.path(d, "StructureDefinition-Patient.json")
  x <- jsonlite::read_json(file, simplifyVector = FALSE)
  x$publisher <- "Unrelated Publisher"
  jsonlite::write_json(x, file, auto_unbox = TRUE)
  expect_error(core_import_models(d, "4.0.1", manifest$fingerprint, FALSE),
               "manifest_mismatch")
  expect_error(core_import_models(d, "4.0.1",
               core_model_manifest(d)$fingerprint, FALSE), "invalid_base_model")
  x$publisher <- "HL7 International"
  jsonlite::write_json(x, file, auto_unbox = TRUE)
  file.copy(file, file.path(d,"StructureDefinition-Duplicate.json"))
  expect_error(core_import_models(d, "4.0.1",
               core_model_manifest(d)$fingerprint, FALSE), "duplicate_base_model")
  unlink(file.path(d,"StructureDefinition-Duplicate.json"))
  x$derivation <- "constraint"
  jsonlite::write_json(x,file.path(d,"StructureDefinition-Profile.json"),
                       auto_unbox = TRUE)
  catalog <- core_import_models(d,"4.0.1",core_model_manifest(d)$fingerprint,FALSE)
  expect_equal(unname(catalog$counts), c(4,1,3,1))
  wrong <- .model_fixture("4.0.1",publisher = "Unrelated Publisher")
  on.exit(unlink(wrong, recursive = TRUE), add = TRUE)
  expect_error(core_import_models(wrong, "4.0.1",
               core_model_manifest(wrong)$fingerprint, FALSE),
               "wrong_model_package_metadata")
})

test_that("synthetic full count and cross-version type sets are checked", {
  ordinary <- c("Patient", paste0("SyntheticResource", seq_len(142L)))
  full <- c(ordinary, "Bundle","Parameters","Binary","Resource","DomainResource")
  d <- .model_fixture("4.0.1", full)
  on.exit(unlink(d,recursive = TRUE))
  catalog <- core_import_models(d,"4.0.1",core_model_manifest(d)$fingerprint)
  expect_equal(unname(catalog$counts), c(146,143,3,2))
  expect_true(core_assert_model_inventory(catalog,full[!full %in%
                                                c("Resource","DomainResource")]))
  # Fixture counts are not real official inventories. Same name is not proof
  # of cross-version schema equivalence; version fingerprints are independent.
  a <- .model_fixture("1.0.2",c("Patient","Conformance"))
  b <- .model_fixture("4.0.1",c("Patient","CapabilityStatement"))
  on.exit(unlink(c(a,b),recursive = TRUE), add = TRUE)
  A <- core_import_models(a,"1.0.2",core_model_manifest(a)$fingerprint,FALSE)
  B <- core_import_models(b,"4.0.1",core_model_manifest(b)$fingerprint,FALSE)
  expect_identical(setdiff(A$catalog$resource_type,B$catalog$resource_type),
                   "Conformance")
  expect_identical(setdiff(B$catalog$resource_type,A$catalog$resource_type),
                   "CapabilityStatement")
  expect_false(identical(A$manifest_fingerprint,B$manifest_fingerprint))
})

test_that("bundled official discovery catalogs retain exact observed classes", {
  count <- c("1.0.2" = 94L, "3.0.2" = 117L, "4.0.1" = 146L,
             "4.3.0" = 141L, "5.0.0" = 158L, "6.0.0-snapshot1" = 120L)
  for (v in names(count)) {
    x <- core_observed_model_catalog(v)
    expect_equal(sum(!x$abstract), unname(count[v]))
    expect_false(anyDuplicated(x$resource_type) > 0L)
    expect_false(any(x$clinical_profile_validation))
  }
  x <- core_observed_model_catalog("4.0.1")
  expect_identical(x$resource_type[x$category == "special_payload"],
                   c("Binary","Bundle","Parameters"))
  expect_equal(sum(x$category == "row_resource"),143L)
  expect_error(core_observed_model_catalog("R6"), "unknown_or_unpinned")
})

test_that("single UTF-8 BOM is a parser view only; original wire bytes stay pinned", {
  d <- .model_fixture("1.0.2",c("Patient"))
  on.exit(unlink(d,recursive = TRUE))
  file <- file.path(d,"StructureDefinition-Patient.json")
  original <- readBin(file,"raw",n=file.info(file)$size)
  original_manifest <- core_model_manifest(d)$fingerprint
  bom <- as.raw(c(239L,187L,191L))
  writeBin(c(bom,original),file)
  with_bom <- core_model_manifest(d)
  expect_false(identical(with_bom$fingerprint,original_manifest))
  expect_error(core_import_models(d,"1.0.2",original_manifest,FALSE),
               "manifest_mismatch")
  expect_warning(imported <- core_import_models(d,"1.0.2",with_bom$fingerprint,FALSE), NA)
  expect_identical(imported$catalog$resource_type,"Patient")
  expect_identical(imported$catalog$fingerprint,core_wire_fingerprint(c(bom,original)))
  handle <- core_model_open(d,"1.0.2",with_bom$fingerprint,require_r4_count=FALSE)
  expect_warning(core_model_elements(handle,"Patient"),NA)
  for (bad in list(c(bom,bom,original),c(as.raw(c(255L,254L)),original),
                   c(original,as.raw(0L)),c(original,as.raw(255L)))) {
    writeBin(bad,file)
    expect_error(core_import_models(d,"1.0.2",core_model_manifest(d)$fingerprint,FALSE),
                 "invalid_model_encoding")
  }
})
