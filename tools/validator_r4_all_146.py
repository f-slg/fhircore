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

# Exact HAPI union generator is separately executed from its pinned source.
import hashlib, csv
VIEWS_PIN = "c67a755f20b5a90a57c071048d6730afb7a8d6b8"
EXPORT = ROOT/"qa-union-fixtures"
EVIDENCE = ROOT/"qa-union-evidence"
def case_fixtures():
    with (EXPORT/"manifest.tsv").open() as f:
        rows=list(csv.DictReader(f,delimiter="\t"))
    expected={"normalized_HL7":120,"synthetic_domain":8,"new_synthetic":14,"synthetic_special":2,"new_no_id_wrapped":1,"new_complete_setup_and_assert":1}
    counts={k:sum(r["origin"]==k for r in rows) for k in expected}
    if len(rows)!=146 or counts!=expected or len(set(r["type"] for r in rows))!=146:
        raise ValueError("exact union selection origin gate failed")
    selected={}
    expected_paths={"manifest.tsv"}
    for row in rows:
        name=row["type"]
        if not re.fullmatch(r"[A-Z][A-Za-z0-9]{1,63}",name): raise ValueError("bad fixture name")
        path=EXPORT/(name+".json"); expected_paths.add(path.name)
        wire=path.read_bytes()
        if len(wire)>512*1024 or json.loads(wire)["resourceType"]!=name: raise ValueError("bad resource bytes")
        selected[name]=wire
        print("SOURCE_FIXTURE "+json.dumps({"type":name,"origin":row["origin"],"wire_sha256":sha(path)},sort_keys=True),flush=True)
    if {p.name for p in EXPORT.iterdir()}!=expected_paths: raise ValueError("unexpected export paths")
    if sum(map(len,selected.values()))>4*1024**2: raise ValueError("fixture corpus bounded")
    controls=original_case_fixtures()
    for name,obj in [("ControlPatient",controls["Patient"]),("ControlUnknownField",controls["Patient-unknown-field"])]:
        selected[name]=json.dumps(obj,separators=(",",":")).encode()+b"\n"
    print("SOURCE_UNION "+json.dumps(counts,sort_keys=True),flush=True)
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
        ],work/"validate.log",420)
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
        EVIDENCE.mkdir(exist_ok=False)
        raw_total=0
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
            raw_total += path.stat().st_size
            if raw_total>8*1024**2: raise ValueError("total raw outcome bound")
            shutil.copyfile(path,EVIDENCE/path.name)
        def errors(report):
            return [i for i in report["issues"] if i["severity"] in ("fatal","error")]
        if errors(reports["ControlPatient"]) or not any("unknown" in json.dumps(i).lower() for i in errors(reports["ControlUnknownField"])):
            raise ValueError("independent validator controls failed")
        def flags(report):
            text=" ".join(str(i.get("diagnostics","")) for i in report["issues"])
            return {"unresolved_reference_hint":bool(re.search(r"unable to resolve|cannot resolve|reference.{0,80}(unknown|not found|could not be resolved)",text,re.I)),
                    "terminology_hint":bool(re.search(r"terminolog|code ?system|value ?set|code not found|unknown code|unable to validate code",text,re.I))}
        rows=[]
        origins={r["type"]:r["origin"] for r in csv.DictReader((EXPORT/"manifest.tsv").open(),delimiter="\t")}
        for name in names:
            if name in origins:
                report=reports[name]
                categories={"error_unresolved_reference":0,"error_example_url":0,"error_unresolved_extension":0,"error_terminology":0,"error_other":0}
                for issue in errors(report):
                    d=str(issue.get("diagnostics",""))
                    if re.search(r"unable to resolve|cannot resolve|reference.{0,80}(unknown|not found|could not be resolved)",d,re.I): k="error_unresolved_reference"
                    elif re.search(r"Example URLs are not allowed",d,re.I): k="error_example_url"
                    elif re.search(r"extension.*could not be found",d,re.I): k="error_unresolved_extension"
                    elif re.search(r"terminolog|code ?system|value ?set|code not found|unknown code|unable to validate code",d,re.I): k="error_terminology"
                    else: k="error_other"
                    categories[k]+=1
                row={"type":name,"origin":origins[name],"wire_sha256":hashlib.sha256(selected[name]).hexdigest(),"outcome_sha256":report["sha256"],"zero_fatal_error":not errors(report),**report["severities"],**flags(report),**categories}
                rows.append(row)
                print("CORPUS_ROW "+json.dumps(row,sort_keys=True),flush=True)
        with (EVIDENCE/"matrix.csv").open("w") as f:
            writer=csv.DictWriter(f,fieldnames=list(rows[0]));writer.writeheader();writer.writerows(rows)
        (EVIDENCE/"reports.json").write_text(json.dumps(reports,sort_keys=True)+"\n")
        summary={"attempted":len(rows),"zero_fatal_error":sum(r["zero_fatal_error"] for r in rows),"with_fatal_error":sum(not r["zero_fatal_error"] for r in rows),"severity_totals":{s:sum(r[s] for r in rows) for s in ("fatal","error","warning","information","success")},"reference_hint_cases":sum(r["unresolved_reference_hint"] for r in rows),"terminology_hint_cases":sum(r["terminology_hint"] for r in rows),"error_categories":{k:sum(r[k] for r in rows) for k in categories}}
        (EVIDENCE/"summary.json").write_text(json.dumps(summary,sort_keys=True)+"\n")
        print("CONTROL_OUTCOMES "+json.dumps({n:reports[n] for n in names if n.startswith("Control")},sort_keys=True),flush=True)
        print("CORPUS_RESULT "+json.dumps(summary,sort_keys=True),flush=True)
if __name__=="__main__": main()
