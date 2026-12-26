"""Extract the exact pre-HTTP fixture selection and strict-wire gate from pinned
prior HAPI union script; no server code is executed. Git blob pins checked."""
import hashlib, pathlib, subprocess, os
root=pathlib.Path(__file__).resolve().parents[1]
views=root/"qa-views-source"
pin="c67a755f20b5a90a57c071048d6730afb7a8d6b8"
if subprocess.check_output(["git","-C",str(views),"rev-parse","HEAD"],text=True).strip()!=pin:
    raise ValueError("source commit mismatch")
pins={"data-raw/qa-r4-strict-hapi-union.R":"4446cfd4d095039bdd1f24ef6a798cb05a2718bb",
      "data-raw/qa-r4-coverage.R":"a64c14674d4157c2d81d8f25a27defd7f02a827a",
      "docs/QA-R4-COVERAGE-PR49.csv":"1294ceaedcb43e057ce512f785e3e5d7958c4456",
      "tests/testthat/ejemplos-r4.ndjson.gz":"543c036394ff891183367b024ff5f7301a64623b"}
for p,h in pins.items():
    raw=(views/p).read_bytes()
    if hashlib.sha1(b"blob "+str(len(raw)).encode()+b"\0"+raw).hexdigest()!=h: raise ValueError("blob mismatch "+p)
    print("SOURCE_BLOB",p,h,hashlib.sha256(raw).hexdigest(),flush=True)
src=(views/"data-raw/qa-r4-strict-hapi-union.R").read_text()
start=src.index("# Write exact output of the installed candidate")
end=src.index("# Never print full OperationOutcome messages")
selection=src[start:end]
if any(s in selection for s in ("req_perform","http://127.0.0.1","Sys.getenv(\"QA_HAPI_HOST\"")):
    raise ValueError("selection contains network code")
out=root/"qa-union-fixtures";out.mkdir()
rscript=root/"qa-export-union.R"
rscript.write_text('source("data-raw/qa-r4-coverage.R", local=TRUE)\n'+selection+"""
out <- Sys.getenv("QA_UNION_EXPORT")
stopifnot(nzchar(out), length(selected)==146L, !anyDuplicated(names(selected)))
for (type in sort(names(selected))) {
  stopifnot(grepl("^[A-Z][A-Za-z0-9]{1,63}$",type))
  writeBin(charToRaw(enc2utf8(selected[[type]]$text)),file.path(out,paste0(type,".json")))
}
write.table(data.frame(type=sort(names(selected)),
  origin=vapply(selected[sort(names(selected))], function(x) x$origin, "")),
  file.path(out,"manifest.tsv"),row.names=FALSE,sep="\\t",quote=FALSE)
cat("EXACT_UNION_EXPORT,146\\n")
""")
print("EXACT_SELECTION_SHA256",hashlib.sha256(selection.encode()).hexdigest(),flush=True)
