import pathlib,subprocess,tempfile,json,re
from model_inventory import download_exact,load_pins
pins,observed=load_pins()
with tempfile.TemporaryDirectory(prefix="datatype-models-") as tmp:
 root=pathlib.Path(tmp)
 cases=[]
 for version in ("4.0.1","5.0.0"):
    model=download_exact(version,root/version,pins,observed,False)
    (root/version/"package.tgz").unlink()
    # Exact archive metadata diagnostic, no schema bodies in logs.
    for path in sorted(model.glob("StructureDefinition-*.json")):
      x=json.loads(path.read_bytes())
      if x.get("kind") not in ("complex-type","primitive-type") or x.get("derivation")!="specialization":
        continue
      t=x.get("type")
      invalid=(not isinstance(t,str) or not re.fullmatch(r"[A-Za-z][A-Za-z0-9]*",t) or
        x.get("id")!=t or x.get("url")!="http://hl7.org/fhir/StructureDefinition/"+str(t) or
        x.get("fhirVersion")!=version or not isinstance(x.get("publisher"),str) or
        not (x.get("publisher")=="HL7 FHIR Standard" or re.fullmatch(r"(HL7( International| Inc\\.?)?|Health Level Seven International)( [(/-].*)?",x.get("publisher",""))) or
        not isinstance(x.get("abstract"),bool) or x.get("snapshot",{}).get("element",[{}])[0].get("path")!=t)
      if invalid:
        print("METADATA VARIANT "+json.dumps({k:x.get(k) for k in ("id","type","url","fhirVersion","publisher","abstract","kind","derivation")}|{"file":path.name,"root":x.get("snapshot",{}).get("element",[{}])[0].get("path")}),flush=True)
    cases.append((version,model))
 for version,model in cases:
    subprocess.run(["Rscript","tools/datatype_model_audit.R",version,str(model)],check=True,timeout=120)
