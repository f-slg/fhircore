test_that("version metadata and capability gates never imply R6 support", {
  v <- core_versions()
  expect_equal(v$version[v$release == "R4"], "4.0.1")
  expect_equal(v$version[v$release == "R6"], "6.0.0-snapshot1")
  expect_equal(v$implementation[v$release == "R6"],
               "experimental_metadata_only")
  expect_identical(core_require_version("4.0.1", "identity"), "4.0.1")
  expect_error(core_require_version("R6"), "unknown_or_unpinned_version")
  expect_error(core_require_version("6.0.0-snapshot1"),
               "capability_unavailable")
  expect_error(core_require_version("4.0.1", "profile_validation"),
               "capability_unavailable")
  expect_error(core_require_version("5.0.0", "reference"),
               "capability_unavailable")
  expect_error(core_require_version("4.0.1", "made_up"), "unknown_capability")
  expect_false(any(core_capabilities()$available[
    core_capabilities()$version != "4.0.1"]))
})

test_that("local resource identity does not collapse servers or versions", {
  resource <- list(resourceType = "Patient", id = "synthetic-1")
  expect_equal(core_identity(resource)$local_key, "Patient/synthetic-1")
  expect_equal(core_identity(resource)$version, "4.0.1")
  expect_error(core_identity(list(resourceType = "Patient", id = "bad id")),
               "invalid_resource_identity")
  expect_error(core_identity(list(resourceType = "Patient", id = "ok\n")),
               "invalid_resource_identity")
  expect_error(core_identity(list(resourceType = "patient", id = "ok")),
               "invalid_resource_identity")
  expect_error(core_identity(list(resourceType = "Patient")), "invalid")
  expect_error(core_identity(list(resourceType = "Patient",
                                  id = strrep("x", 65L))), "invalid")
  expect_error(core_identity(list(resourceType = "Patient", id = "x"),
                             version = "6.0.0-snapshot1"), "unavailable")
  expect_error(core_identity(list(resourceType = "Patient", id = "x",
                                  id = "y")), "invalid")
})

test_that("reference classes remain distinct without network resolution", {
  expect_identical(core_reference("Patient/synthetic-1")$kind, "relative")
  expect_identical(core_reference("Patient/synthetic-1")$resource_type,
                   "Patient")
  versioned <- core_reference("Observation/o-1/_history/2")
  expect_identical(versioned$kind, "relative_versioned")
  expect_identical(versioned$id, "o-1")
  expect_identical(versioned$version_id, "2")
  expect_identical(core_reference("#contained")$kind, "contained")
  expect_identical(core_reference("#")$kind, "container")
  expect_identical(core_reference(
    "urn:uuid:00000000-0000-0000-0000-000000000001")$kind, "urn_uuid")
  expect_identical(core_reference("urn:oid:2.16.840.1")$kind, "urn_oid")
  expect_identical(core_reference(
    "https://synthetic.invalid/base/Patient/example")$kind, "absolute_http")
  expect_null(core_reference(
    "https://synthetic.invalid/base/Patient/example")$id)
  expect_identical(core_reference(list(identifier = list(value = "demo")))$kind,
                   "logical_identifier")
  expect_identical(core_reference(list(display = "Example only"))$kind,
                   "display_only")
  expect_identical(core_reference(list(reference = "Patient/a"))$kind,
                   "relative")
  expect_error(core_reference("Patient/synthetic-1/"), "invalid_reference")
  expect_error(core_reference("Patient/a/?foo"), "unsupported_reference")
  expect_error(core_reference("#two ids"), "invalid_reference")
  expect_error(core_reference("https://user@example.invalid/Patient/a"),
               "invalid_absolute_reference")
  expect_error(core_reference("urn:uuid:bad"), "unsupported_reference")
  expect_error(core_reference(list(reference = NULL)), "invalid_reference")
})

test_that("wire fingerprints distinguish decimal lexical precision", {
  expect_identical(core_wire_fingerprint("abc"),
    paste0("sha256:", "ba7816bf8f01cfea414140de5dae2223",
           "b00361a396177a9cb410ff61f20015ad"))
  expect_identical(core_wire_fingerprint(charToRaw("abc")),
                   core_wire_fingerprint("abc"))
  expect_false(identical(core_wire_fingerprint('{"value":0.50}'),
                         core_wire_fingerprint('{"value":0.5}')))
  expect_error(core_wire_fingerprint(list(value = 0.5)),
               "must_be_raw_or_text")
  p <- core_provenance('{"value":0.50}', "mapping v1")
  expect_equal(p, core_provenance('{"value":0.50}', "mapping v1"))
  expect_false(identical(p$mapping_fingerprint,
    core_provenance('{"value":0.50}', "mapping v2")$mapping_fingerprint))
  expect_identical(names(p),
    c("contract", "fhir_version", "input_fingerprint", "mapping_fingerprint"))
})

test_that("loss reports use closed status and refuse free-form paths", {
  ok <- core_loss_report("Patient.name[0].family", "copied", "preserved")
  expect_true(core_assert_no_reported_loss(ok))
  loss <- core_loss_report("Patient.name[0]", "missing_mapping", "unmapped")
  expect_error(core_assert_no_reported_loss(loss), "non_preserved")
  normalized <- core_loss_report("Observation.value", "precision_changed",
                                 "normalized")
  expect_error(core_assert_no_reported_loss(normalized), "non_preserved")
  expect_error(core_loss_report("Patient.name value", "copied", "preserved"),
               "invalid_loss_report")
  expect_error(core_loss_report("Patient.name", "free text", "preserved"),
               "invalid_loss_report")
  expect_error(core_loss_report("Patient.name", "x", "maybe"), "invalid")
  expect_error(core_loss_report(c("Patient.id", "Patient.name"), "x",
                                "preserved"), "invalid")
  expect_true(core_assert_no_reported_loss(core_loss_report()))
  expect_error(core_assert_no_reported_loss(
    data.frame(path = "Patient.id", code = "x", status = NA_character_)),
    "invalid_loss_report")
})
