"""Bounded independent R5 5.0.0 Validator 7.0.11 graph audit. Synthetic only."""
import json, os, pathlib, re, shutil, subprocess, tempfile, copy, base64
from validator_r4_replay import ROOT, sha, jar_fetch, unpack_verified, get_issues
from validator_r4_all_146 import manifest, verify_working, isolated_run
from validator_r5_discovery import download, inspect, ROOTS, MAX_TOTAL

def case_fixtures():
    # Fictional educational graph, no clinical codes and no real identifiers.
    def patient(i):
        return {"resourceType":"Patient","id":f"R5-P{i}","active":True,
                "gender":"unknown","name":[{"family":f"Fictional{i}","given":["Demo"]}]}
    p=[patient(i) for i in range(1,4)]
    def ref(r): return {"reference":r["resourceType"]+"/"+r["id"]}
    enc={"resourceType":"Encounter","id":"R5-E","status":"in-progress",
         "class":[{"text":"Synthetic encounter class"}],"subject":ref(p[0])}
    obs={"resourceType":"Observation","id":"R5-O","status":"final","code":{"text":"Synthetic observation"},
         "subject":ref(p[0]),"encounter":ref(enc),"valueInteger":7}
    dr={"resourceType":"DiagnosticReport","id":"R5-D","status":"final","code":{"text":"Synthetic report"},
        "subject":ref(p[0]),"encounter":ref(enc),"result":[ref(obs)]}
    def immun(i,status):
        return {"resourceType":"Immunization","id":f"R5-I{i}","status":status,
                "vaccineCode":{"text":"Fictional vaccine label"},"patient":ref(p[i-1]),
                "occurrenceDateTime":"2000-01-01"}
    ic=immun(1,"completed"); ind=immun(2,"not-done")
    resources=p+[enc,obs,dr,ic,ind]
    bundle={"resourceType":"Bundle","id":"R5-B","type":"collection","entry":[
      {"fullUrl":"https://example.invalid/fhir/"+ref(r)["reference"],"resource":r} for r in resources]}
    bad=copy.deepcopy(bundle);del bad["entry"][4]["resource"]["code"]
    dangling=copy.deepcopy(bundle);dangling["entry"][4]["resource"]["subject"]["reference"]="Patient/R5-ABSENT"
    invalid=copy.deepcopy(bundle);invalid["entry"][4]["resource"]["status"]="FINAL"
    names=["PatientOne","PatientTwo","PatientThree","Encounter","Observation","DiagnosticReport","ImmunizationCompleted","ImmunizationNotDone","ClosedBundle","ControlMissingCode","ControlDangling","ControlUppercaseStatus"]
    return {n:json.dumps(o,separators=(",",":")).encode()+b"\n" for n,o in zip(names,resources+[bundle,bad,dangling,invalid])}

def main():
    lock=json.loads((ROOT/"docs/validator-r5-observed-cache.json").read_bytes())
    if lock["discovery_run"]!=52024437770 or lock["count"]!=6:
        raise ValueError("wrong observed package lock")
    entries={(p["name"],p["version"]):p for p in lock["packages"]}
    if len(entries)!=6 or not set(ROOTS)<=set(entries): raise ValueError("incomplete closure")
    if any(tuple(dep) not in entries for p in entries.values() for dep in p["dependencies"]):
        raise ValueError("incomplete dependency closure")
    packages={name+"#"+version for name,version in entries}
    with tempfile.TemporaryDirectory(prefix="validator-r5-pinned-api-") as tmp:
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
        source=ROOT/"tools/OfflineR5Validator.java"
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
            "OfflineR5Validator",str(fixtures),str(outputs),str(txcache)
        ],work/"validate.log",420)
        print(f"Engine exit={code}",flush=True)
        # Audit working copy even if startup/validation failed. Do not
        # conflate index rebuild with mutation of original definition bytes.
        verify_working(master,cache,original,original_dirs,packages)
        if code!=0:
            raise RuntimeError("official pinned API setup or validation process failed; no result asserted")
        if "ENGINE_FHIR_VERSION 5.0.0" not in log or "ENGINE_PACKAGES " not in log or "TERMINOLOGY_SETUP " not in log or "No Terminology Server" not in log:
            raise ValueError("exact engine version/package evidence absent")
        if re.search(r"Installing .+#|Unable to resolve package|Failed to determine latest version|Error fetching ",log):
            raise ValueError("unexpected package resolution attempt")
        names=list(selected)
        if {p.name for p in outputs.iterdir()}!={n+".outcome.json" for n in names}:
            raise ValueError("incomplete outcome file set")
        reports={}
        raw_total=0
        for name in names:
            path=outputs/(name+".outcome.json")
            if not 0<path.stat().st_size<=1024**2:
                raise ValueError("outcome bound")
            raw_total+=path.stat().st_size
            if raw_total>8*1024**2: raise ValueError("total outcome cap")
            issues=get_issues(path)
            counts={s:sum(i.get("severity")==s for i in issues)
                    for s in ("fatal","error","warning","information","success")}
            rows=[]
            for i in issues:
                d=i.get("diagnostics",i.get("details",{}).get("text",""))
                if re.search(r"unable to resolve|cannot resolve|reference.{0,80}(unknown|not found|could not be resolved)",str(d),re.I):
                    category="reference_hint"
                elif re.search(r"terminolog|code ?system|value ?set|code not found|unknown code|unable to validate code",str(d),re.I):
                    category="terminology_hint"
                else: category="other"
                rows.append({"severity":i.get("severity"),"code":i.get("code"),
                    "expression":i.get("expression",i.get("location",[])),
                    "diagnostics":d,"category":category})
            report={"case":name,"fixture_sha256":sha(fixtures/(name+".json")),
              "sha256":sha(path),"severities":counts,"issues":rows}
            reports[name]=report
            print("RESULT "+json.dumps(report,sort_keys=True),flush=True)
            print("RAW_OUTCOME_BASE64 "+name+" "+base64.b64encode(path.read_bytes()).decode(),flush=True)
        def errors(n):
            return [i for i in reports[n]["issues"] if i["severity"] in {"error","fatal"}]
        print("SUMMARY "+json.dumps({n:r["severities"] for n,r in reports.items()},sort_keys=True),flush=True)
        if any(errors(n) for n in ("PatientOne","PatientTwo","PatientThree","ClosedBundle")):
            raise ValueError("positive graph/Patient control failed; see preserved exact outcomes")
        if not any("code" in json.dumps(i).lower() for i in errors("ControlMissingCode")):
            raise ValueError("missing code control did not trigger expected error")
        if not any(i["category"]=="reference_hint" for i in errors("ControlDangling")):
            raise ValueError("dangling reference control did not trigger expected error")
        if not any("FINAL" in json.dumps(i) or "status" in json.dumps(i).lower() for i in errors("ControlUppercaseStatus")):
            raise ValueError("uppercase status control did not trigger expected error")
        print("OFFICIAL_R5_GRAPH_PASS cases=12 resources=8 distinct_types=5 negative_controls=3",flush=True)
if __name__=="__main__": main()
