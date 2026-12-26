"""One bounded replay using official public ValidationEngine 7.0.11 API.

Versioned package bytes only, same observed lock as failed CLI run.
No generic unversioned master package, terminology service or mock.
All compiler/execution steps use an OS network-isolated namespace.
"""
import json, os, pathlib, re, shutil, subprocess, tempfile
from validator_r4_replay import (
    ROOT, JAR_SHA, sha, jar_fetch, unpack_verified, case_fixtures as original_case_fixtures, get_issues
)
from validator_cache_discovery import download, inspect, ROOTS, MAX_TOTAL

# Exact earlier synthetic cohort generator, fixed reproducible marker (prior
# HAPI run used a random marker). Preserve each generated NDJSON line in Bundle.
import hashlib,base64
EXPORT=ROOT/"qa-surveillance.ndjson"
TYPES=["Patient","Patient","Patient","Encounter","Observation","DiagnosticReport","Immunization","Immunization"]
NAMES=["Patient1","Patient2","Patient3","Encounter","Observation","DiagnosticReport","Immunization1","Immunization2"]
def case_fixtures():
    raw=EXPORT.read_bytes()
    if len(raw)>128*1024: raise ValueError("fixture bound")
    lines=raw.splitlines()
    if len(lines)!=8: raise ValueError("exact eight-resource graph")
    objects=[json.loads(x) for x in lines]
    if [o["resourceType"] for o in objects]!=TYPES: raise ValueError("unexpected source order")
    keys=[o["resourceType"]+"/"+o["id"] for o in objects]
    if len(set(keys))!=8: raise ValueError("duplicate resource identity")
    refs=[]
    def walk(x):
        if isinstance(x,dict):
            if "reference" in x: refs.append(x["reference"])
            for v in x.values(): walk(v)
        elif isinstance(x,list):
            for v in x: walk(v)
    for o in objects: walk(o)
    if any(r not in keys for r in refs) or len(refs)!=8: raise ValueError("unexpected reference graph")
    root="https://example.invalid/fhir/"
    def collection(parts):
        entries=[b'{"fullUrl":'+json.dumps(root+k).encode()+b',"resource":'+v+b'}' for k,v in zip(keys,parts)]
        return b'{"resourceType":"Bundle","id":"synthetic-cohort","type":"collection","entry":['+b",".join(entries)+b']}'
    selected=dict(zip(NAMES,lines))
    selected["ClosedGraph"]=collection(lines)
    # Confirm each embedded resource exactly equals the standalone object; literal
    # raw NDJSON substring is preserved by construction, not reserialization.
    if [e["resource"] for e in json.loads(selected["ClosedGraph"])["entry"]]!=objects:
        raise ValueError("closed graph changed resource bytes/objects")
    neg=objects[4].copy();del neg["code"]
    altered=lines.copy();altered[4]=json.dumps(neg,separators=(",",":")).encode()
    selected["ClosedGraphMissingCode"]=collection(altered)
    neg=objects[4].copy();neg["subject"]={"reference":"Patient/nonexistent-synthetic"}
    altered=lines.copy();altered[4]=json.dumps(neg,separators=(",",":")).encode()
    selected["ClosedGraphDanglingReference"]=collection(altered)
    print("SOURCE_GRAPH "+json.dumps({"sha256":sha(EXPORT),"resources":len(keys),"reference_count":len(refs),"unique_types":len(set(TYPES))},sort_keys=True),flush=True)
    return selected

def manifest(root):
    result={}
    for path in root.rglob("*"):
        if path.is_symlink(): raise ValueError("cache symlink")
        if path.is_file(): result[path.relative_to(root).as_posix()]=sha(path)
        elif not path.is_dir(): raise ValueError("non-regular cache file")
    return result

def index_generated(rel, original_dirs, packages):
    p=pathlib.PurePosixPath(rel)
    # Exact documented names from NpmPackage.indexFolder and
    # BaseWorkerContext.connectToOidSource; only within original package dirs.
    return (len(p.parts)>=3 and p.parts[0] in packages and
            str(p.parent) in original_dirs and
            p.name in {".index.json",".index.db",".oid-map-2.db"})

def verify_working(master, cache, original, original_dirs, packages):
    if manifest(master)!=original: raise ValueError("immutable verified master changed")
    now=manifest(cache)
    actual={p.name for p in cache.iterdir() if p.is_dir()}
    if {str(p.relative_to(cache)) for p in cache.rglob("*") if p.is_dir()}!=original_dirs:
        raise ValueError("unexpected working-cache directory change")
    if actual!=packages: raise ValueError("unexpected working-cache package directories")
    changes=[]
    for rel,digest in original.items():
        seen=now.get(rel)
        if seen!=digest:
            if not index_generated(rel,original_dirs,packages):
                raise ValueError("non-index archived bytes changed: "+rel)
            if seen is None: raise ValueError("archived index removed rather than rebuilt: "+rel)
            changes.append({"path":rel,"before":digest,"after":seen})
    for rel,digest in now.items():
        if rel in original: continue
        # packages.ini is created by the official cache manager; no packages
        # or new source files outside the exact pinned graph may be added.
        if rel=="packages.ini" or index_generated(rel,original_dirs,packages):
            changes.append({"path":rel,"before":None,"after":digest})
        else: raise ValueError("unexpected new cache file: "+rel)
    print("CACHE_INTEGRITY "+json.dumps({
      "immutable_archive_files":len(original),
      "working_non_index_bytes_unchanged":True,
      "derived_cache_files":changes,
      "package_count":len(packages)
    },sort_keys=True),flush=True)

def isolated_run(work,script,home,command,log_path,deadline):
    host=os.readlink("/proc/self/ns/net")
    cmd=["sudo","unshare","--net","--fork","--","bash",str(script),
         host,os.environ["USER"],str(home),"timeout",str(deadline),*command]
    with log_path.open("xb") as log:
        p=subprocess.run(cmd,cwd=work,stdout=log,stderr=subprocess.STDOUT,timeout=deadline+20)
    if log_path.stat().st_size>32*1024**2:
        raise ValueError("bounded validator log exceeded")
    log=log_path.read_text(errors="replace")
    print(log[-20000:],flush=True)
    if "Verified isolated namespace: loopback only, no routes" not in log:
        raise ValueError("namespace verification failed")
    return p.returncode,log

def main():
    lock=json.loads((ROOT/"docs/validator-r4-observed-cache.json").read_bytes())
    if lock["discovery_run"]!=51985678656 or lock["count"]!=5:
        raise ValueError("wrong observed package lock")
    entries={(p["name"],p["version"]):p for p in lock["packages"]}
    if len(entries)!=5 or not set(ROOTS)<=set(entries): raise ValueError("incomplete closure")
    if any(tuple(dep) not in entries for p in entries.values() for dep in p["dependencies"]):
        raise ValueError("incomplete dependency closure")
    packages={name+"#"+version for name,version in entries}
    with tempfile.TemporaryDirectory(prefix="validator-r4-pinned-api-") as tmp:
        work=pathlib.Path(tmp)
        master=work/"verified-master";master.mkdir()
        home=work/"home";home.mkdir()
        cache=home/".fhir/packages";cache.parent.mkdir()
        classes=work/"classes";classes.mkdir()
        txcache=work/"txcache";txcache.mkdir()
        java_tmp=work/"java-tmp";java_tmp.mkdir()
        fixtures=work/"fixtures";fixtures.mkdir()
        outputs=work/"outcomes";outputs.mkdir()
        total=0
        for (name,v),p in entries.items():
            a=work/"package.tgz"
            download(f"https://packages2.fhir.org/packages/{name}/{v}",a,MAX_TOTAL-total)
            total+=a.stat().st_size
            if a.stat().st_size!=p["bytes"] or sha(a)!=p["sha256"]:
                raise ValueError("archive pin mismatch")
            deps,count,expanded=inspect(a,name,v)
            if [list(d) for d in deps]!=p["dependencies"] or count!=p["members"] or expanded!=p["expanded_bytes"]:
                raise ValueError("metadata replay mismatch")
            unpack_verified(a,master/f"{name}#{v}")
            a.unlink()
            print(f"Verified master {name}#{v} sha256={p['sha256']}",flush=True)
        original=manifest(master)
        original_dirs={str(p.relative_to(master)) for p in master.rglob("*") if p.is_dir()}
        shutil.copytree(master,cache)
        if manifest(cache)!=original: raise ValueError("working copy mismatch")
        print(f"Verified package graph: {len(entries)} packages, {total} compressed bytes, {len(original)} original files",flush=True)
        jar=work/"validator_cli.jar";jar_fetch(jar)
        java=shutil.which("java");javac=shutil.which("javac")
        if not java or not javac: raise ValueError("Java toolchain unavailable")
        subprocess.run([java,"-version"],check=True)
        source=ROOT/"tools/OfflineR4Validator.java"
        script=work/"isolated.sh"
        script.write_text("""#!/bin/bash
set -euo pipefail
host_ns="$1"; shift
actual_ns="$(readlink /proc/self/ns/net)"
[[ "$actual_ns" != "$host_ns" ]] || exit 80
[[ "$(ip -o link show | awk -F'[: ]+' '{print $2}')" == lo ]] || exit 81
[[ -z "$(ip -o route show)" ]] || exit 82
[[ -z "$(ip -6 -o route show)" ]] || exit 83
ulimit -f 65536
echo 'Verified isolated namespace: loopback only, no routes'
user="$1"; shift
home="$1"; shift
exec runuser -u "$user" -- env -i PATH=/usr/bin:/bin HOME="$home" LANG=C.UTF-8 "$@"
""")
        selected=case_fixtures()
        for name,obj in selected.items():
            f=fixtures/(name+".json")
            f.write_bytes(obj)
            print(f"FIXTURE {name} sha256={sha(f)}",flush=True)
        code,log=isolated_run(work,script,home,[
            javac,"-J-Djava.io.tmpdir="+str(java_tmp),"-cp",str(jar),
            "-d",str(classes),str(source)
        ],work/"compile.log",60)
        if code!=0: raise RuntimeError(f"official API compilation blocked: exit={code}")
        code,log=isolated_run(work,script,home,[
            java,"-Xmx3g","-Duser.home="+str(home),
            "-Djava.io.tmpdir="+str(java_tmp),"-cp",str(classes)+":"+str(jar),
            "OfflineR4Validator",str(fixtures),str(outputs),str(txcache)
        ],work/"validate.log",240)
        print(f"Engine exit={code}",flush=True)
        # Audit working copy even if startup/validation failed. Do not
        # conflate index rebuild with mutation of original definition bytes.
        verify_working(master,cache,original,original_dirs,packages)
        if code!=0:
            raise RuntimeError("official pinned API setup or validation process failed; no result asserted")
        if "ENGINE_FHIR_VERSION 4.0.1" not in log or "ENGINE_PACKAGES " not in log or "TERMINOLOGY_SETUP " not in log or "No Terminology Server" not in log:
            raise ValueError("exact engine version/package evidence absent")
        if re.search(r"Installing .+#|Unable to resolve package|Failed to determine latest version|Error fetching ",log):
            raise ValueError("unexpected package resolution attempt")
        names=list(selected)
        if {p.name for p in outputs.iterdir()}!={n+".outcome.json" for n in names}:
            raise ValueError("incomplete outcome file set")
        reports={}
        for name in names:
            path=outputs/(name+".outcome.json")
            if path.stat().st_size<=0 or path.stat().st_size>1024**2:
                raise ValueError("outcome size limit")
            issues=get_issues(path)
            counts={s:sum(i.get("severity")==s for i in issues)
                    for s in ("fatal","error","warning","information","success")}
            report={"case":name,"sha256":sha(path),"severities":counts,"issues":[
                {"severity":i.get("severity"),"code":i.get("code"),
                 "expression":i.get("expression",i.get("location",[])),
                 "diagnostics":i.get("diagnostics",i.get("details",{}).get("text"))}
                for i in issues]}
            reports[name]=report
            print("OUTCOME_REPORT "+json.dumps(report,sort_keys=True),flush=True)
        def errors(report):
            return [i for i in report["issues"] if i["severity"] in ("fatal","error")]
        # Do not require closed case positive acceptance: terminology, context,
        # independent validator may expose real further diagnostics. Negative
        # controls must show explicit missing required code and unresolved ref.
        def diag(n):
            return " ".join(str(i.get("diagnostics","")) for i in errors(reports[n]))
        if not re.search(r"code.*(minimum|required)|(?:minimum|required).*code",diag("ClosedGraphMissingCode"),re.I):
            raise ValueError("missing code negative not demonstrated")
        if not re.search(r"unable to resolve.*nonexistent-synthetic|cannot resolve.*nonexistent-synthetic",diag("ClosedGraphDanglingReference"),re.I):
            raise ValueError("dangling reference negative not demonstrated")
        for name in names:
            raw=(outputs/(name+".outcome.json")).read_bytes()
            print("RAW_OUTCOME_BASE64 "+name+" "+base64.b64encode(raw).decode(),flush=True)
        def counts(n):
            r=reports[n]
            return {"severities":r["severities"],"unresolved_reference_issues":sum(bool(re.search(r"unable to resolve|cannot resolve|reference.{0,80}(unknown|not found|could not be resolved)",str(i.get("diagnostics","")),re.I)) for i in r["issues"])}
        print("GRAPH_COMPARISON "+json.dumps({n:counts(n) for n in names},sort_keys=True),flush=True)
if __name__=="__main__": main()
