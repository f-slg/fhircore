library(fhirviews)
stopifnot(as.character(packageVersion("fhirviews"))=="0.6.0.9000")
out<-Sys.getenv("QA_GAP_EXPORT")
stopifnot(nzchar(out),dir.exists(out))
gap <- list(
  DeviceMetric = list(constants = list("type.text" = "synthetic metric", category = "measurement"),
                      expected = list(type = list(text = "synthetic metric"), category = "measurement")),
  DeviceUseStatement = list(constants = list(status = "active",
                     "subject.reference" = "Patient/demo-p1",
                     "device.reference" = "Device/demo-device1"),
                     expected = list(status = "active", subject = list(reference = "Patient/demo-p1"),
                                     device = list(reference = "Device/demo-device1"))),
  GuidanceResponse = list(constants = list(moduleUri = "https://example.invalid/demo-guidance",
                                          status = "success"),
                          expected = list(moduleUri = "https://example.invalid/demo-guidance",
                                          status = "success")),
  SubstanceNucleicAcid = list(constants = list("sequenceType.text" = "synthetic sequence",
                                               numberOfSubunits = 2L),
                             expected = list(sequenceType = list(text = "synthetic sequence"),
                                             numberOfSubunits = 2L)),
  SubstancePolymer = list(constants = list("class.text" = "synthetic polymer"),
                          expected = list(class = list(text = "synthetic polymer"))),
  SubstanceProtein = list(constants = list("sequenceType.text" = "synthetic protein",
                                          numberOfSubunits = 1L),
                          expected = list(sequenceType = list(text = "synthetic protein"),
                                          numberOfSubunits = 1L)),
  SubstanceReferenceInformation = list(constants = list(comment = "synthetic reference"),
                                       expected = list(comment = "synthetic reference")),
  SubstanceSourceMaterial = list(constants = list("sourceMaterialClass.text" = "synthetic material"),
                                  expected = list(sourceMaterialClass = list(text = "synthetic material")))
)

wire<-function(resource){
 f<-tempfile(fileext=".ndjson");on.exit(unlink(f))
 fhir_write(resource,f)
 s<-readLines(f,encoding="UTF-8")
 stopifnot(length(s)==1L)
 s
}
save<-function(type,resource,origin){
 s<-wire(resource)
 strict<-fhir_resources_strict(s)
 stopifnot(length(strict)==1L,identical(strict[[1]]$resourceType,type),
    identical(wire(strict),s))
 writeBin(charToRaw(enc2utf8(s)),file.path(out,paste0(type,".json")))
 cat("SOURCE_WIRE",type,origin,"\n")
 s
}
for(type in names(gap)){
 spec<-gap[[type]]
 rs<-fhir_from_table(data.frame(id="qa-example"),
   fhir_mapping(type,c(id="id"),constants=spec$constants))
 stopifnot(length(rs)==1L,identical(rs[[1]]$resourceType,type),
    identical(rs[[1]]$id,"qa-example"),
    isTRUE(all.equal(rs[[1]][names(spec$expected)],spec$expected,check.attributes=FALSE)))
 save(type,rs,"synthetic_gap")
}
# Three explicit priority resources with unresolved references in earlier inventory.
wanted<-c("Encounter","Immunization","Condition")
stream<-gzfile("tests/testthat/ejemplos-r4.ndjson.gz",open="rt")
fixtures<-readLines(stream,encoding="UTF-8");close(stream)
stopifnot(length(fixtures)==139L)
seen<-character()
for(line in fixtures){
 e<-jsonlite::fromJSON(line,simplifyVector=FALSE)
 if(!e$recurso %in% wanted || e$recurso %in% seen)next
 targets<-unlist(e$destinos)
 contained_type<-grepl("^contained\\[[0-9]+\\]\\.resourceType$",targets)
 columns<-paste0("c",seq_along(targets))
 rows<-as.data.frame(stats::setNames(e$valores,columns))
 m<-fhir_mapping(e$recurso,fields=stats::setNames(columns[!contained_type],targets[!contained_type]),
   constants=stats::setNames(e$valores[contained_type],targets[contained_type]))
 s<-save(e$recurso,fhir_from_table(rows,m),"normalized_HL7")
 stopifnot(identical(s,e$json))
 seen<-c(seen,e$recurso)
}
stopifnot(setequal(seen,wanted),length(list.files(out))==11L)
