"""Public-only Gravity STU3 invariant experiment; not full IG validation.
No VSAC or restricted terminology archives retrieved. Official base engine
and one public StructureDefinition invariant, no fake profile/cache.
"""
import json, os, pathlib, re, shutil, subprocess, tempfile, urllib.request, urllib.parse
from validator_r4_replay import ROOT, sha, jar_fetch, unpack_verified, get_issues
from validator_cache_discovery import download, inspect, MAX_TOTAL
from validator_r4_all_146 import manifest, verify_working, isolated_run
CORE=("hl7.fhir.r4.core","4.0.1")
XVER=("hl7.fhir.xver-extensions","0.1.0")
PINS={CORE:"b090bf929e1f665cf2c91583720849695bc38d2892a7c5037c56cb00817fb091",
      XVER:"f3bb9fa2083402e88a02b41f433655274e8a1cca563211c8f7ba6fd0badf537a"}
URL="https://hl7.org/fhir/us/sdoh-clinicalcare/3.0.0/en/StructureDefinition-SDOHCC-ObservationAssessment.json"
CANONICAL="http://hl7.org/fhir/us/sdoh-clinicalcare/StructureDefinition/SDOHCC-ObservationAssessment"
PUBLIC_CS=[("https://hl7.org/fhir/us/core/STU7/CodeSystem-us-core-category.json","http://hl7.org/fhir/us/core/CodeSystem/us-core-category","7.0.0","sdoh"),
("https://hl7.org/fhir/us/sdoh-clinicalcare/3.0.0/en/CodeSystem-SDOHCC-CodeSystemTemporaryCodes.json","http://hl7.org/fhir/us/sdoh-clinicalcare/CodeSystem/SDOHCC-CodeSystemTemporaryCodes","3.0.0","sdoh-category-unspecified")]
EXPRESSION="category.where(coding.where(system = 'http://hl7.org/fhir/us/core/CodeSystem/us-core-category' and code='sdoh').exists()).exists()"
class PublishedRedirect(urllib.request.HTTPRedirectHandler):
    max_redirections=3
    def redirect_request(self,req,fp,code,msg,hdrs,newurl):
      safe(newurl)
      return super().redirect_request(req,fp,code,msg,hdrs,newurl)
def safe(url):
    u=urllib.parse.urlsplit(url)
    if u.scheme!="https" or u.hostname not in ("hl7.org","www.hl7.org") or u.username or u.password or u.port not in (None,443):
      raise ValueError("outside official published profile host")
    if u.path not in {urllib.parse.urlsplit(x).path for x in [URL]+[c[0] for c in PUBLIC_CS]} or u.query or u.fragment:
      raise ValueError("not exact published artifact")
def profile(dest):
    safe(URL)
    op=urllib.request.build_opener(urllib.request.ProxyHandler({}),PublishedRedirect())
    with op.open(urllib.request.Request(URL,headers={"Accept":"application/fhir+json,application/json"}),timeout=45) as r:
      safe(r.geturl());content=r.read(2*1024**2+1)
      if r.status!=200 or len(content)>2*1024**2:raise ValueError("profile response bad/oversize")
    dest.write_bytes(content)
    if sha(dest)!="2a5ec15dcfbffa127260a62ab5dd3e046bd70caa12ce7e1c5007cbb193879e74":raise ValueError("observed exact public profile hash mismatch")
    p=json.loads(content)
    if (p.get("resourceType"),p.get("url"),p.get("version"),p.get("fhirVersion"),p.get("type"))!=("StructureDefinition",CANONICAL,"3.0.0","4.0.1","Observation"):
      raise ValueError("wrong published profile identity")
    matches=[]
    for section in ("snapshot","differential"):
      roots=[e for e in p[section]["element"] if e["path"]=="Observation"]
      if len(roots)!=1:raise ValueError("unexpected root")
      inv=[i for i in roots[0].get("constraint",[]) if i["key"]=="SDOH-Obs-4"]
      if len(inv)!=1 or inv[0].get("expression")!=EXPRESSION or inv[0].get("severity")!="error" or inv[0].get("source")!=CANONICAL:
        raise ValueError("published invariant identity mismatch")
      matches.append(inv[0])
    print("PUBLIC_PROFILE "+json.dumps({"url":CANONICAL,"version":"3.0.0","sha256":sha(dest),"structure":"Observation","baseDefinition":p.get("baseDefinition"),"key":matches[0]["key"],"expression":matches[0]["expression"],"severity":matches[0]["severity"]},sort_keys=True),flush=True)
    return matches[0]["expression"]
def public_cs(dest,spec):
    url,canonical,version,code=spec
    safe(url)
    op=urllib.request.build_opener(urllib.request.ProxyHandler({}),PublishedRedirect())
    with op.open(urllib.request.Request(url,headers={"Accept":"application/fhir+json,application/json"}),timeout=45) as r:
      safe(r.geturl())
      content=r.read(256*1024+1)
      if r.status!=200 or len(content)>256*1024:raise ValueError("public category definition response")
    p=json.loads(content)
    if (p.get("resourceType"),p.get("url"),p.get("version"),p.get("content"))!=("CodeSystem",canonical,version,"complete"):
      raise ValueError("exact published public category identity mismatch")
    concept=p.get("concept",[])
    if not isinstance(concept,list) or len(concept)>100 or sum(c.get("code")==code for c in concept)!=1:
      raise ValueError("category code absent/oversize")
    if p.get("supplements") or p.get("valueSet") and ("nlm.nih.gov" in p["valueSet"] or "snomed" in p["valueSet"].lower()):
      raise ValueError("unexpected category package relationship")
    dest.write_bytes(content)
    h=sha(dest)
    print("PUBLIC_CATEGORY_FILE "+json.dumps({"source":url,"canonical":canonical,"version":version,"sha256":h,"publisher":p.get("publisher"),"content":p["content"],"concept_count":len(concept),"fixture_code":code},sort_keys=True),flush=True)
    return dest,h
def main():
    with tempfile.TemporaryDirectory(prefix="gravity-public-rule-") as tmp:
      w=pathlib.Path(tmp);master=w/"verified-master";master.mkdir()
      home=w/"home";home.mkdir();cache=home/".fhir/packages";cache.parent.mkdir()
      classes=w/"classes";classes.mkdir();txcache=w/"txcache";txcache.mkdir()
      java_tmp=w/"java-tmp";java_tmp.mkdir();fixtures=w/"fixtures";fixtures.mkdir();results=w/"outcomes";results.mkdir()
      total=0
      for (name,v),pin in PINS.items():
        a=w/"package.tgz";download(f"https://packages2.fhir.org/packages/{name}/{v}",a,MAX_TOTAL-total)
        total+=a.stat().st_size
        if sha(a)!=pin:raise ValueError("pinned archive hash mismatch")
        deps,count,expanded=inspect(a,name,v)
        if any(tuple(dep) not in PINS for dep in deps):raise ValueError("unexpected base dependency")
        unpack_verified(a,master/f"{name}#{v}");a.unlink()
        print(f"PINNED_PUBLIC_BASE {name}#{v} sha256={pin}",flush=True)
      original=manifest(master);dirs={str(p.relative_to(master)) for p in master.rglob("*") if p.is_dir()}
      packages={p.name for p in master.iterdir()};shutil.copytree(master,cache)
      if manifest(cache)!=original:raise ValueError("cache copy mismatch")
      raw=w/"public-profile.json";expr=profile(raw);expression=w/"expression.txt";expression.write_text(expr)
      category_args=[]
      for idx,spec in enumerate(PUBLIC_CS):
        path,h=public_cs(w/f"public-category-{idx}.json",spec)
        category_args.extend([str(path),h])
      # Not a real person, no person attributes, no SDOH diagnosis or score.
      # The category semantics are classification of a deliberately synthetic
      # absent-result fixture only; no inferred social risk or label.
      present={"resourceType":"Observation","id":"DEMO-GRAVITY-QA",
        "status":"cancelled","code":{"text":"Synthetic assessment fixture; no actual clinical observation"},
        "dataAbsentReason":{"coding":[{"system":"http://terminology.hl7.org/CodeSystem/data-absent-reason","code":"not-performed"}]},
        "category":[{"coding":[{"system":"http://hl7.org/fhir/us/core/CodeSystem/us-core-category","code":"sdoh"}]},
                    {"coding":[{"system":"http://hl7.org/fhir/us/sdoh-clinicalcare/CodeSystem/SDOHCC-CodeSystemTemporaryCodes","code":"sdoh-category-unspecified"}]}]}
      absent=dict(present);absent["category"]=present["category"][1:]
      fixturemap={"ContainsSdohCategory":present,"MissingSdohCategory":absent}
      for name,obj in fixturemap.items():
        f=fixtures/(name+".json");f.write_text(json.dumps(obj,separators=(",",":"))+"\n")
        print(f"FIXTURE {name} sha256={sha(f)}",flush=True)
      jar=w/"validator_cli.jar";jar_fetch(jar)
      java=shutil.which("java");javac=shutil.which("javac")
      if not java or not javac:raise RuntimeError("missing Java toolchain")
      script=w/"isolated.sh";script.write_text("""#!/bin/bash
set -euo pipefail
host="$1"; shift
[[ "$(readlink /proc/self/ns/net)" != "$host" ]]
[[ "$(ip -o link show | awk -F'[: ]+' '{print $2}')" == lo ]]
[[ -z "$(ip -o route show)" && -z "$(ip -6 -o route show)" ]]
ulimit -f 65536
echo 'Verified isolated namespace: loopback only, no routes'
user="$1";shift;home="$1";shift
exec runuser -u "$user" -- env -i PATH=/usr/bin:/bin HOME="$home" LANG=C.UTF-8 "$@"
""")
      code,log=isolated_run(w,script,home,[javac,"-J-Djava.io.tmpdir="+str(java_tmp),"-cp",str(jar),"-d",str(classes),str(ROOT/"tools/OfflineGravityInvariant.java")],w/"compile.log",60)
      if code:raise RuntimeError("official engine compilation failed")
      code,log=isolated_run(w,script,home,[java,"-Xmx2g","-Duser.home="+str(home),"-Djava.io.tmpdir="+str(java_tmp),"-cp",str(classes)+":"+str(jar),"OfflineGravityInvariant",str(fixtures),str(results),str(txcache),str(expression),*category_args],w/"validate.log",180)
      verify_working(master,cache,original,dirs,packages)
      if code:raise RuntimeError("official base/FHIRPath engine failed; no result")
      if "ENGINE_FHIR_VERSION 4.0.1" not in log or "No Terminology Server" not in log:raise ValueError("exact offline base evidence missing")
      reports={}
      for name in fixturemap:
        outcome=results/(name+".outcome.json")
        issues=get_issues(outcome)
        report={"case":name,"fixture_sha256":sha(fixtures/(name+".json")),"outcome_sha256":sha(outcome),
          "invariant":(results/(name+".invariant.txt")).read_text(),
          "severities":{s:sum(i.get("severity")==s for i in issues) for s in ("fatal","error","warning","information","success")},
          "issues":[{"severity":i.get("severity"),"code":i.get("code"),"expression":i.get("expression",i.get("location",[])),
                     "diagnostics":i.get("diagnostics",i.get("details",{}).get("text"))} for i in issues]}
        print("GRAVITY_PUBLIC_RULE_CASE "+json.dumps(report,sort_keys=True),flush=True)
        reports[name]=report
      if any(r["severities"]["error"] or r["severities"]["fatal"] for r in reports.values()):
        raise RuntimeError("base did not accept both controls; see exact issues, no comparative pass")
      if reports["ContainsSdohCategory"]["invariant"]!="true" or reports["MissingSdohCategory"]["invariant"]!="false":
        raise RuntimeError("published FHIRPath invariant differential gate failed")
      print("GRAVITY_PUBLIC_STRUCTURAL_GATE both_base_accepted=true invariant_positive=true invariant_negative=false public_category_definitions=2 full_IG_validation=NOT_PERFORMED VSAC=NOT_DOWNLOADED",flush=True)
if __name__=="__main__":main()
