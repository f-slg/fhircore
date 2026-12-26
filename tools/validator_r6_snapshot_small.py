"""Bounded official Validator 7.0.11 R6 snapshot1, plus pinned R model diff.
Official package archives staged before OS network isolation; no remote validation or PHI.
No extra terminology packages licensed or downloaded. xver mandatory per engine source.
"""
import json, os, pathlib, re, shutil, subprocess, tempfile
from validator_r4_replay import ROOT, JAR_SHA, sha, jar_fetch, unpack_verified, get_issues
from validator_cache_discovery import download, inspect, MAX_TOTAL
from validator_r4_all_146 import manifest, verify_working
R6=("hl7.fhir.r6.core","6.0.0-snapshot1")
R5=("hl7.fhir.r5.core","5.0.0")
R4=("hl7.fhir.r4.core","4.0.1")
XVER=("hl7.fhir.xver-extensions","0.1.0")
PINS={
 R6:"c67aad1c83851aa7702f10a210f9e0e2c9fb0a54dcd43fd0826296dc6a175f59",
 R5:"74b27cd1bfce9e80eaceac431edf230b0945a443564fbf5512f82e5fa50a80d4",
 R4:"b090bf929e1f665cf2c91583720849695bc38d2892a7c5037c56cb00817fb091",
 XVER:"f3bb9fa2083402e88a02b41f433655274e8a1cca563211c8f7ba6fd0badf537a"}
def main():
  with tempfile.TemporaryDirectory(prefix="validator-r6-snapshot-") as tmp:
    work=pathlib.Path(tmp);master=work/"verified-master";master.mkdir()
    home=work/"home";home.mkdir();cache=home/".fhir/packages";cache.parent.mkdir()
    compare=work/"r5-comparison";classes=work/"classes";classes.mkdir()
    txcache=work/"txcache";txcache.mkdir();java_tmp=work/"java-tmp";java_tmp.mkdir()
    fixtures=work/"fixtures";fixtures.mkdir();outcomes=work/"outcomes";outcomes.mkdir()
    total=0
    for (name,v),digest in PINS.items():
      a=work/"package.tgz";download(f"https://packages2.fhir.org/packages/{name}/{v}",a,MAX_TOTAL-total)
      total+=a.stat().st_size
      if sha(a)!=digest: raise ValueError("exact previously observed archive hash mismatch for "+name+"#"+v)
      deps,count,expanded=inspect(a,name,v)
      if any(tuple(d) not in PINS for d in deps): raise ValueError("unknown/unpinned dependency in "+name)
      dest=compare if (name,v)==R5 else master/f"{name}#{v}"
      unpack_verified(a,dest);a.unlink()
      print("PACKAGE "+json.dumps({"name":name,"version":v,"sha256":digest,"dependencies":deps,"members":count,"expanded_bytes":expanded},sort_keys=True),flush=True)
    original=manifest(master);dirs={str(p.relative_to(master)) for p in master.rglob("*") if p.is_dir()}
    packages={p.name for p in master.iterdir()}
    shutil.copytree(master,cache)
    if manifest(cache)!=original: raise ValueError("working cache mismatch")
    # Exact R5 comparison with actual library API; model files, not validators.
    r6model=master/f"{R6[0]}#{R6[1]}"/"package"
    r5model=compare/"package"
    d6=json.loads((r6model/"StructureDefinition-Observation.json").read_bytes())
    d5=json.loads((r5model/"StructureDefinition-Observation.json").read_bytes())
    e6=[e for e in d6["snapshot"]["element"] if e["path"]=="Observation.statusReason"]
    if len(e6)!=1 or e6[0]["min"]!=0 or e6[0]["max"]!="1" or [t["code"] for t in e6[0]["type"]]!=["CodeableConcept"]:
      raise ValueError("R6 statusReason shape mismatch")
    if any(e["path"]=="Observation.statusReason" for e in d5["snapshot"]["element"]):raise ValueError("R5 contrast mismatch")
    print("MODEL_CONTRAST R6 statusReason 0..1 CodeableConcept present; R5 absent",flush=True)
    patient={"resourceType":"Patient","id":"DEMO-R6-P","active":True}
    obs={"resourceType":"Observation","id":"DEMO-R6-O","status":"final",
         "statusReason":{"text":"Synthetic status explanation"},"code":{"text":"Synthetic result"},"valueInteger":7}
    badp=dict(patient,unknownField="synthetic invalid field")
    bado=dict(obs);del bado["code"]
    selected={"Patient":patient,"ObservationR6":obs,"PatientUnknownField":badp,"ObservationMissingCode":bado}
    for name,obj in selected.items():
      f=fixtures/(name+".json");f.write_text(json.dumps(obj,separators=(",",":"))+"\n")
      print("FIXTURE "+name+" sha256="+sha(f),flush=True)
    jar=work/"validator_cli.jar";jar_fetch(jar)
    java=shutil.which("java");javac=shutil.which("javac");R=shutil.which("R");Rscript=shutil.which("Rscript")
    if not all([java,javac,R,Rscript]): raise RuntimeError("toolchain missing")
    subprocess.run([java,"-version"],check=True)
    script=work/"isolated.sh"
    script.write_text("""#!/bin/bash
set -euo pipefail
host="$1"; user="$2"; home="$3"; libs="$4"; shift 4
[[ "$(readlink /proc/self/ns/net)" != "$host" ]]
[[ "$(ip -o link show | awk -F'[: ]+' '{print $2}')" == lo ]]
[[ -z "$(ip -o route show)" && -z "$(ip -6 -o route show)" ]]
[[ "$(id -u "$user")" != 0 ]]
ulimit -f 65536
echo 'Verified isolated namespace: loopback only, no routes'
exec runuser -u "$user" -- env -i PATH=/usr/bin:/bin HOME="$home" R_LIBS_USER="$libs" LANG=C.UTF-8 "$@"
""")
    def run(cmd,logname,limit):
      c=["sudo","unshare","--net","--fork","--","bash",str(script),os.readlink("/proc/self/ns/net"),os.environ["USER"],str(home),os.environ["R_LIBS_USER"],"timeout",str(limit),*cmd]
      lp=work/logname
      with lp.open("xb") as log:
        p=subprocess.run(c,cwd=work,stdout=log,stderr=subprocess.STDOUT,timeout=limit+20)
      if lp.stat().st_size>8*1024**2:raise ValueError("log size bound")
      text=lp.read_text(errors="replace");print(text[-16000:],flush=True)
      if "Verified isolated namespace: loopback only, no routes" not in text:raise ValueError("namespace gate failed")
      return p.returncode,text
    source=ROOT/"qa-core-source"
    if subprocess.check_output(["git","-C",str(source),"rev-parse","HEAD"],text=True).strip()!="af19c2e66c9910ada47d05b273dc464cea5b518f":raise ValueError("wrong R core pin")
    code,log=run([R,"CMD","INSTALL",str(source)],"install.log",90)
    if code:raise RuntimeError("R source install failed")
    code,log=run([Rscript,"--vanilla",str(source/"tools/model_diff.R"),str(r5model),"5.0.0",str(r6model),"6.0.0-snapshot1"],"model.log",120)
    if code:raise RuntimeError("exact pinned R model comparison failed")
    print("R_MODEL_DIFF_PASS",flush=True)
    if manifest(master)!=original:raise ValueError("master model modified")
    code,log=run([javac,"-J-Djava.io.tmpdir="+str(java_tmp),"-cp",str(jar),"-d",str(classes),str(ROOT/"tools/OfflineR6SnapshotValidator.java")],"compile.log",60)
    if code:raise RuntimeError("validator compilation blocked")
    code,log=run([java,"-Xmx3g","-Duser.home="+str(home),"-Djava.io.tmpdir="+str(java_tmp),"-cp",str(classes)+":"+str(jar),"OfflineR6SnapshotValidator",str(fixtures),str(outcomes),str(txcache)],"validate.log",240)
    verify_working(master,cache,original,dirs,packages)
    if code:raise RuntimeError("exact R6 snapshot engine setup/validation failed; no resource validation result asserted")
    if "ENGINE_FHIR_VERSION 6.0.0-snapshot1" not in log or "STRUCTURE_DEFINITION_VERSION 6.0.0-snapshot1" not in log or "No Terminology Server" not in log:
      raise ValueError("exact R6 snapshot evidence absent")
    results={}
    for name in selected:
      path=outcomes/(name+".outcome.json")
      if not path.is_file() or path.stat().st_size>256*1024:raise ValueError("outcome missing/oversize")
      issues=get_issues(path)
      result={"case":name,"fixture_sha256":sha(fixtures/(name+".json")),"outcome_sha256":sha(path),
        "severities":{s:sum(i.get("severity")==s for i in issues) for s in ("fatal","error","warning","information","success")},
        "issues":[{"severity":i.get("severity"),"code":i.get("code"),"expression":i.get("expression",i.get("location",[])),
                   "diagnostics":i.get("diagnostics",i.get("details",{}).get("text"))} for i in issues]}
      results[name]=result;print("CASE_RESULT "+json.dumps(result,sort_keys=True),flush=True)
    def errs(name):return [i for i in results[name]["issues"] if i["severity"] in ("fatal","error")]
    if errs("Patient") or errs("ObservationR6") or not any("unknown" in json.dumps(i).lower() for i in errs("PatientUnknownField")) or not any("code" in json.dumps(i).lower() for i in errs("ObservationMissingCode")):
      raise RuntimeError("positive/negative fixture gate not met")
    print("R6_SNAPSHOT_VALIDATOR_GATE two_positive=TRUE two_negative=TRUE no_terminology_server=TRUE",flush=True)
if __name__=="__main__":main()
