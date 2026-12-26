"""Bounded R4 CLI 7.0.11 cache discovery, no execution or extraction."""
import hashlib,json,pathlib,re,subprocess,tarfile,tempfile
ROOTS=(("hl7.fhir.r4.core","4.0.1"),("hl7.fhir.xver-extensions","0.1.0"),
       ("hl7.terminology.r4","6.2.0"),("hl7.fhir.uv.extensions.r4","5.4.1"))
CORE_SHA="b090bf929e1f665cf2c91583720849695bc38d2892a7c5037c56cb00817fb091"
MAX_TOTAL=150*1024**2
MAX_EXPANSION=1024**3
MAX_MEMBER=64*1024**2
MAX_PACKAGES=12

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
            subprocess.run(["curl","--fail","--silent","--show-error","--proto","=https",
              "--max-time","120","--max-filesize",str(remaining),"--header",
              "FHIR-Package-Download: tarball","--output",str(archive),url],check=True)
            size=archive.stat().st_size
            total+=size
            if total>MAX_TOTAL or size<1: raise ValueError("download cap")
            with archive.open("rb") as f: sha=hashlib.file_digest(f,"sha256").hexdigest()
            if (name,version)==ROOTS[0] and sha!=CORE_SHA:
                raise ValueError("known core hash mismatch")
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
