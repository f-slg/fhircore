args <- commandArgs(TRUE)
.libPaths(c(args[1],.libPaths()))
library(fhirbuild)
root <- args[2]
stopifnot(packageVersion("fhirbuild")=="0.3.0.9000",packageVersion("fhircore")=="0.1.0")
read_raw <- function(path) readBin(path,what="raw",n=file.info(path)$size)
pins <- read.delim(file.path(root,"approved.tsv"),header=FALSE,col.names=c("case","pin"),colClasses="character")
wanted <- c("ClosedBundle","ClosedBundle-missing-component-code","ClosedBundle-dangling-reference")
stopifnot(identical(pins$case,wanted),!anyDuplicated(pins$pin))
cases <- lapply(wanted,function(n) list(input=read_raw(file.path(root,"fixtures",paste0(n,".json"))),
  outcome=read_raw(file.path(root,"outcomes",paste0(n,".outcome.json"))),
  manifest=read_raw(file.path(root,paste0(n,".manifest.json"))),
  approved=pins$pin[match(n,pins$case)]))
call_report <- function(x) build_outcome_report(x$input,x$outcome,x$manifest,x$approved)
reports <- lapply(cases,call_report)
for (i in seq_along(reports)) {
  a <- reports[[i]]; x <- cases[[i]]
  raw_outcome <- jsonlite::parse_json(rawToChar(x$outcome),simplifyVector=FALSE)
  severity <- vapply(raw_outcome$issue,function(z)z$severity,character(1))
  counts <- stats::setNames(as.integer(table(factor(severity,levels=c("fatal","error","warning","information")))),
      c("fatal","error","warning","information"))
  stopifnot(identical(a$original_outcome_bytes,x$outcome),identical(a$outcome,raw_outcome),
    identical(a$issues,raw_outcome$issue),identical(a$counts,counts),
    identical(a$evidence_status,"caller_pinned_official_artifact_claim"),
    identical(a$execution_verified,FALSE),identical(a$clinical_validation,FALSE),identical(a$remote_writes,FALSE))
  cat("INTAKE_REPORT ",wanted[i]," ",a$state," ",a$graph_state," ",
    jsonlite::toJSON(as.list(a$counts),auto_unbox=TRUE)," refs=",
    paste(a$references$resolution,collapse=","),"\n",sep="")
}
stopifnot(identical(reports[[1]]$state,"review_warnings"),
  isTRUE(reports[[1]]$closed_literal_graph),any(reports[[1]]$references$resolution=="local"),
  identical(reports[[2]]$state,"quarantine"), reports[[2]]$counts[["error"]]>0L,
  identical(reports[[3]]$state,"quarantine"), !reports[[3]]$closed_literal_graph,
  any(reports[[3]]$references$resolution=="missing"))
refuse <- function(x,code) {
  err <- tryCatch(call_report(x),error=identity)
  stopifnot(inherits(err,"fhirbuild_outcome_error"),identical(err$code,code))
  cat("ACTUAL_INTAKE_REFUSAL ",code," PASS\n",sep="")
}
x <- cases[[1]];x$input <- cases[[2]]$input;refuse(x,"input_hash_mismatch")
x <- cases[[1]];x$outcome <- cases[[2]]$outcome;refuse(x,"outcome_hash_mismatch")
x <- cases[[1]];x$outcome <- c(x$outcome,charToRaw(" "));refuse(x,"outcome_hash_mismatch")
x <- cases[[1]];x$manifest <- c(x$manifest,charToRaw(" "));refuse(x,"manifest_hash_mismatch")
cat("ACTUAL_OFFICIAL_OUTCOME_INTAKE PASS raw bytes retained, warning review, required/graph quarantine, exact stale/tamper refusals; execution_verified remains FALSE\n")
