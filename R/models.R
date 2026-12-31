# Offline StructureDefinition inventory; no package installation or conversion.

core_model_releases <- function() {
  release <- c("DSTU1","DSTU2","STU3","R4","R4B","R5","R6")
  version <- c("0.0.82","1.0.2","3.0.2","4.0.1","4.3.0","5.0.0",
               "6.0.0-snapshot1")
  id <- c(NA_character_, paste0("hl7.fhir.",
     c("r2","r3","r4","r4b","r5","r6"), ".core"))
  data.frame(release = release, version = version, package_id = id,
    model_format = c("Profile_legacy", rep("StructureDefinition", 6L)),
    import_status = c("legacy_planned", rep("observed_offline_import", 5L),
                      "experimental_observed_offline_import"),
    registry = c("https://hl7.org/fhir/directory.html",
                 paste0("https://packages2.fhir.org/packages/", id[-1L])),
    stringsAsFactors = FALSE)
}

.core_model_files <- function(directory) {
  if (!.core_scalar_string(directory) || !dir.exists(directory)) {
    .core_stop("fhircore_invalid_model_directory")
  }
  base <- normalizePath(directory, winslash = "/", mustWork = TRUE)
  files <- sort(c("package.json", list.files(base,
                pattern = "^StructureDefinition-.*\\.json$", recursive = FALSE)),
                method = "radix")
  if (length(files) < 2L || length(files) > 5000L ||
      any(!grepl("^[A-Za-z0-9._-]+\\z", files, perl = TRUE)) ||
      anyDuplicated(tolower(files))) {
    .core_stop("fhircore_invalid_model_files")
  }
  paths <- file.path(base, files)
  info <- file.info(paths)
  link <- Sys.readlink(paths)
  real <- normalizePath(paths, winslash = "/", mustWork = FALSE)
  # No unpacking, shell invocation, fetching, recursion or symlink following.
  if (anyNA(info$size) || anyNA(info$isdir) || any(info$isdir) ||
      any(!is.na(link) & nzchar(link)) ||
      any(dirname(real) != base) || any(info$size < 1L) ||
      any(info$size > 16 * 1024^2) || sum(info$size) > 512 * 1024^2) {
    .core_stop("fhircore_invalid_or_oversize_model_files")
  }
  bytes <- lapply(seq_along(paths), function(i) {
    raw <- readBin(paths[[i]], "raw", n = info$size[[i]] + 1L)
    if (length(raw) != info$size[[i]]) {
      .core_stop("fhircore_model_files_changed")
    }
    raw
  })
  names(bytes) <- files
  hashes <- vapply(bytes, core_wire_fingerprint, character(1), USE.NAMES = FALSE)
  manifest <- data.frame(file = files, fingerprint = hashes,
                         stringsAsFactors = FALSE)
  canonical <- paste0(paste(files, hashes, sep = "\t", collapse = "\n"), "\n")
  list(bytes = bytes, manifest = manifest,
       fingerprint = core_wire_fingerprint(canonical))
}

core_model_manifest <- function(directory) {
  x <- .core_model_files(directory)
  list(files = x$manifest, fingerprint = x$fingerprint)
}

.core_model_json <- function(bytes) {
  # Wire fingerprints have already been calculated over the unchanged bytes.
  # Historical HL7 JSON files may begin with exactly one UTF-8 BOM. Strip
  # it from the parser view only; a second BOM or another encoding fails.
  bom <- as.raw(c(239L, 187L, 191L))
  has_bom <- function(x) length(x) >= 3L && identical(x[1:3], bom)
  if (!is.raw(bytes)) .core_stop("fhircore_invalid_model_json")
  view <- bytes
  if (has_bom(view)) view <- view[-seq_len(3L)]
  if (has_bom(view) || !length(view) || any(view == as.raw(0L))) {
    .core_stop("fhircore_invalid_model_encoding")
  }
  text <- tryCatch(rawToChar(view),
                   error = function(e) .core_stop("fhircore_invalid_model_encoding"))
  if (!validUTF8(text)) .core_stop("fhircore_invalid_model_encoding")
  Encoding(text) <- "UTF-8"
  x <- tryCatch(jsonlite::parse_json(text, simplifyVector = FALSE),
                error = function(e) .core_stop("fhircore_invalid_model_json"))
  if (!is.list(x) || is.null(names(x)) || anyNA(names(x)) ||
      anyDuplicated(names(x))) .core_stop("fhircore_invalid_model_json")
  x
}

.core_publisher <- function(x) {
  .core_scalar_string(x) && grepl(
    "^(HL7( International| Inc\\.?)?|Health Level Seven International)( [(/-].*)?\\z",
    x, perl = TRUE)
}

# Exact release-aware base datatype catalogue; same package manifest as resources.
.core_datatype_name <- function(x) {
  .core_scalar_string(x) && grepl("^[A-Za-z][A-Za-z0-9]*\\z", x, perl=TRUE)
}
.core_empty_datatypes <- function() {
  data.frame(datatype=character(),kind=character(),abstract=logical(),
    category=character(),source_file=character(),fingerprint=character(),
    source_kind=character(),classification=character(),stringsAsFactors=FALSE)
}
# Explicit DSTU2 unconstrained base names, from exact archive discovery.
# Some historically named restricted primitive types (code, id, oid, etc.)
# have constrainedType and are excluded, like constrained Quantity profiles.
.core_legacy_datatype_kind <- function(type) {
  primitives <- c("base64Binary","boolean","date","dateTime","decimal","instant",
    "integer","string","time","uri","xhtml")
  complex <- c("Address","Annotation","Attachment","BackboneElement",
    "CodeableConcept","Coding","ContactPoint","ElementDefinition","Extension",
    "HumanName","Identifier","Meta","Narrative","Period","Quantity","Range",
    "Ratio","Reference","SampledData","Signature","Timing","Element")
  if (type %in% primitives) return("primitive-type")
  if (type %in% complex) return("complex-type")
  .core_stop("fhircore_unidentified_legacy_base_datatype")
}
.core_datatype_catalog_row <- function(x,file,version,fingerprint) {
  if (identical(version,"1.0.2")) {
    if (!identical(x[["kind"]],"datatype") || !is.null(x[["constrainedType"]])) return(NULL)
    if (!is.null(x[["type"]]) || !is.null(x[["derivation"]]) ||
        !.core_datatype_name(x[["id"]])) .core_stop("fhircore_invalid_legacy_datatype_metadata")
    type <- x[["id"]]
    kind <- .core_legacy_datatype_kind(type)
    classification <- "legacy_explicit_base_name_registry"
    if (is.null(x[["base"]])) {
      if (!identical(type,"Element") || !identical(x[["abstract"]],TRUE))
        .core_stop("fhircore_invalid_legacy_datatype_metadata")
    } else if (!.core_scalar_string(x[["base"]]) ||
               !grepl("^http://hl7.org/fhir/StructureDefinition/[A-Za-z][A-Za-z0-9]*\\z",x[["base"]],perl=TRUE)) {
      .core_stop("fhircore_invalid_legacy_datatype_metadata")
    }
  } else {
    if (!(version %in% c("3.0.2","4.0.1","4.3.0","5.0.0","6.0.0-snapshot1")) ||
        !isTRUE(x[["kind"]] %in% c("complex-type","primitive-type"))) return(NULL)
    if (!identical(x[["derivation"]],"specialization") &&
        !(is.null(x[["derivation"]]) && identical(x[["abstract"]],TRUE) &&
          isTRUE(x[["id"]] %in% c("Base","Element")))) return(NULL)
    type <- x[["type"]]
    kind <- x[["kind"]]
    classification <- "declared_base_definition_kind"
  }
  if (!.core_datatype_name(type) || !identical(x[["id"]],type) ||
      !identical(x[["url"]],paste0("http://hl7.org/fhir/StructureDefinition/",type)) ||
      !identical(x[["fhirVersion"]],version) ||
      !(.core_publisher(x[["publisher"]]) || identical(x[["publisher"]],"HL7 FHIR Standard")) ||
      !is.logical(x[["abstract"]]) || length(x[["abstract"]])!=1L || is.na(x[["abstract"]]) ||
      !is.list(x[["snapshot"]][["element"]]) || length(x[["snapshot"]][["element"]])<1L ||
      !identical(x[["snapshot"]][["element"]][[1L]][["path"]],type)) {
    .core_stop("fhircore_invalid_base_datatype_metadata")
  }
  data.frame(datatype=type,kind=kind,abstract=x[["abstract"]],
    category=if (x[["abstract"]]) "abstract_datatype" else if (kind=="primitive-type")
      "primitive_datatype" else "complex_datatype",
    source_file=file,fingerprint=fingerprint,source_kind=x[["kind"]],
    classification=classification,stringsAsFactors=FALSE)
}

core_import_models <- function(directory, version, expected_manifest,
                               require_r4_count = TRUE) {
  if (!.core_scalar_string(version) || !.core_scalar_string(expected_manifest) ||
      !grepl("^sha256:[0-9a-f]{64}\\z", expected_manifest, perl = TRUE) ||
      !is.logical(require_r4_count) || length(require_r4_count) != 1L ||
      is.na(require_r4_count)) .core_stop("fhircore_invalid_model_contract")
  releases <- core_model_releases()
  row <- match(version, releases$version)
  if (is.na(row)) .core_stop("fhircore_unknown_or_unpinned_version")
  if (is.na(releases$package_id[row])) .core_stop("fhircore_legacy_profile_unavailable")
  data <- .core_model_files(directory)
  if (!identical(data$fingerprint, expected_manifest)) {
    .core_stop("fhircore_model_manifest_mismatch")
  }
  meta <- .core_model_json(data$bytes[["package.json"]])
  author <- meta[["author"]]
  if (is.list(author)) author <- author[["name"]]
  if (!identical(meta[["name"]], releases$package_id[[row]]) ||
      !identical(meta[["version"]], version) ||
      !identical(unname(unlist(if (is.null(meta[["fhirVersions"]]))
         meta[["fhirVersion"]] else meta[["fhirVersions"]])), version) ||
      !(.core_scalar_string(meta[["canonical"]]) &&
        sub("/$", "", meta[["canonical"]]) %in% c("http://hl7.org/fhir","https://hl7.org/fhir")) ||
      !.core_publisher(author)) {
    .core_stop("fhircore_wrong_model_package_metadata")
  }
  model_names <- setdiff(names(data$bytes), "package.json")
  datatype_rows <- list()
  models <- lapply(model_names, function(file) {
    x <- .core_model_json(data$bytes[[file]])
    if (!identical(x[["resourceType"]], "StructureDefinition")) {
      .core_stop("fhircore_wrong_model_resource_type")
    }
    if (!identical(x[["kind"]], "resource")) {
      d <- .core_datatype_catalog_row(x,file,version,
        data$manifest$fingerprint[match(file,data$manifest$file)])
      if (!is.null(d)) datatype_rows[[file]] <<- d
      return(NULL)
    }
    # DSTU2 uses base and constrainedType rather than type/derivation.
    legacy <- identical(version, "1.0.2")
    if (legacy) {
      if (!is.null(x[["constrainedType"]])) return(NULL)
      type <- x[["id"]]
    } else {
      if (!identical(x[["derivation"]], "specialization") &&
          !(is.null(x[["derivation"]]) && identical(x[["abstract"]], TRUE) &&
            identical(x[["id"]], "Resource"))) return(NULL)
      type <- x[["type"]]
    }
    if (!.core_resource_type(type) ||
        !identical(x[["id"]], type) ||
        !identical(x[["url"]], paste0("http://hl7.org/fhir/StructureDefinition/", type))) {
      .core_stop("fhircore_invalid_base_model")
    }
    if (!identical(x[["fhirVersion"]], version) ||
        !.core_publisher(x[["publisher"]]) ||
        !is.logical(x[["abstract"]]) || length(x[["abstract"]]) != 1L || is.na(x[["abstract"]]) ||
        !is.list(x[["snapshot"]][["element"]]) || length(x[["snapshot"]][["element"]]) < 1L ||
        !identical(x[["snapshot"]][["element"]][[1L]][["path"]], type)) {
      .core_stop("fhircore_invalid_base_model_metadata")
    }
    data.frame(resource_type = type, abstract = x[["abstract"]],
       category = if (x[["abstract"]]) "abstract" else if (
         type %in% c("Bundle","Parameters","Binary")) "special_payload"
         else "row_resource",
       schema_available = TRUE,
       source_file = file,
       construction_support = "unverified",
       view_validation = "unverified",
       clinical_profile_validation = FALSE,
       fingerprint = data$manifest$fingerprint[match(file, data$manifest$file)],
       stringsAsFactors = FALSE)
  })
  catalog <- do.call(rbind, Filter(Negate(is.null), models))
  if (is.null(catalog) || !any(!catalog$abstract)) {
    .core_stop("fhircore_no_concrete_models")
  }
  if (anyDuplicated(catalog$resource_type)) .core_stop("fhircore_duplicate_base_model")
  catalog <- catalog[order(catalog$resource_type, method = "radix"), ]
  rownames(catalog) <- NULL
  concrete <- catalog[!catalog$abstract, , drop = FALSE]
  if (version == "4.0.1" && require_r4_count &&
      (nrow(concrete) != 146L ||
       sum(concrete$category == "row_resource") != 143L ||
       !setequal(concrete$resource_type[concrete$category == "special_payload"],
                 c("Bundle","Parameters","Binary")))) {
    .core_stop("fhircore_r4_inventory_count_mismatch")
  }
  datatypes <- if (length(datatype_rows)) do.call(rbind,datatype_rows) else .core_empty_datatypes()
  if (anyDuplicated(datatypes$datatype) || any(datatypes$datatype %in% catalog$resource_type))
    .core_stop("fhircore_duplicate_base_datatype")
  datatypes <- datatypes[order(datatypes$datatype,method="radix"),,drop=FALSE]
  rownames(datatypes) <- NULL
  list(version = version, package_id = meta[["name"]],
       manifest_fingerprint = data$fingerprint, catalog = catalog, datatypes = datatypes,
       counts = c(concrete = nrow(concrete),
                  row_resource = sum(concrete$category == "row_resource"),
                  special_payload = sum(concrete$category == "special_payload"),
                  abstract = sum(catalog$abstract)),
       inventory_status = if (version == "4.0.1" && require_r4_count)
         "r4_count_checked_set_unverified" else "inventory_extracted_set_unverified",
       conformance = FALSE)
}

core_assert_model_inventory <- function(catalog, expected_types) {
  if (!is.list(catalog) || !is.data.frame(catalog$catalog) ||
      !is.character(expected_types) || length(expected_types) < 1L ||
      anyNA(expected_types) || anyDuplicated(expected_types) ||
      !all(vapply(expected_types, .core_resource_type, logical(1)))) {
    .core_stop("fhircore_invalid_expected_inventory")
  }
  actual <- catalog$catalog$resource_type[!catalog$catalog$abstract]
  if (anyDuplicated(actual) || !setequal(actual, expected_types)) {
    .core_stop("fhircore_model_inventory_mismatch")
  }
  invisible(TRUE)
}

core_dstu1_catalog <- function() {
  # Transcribed type identifiers and annotations from the official 0.0.82 index.
  type <- c("AdverseReaction","Alert","AllergyIntolerance","Binary","CarePlan",
    "Composition","ConceptMap","Condition","Conformance","Device",
    "DeviceObservationReport","DiagnosticOrder","DiagnosticReport",
    "DocumentReference","DocumentManifest","Encounter","FamilyHistory","Group",
    "ImagingStudy","Immunization","ImmunizationRecommendation","List","Location",
    "Media","Medication","MedicationAdministration","MedicationDispense",
    "MedicationPrescription","MedicationStatement","MessageHeader","Observation",
    "OperationOutcome","Order","OrderResponse","Organization","Other","Patient",
    "Practitioner","Procedure","Profile","Provenance","Query","Questionnaire",
    "RelatedPerson","SecurityEvent","Specimen","Substance","Supply","ValueSet")
  annotation <- rep("listed", length(type))
  annotation[type == "Binary"] <- "parenthesized_in_index"
  annotation[type == "ConceptMap"] <- "informative"
  annotation[type == "DeviceObservationReport"] <- "for_committee"
  data.frame(version = "0.0.82", resource_type = type, annotation = annotation,
             model_format = "Profile_legacy", schema_available = FALSE,
             source = "https://hl7.org/fhir/DSTU1/resourcelist.html",
             stringsAsFactors = FALSE)
}

core_observed_model_catalog <- function(version) {
  if (!.core_scalar_string(version)) .core_stop("fhircore_invalid_model_contract")
  if (version == "0.0.82") return(core_dstu1_catalog())
  r <- core_model_releases()
  if (!(version %in% r$version)) .core_stop("fhircore_unknown_or_unpinned_version")
  file <- system.file("extdata", "model-observed.csv", package = "fhircore",
                      mustWork = TRUE)
  x <- utils::read.csv(file, stringsAsFactors = FALSE)
  x <- x[x$version == version, , drop = FALSE]
  if (!nrow(x)) .core_stop("fhircore_missing_observed_inventory")
  x$evidence <- "official_archive_discovery_and_index_crosscheck"
  x$construction_support <- "unverified"
  x$view_validation <- "unverified"
  x$clinical_profile_validation <- FALSE
  rownames(x) <- NULL
  x
}
