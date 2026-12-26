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

def case_fixtures():
    originals=original_case_fixtures()
    p=originals["Patient"]
    o=originals["Observation"]
    bad=originals["Observation-missing-component-code"]
    # Preserve exact component/subject content from the prior standalone
    # fixture. R4 Bundle section 2.36.4 resolves Type/id using the RESTful
    # entry fullUrl root. example.invalid is synthetic; no server is used.
    root="https://example.invalid/fhir/"
    def collection(observation):
        if observation["subject"]["reference"]!="Patient/"+p["id"]:
            raise ValueError("original relative subject changed")
        return {"resourceType":"Bundle","id":"DEMO-BUNDLE","type":"collection",
          "entry":[{"fullUrl":root+"Patient/"+p["id"],"resource":p},
                   {"fullUrl":root+"Observation/"+observation["id"],
                    "resource":observation}]}
    return {"ClosedBundle":collection(o),
            "ClosedBundle-missing-component-code":collection(bad)}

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
        for name,obj in case_fixtures().items():
            f=fixtures/(name+".json")
            f.write_text(json.dumps(obj,separators=(",",":"))+"\n")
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
        ],work/"validate.log",150)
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
        names=list(case_fixtures())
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
        # Distinct closed graph controls, not a change to prior standalone
        # observations. Do not suppress or downgrade any reference message.
        def errors(report):
            return [i for i in report["issues"] if i["severity"] in ("fatal","error")]
        def unresolved(report):
            return any("unable to resolve" in json.dumps(i,sort_keys=True).lower()
                and ("patient/demo-p" in json.dumps(i,sort_keys=True).lower()
                     or "subject" in json.dumps(i,sort_keys=True).lower())
                for i in report["issues"])
        pos=reports["ClosedBundle"]
        neg=reports["ClosedBundle-missing-component-code"]
        if errors(pos) or unresolved(pos) or unresolved(neg):
            raise RuntimeError("closed synthetic graph control did not resolve or emitted resource errors")
        if not any("component" in json.dumps(i,sort_keys=True).lower()
                   and "code" in json.dumps(i,sort_keys=True).lower()
                   for i in errors(neg)):
            raise RuntimeError("closed missing required component-code control not independently rejected")
        print("CLOSED_GRAPH_GATE PASS: exact original Patient and Observation in a collection, negative component cardinality; prior standalone findings unchanged.",flush=True)
if __name__=="__main__": main()
