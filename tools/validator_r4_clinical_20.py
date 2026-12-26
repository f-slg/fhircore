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

# Byte-identical normalized HL7 example wire text used by strict HAPI union.
# No R runtime required: audited prior union checked wire == e$json.
import gzip, hashlib, base64
VIEWS_PIN = "c67a755f20b5a90a57c071048d6730afb7a8d6b8"
BLOB_PIN = "543c036394ff891183367b024ff5f7301a64623b"
TYPES = ["AllergyIntolerance","Appointment","CarePlan","CareTeam","Condition","Device","DiagnosticReport","DocumentReference","Encounter","Immunization","Location","MedicationAdministration","MedicationRequest","Observation","Organization","Patient","Practitioner","Procedure","ServiceRequest","Specimen"]
def case_fixtures():
    corpus=ROOT/"qa-views-source/tests/testthat/ejemplos-r4.ndjson.gz"
    raw=corpus.read_bytes()
    if len(raw)!=100502 or hashlib.sha1(b"blob "+str(len(raw)).encode()+b"\0"+raw).hexdigest()!=BLOB_PIN:
        raise ValueError("normalized example corpus blob mismatch")
    git_commit=subprocess.check_output(["git","-C",str(ROOT/"qa-views-source"),"rev-parse","HEAD"],text=True).strip()
    if git_commit!=VIEWS_PIN: raise ValueError("example source commit mismatch")
    print("SOURCE_CORPUS "+sha(corpus)+" "+VIEWS_PIN+" "+BLOB_PIN,flush=True)
    selected={}
    total=0
    with gzip.open(corpus,"rb") as f:
        for i,line in enumerate(f):
            total+=len(line)
            if total>4*1024**2 or len(line)>512*1024 or i>1024:
                raise ValueError("corpus bound exceeded")
            row=json.loads(line)
            t=row["recurso"]
            if t not in TYPES or t in selected: continue
            wire=row["json"].encode("utf-8")
            if json.loads(wire)["resourceType"]!=t: raise ValueError("resource mismatch")
            selected[t]=wire
            print("SOURCE_FIXTURE "+json.dumps({"type":t,"source_file":row["archivo"],"corpus_line":i+1,"wire_sha256":hashlib.sha256(wire).hexdigest()},sort_keys=True),flush=True)
    if set(selected)!=set(TYPES): raise ValueError("missing selected example")
    controls=original_case_fixtures()
    for name,obj in [("ControlPatient",controls["Patient"]),("ControlUnknownField",controls["Patient-unknown-field"])]:
        selected[name]=json.dumps(obj,separators=(",",":")).encode()+b"\n"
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
        if errors(reports["ControlPatient"]) or not any("unknown" in json.dumps(i).lower() for i in errors(reports["ControlUnknownField"])):
            raise ValueError("independent validator controls failed")
        def flags(report):
            text=" ".join(str(i.get("diagnostics","")) for i in report["issues"])
            return {"unresolved_reference_hint":bool(re.search(r"unable to resolve|cannot resolve|reference.{0,80}(unknown|not found|could not be resolved)",text,re.I)),
                    "terminology_hint":bool(re.search(r"terminolog|code ?system|value ?set|code not found|unknown code|unable to validate code",text,re.I))}
        rows=[]
        for name in names:
            raw=(outputs/(name+".outcome.json")).read_bytes()
            # Raw exact bytes in base64, including every warning, not just counts.
            # All sources are public normalized official examples or explicit fictional controls.
            print("RAW_OUTCOME_BASE64 "+name+" "+base64.b64encode(raw).decode(),flush=True)
            if name in TYPES:
                row={"type":name,"zero_fatal_error":not errors(reports[name]),**reports[name]["severities"],**flags(reports[name])}
                rows.append(row)
                print("CORPUS_ROW "+json.dumps(row,sort_keys=True),flush=True)
        print("CORPUS_RESULT "+json.dumps({"attempted":len(rows),"zero_fatal_error":sum(r["zero_fatal_error"] for r in rows),"with_fatal_error":sum(not r["zero_fatal_error"] for r in rows),"severity_totals":{s:sum(r[s] for r in rows) for s in ("fatal","error","warning","information","success")},"reference_hint_cases":sum(r["unresolved_reference_hint"] for r in rows),"terminology_hint_cases":sum(r["terminology_hint"] for r in rows)},sort_keys=True),flush=True)
if __name__=="__main__": main()
