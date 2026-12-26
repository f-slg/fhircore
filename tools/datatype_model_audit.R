library(fhircore)
args <- commandArgs(TRUE)
stopifnot(length(args)==2L)
version <- args[1]; model <- args[2]
pins <- read.csv(system.file("extdata","model-observed-packages.csv",package="fhircore"))
pin <- pins$manifest_fingerprint[match(version,pins$version)]
stopifnot(!is.na(pin),core_model_manifest(model)$fingerprint==pin)
h <- core_model_open(model,version,pin,max_cached=8L)
types <- core_model_datatypes(h)
wanted <- c("Identifier","HumanName","Coding","CodeableConcept","Quantity",
 "Reference","Period","Attachment","Address")
stopifnot(all(wanted %in% types$datatype[!types$abstract]),!anyDuplicated(types$datatype),
 !any(types$datatype %in% h$catalog$resource_type))
rows <- 0L; choices <- 0L
for (i in seq_len(nrow(types))) {
 name <- types$datatype[i]
 x <- core_model_datatype_elements(h,name,allow_abstract=TRUE)
 stopifnot(x$datatype==name,x$kind==types$kind[i],x$version==version,
  x$fingerprint==types$fingerprint[i],x$manifest_fingerprint==pin,
  x$abstract==types$abstract[i],x$profile=="base_definition_only",
  x$validation=="not_performed",x$elements$path[1]==name,
  !anyNA(x$elements$min),!anyNA(x$elements$max),
  all(x$elements$choice==endsWith(x$elements$path,"[x]")),
  identical(x,core_model_datatype_elements(h,name,allow_abstract=TRUE)))
 rows <- rows+nrow(x$elements); choices <- choices+sum(x$elements$choice)
 if (name %in% wanted) cat(sprintf("TYPE %s %s rows=%d sha=%s\n",version,name,nrow(x$elements),x$fingerprint))
}
stopifnot(core_model_cache_info(h)$entries<=8L)
cat(sprintf("DATATYPES version=%s total=%d complex=%d primitive=%d abstract=%d paths=%d choices=%d manifest=%s\n",
 version,nrow(types),sum(types$kind=="complex-type"&!types$abstract),
 sum(types$kind=="primitive-type"&!types$abstract),sum(types$abstract),rows,choices,pin))
cat("EXACT_TYPES",paste(types$datatype,collapse=","),"\n")
