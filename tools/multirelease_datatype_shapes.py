"""Observe legacy/modern exact model datatype shape; archive pins unchanged."""
import collections, json, pathlib, tempfile
from model_inventory import download_exact,load_pins
VERSIONS=("1.0.2","3.0.2","4.3.0","6.0.0-snapshot1")
pins,obs=load_pins()
wanted={"Identifier","HumanName","CodeableConcept","Reference","Element","Base","DataType","PrimitiveType","string","decimal","xhtml","Attachment","Age","Resource","SimpleQuantity","BackboneElement"}
with tempfile.TemporaryDirectory(prefix="datatype-release-shapes-") as tmp:
    for version in VERSIONS:
        root=pathlib.Path(tmp)/version
        package=download_exact(version,root,pins,obs,False)
        (root/"package.tgz").unlink()
        counts=collections.Counter()
        signature=collections.defaultdict(list)
        for p in sorted(package.glob("StructureDefinition-*.json")):
            x=json.loads(p.read_bytes())
            if x.get("kind")=="resource":continue
            k=(x.get("kind"),x.get("derivation"),bool(x.get("constrainedType")),bool(x.get("abstract")),str(x.get("publisher")))
            counts[k]+=1
            if not x.get("constrainedType") and x.get("derivation")!="constraint":
                signature[k].append(str(x.get("id")))
            if x.get("id") in wanted:
                fields={a:x.get(a) for a in ("id","type","kind","base","baseDefinition","constrainedType","derivation","abstract","fhirVersion","publisher","url")}
                els=x.get("snapshot",{}).get("element",[])
                fields["root"]=els[0].get("path") if els else None
                fields["value_type"]=[(e.get("path"),[(q.get("code"),q.get("profile"),q.get("targetProfile")) for q in e.get("type",[])]) for e in els if e.get("path","").endswith(".value")][:1]
                print("SAMPLE "+version+" "+json.dumps(fields,sort_keys=True),flush=True)
        print("GROUPS "+version+" "+json.dumps([{"shape":k,"count":n,"base_candidate_ids":signature.get(k,[])} for k,n in counts.items()]),flush=True)
