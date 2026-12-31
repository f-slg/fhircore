# Independent, schema-shaped synthetic fixture; no real clinical data.
.element_fixture <- function(version) {
  d <- tempfile("synthetic-elements-")
  dir.create(d)
  package <- core_model_releases()
  id <- package$package_id[match(version, package$version)]
  jsonlite::write_json(list(name = id, version = version,
      fhirVersions = list(version), canonical = "http://hl7.org/fhir",
      author = "HL7 Inc"), file.path(d,"package.json"), auto_unbox = TRUE)
  for (type in c("Patient","Observation","Resource")) {
    root <- list(path = type,min = 0L,max = "*")
    x <- list(resourceType = "StructureDefinition", id = type,
       url = paste0("http://hl7.org/fhir/StructureDefinition/",type),
       publisher = "HL7 International", fhirVersion = version,
       kind = "resource", abstract = type == "Resource",
       snapshot = list(element = list(root)))
    if (version != "1.0.2") {
      x$type <- type
      if (type != "Resource") x$derivation <- "specialization"
    }
    if (type == "Observation") {
      if (version == "1.0.2") {
        child <- list(path = "Observation.reference", min = 0L, max = "1",
              name = "syn-choice", nameReference = "legacy-name",
              type = list(list(code = "Reference",
                        profile = list("http://synthetic.invalid/Profile/P"))))
      } else {
        child <- list(path = "Observation.value[x]", min = 0L, max = "1",
             id = "Observation.value[x]", sliceName = "synthetic-slice",
             type = list(list(code = "Quantity"), list(code = "Reference",
                          targetProfile = list("http://synthetic.invalid/Profile/P"))),
             contentReference = "#Observation")
      }
      x$snapshot$element <- list(root,child,child)
    }
    jsonlite::write_json(x, file.path(d,paste0("StructureDefinition-",type,".json")),
                         auto_unbox = TRUE)
  }
  d
}

test_that("pinned element access retains choices, slices and per-type metadata", {
  for (version in c("1.0.2","4.0.1","5.0.0","6.0.0-snapshot1")) {
    d <- .element_fixture(version)
    h <- core_model_open(d, version, core_model_manifest(d)$fingerprint,
                         max_cached = 1L, require_r4_count = FALSE)
    result <- core_model_elements(h,"Observation")
    e <- result$elements
    expect_identical(result$version, version)
    expect_identical(result$profile, "base_definition_only")
    expect_identical(result$validation, "not_performed")
    expect_equal(nrow(e), 3L)
    expect_identical(e$path[2], e$path[3]) # never silently collapse slices
    expect_identical(e$min, rep(0L, 3L))
    expect_identical(e$max, c("*","1","1"))
    if (version == "1.0.2") {
      expect_true(all(is.na(e$element_id)))
      expect_identical(e$legacy_name_reference[2], "legacy-name")
      expect_identical(e$type_profiles[[2]][[1]], "http://synthetic.invalid/Profile/P")
      expect_identical(e$target_profiles[[2]][[1]], character())
      expect_false(any(e$choice))
    } else {
      expect_identical(e$choice, c(FALSE,TRUE,TRUE))
      expect_identical(e$slice_name[2], "synthetic-slice")
      expect_identical(e$type_codes[[2]], c("Quantity","Reference"))
      expect_identical(e$target_profiles[[2]][[2]], "http://synthetic.invalid/Profile/P")
      expect_identical(e$content_reference[2], "#Observation")
    }
    expect_identical(core_model_cache_info(h)$entries, 1L)
    expect_identical(core_model_elements(h,"Observation"), result)
    core_model_elements(h,"Patient")
    expect_identical(core_model_cache_info(h)$entries, 1L)
    expect_error(core_model_elements(h,"Resource"), "abstract_model_not_allowed")
    expect_true(core_model_elements(h,"Resource",allow_abstract = TRUE)$abstract)
    expect_error(core_model_elements(h,"InventedResource"), "unknown_base_resource")
    unlink(d,recursive = TRUE)
  }
})

test_that("cache never returns stale content, invalid limits or bad cards", {
  d <- .element_fixture("4.0.1")
  on.exit(unlink(d,recursive = TRUE))
  manifest <- core_model_manifest(d)$fingerprint
  expect_error(core_model_open(d,"4.0.1",manifest,max_cached = 33L,FALSE),
               "invalid_model_cache_limit")
  h <- core_model_open(d,"4.0.1",manifest,max_cached = 1L,
                       require_r4_count = FALSE)
  before <- core_model_elements(h,"Observation")
  path <- file.path(d,"StructureDefinition-Observation.json")
  x <- jsonlite::read_json(path,simplifyVector=FALSE)
  x$snapshot$element[[2]]$max <- "invalid"
  jsonlite::write_json(x,path,auto_unbox=TRUE)
  expect_error(core_model_elements(h,"Observation"), "digest_mismatch")
  current <- core_model_manifest(d)$files
  expect_false(identical(before$fingerprint,
       current$fingerprint[current$file == "StructureDefinition-Observation.json"]))
  h2 <- core_model_open(d,"4.0.1",core_model_manifest(d)$fingerprint,
                        max_cached=0L,require_r4_count=FALSE)
  expect_error(core_model_elements(h2,"Observation"),"invalid_element_cardinality")
  core_model_elements(h2,"Patient")
  expect_identical(core_model_cache_info(h2)$entries,0L)
})

test_that("missing element fields are not taken from longer names", {
  row <- function(...) .core_element_row(list(path = "A.b", ...))
  x <- row(min = 0L, max = "*", nameReference = "group")
  expect_identical(x$legacy_name, NA_character_)
  expect_identical(x$legacy_name_reference, "group")
  expect_error(row(minValueInteger = 3L, max = "5"),
               "fhircore_invalid_element_cardinality")
  expect_error(row(min = 0L, maxValueString = "7"),
               "fhircore_invalid_element_cardinality")
  expect_identical(row(min = 0L, max = "1",
                       typeName = list(list(code = "z")))$type_codes, character())
})
