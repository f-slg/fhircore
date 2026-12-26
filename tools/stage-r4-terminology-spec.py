"""Opt-in public R4 specification replay; only fixed official package bytes."""
import hashlib,json,pathlib,sys,tarfile,urllib.request,urllib.parse
URL="https://packages2.fhir.org/packages/hl7.fhir.r4.core/4.0.1"
SHA="b090bf929e1f665cf2c91583720849695bc38d2892a7c5037c56cb00817fb091"
SIZE=4531911
HOSTS={"packages2.fhir.org","packages-cdn.fhir.org"}
NAMES=("administrative-gender","encounter-status","bundle-type","contact-point-system")
MEMBERS={f"package/{kind}-{n}.json" for n in NAMES for kind in ("CodeSystem","ValueSet")}
def safe(url):
 u=urllib.parse.urlsplit(url)
 if u.scheme!="https" or u.hostname not in HOSTS or u.username or u.password or u.port not in (None,443):
  raise ValueError("non-allowlisted official redirect")
class Redirect(urllib.request.HTTPRedirectHandler):
 max_redirections=3
 def redirect_request(self,req,fp,code,msg,hdrs,newurl):
  safe(newurl)
  return super().redirect_request(req,fp,code,msg,hdrs,newurl)
def main():
 archive=pathlib.Path(sys.argv[1]); manifest=pathlib.Path(sys.argv[2])
 safe(URL)
 op=urllib.request.build_opener(urllib.request.ProxyHandler({}),Redirect())
 req=urllib.request.Request(URL,headers={"FHIR-Package-Download":"tarball","Accept":"application/octet-stream,application/tar+gzip,application/gzip"})
 with op.open(req,timeout=90) as r:
  safe(r.geturl())
  if r.status!=200 or r.headers.get_content_type() not in {"application/octet-stream","application/tar+gzip","application/gzip","application/x-gzip"}:
   raise ValueError("unexpected official response")
  n=0
  with archive.open("xb") as out:
   while True:
    b=r.read(65536)
    if not b:break
    n+=len(b)
    if n>SIZE:raise ValueError("archive cap")
    out.write(b)
 if archive.stat().st_size!=SIZE:raise ValueError("archive size mismatch")
 with archive.open("rb") as f:sha=hashlib.file_digest(f,"sha256").hexdigest()
 if sha!=SHA:raise ValueError("archive digest mismatch")
 print(f"R4_ARCHIVE sha256={sha} bytes={SIZE}",flush=True)
 seen={}
 with tarfile.open(archive,mode="r|gz") as t:
  for m in t:
   if m.name not in MEMBERS:continue
   if not m.isfile() or m.name in seen or not 0<m.size<2*1024**2:raise ValueError("member shape")
   with t.extractfile(m) as f:b=f.read()
   if len(b)!=m.size:raise ValueError("member length")
   obj=json.loads(b)
   row={"fingerprint":"sha256:"+hashlib.sha256(b).hexdigest(),
        "url":obj.get("url"),"version":obj.get("version"),"status":obj.get("status"),
        "kind":obj.get("resourceType"),"fields":sorted(obj.keys()),
        "extensions":[e.get("url") for e in obj.get("extension",[])],
        "codes":[e["code"] for e in obj.get("concept",[])],
        "concept_fields":sorted({k for e in obj.get("concept",[]) for k in e.keys()}),
        "compose":obj.get("compose"),"content":obj.get("content"),"caseSensitive":obj.get("caseSensitive")}
   seen[m.name]=row
   print("PUBLIC_SOURCE "+m.name+" "+json.dumps(row,sort_keys=True),flush=True)
 if set(seen)!=MEMBERS:raise ValueError("selected member missing")
 manifest.write_text(json.dumps(seen,sort_keys=True))
if __name__=="__main__":main()
