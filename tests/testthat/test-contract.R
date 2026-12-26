test_that("registry is explicit, unique and never advertises conversion", {
  r <- core_standard_registry()
  expect_false(anyDuplicated(r[c("family", "version", "artifact")]) > 0L)
  expect_false(any(r$conversion))
  expect_true(all(c("hl7v2", "hl7v3", "cda", "fhir") %in% r$family))
  expect_identical(r$version[r$family == "cda"], "R2.0")
  expect_identical(r$artifact[r$family == "hl7v3"],
      c("PRPA_IN201301UV02", "PRPA_IN201302UV02", "PRPA_IN201304UV02"))
  expect_identical(r$implementation[r$version == "6.0.0-snapshot1"],
                   "experimental_metadata_only")
  expect_true(all(r$implementation[r$family %in% c("hl7v2","hl7v3","cda")]
                  == "planned"))
  for (i in seq_len(nrow(r))) {
    contract <- core_transform_contract(r$family[i], r$version[i],
                        r$artifact[i], "4.0.1", "synthetic mapping")
    expect_false(contract$executable)
    expect_identical(contract$source_status, r$implementation[i])
  }
  expect_error(core_transform_contract("hl7v2", "2.x", "ER7",
               "4.0.1", "demo"), "unknown_source")
  expect_error(core_transform_contract("hl7v3", "NE2008", "*",
               "4.0.1", "demo"), "unknown_source")
  expect_error(core_transform_contract("cda", "R2", "ClinicalDocument",
               "4.0.1", "demo"), "unknown_source")
  expect_error(core_transform_contract("hl7v2", "2.5.1", "ER7",
               "R6", "demo"), "unknown_target")
  expect_false(core_transform_contract("hl7v2", "2.5.1", "ER7",
                 "6.0.0-snapshot1", "demo")$executable)
  expect_error(core_transform_contract("fhir", "4.0.1", "Resource",
               "4.0.1", list("mapping")), "must_be_raw_or_text")
})

test_that("scoped identity and reference checking have strict bounds", {
  p <- list(resourceType = "Patient", id = "syn-1")
  o <- list(resourceType = "Observation", id = "syn-1")
  x <- core_identity_index(list(p, p, p, o), c("a", "a", "b", "a"))
  expect_identical(x$duplicate, c(TRUE, TRUE, FALSE, FALSE))
  expect_equal(nrow(core_identity_index(list(), character())), 0L)
  expect_error(core_identity_index(list(p), c("a", "b")), "invalid_identity")
  expect_error(core_identity_index(list(p), "https://synthetic.invalid"),
               "invalid_identity")
  expect_identical(core_reference_type("Patient/syn-1", "Patient"),
                   "lexical_match")
  expect_error(core_reference_type("Patient/syn-1", "Observation"),
               "reference_type_mismatch")
  expect_identical(core_reference_type("Patient/syn-1/_history/2", "Patient"),
                   "lexical_match")
  for (ref in c("#", "#a", "https://synthetic.invalid/Patient/a",
                "urn:oid:2.16.840.1")) {
    expect_identical(core_reference_type(ref, "Patient"), "unverified")
  }
  expect_error(core_reference("https://example.invalid\\Patient/a"), "invalid")
  expect_error(core_identity(setNames(p, c("resourceType", NA))), "invalid")
})

test_that("diagnostics contain codes, not arbitrary payloads", {
  marker <- "SYNTHETIC-DO-NOT-LOG"
  bad <- paste0("Patient/", marker, " invalid")
  error_text <- function(expr) tryCatch({ force(expr); "" },
                                       error = function(e) conditionMessage(e))
  expect_identical(error_text(core_reference(bad)), "fhircore_invalid_reference")
  expect_identical(error_text(core_identity(list(resourceType = "Patient",
                                        id = paste(marker, "invalid")))),
                   "fhircore_invalid_resource_identity")
  p <- core_provenance(marker, paste(marker, "mapping"))
  expect_false(any(grepl(marker, unlist(p), fixed = TRUE)))
  contract <- core_transform_contract("cda", "R2.0", "ClinicalDocument",
                                      "4.0.1", marker)
  expect_false(any(grepl(marker, unlist(contract), fixed = TRUE)))
  expect_error(core_loss_report(paste("Patient.name", marker), "dropped",
                                 "lost"), "invalid_loss_report")
  expect_error(core_loss_report("Patient.name", paste("lost", marker),
                                 "lost"), "invalid_loss_report")
  # Restricted symbolic fields are NOT an anonymization guarantee.
  expect_error(core_assert_no_reported_loss(
      data.frame(path = "Patient.name", code = "missing", status = "lost",
                 value = marker)), "invalid_loss_report")
})
