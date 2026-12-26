"""Bounded R5 CLI 7.0.11 cache discovery, no execution or extraction."""
import hashlib,json,pathlib,re,tarfile,tempfile,urllib.request,urllib.parse
ROOTS=(("hl7.fhir.r5.core","5.0.0"),("hl7.fhir.xver-extensions","0.1.0"),
       ("hl7.terminology.r5","6.2.0"),("hl7.fhir.uv.extensions.r5","5.4.1"))
CORE_SHA="74b27cd1bfce9e80eaceac431edf230b0945a443564fbf5512f82e5fa50a80d4"
MAX_TOTAL=150*1024**2
MAX_EXPANSION=1024**3
MAX_MEMBER=64*1024**2
MAX_PACKAGES=12

ALLOWED_HOSTS={"packages-cdn.fhir.org","packages2.fhir.org","packages.fhir.org","npm.fhir.org","packages.simplifier.net"}
class OfficialRedirect(urllib.request.HTTPRedirectHandler):
    max_redirections=4
    def redirect_request(self,req,fp,code,msg,hdrs,newurl):
        check_url(newurl)
        return super().redirect_request(req,fp,code,msg,hdrs,newurl)
def check_url(url):
    u=urllib.parse.urlsplit(url)
    if (u.scheme!="https" or u.hostname not in ALLOWED_HOSTS or
        u.username or u.password or u.port not in (None,443)):
        raise ValueError("non-allowlisted redirect host: "+str(u.hostname))
def download(url,destination,cap):
    check_url(url)
    opener=urllib.request.build_opener(urllib.request.ProxyHandler({}),OfficialRedirect())
    req=urllib.request.Request(url,headers={"FHIR-Package-Download":"tarball","Accept":"application/tar+gzip,application/gzip,application/octet-stream"})
    with opener.open(req,timeout=90) as r:
        check_url(r.geturl())
        mime=r.headers.get_content_type()
        if r.status!=200 or mime not in {"application/tar+gzip","application/gzip","application/x-gzip","application/octet-stream","application/x-tar"}:
            raise ValueError("unexpected response "+str(r.status)+" "+mime)
        length=r.headers.get("Content-Length")
        if length is not None and not 0<int(length)<=cap: raise ValueError("download cap")
        n=0
        with destination.open("xb") as out:
            while True:
                block=r.read(min(65536,cap+1-n))
                if not block: break
                n+=len(block)
                if n>cap: raise ValueError("download cap")
                out.write(block)
        if length is not None and n!=int(length): raise ValueError("length mismatch")
        if n<2: raise ValueError("empty archive")
        with destination.open("rb") as f:
            if f.read(2)!=b"\x1f\x8b": raise ValueError("not gzip")
        print("FETCH status=200 type="+mime+" host="+urllib.parse.urlsplit(r.geturl()).hostname+" bytes="+str(n),flush=True)

def exact(name,version):
    if not re.fullmatch(r"hl7\.(?:fhir|terminology)(?:\.[a-z0-9_-]+)*",name):
        raise ValueError("dependency outside official namespace")
    if not re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+(?:-[a-zA-Z0-9.-]+)?",version):
        raise ValueError("non-exact dependency")
    return name,version

def inspect(archive,name,version):
    metadata=None
    members=set()
    total=0
    with tarfile.open(archive,mode="r|gz") as t:
        for m in t:
            p=pathlib.PurePosixPath(m.name)
            if (not m.name or p.is_absolute() or ".." in p.parts or "\\" in m.name or
                not (m.isfile() or m.isdir()) or str(p).lower() in members):
                raise ValueError("unsafe/duplicate archive member")
            members.add(str(p).lower())
            if len(members)>50000 or m.size>MAX_MEMBER:
                raise ValueError("member limit")
            total+=m.size
            if total>MAX_EXPANSION: raise ValueError("expansion limit")
            if m.name=="package/package.json":
                if not m.isfile() or not 0<m.size<1024**2: raise ValueError("bad metadata")
                with t.extractfile(m) as f: metadata=json.loads(f.read())
    if not metadata or (metadata.get("name"),metadata.get("version"))!=(name,version):
        raise ValueError("release mismatch")
    deps=metadata.get("dependencies",{})
    if not isinstance(deps,dict): raise ValueError("bad dependency list")
    return sorted(exact(k,v) for k,v in deps.items()), len(members),total

def main():
    pending=list(ROOTS)
    done={}
    total=0
    with tempfile.TemporaryDirectory(prefix="validator-discovery-") as work:
        while pending:
            name,version=exact(*pending.pop(0))
            if (name,version) in done: continue
            if len(done)>=MAX_PACKAGES: raise RuntimeError("package count cap")
            remaining=MAX_TOTAL-total
            if remaining<1024: raise RuntimeError("download cap")
            archive=pathlib.Path(work)/"download.tgz"
            url=f"https://packages2.fhir.org/packages/{name}/{version}"
            download(url,archive,remaining)
            size=archive.stat().st_size
            total+=size
            if total>MAX_TOTAL or size<1: raise ValueError("download cap")
            with archive.open("rb") as f: sha=hashlib.file_digest(f,"sha256").hexdigest()
            if (name,version)==ROOTS[0] and sha!=CORE_SHA:
                raise ValueError("known core hash mismatch: observed "+sha)
            deps,count,expanded=inspect(archive,name,version)
            item={"name":name,"version":version,"sha256":sha,"bytes":size,
                  "members":count,"expanded_bytes":expanded,"dependencies":deps}
            print("OBSERVED "+json.dumps(item,sort_keys=True),flush=True)
            done[name,version]=item
            pending.extend(deps)
            archive.unlink()
    print("CLOSURE "+json.dumps({"count":len(done),"total_compressed_bytes":total,
                                  "packages":list(done.values())},sort_keys=True),flush=True)

if __name__=="__main__": main()
