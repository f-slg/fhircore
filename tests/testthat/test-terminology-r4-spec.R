.r4p_cs <- function() list(resourceType="CodeSystem",id="toy",url="https://example.invalid/toy",
  version="4.0.1",status="draft",caseSensitive=TRUE,content="complete",
  valueSet="https://example.invalid/vs/toy",
  meta=list(lastUpdated="2000-01-01"),
  concept=list(list(code="ToyA",display="Fictional label",definition="Toy only"),
               list(code="ToyB",display="Second fictional label")))
.r4p_vs <- function() list(resourceType="ValueSet",id="toy",url="https://example.invalid/vs/toy",
  version="4.0.1",status="draft",immutable=TRUE,
  compose=list(include=list(list(system="https://example.invalid/toy"))))
.r4p_raw <- function(x) charToRaw(as.character(jsonlite::toJSON(x,auto_unbox=TRUE)))
.r4p_project <- function(x=.r4p_cs()) {
  b<-.r4p_raw(x)
  fhircore:::.core_r4spec_codesystem(x,b,"toy","https://example.invalid/toy",
    "https://example.invalid/vs/toy")
}
test_that("fictional source projection preserves exact codes, status and raw proof",{
 x<-.r4p_cs();cs<-.r4p_project(x)
 expect_identical(cs$original,core_wire_fingerprint(.r4p_raw(x)))
 expect_identical(cs$parsed$status,"draft")
 expect_identical(cs$parsed$codes$code,c("ToyA","ToyB"))
 expect_true(all(c("valueSet","meta") %in% cs$ledger$path))
 vs<-.r4p_vs()
 expect_error(fhircore:::.core_r4spec_valueset(vs,.r4p_raw(vs),cs,character()),
              "explicit_version_binding_required")
 wrong<-setNames("5.0.0",cs$parsed$url)
 expect_error(fhircore:::.core_r4spec_valueset(vs,.r4p_raw(vs),cs,wrong),
              "explicit_version_binding_required")
 p<-fhircore:::.core_r4spec_valueset(vs,.r4p_raw(vs),cs,setNames("4.0.1",cs$parsed$url))
 expect_identical(p$original,core_wire_fingerprint(.r4p_raw(vs)))
 expect_true("explicit_package_context_binding" %in% p$ledger$action)
 expect_true("explicit_enumeration" %in% p$ledger$action)
 h<-core_terminology_open(list(cs$projected),list(p$projected))
 expect_true(core_terminology_member(h,vs$url,"4.0.1",cs$parsed$url,"4.0.1","ToyA")$membership)
 expect_identical(core_terminology_lookup(h,cs$parsed$url,"4.0.1","toya")$status,"invalid_code")
 expect_identical(core_terminology_lookup(h,cs$parsed$url,"5.0.0","ToyA")$status,"unknown_system_version")
 expect_false(identical(cs$original,cs$parsed$fingerprint))
 expect_false(identical(p$original,p$parsed$fingerprint))
})
test_that("unsupported hierarchy, filter, modifier, supplement, expansion and version fail closed",{
 x<-.r4p_cs();x$concept[[1]]$concept<-list(list(code="Child"))
 expect_error(.r4p_project(x),"unsupported_field")
 x<-.r4p_cs();x$supplements<-"https://example.invalid/other"
 expect_error(.r4p_project(x),"unsupported_field")
 x<-.r4p_cs();x$property<-list(list(code="fictional"))
 expect_error(.r4p_project(x),"unsupported_field")
 x<-.r4p_cs();x$concept[[1]]$extension<-list(list(url="https://example.invalid/extension",valueString="toy"))
 expect_error(.r4p_project(x),"unsupported_extension")
 x<-.r4p_cs();x$concept[[1]]$modifierExtension<-list(list(url="https://example.invalid/modifier"))
 expect_error(.r4p_project(x),"unsupported_modifier")
 x<-.r4p_cs();x$content<-"fragment"
 expect_error(.r4p_project(x),"unsupported_codesystem_identity_or_scope")
 x<-.r4p_cs();x$caseSensitive<-FALSE
 expect_error(.r4p_project(x),"unsupported_codesystem_identity_or_scope")
 cs<-.r4p_project();binding<-setNames("4.0.1",cs$parsed$url)
 vs<-.r4p_vs();vs$compose$include[[1]]$filter<-list(list(property="code",op="regex",value=".*"))
 expect_error(fhircore:::.core_r4spec_valueset(vs,.r4p_raw(vs),cs,binding),"unsupported_field")
 vs<-.r4p_vs();vs$compose$include[[1]]$version<-"5.0.0"
 expect_error(fhircore:::.core_r4spec_valueset(vs,.r4p_raw(vs),cs,binding),"wrong_valueset_system_version")
 vs<-.r4p_vs();vs$expansion<-list(total=2)
 expect_error(fhircore:::.core_r4spec_valueset(vs,.r4p_raw(vs),cs,binding),"unsupported_field")
 expect_error(core_terminology_r4_spec("not-present",systems="observation-status"),"unsupported_selection")
 expect_error(core_terminology_r4_spec("not-present",systems="diagnostic-report-status"),"unsupported_selection")
 expect_error(core_terminology_r4_spec("not-present",systems=c("bundle-type","bundle-type")),"unsupported_selection")
 expect_error(core_terminology_r4_spec("not-present",systems="contact-point-system",value_sets="bundle-type"),"unsupported_selection")
 expect_error(core_terminology_r4_spec("not-present",systems="administrative-gender",
              value_sets="administrative-gender"),"explicit_version_binding_required")
 f<-tempfile();on.exit(unlink(f))
 writeBin(as.raw(1:10),f)
 expect_error(core_terminology_r4_spec(f,systems="administrative-gender"),"archive_size_mismatch")
 # A fake same-size file is refused by SHA before any tar reader.
 zz<-file(f,"wb");writeBin(raw(4531911),zz);close(zz)
 expect_error(core_terminology_r4_spec(f,systems="administrative-gender"),"archive_digest_mismatch")
})
