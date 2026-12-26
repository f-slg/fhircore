# Synthetic objects only.
library(fhircore)
patient <- list(resourceType = "Patient", id = "synthetic-1")
stopifnot(core_identity(patient)$local_key == "Patient/synthetic-1")
stopifnot(core_reference("Patient/synthetic-1")$kind == "relative")
stopifnot(core_wire_fingerprint('{"value":0.50}') !=
          core_wire_fingerprint('{"value":0.5}'))
report <- core_loss_report("Patient.id", "copied", "preserved")
stopifnot(core_assert_no_reported_loss(report))
