"""Independent R4 actual fhirviews strict gap + priority exact wire replay."""
import json, os, pathlib, re, shutil, subprocess, tempfile, copy, base64, csv
from validator_r4_replay import ROOT, sha, jar_fetch, unpack_verified, get_issues, case_fixtures as controls
from validator_r4_all_146 import manifest, verify_working, isolated_run
from validator_cache_discovery import download, inspect, ROOTS, MAX_TOTAL
def case_fixtures():
    names={"DeviceMetric","DeviceUseStatement","GuidanceResponse","SubstanceNucleicAcid","SubstancePolymer",
      "SubstanceProtein","SubstanceReferenceInformation","SubstanceSourceMaterial","Encounter","Immunization","Condition"}
    path=ROOT/"qa-gap-fixtures"
    if {p.name for p in path.iterdir()}!={n+".json" for n in names}:
        raise ValueError("unexpected export inventory")
    previous={r["type"]:r for r in csv.DictReader((ROOT/"docs/OFFICIAL-VALIDATOR-R4-ALL-146.csv").open())}
    result={}
    for n in sorted(names):
        f=path/(n+".json")
        b=f.read_bytes()
        if len(b)>512*1024 or json.loads(b)["resourceType"]!=n:raise ValueError("bad generated wire")
        print("SOURCE_COMPARE "+json.dumps({"type":n,"new_wire_sha256":sha(f),"prior_wire_sha256":previous[n]["wire_sha256"],
             "same_bytes":sha(f)==previous[n]["wire_sha256"]},sort_keys=True),flush=True)
        result[n]=b
    c=controls()
    result["ControlPatient"]=json.dumps(c["Patient"],separators=(",",":")).encode()+b"\n"
    result["ControlUnknownField"]=json.dumps(c["Patient-unknown-field"],separators=(",",":")).encode()+b"\n"
    return result

def main():
    lock=json.loads((ROOT/"docs/validator-r4-observed-cache.json").read_bytes())
    if lock["discovery_run"]!=51985678656 or lock["count"]!=5:
        raise ValueError("wrong observed package lock")
    entries={(p["name"],p["version"]):p for p in lock["packages"]}
    if len(entries)!=5 or not set(ROOTS)<=set(entries): raise ValueError("incomplete closure")
    if any(tuple(dep) not in entries for p in entries.values() for dep in p["dependencies"]):
        raise ValueError("incomplete dependency closure")
    packages={name+"#"+version for name,version in entries}
    with tempfile.TemporaryDirectory(prefix="validator-r4-strict-gaps-") as tmp:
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

        previous={r["type"]:r for r in csv.DictReader((ROOT/"docs/OFFICIAL-VALIDATOR-R4-ALL-146.csv").open())}
        reports={}
        for name in names:
            path=outputs/(name+".outcome.json")
            if not 0<path.stat().st_size<=1024**2: raise ValueError("outcome bound")
            issues=get_issues(path)
            counts={s:sum(i.get("severity")==s for i in issues) for s in ("fatal","error","warning","information","success")}
            rows=[]
            for i in issues:
                d=i.get("diagnostics",i.get("details",{}).get("text",""))
                if re.search(r"unable to resolve|cannot resolve|reference.{0,80}(unknown|not found|could not be resolved)",str(d),re.I):
                    category="reference_hint"
                elif re.search(r"Example URLs are not allowed",str(d),re.I): category="example_url"
                elif re.search(r"extension.*could not be found",str(d),re.I): category="unresolved_extension"
                elif re.search(r"terminolog|code ?system|value ?set|code not found|unknown code|unable to validate code",str(d),re.I):
                    category="terminology_hint"
                else: category="other"
                rows.append({"severity":i["severity"],"code":i.get("code"),"expression":i.get("expression",i.get("location",[])),"diagnostics":d,"category":category})
            report={"case":name,"fixture_sha256":sha(fixtures/(name+".json")),"sha256":sha(path),"severities":counts,"issues":rows}
            if name in previous:
                report["prior_wire_same"]=report["fixture_sha256"]==previous[name]["wire_sha256"]
                report["prior_outcome_same"]=report["sha256"]==previous[name]["outcome_sha256"]
            reports[name]=report
            print("RESULT "+json.dumps(report,sort_keys=True),flush=True)
            print("RAW_OUTCOME_BASE64 "+name+" "+base64.b64encode(path.read_bytes()).decode(),flush=True)
        def errors(n): return [i for i in reports[n]["issues"] if i["severity"] in {"fatal","error"}]
        if errors("ControlPatient") or not any("unknown" in json.dumps(i).lower() for i in errors("ControlUnknownField")):
            raise ValueError("official positive/negative control failed")
        print("SUMMARY "+json.dumps({n:r["severities"] for n,r in reports.items()},sort_keys=True),flush=True)
        print("OFFICIAL_R4_STRICT_GAPS_COMPLETE cases=13 actual_generated=11 gap=8 priority=3; diagnostics retained; no uniform acceptance claim",flush=True)
if __name__=="__main__": main()
