"""Independent pinned R4 Validator CLI replay. All fixtures synthetic."""
import hashlib,json,os,pathlib,re,shutil,subprocess,tarfile,tempfile,urllib.request,urllib.parse
from validator_cache_discovery import download,inspect,ROOTS,MAX_TOTAL,check_url
JAR_SHA="db028266d7aab261abd72b586aa24e9846600e67f5337439d04a1e2d312ba4ec"
JAR_URL="https://github.com/hapifhir/org.hl7.fhir.core/releases/download/7.0.11/validator_cli.jar"
ROOT=pathlib.Path(__file__).resolve().parents[1]
def sha(p):
    with p.open("rb") as f: return hashlib.file_digest(f,"sha256").hexdigest()
def jar_url_safe(url):
    u=urllib.parse.urlsplit(url)
    if (u.scheme!="https" or u.hostname not in {"github.com","release-assets.githubusercontent.com","objects.githubusercontent.com"} or u.username or u.password or u.port not in (None,443)):
        raise ValueError("non-allowlisted jar redirect host")
class JarRedirect(urllib.request.HTTPRedirectHandler):
    max_redirections=4
    def redirect_request(self,req,fp,code,msg,hdrs,newurl):
        jar_url_safe(newurl)
        return super().redirect_request(req,fp,code,msg,hdrs,newurl)
def jar_fetch(dest):
    jar_url_safe(JAR_URL)
    op=urllib.request.build_opener(urllib.request.ProxyHandler({}),JarRedirect())
    cap=256*1024**2
    with op.open(JAR_URL,timeout=120) as r:
        jar_url_safe(r.geturl())
        if r.status!=200 or r.headers.get_content_type() not in {"application/octet-stream","application/java-archive","application/zip","application/x-java-archive"}:
            raise ValueError("bad jar response")
        n=0
        with dest.open("xb") as f:
            while True:
                b=r.read(1024*1024)
                if not b: break
                n+=len(b)
                if n>cap: raise ValueError("jar cap")
                f.write(b)
        if r.headers.get("Content-Length") and n!=int(r.headers["Content-Length"]): raise ValueError("jar length")
    if sha(dest)!=JAR_SHA: raise ValueError("jar hash mismatch")
    print(f"Verified Validator CLI 7.0.11 jar bytes={n} sha256={JAR_SHA}",flush=True)
def unpack_verified(archive,dest):
    # inspect() was already successful before this call. Recheck each path
    # and regular/directory type; no archive permissions, symlinks or execution.
    dest.mkdir()
    with tarfile.open(archive,mode="r|gz") as t:
        for m in t:
            p=pathlib.PurePosixPath(m.name)
            if p.is_absolute() or ".." in p.parts or "\\" in m.name or not(m.isfile() or m.isdir()):
                raise ValueError("unsafe member")
            d=dest.joinpath(*p.parts)
            if m.isdir(): d.mkdir(parents=True,exist_ok=True);continue
            d.parent.mkdir(parents=True,exist_ok=True)
            with t.extractfile(m) as a,d.open("xb") as b: shutil.copyfileobj(a,b,65536)
            if d.stat().st_size!=m.size: raise ValueError("member mismatch")
def case_fixtures():
    # Patient/Observation copied structurally (not raw-byte equivalence)
    # from fhirbuild aaf806d2 tests/testthat/test-structural.R.
    p={"resourceType":"Patient","id":"DEMO-P","active":True,"gender":"unknown",
       "birthDate":"2000-02-29","name":[{"family":"Demo","given":["Fiction"]}],
       "identifier":[{"system":"https://example.invalid/id","value":"DEMO-P"}]}
    o={"resourceType":"Observation","id":"DEMO-O","status":"final","code":{"text":"Synthetic observation"},
      "subject":{"reference":"Patient/DEMO-P"},"component":[{"code":{"text":"Synthetic component"},"valueInteger":7}]}
    a={"resourceType":"Parameters","id":"DEMO-PARAM","parameter":[{"name":"synthetic","valueString":"fiction"}]}
    bad_o=json.loads(json.dumps(o));del bad_o["component"][0]["code"]
    bad_p=dict(p,unknown="not emitted")
    return {"Patient":p,"Observation":o,"Parameters":a,"Observation-missing-component-code":bad_o,"Patient-unknown-field":bad_p}
def get_issues(path):
    obj=json.loads(path.read_bytes())
    if obj.get("resourceType")=="Bundle":
        entries=obj.get("entry",[])
        if len(entries)!=1: raise ValueError("unexpected bundle outcome")
        obj=entries[0]["resource"]
    if obj.get("resourceType")!="OperationOutcome" or not isinstance(obj.get("issue"),list):
        raise ValueError("unexpected output")
    issues=obj["issue"]
    for x in issues:
        if x.get("severity") not in {"fatal","error","warning","information","success"}:
            raise ValueError("unexpected severity")
    return issues
def main():
    lock=json.loads((ROOT/"docs/validator-r4-observed-cache.json").read_bytes())
    if lock["discovery_run"]!=51985678656 or lock["count"]!=5: raise ValueError("wrong lock")
    entries={(p["name"],p["version"]):p for p in lock["packages"]}
    if len(entries)!=5 or not set(ROOTS)<=set(entries): raise ValueError("incomplete root closure")
    if any(tuple(dep) not in entries for p in entries.values() for dep in p["dependencies"]):
        raise ValueError("incomplete dependency closure")
    with tempfile.TemporaryDirectory(prefix="validator-r4-replay-") as tmp:
        work=pathlib.Path(tmp);home=work/"home";cache=home/".fhir/packages"
        cache.mkdir(parents=True)
        total=0
        for (name,v),p in entries.items():
            a=work/"package.tgz";download(f"https://packages2.fhir.org/packages/{name}/{v}",a,MAX_TOTAL-total)
            total+=a.stat().st_size
            if a.stat().st_size!=p["bytes"] or sha(a)!=p["sha256"]: raise ValueError("archive pin mismatch")
            deps,count,expanded=inspect(a,name,v)
            if [list(d) for d in deps]!=p["dependencies"] or count!=p["members"] or expanded!=p["expanded_bytes"]:
                raise ValueError("metadata replay mismatch")
            unpack_verified(a,cache/f"{name}#{v}")
            a.unlink()
            print(f"Verified cache {name}#{v} sha256={p['sha256']}",flush=True)
        original={str(p.relative_to(cache)):sha(p) for p in cache.rglob("*") if p.is_file()}
        print(f"Verified full graph: {len(entries)} packages, {total} compressed bytes, {len(original)} regular files",flush=True)
        jar=work/"validator_cli.jar";jar_fetch(jar)
        java=shutil.which("java")
        if not java: raise ValueError("java unavailable")
        subprocess.run([java,"-version"],check=True)
        script=work/"isolated.sh"
        script.write_text("""#!/bin/bash
set -euo pipefail
host_ns="$1"; shift
actual_ns="$(readlink /proc/self/ns/net)"
[[ "$actual_ns" != "$host_ns" ]] || exit 80
[[ "$(ip -o link show | awk -F\'[: ]+\' \'{print $2}\')" == lo ]] || { ip -o link show; exit 81; }
[[ -z "$(ip -o route show)" ]] || exit 82
[[ -z "$(ip -6 -o route show)" ]] || exit 83
echo 'Verified isolated namespace: loopback only, no routes'
user="$1"; shift
home="$1"; shift
exec runuser -u "$user" -- env -i PATH=/usr/bin:/bin HOME="$home" LANG=C.UTF-8 "$@"
""")
        reports=[]
        for name,obj in case_fixtures().items():
            f=work/(name+".json");f.write_text(json.dumps(obj,separators=(",",":"))+"\n")
            out=work/(name+".outcome.json")
            cmd=["sudo","unshare","--net","--fork","--","bash",str(script),os.readlink("/proc/self/ns/net"),os.environ["USER"],str(home),
                 "timeout","150",java,"-Xmx3g","-Duser.home="+str(home),"-jar",str(jar),str(f),
                 "-version","4.0.1","-tx","n/a","-output",str(out)]
            proc=subprocess.run(cmd,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True,timeout=170)
            log=proc.stdout
            # Print only verified synthetic case diagnostics and package selection.
            print(f"CASE {name} fixture_sha256={sha(f)} exit={proc.returncode}",flush=True)
            print(log[-12000:],flush=True)
            isolated="Verified isolated namespace: loopback only, no routes" in log
            exact="hl7.fhir.r4.core#4.0.1" in log and "7.0.11" in log
            if not isolated: raise ValueError("namespace verification failed")
            if not exact or not out.is_file() or proc.returncode not in (0,1):
                report={"case":name,"result":"unsupported_or_engine_error","exit":proc.returncode}
            else:
                try:
                    issues=get_issues(out)
                    error=[x for x in issues if x["severity"] in ("error","fatal")]
                    report={"case":name,"result":"resource_invalid" if error else "pass_partial",
                       "exit":proc.returncode,"issues":[{"severity":x["severity"],"code":x.get("code"),
                          "expression":x.get("expression",x.get("location",[])),"diagnostics":x.get("diagnostics",x.get("details",{}).get("text"))} for x in issues]}
                except Exception as exc:
                    report={"case":name,"result":"unknown_output","reason":type(exc).__name__}
            reports.append(report);print("RESULT "+json.dumps(report,sort_keys=True),flush=True)
            for rel,h in original.items():
                if sha(cache/rel)!=h: raise ValueError("original cache bytes changed: "+rel)
        print("FINAL "+json.dumps(reports,sort_keys=True),flush=True)
        # Only genuine resource errors count as controls. Parameters generic
        # operation container has independent status; no operation profile assumed.
        statuses={r["case"]:r["result"] for r in reports}
        if statuses["Patient"]!="pass_partial" or statuses["Observation"]!="pass_partial" or statuses["Observation-missing-component-code"]!="resource_invalid" or statuses["Patient-unknown-field"]!="resource_invalid":
            raise RuntimeError("positive/negative gate did not resolve")
if __name__=="__main__":main()
