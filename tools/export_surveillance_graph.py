"""Extract original synthetic surveillance generator from pinned HAPI test.
No HAPI setup, network, upload or HTTP code is evaluated."""
import pathlib,hashlib,subprocess
root=pathlib.Path(__file__).resolve().parents[1]
for sub,pin in (("qa-etl-source","174c41f8fc84d1d39f9936d41e4bf85c83853313"),("qa-build-source","0b63846e376386d972b1b949d51a46e2ad242637"),("qa-views-source","672ada20e29a878cd34ea05a5efcc4d6674c1f09")):
    if subprocess.check_output(["git","-C",str(root/sub),"rev-parse","HEAD"],text=True).strip()!=pin: raise ValueError("source commit mismatch")
source=root/"qa-etl-source/tests/integration/hapi-surveillance.R"
raw=source.read_bytes()
if hashlib.sha1(b"blob "+str(len(raw)).encode()+b"\0"+raw).hexdigest()!="923c131bd11a0eadb3d31e8fcb85ecd97bdef142": raise ValueError("source blob mismatch")
src=raw.decode()
start=src.index("# Fictional eligibility denominator")
end=src.index("resources <- fhirviews::fhir_resources(fixture)")
part=src[start:end]
if any(x in part for x in ("fhir_upload","fhir_connect","system2(","curl","inspect()")): raise ValueError("source unexpectedly includes network")
(root/"qa-export-surveillance.R").write_text('marker <- "0123456789abcdef0123456789abcdef"\n'+part+'\nstopifnot(file.copy(fixture, Sys.getenv("QA_SURV_EXPORT"), overwrite=FALSE))\n')
print("SOURCE_GENERATOR_SHA256",hashlib.sha256(part.encode()).hexdigest(),flush=True)
