test_that("catalog and introspection layers do not imply primitive or clinical support", {
  x <- core_model_capabilities()
  v <- core_versions()
  expect_true(all(v$implementation_scope == "primitive_gate_only"))
  expect_true(all(v$construction_status == "not_provided_by_fhircore"))
  expect_true(all(v$clinical_profile_validation_status == "not_provided_by_fhircore"))
  expect_true(all(x$available[x$capability == "model_catalog"]))
  expect_false(x$available[x$version == "0.0.82" & x$capability == "base_element_introspection"])
  expect_true(all(x$available[x$version != "0.0.82" & x$capability == "base_element_introspection"]))
  expect_match(x$status[x$version == "6.0.0-snapshot1" &
      x$capability == "base_element_introspection"], "experimental")
  expect_false(any(x$available[x$capability %in% c("construction","view_validation",
    "clinical_profile_validation","conversion")]))
  expect_false(any(x$available[x$version != "4.0.1" &
                               x$capability %in% c("identity","reference")]))
  expect_false(any(core_capabilities()$available[
    core_capabilities()$version != "4.0.1"]))
  expect_error(core_require_version("5.0.0","identity"), "capability_unavailable")
  expect_error(core_require_version("6.0.0-snapshot1","profile_validation"),
               "capability_unavailable")
})

test_that("scoped ledger metadata is separate from original primitive operations", {
  x <- core_model_capabilities()
  scoped <- x[x$capability == "scoped_identity_ledger", ]
  expect_false(scoped$available[scoped$version == "0.0.82"])
  expect_true(all(scoped$available[scoped$version != "0.0.82"]))
  expect_match(scoped$status[scoped$version == "6.0.0-snapshot1"], "experimental")
  expect_identical(x$version[x$capability == "scoped_reference" & x$available], "4.0.1")
  expect_false(any(x$available[x$capability == "clinical_profile_validation"]))
})

test_that("structural diff scope does not claim conversion or clinical equivalence", {
  x <- core_model_capabilities()
  d <- x[x$capability == "structural_model_diff", ]
  expect_false(d$available[d$version == "0.0.82"])
  expect_true(all(d$available[d$version != "0.0.82"]))
  expect_false(any(x$available[x$capability %in%
                                 c("construction","conversion","clinical_profile_validation")]))
})
