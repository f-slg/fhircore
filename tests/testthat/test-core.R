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

test_that("declared types agree with relative and historical identities", {
  for (literal in c("Patient/demo", "Patient/demo/_history/v2")) {
    for (type in c("Patient", "http://hl7.org/fhir/StructureDefinition/Patient",
                   "https://hl7.org/fhir/StructureDefinition/Patient")) {
      expect_identical(core_reference(list(reference = literal, type = type)),
                       core_reference(literal))
    }
    for (type in c("Device", "http://hl7.org/fhir/StructureDefinition/Device",
                   "https://other.invalid/StructureDefinition/Patient")) {
      expect_error(core_reference(list(reference = literal, type = type)),
                   "fhircore_reference_type_mismatch")
    }
    for (type in list(NULL, NA_character_, "", 1, "Patient ", c("A", "B"))) {
      expect_error(core_reference(list(reference = literal, type = type)),
                   "fhircore_invalid_reference_type")
    }
  }
  # A server URL can use any path. It cannot establish the target type.
  absolute <- list(reference = "https://site.invalid/path/demo", type = "Patient")
  expect_identical(core_reference(absolute)$kind, "absolute_http")
  expect_null(core_reference(absolute)$id)
  expect_identical(core_reference(c(target = "#"))$kind, "container")
})

test_that("HTTP reference authorities need a host and a usable port", {
  for (bad in c("site.invalid:", "site.invalid:abc", "site.invalid:0",
                "site.invalid:65536", "[::1", "[::1]:65536", "a:b:c",
                "[abc]", "[:::]", ".", "..", "site..invalid")) {
    expect_error(core_reference(paste0("https://", bad, "/Patient/a")),
                 "invalid_absolute_reference")
  }
  for (host in c("site.invalid", "site.invalid:65535", "127.0.0.1:80",
                 "[2001:db8::1]:443")) {
    expect_identical(core_reference(paste0("https://", host, "/a@b"))$kind,
                     "absolute_http")
  }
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

test_that("identity and reference lists need a name for every element", {
  expect_error(core_identity(list(resourceType = "Patient", id = "a", 1)),
               "invalid_resource_identity")
  expect_error(core_reference(list(reference = "Patient/a", 1)),
               "invalid_reference")
})

test_that("malformed OID and absolute references are refused", {
  expect_error(core_reference("urn:oid:9.1"), "unsupported_reference")
  expect_error(core_reference("urn:oid:2.016"), "unsupported_reference")
  expect_error(core_reference("https://:443/Patient/a"), "unsupported_reference")
  expect_error(core_reference("https://a.invalid\\b/Patient/a"),
               "invalid_reference")
  expect_identical(core_reference("https://[::1]:8080/Patient/a")$kind,
                   "absolute_http")
})

test_that("invalid text gives the documented error without a warning", {
  bad <- rawToChar(as.raw(c(0x50, 0xff)))
  Encoding(bad) <- "UTF-8"
  expect_no_warning({
    expect_error(core_identity(list(resourceType = "Patient", id = bad)),
                 "invalid_resource_identity")
    expect_error(core_reference(bad), "invalid_reference")
    expect_error(core_loss_report(bad, "x", "lost"), "invalid_loss_report")
    expect_error(core_wire_fingerprint(bad), "supply_raw")
  })
})

test_that("a fingerprint never depends on the locale", {
  bytes <- as.raw(c(0xc3, 0xa9))
  text <- rawToChar(bytes)
  marked <- text
  Encoding(marked) <- "UTF-8"
  latin1 <- rawToChar(as.raw(0xe9))
  Encoding(latin1) <- "latin1"
  old <- Sys.getlocale("LC_CTYPE")
  on.exit(Sys.setlocale("LC_CTYPE", old))
  Sys.setlocale("LC_CTYPE", "C")
  expect_identical(core_wire_fingerprint(marked), core_wire_fingerprint(bytes))
  expect_identical(core_wire_fingerprint(latin1), core_wire_fingerprint(bytes))
  # macOS and Windows may convert the bytes; they must never be altered.
  result <- tryCatch(core_wire_fingerprint(text), error = conditionMessage)
  expect_false(identical(result, core_wire_fingerprint("<c3><a9>")))
  if (identical(Sys.info()[["sysname"]], "Linux")) {
    expect_match(result, "supply_raw")
  }
})

test_that("loss reports accept choice elements", {
  path <- c("Observation.value[x]", "Observation.component[0].value[x]")
  expect_identical(core_loss_report(path, c("a", "b"), c("lost", "lost"))$path,
                   path)
  expect_error(core_loss_report("Observation.value[y]", "a", "lost"),
               "invalid_loss_report")
})
