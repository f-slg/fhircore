.scoped_patient <- function(id = "123", version = "1") {
  x <- list(resourceType = "Patient", id = id,
       identifier = list(list(system = "urn:synthetic:issuer", value = "SHARED-SYNTHETIC")))
  if (!is.null(version)) x$meta <- list(versionId = version)
  x
}

test_that("same resource id across two hospitals and releases never merges identities", {
  r <- list(.scoped_patient(), .scoped_patient(), .scoped_patient(version = "2"),
    .scoped_patient(), .scoped_patient(), .scoped_patient(version = NULL),
    .scoped_patient(id = "999"),
    list(resourceType = "Encounter", id = "123", meta = list(versionId = "1")))
  source <- c("hospitalA","hospitalA","hospitalA","hospitalB","hospitalA",
             "hospitalA","hospitalB","hospitalB")
  fhir <- c("4.0.1","4.0.1","4.0.1","4.0.1","5.0.0","4.0.1","4.0.1","4.0.1")
  y <- core_scoped_identity_ledger(r,source,fhir)
  expect_equal(nrow(y), length(r))
  expect_identical(y$row, seq_along(r))
  expect_identical(y$logical_key[1], "hospitalA|4.0.1|Patient/123")
  expect_identical(y$version_key[1], "hospitalA|4.0.1|Patient/123|history|1")
  expect_identical(y$version_key[1], y$version_key[2])
  expect_false(identical(y$version_key[1], y$version_key[3]))
  expect_false(identical(y$logical_key[1], y$logical_key[4]))
  expect_false(identical(y$logical_key[1], y$logical_key[5]))
  expect_true(is.na(y$version_key[6]))
  expect_identical(y$repeated_logical_identity,
                   c(TRUE,TRUE,TRUE,FALSE,FALSE,TRUE,FALSE,FALSE))
  expect_identical(y$repeated_known_resource_version,
                   c(TRUE,TRUE,FALSE,FALSE,FALSE,FALSE,FALSE,FALSE))
  expect_identical(y$ambiguous_unknown_resource_version,
                   c(TRUE,TRUE,TRUE,FALSE,FALSE,TRUE,FALSE,FALSE))
  expect_identical(y$cross_source_local_ambiguity,
                   c(TRUE,TRUE,TRUE,TRUE,TRUE,TRUE,FALSE,FALSE))
  expect_identical(y$cross_release_local_ambiguity,
                   c(TRUE,TRUE,TRUE,TRUE,TRUE,TRUE,FALSE,FALSE))
  # Same business identifiers across resources are deliberately not compared,
  # returned or used to establish equivalence, even if ids/scopes differ.
  expect_false(any(y$patient_equivalence_established))
  expect_false(any(grepl("SHARED-SYNTHETIC", unlist(y), fixed = TRUE)))
  expect_false(any(grepl("urn:synthetic:issuer", unlist(y), fixed = TRUE)))
  expect_identical(core_scoped_identity_ledger(r,source,fhir), y)
})

test_that("release, source namespace and resource history errors are explicit", {
  r <- list(.scoped_patient())
  expect_error(core_scoped_identity_ledger(r,"hospital|A"), "invalid_scoped_identity")
  expect_error(core_scoped_identity_ledger(r,"https://synthetic.invalid"),"invalid_scoped_identity")
  expect_error(core_scoped_identity_ledger(r,c("a","b")), "invalid_scoped_identity")
  expect_error(core_scoped_identity_ledger(r,"hospitalA","R4"),"unknown_or_unpinned")
  expect_error(core_scoped_identity_ledger(r,"hospitalA","0.0.82"),"legacy_identity_unavailable")
  expect_error(core_scoped_identity_ledger(list(.scoped_patient(version="contains spaces")),
                                          "hospitalA"),"invalid_resource_version")
  expect_error(core_scoped_identity_ledger(list(list(resourceType="Resource",id="123")),
                                          "hospitalA"),"unknown_base_resource")
  expect_error(core_scoped_identity_ledger(list(list(resourceType="Conformance",id="123")),
                                          "hospitalA","4.0.1"),"unknown_base_resource")
  old <- core_scoped_identity_ledger(list(list(resourceType="Conformance",id="123")),
                                     "hospitalA","1.0.2")
  expect_identical(old$logical_key, "hospitalA|1.0.2|Conformance/123")
  expect_equal(nrow(core_scoped_identity_ledger(list(),character())),0L)
})

test_that("relative, historical and contained reference scopes never collapse", {
  p <- .scoped_patient()
  y <- core_scoped_identity_ledger(list(p,p),c("hospitalA","hospitalB"))
  a <- core_scoped_reference("Patient/123/_history/1","hospitalA")
  b <- core_scoped_reference("Patient/123/_history/1","hospitalB")
  expect_identical(a$version_key,y$version_key[1])
  expect_identical(b$version_key,y$version_key[2])
  expect_false(identical(a$version_key,b$version_key))
  unversioned <- core_scoped_reference("Patient/123","hospitalA")
  expect_identical(unversioned$logical_key,y$logical_key[1])
  expect_true(is.na(unversioned$version_key))
  expect_identical(unversioned$resolution,"scoped_candidate_unresolved")
  container <- list(resourceType = "Observation", id = "obs-1",
                    meta = list(versionId = "1"))
  inner <- core_scoped_reference("#123","hospitalA",container=container)
  expect_true(is.na(inner$logical_key))
  expect_identical(inner$contained_key,
         "hospitalA|4.0.1|Observation/obs-1|history|1|contained|123")
  expect_false(identical(inner$contained_key,a$version_key))
  expect_false(identical(inner$contained_key,
    core_scoped_reference("#123","hospitalB",container=container)$contained_key))
  container$meta$versionId <- "2"
  expect_false(identical(inner$contained_key,
    core_scoped_reference("#123","hospitalA",container=container)$contained_key))
  expect_identical(core_scoped_reference("#","hospitalA",container=container)$version_key,
                   "hospitalA|4.0.1|Observation/obs-1|history|2")
  expect_identical(core_scoped_reference("#123","hospitalA")$resolution,
                   "container_context_missing")
  container$meta <- NULL
  no_history <- core_scoped_reference("#123","hospitalA",container=container)
  expect_true(is.na(no_history$contained_key))
  expect_identical(no_history$resolution,"container_version_unknown")
  refs <- list("https://synthetic.invalid/Patient/123",
               "urn:uuid:00000000-0000-0000-0000-000000000001",
               list(identifier=list(value="SHARED-SYNTHETIC")),
               list(display="Synthetic display"))
  for (ref in refs) {
    x <- core_scoped_reference(ref,"hospitalA")
    expect_true(all(is.na(c(x$logical_key,x$version_key,x$contained_key))))
    expect_false(x$patient_equivalence_established)
    expect_identical(x$resolution,"unresolved")
  }
  expect_error(core_scoped_reference("Patient/123","hospitalA","5.0.0"),
               "capability_unavailable")
})

test_that("1k scoped generated rows remain distinct without implicit merge", {
  n <- 500L
  r <- lapply(sprintf("syn-%04d",seq_len(n)), .scoped_patient)
  all <- c(r,r,list(r[[1]]))
  scope <- c(rep("hospitalA",n),rep("hospitalB",n),"hospitalA")
  y <- core_scoped_identity_ledger(all,scope)
  expect_equal(nrow(y), 1001L)
  expect_equal(length(unique(y$logical_key)), 1000L)
  expect_equal(sum(y$repeated_known_resource_version), 2L)
  expect_true(all(y$cross_source_local_ambiguity))
  expect_false(any(y$patient_equivalence_established))
})
