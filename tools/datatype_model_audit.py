import pathlib,subprocess,tempfile
from model_inventory import download_exact,load_pins
pins,observed=load_pins()
with tempfile.TemporaryDirectory(prefix="datatype-models-") as tmp:
 root=pathlib.Path(tmp)
 for version in ("4.0.1","5.0.0"):
    model=download_exact(version,root/version,pins,observed,False)
    (root/version/"package.tgz").unlink()
    subprocess.run(["Rscript","tools/datatype_model_audit.R",version,str(model)],check=True,timeout=120)
