library(fhircore)
args <- commandArgs(TRUE)
stopifnot(length(args)==2L)
version <- args[1]; model <- args[2]
pins <- read.csv(system.file("extdata","model-observed-packages.csv",package="fhircore"))
pin <- pins$manifest_fingerprint[match(version,pins$version)]
stopifnot(!is.na(pin),core_model_manifest(model)$fingerprint==pin)
h <- core_model_open(model,version,pin,max_cached=8L)
types <- core_model_datatypes(h)
expected <- read.csv("docs/datatype-observed-names.csv",stringsAsFactors=FALSE)
exact <- sort(expected$datatype[expected$version==version],method="radix")
stopifnot(identical(types$datatype,exact))
name_sha <- core_wire_fingerprint(paste0(paste(exact,collapse="\n"),"\n"))
wanted <- c("Identifier","HumanName","Coding","CodeableConcept","Quantity",
 "Reference","Period","Attachment","Address")
stopifnot(all(wanted %in% types$datatype[!types$abstract]),!anyDuplicated(types$datatype),
 !any(types$datatype %in% h$catalog$resource_type))
rows <- 0L; choices <- 0L
for (i in seq_len(nrow(types))) {
 name <- types$datatype[i]
 x <- core_model_datatype_elements(h,name,allow_abstract=TRUE)
 stopifnot(x$datatype==name,x$kind==types$kind[i],x$source_kind==types$source_kind[i],
  x$classification==types$classification[i],x$version==version,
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
cat("EXACT_TYPES",paste(types$datatype,collapse=","),"NAMES_SHA",name_sha,"\n")

bad <- function(expr,pattern) {
 e <- tryCatch({force(expr);NULL},error=identity)
 stopifnot(inherits(e,"error"),grepl(pattern,conditionMessage(e),fixed=TRUE))
}
bad(core_model_datatype_elements(h,"Patient"),"resource_not_datatype")
bad(core_model_datatype_elements(h,"InventedDatatype"),"unknown_base_datatype")
bad(core_model_datatype_elements(h,"SimpleQuantity"),"unknown_base_datatype")
abstract <- types$datatype[types$abstract][1]
bad(core_model_datatype_elements(h,abstract),"abstract_model_not_allowed")
if (version=="1.0.2") {
 stopifnot(all(types$source_kind=="datatype"),
   all(types$classification=="legacy_explicit_base_name_registry"),
   !any(c("Age","code","id","positiveInt") %in% types$datatype),
   anyNA(core_model_datatype_elements(h,"string")$elements$type_codes[
       core_model_datatype_elements(h,"string")$elements$path=="string.value"][[1]]))
} else {
 stopifnot(all(types$kind==types$source_kind),
   all(types$classification=="declared_base_definition_kind"),
   all(c("Age","code","id","positiveInt") %in% types$datatype))
}
if (version=="6.0.0-snapshot1")
 stopifnot(all(c("DosageCondition","DosageDetails","DosageSafety","RelativeTime") %in% types$datatype))
if (version=="4.3.0") stopifnot(all(c("CodeableReference","RatioRange") %in% types$datatype))
