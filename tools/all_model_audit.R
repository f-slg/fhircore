# Audit metadata access and exact structural differences, not instance validation.
args <- commandArgs(trailingOnly=TRUE)
stopifnot(length(args)==13L)
library(fhircore)
root <- args[[1L]]
versions <- args[seq(2L,12L,by=2L)]
dirs <- args[seq(3L,13L,by=2L)]
stopifnot(identical(versions,c("1.0.2","3.0.2","4.0.1","4.3.0","5.0.0","6.0.0-snapshot1")))
pins <- utils::read.csv(system.file("extdata","model-observed-packages.csv",
                                   package="fhircore",mustWork=TRUE),
                         stringsAsFactors=FALSE)
handles <- stats::setNames(vector("list",length(versions)),versions)
for(i in seq_along(versions)) {
  v <- versions[[i]]
  pin <- pins$manifest_fingerprint[pins$version==v]
  stopifnot(length(pin)==1L)
  h <- core_model_open(dirs[[i]],v,pin,max_cached=4L)
  expected <- core_observed_model_catalog(v)
  actual <- h$catalog[,c("resource_type","abstract","category")]
  stopifnot(identical(actual,expected[,c("resource_type","abstract","category")]))
  handles[[v]] <- h
}
# Compare exposed type/profile metadata to the retained exact per-type details.
# Never infer a field type or normalize historical metadata to modern fields.
expected_strings <- function(x) {
  if(is.null(x)||length(x)==0L) character() else unname(unlist(x,use.names=FALSE))
}
check_element <- function(h,type,abstract,category) {
  x <- core_model_elements(h,type,allow_abstract=abstract)
  e <- x$elements
  stopifnot(identical(x$abstract,abstract),identical(x$category,category),
            x$version==h$version,x$profile=="base_definition_only",
            x$validation=="not_performed",nrow(e)>0L,e$path[[1L]]==type,
            all(!is.na(e$path)),all(nzchar(e$path)),is.integer(e$min),
            all(e$min>=0L),all(grepl("^(\\*|0|[1-9][0-9]*)$",e$max)),
            all(as.numeric(e$max[e$max!="*"])>=e$min[e$max!="*"]),
            identical(e$choice,endsWith(e$path,"[x]")))
  for(i in seq_len(nrow(e))) {
    details <- e$type_details[[i]]
    codes <- unname(vapply(details,function(t)
      if(is.null(t$code)) NA_character_ else t$code,character(1)))
    profiles <- unname(lapply(details,function(t) expected_strings(t$profile)))
    targets <- unname(lapply(details,function(t) expected_strings(t$targetProfile)))
    stopifnot(identical(e$type_codes[[i]],codes),
              identical(e$type_profiles[[i]],profiles),
              identical(e$target_profiles[[i]],targets))
  }
  c(elements=nrow(e),choices=sum(e$choice),
    type_codes=sum(vapply(e$type_codes,length,integer(1))))
}
model_rows <- lapply(versions,function(v) {
  h <- handles[[v]]
  a <- h$catalog
  stats <- t(vapply(seq_len(nrow(a)),function(i) {
    check_element(h,a$resource_type[i],a$abstract[i],a$category[i])
  },c(elements=0,choices=0,type_codes=0)))
  concrete <- !a$abstract
  pin <- pins[pins$version==v,]
  stopifnot(sum(concrete)==pin$concrete, sum(a$abstract)==pin$abstract,
            sum(a$category=="row_resource")==pin$row_resource,
            sum(a$category=="special_payload")==pin$special_payload,
            core_model_cache_info(h)$entries<=4L)
  data.frame(version=v, concrete=sum(concrete), abstract=sum(a$abstract),
    row_resource=sum(a$category=="row_resource"),
    special_payload=sum(a$category=="special_payload"),
    concrete_elements=sum(stats[concrete,"elements"]),
    abstract_elements=sum(stats[!concrete,"elements"]),
    concrete_choices=sum(stats[concrete,"choices"]),
    concrete_type_codes=sum(stats[concrete,"type_codes"]), stringsAsFactors=FALSE)
})
model_summary <- do.call(rbind,model_rows)
stopifnot(sum(model_summary$concrete)==776L,
          sum(model_summary$concrete_elements)==39189L)
utils::write.csv(model_summary,file.path(root,"models.csv"),row.names=FALSE)
cat("All concrete and abstract model metadata checks:\n")
print(model_summary,row.names=FALSE)

compute <- function() {
  per_resource <- list()
  pair_rows <- list()
  k <- 0L
  for(i in seq_len(length(versions)-1L)) {
    l <- versions[[i]]
    r <- versions[[i+1L]]
    left <- handles[[l]]
    right <- handles[[r]]
    a <- left$catalog$resource_type[!left$catalog$abstract]
    b <- right$catalog$resource_type[!right$catalog$abstract]
    shared <- sort(intersect(a,b),method="radix")
    added <- sort(setdiff(b,a),method="radix")
    removed <- sort(setdiff(a,b),method="radix")
    counts <- c(unchanged=0L,changed=0L,added=0L,removed=0L,ambiguous=0L)
    unchanged_models <- 0L
    changed_models <- 0L
    for(type in shared) {
      d <- core_model_diff(left,right,type)
      x <- d$changes
      stopifnot(!d$mapping_inferred,!d$clinical_equivalence_established,
        d$validation=="not_performed",
        !d$left$abstract,!d$right$abstract,
        identical(sort(x$left_index[!is.na(x$left_index)]),
                  seq_len(nrow(d$left_elements))),
        identical(sort(x$right_index[!is.na(x$right_index)]),
                  seq_len(nrow(d$right_elements))),
        all(x$review_required==(x$status!="unchanged")),
        sum(d$counts)==nrow(x))
      status <- as.integer(d$counts)
      names(status) <- names(counts)
      counts <- counts+status
      if(d$resource_status=="unchanged_structure") unchanged_models <- unchanged_models+1L
      else {
        stopifnot(d$resource_status=="changed_structure")
        changed_models <- changed_models+1L
      }
      k <- k+1L
      per_resource[[k]] <- data.frame(left=l,right=r,resource_type=type,
        resource_status=d$resource_status,
        left_elements=nrow(d$left_elements),right_elements=nrow(d$right_elements),
        unchanged=status[["unchanged"]], changed=status[["changed"]],
        added=status[["added"]], removed=status[["removed"]],
        ambiguous=status[["ambiguous"]],
        left_definition=d$left$definition_fingerprint,
        right_definition=d$right$definition_fingerprint,stringsAsFactors=FALSE)
    }
    stopifnot(unchanged_models+changed_models==length(shared),
      length(shared)+length(removed)==length(a),
      length(shared)+length(added)==length(b))
    pair_rows[[i]] <- data.frame(left=l,right=r,common_models=length(shared),
      unchanged_models=unchanged_models,changed_models=changed_models,
      added_resource_names=length(added),removed_resource_names=length(removed),
      unchanged_paths=counts[["unchanged"]],changed_paths=counts[["changed"]],
      added_paths=counts[["added"]],removed_paths=counts[["removed"]],
      ambiguous_paths=counts[["ambiguous"]],
      added_names=paste(added,collapse=";"),removed_names=paste(removed,collapse=";"),
      stringsAsFactors=FALSE)
  }
  list(resources=do.call(rbind,per_resource),pairs=do.call(rbind,pair_rows))
}
first <- compute()
second <- compute()
stopifnot(identical(first,second))
for(name in names(first)) {
  a <- file.path(root,paste0(name,"-summary.csv"))
  b <- file.path(root,paste0(name,"-replay.csv"))
  utils::write.csv(first[[name]],a,row.names=FALSE)
  utils::write.csv(second[[name]],b,row.names=FALSE)
  ha <- digest::digest(a,algo="sha256",file=TRUE)
  hb <- digest::digest(b,algo="sha256",file=TRUE)
  stopifnot(identical(ha,hb))
  cat(name," CSV rows=",nrow(first[[name]])," sha256=",ha," exact replay=TRUE\n",sep="")
}
cat("Adjacent version structural comparisons (common exact concrete names only):\n")
print(first$pairs[,setdiff(names(first$pairs),c("added_names","removed_names"))],row.names=FALSE)
cat("Added/removed exact resource-name sets (no rename inference):\n")
for(i in seq_len(nrow(first$pairs))) {
  x <- first$pairs[i,]
  cat(x$left," -> ",x$right," added: ",x$added_names,"; removed: ",x$removed_names,"\n",sep="")
}
cat("Scoped metadata audit only; no conversion, profile or clinical validation.\n")
