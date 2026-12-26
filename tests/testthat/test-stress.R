# Deterministic, generated only; no real patient data, files, randomness or network.
# Default 1k; CI on Ubuntu runs 10k; 100k is an opt-in bounded workload.
test_that("generated contract corpus preserves distinctions at scale", {
  size <- Sys.getenv("FHIRCORE_STRESS_N", "1000")
  if (!size %in% c("1000", "10000", "100000")) stop("invalid_stress_size")
  n <- as.integer(size)
  i <- seq_len(n)
  ids <- sprintf("syn-%06d", i)
  resources <- lapply(ids, function(id) list(resourceType = "Patient", id = id))
  index <- core_identity_index(resources, rep("syntheticA", n))
  expect_identical(index$local_key, paste0("Patient/", ids))
  expect_false(any(index$duplicate))
  # Append exactly 1/10 repeated identities, plus an identical set from
  # another source scope. Flag both copies in the first scope, no others.
  k <- n %/% 10L
  mixed <- core_identity_index(c(resources, resources[seq_len(k)],
                                 resources[seq_len(k)]),
                               c(rep("syntheticA", n + k), rep("syntheticB", k)))
  expect_equal(sum(mixed$duplicate), 2L * k)
  expect_identical(mixed$duplicate,
    c(rep(TRUE, k), rep(FALSE, n-k), rep(TRUE, k), rep(FALSE, k)))
  relative <- paste0("Patient/", ids)
  refs <- paste0(relative, "/_history/2")
  type <- vapply(relative, core_reference_type, character(1),
                 expected_type = "Patient", USE.NAMES = FALSE)
  expect_identical(type, rep("lexical_match", n))
  historical <- lapply(refs, core_reference)
  expect_identical(vapply(historical, function(x) x$version_id, character(1)),
                   rep("2", n))
  expect_identical(vapply(historical, function(x) x$id, character(1)), ids)

  errors <- function(expr) tryCatch({force(expr); ""}, error = conditionMessage)
  malformed <- paste0("bad id ", i)
  invalid <- vapply(malformed, function(id) errors(core_identity(
      list(resourceType = "Patient", id = id))), character(1), USE.NAMES = FALSE)
  expect_identical(invalid, rep("fhircore_invalid_resource_identity", n))
  mismatch <- vapply(relative, function(ref) errors(core_reference_type(
      ref, "Observation")), character(1), USE.NAMES = FALSE)
  expect_identical(mismatch, rep("fhircore_reference_type_mismatch", n))
  # Distinguish scopes even with matching local fragments: no resolution.
  scopes <- paste0("https://synthetic.invalid/site", i, "/", relative)
  expect_identical(vapply(scopes, core_reference_type, character(1),
      expected_type = "Patient", USE.NAMES = FALSE), rep("unverified", n))

  # Exact lexical decimal spelling; true values are not coerced to R numbers.
  wire_a <- sprintf('{"value":%d.50}', i)
  wire_b <- sprintf('{"value":%d.5}', i)
  ha <- vapply(wire_a, core_wire_fingerprint, character(1), USE.NAMES = FALSE)
  hb <- vapply(wire_b, core_wire_fingerprint, character(1), USE.NAMES = FALSE)
  expect_true(all(ha != hb))
  expect_false(anyDuplicated(ha) > 0L)
  expect_identical(vapply(lapply(wire_a, charToRaw), core_wire_fingerprint,
                          character(1)), ha)
  p <- lapply(wire_a, core_provenance, mapping = "synthetic-map-v1")
  expect_identical(vapply(p, function(x) x$input_fingerprint, character(1)), ha)
  expect_identical(length(unique(vapply(p, function(x) x$mapping_fingerprint,
                                        character(1)))), 1L)
  expect_true(all(vapply(p, function(x) identical(names(x),
     c("contract","fhir_version","input_fingerprint","mapping_fingerprint")),
     logical(1))))

  # One metadata ledger row per synthetic field. Exactly 1/4 each status.
  path <- paste0("Bundle.entry[", i-1L, "].resource.id")
  status <- rep(c("preserved","normalized","unmapped","lost"), length.out = n)
  ledger <- core_loss_report(path, rep("synthetic_test", n), status)
  expect_equal(nrow(ledger), n)
  expect_true(all(unname(table(ledger$status)) == n/4L))
  expect_error(core_assert_no_reported_loss(ledger), "non_preserved")
  all_ok <- ledger[ledger$status == "preserved", ]
  expect_true(core_assert_no_reported_loss(all_ok))
  ledger$path[n] <- "Patient.name arbitrary value"
  expect_error(core_assert_no_reported_loss(ledger), "invalid_loss_report")
  message("Synthetic corpus: n=", n, "; identity rows=", n + n + 2L*k,
          "; reference cases=", 4L*n, "; wire fingerprints=", 3L*n,
          "; provenance rows=", n, "; loss ledger rows=", n)
})
