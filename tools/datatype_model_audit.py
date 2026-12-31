"""Replay the six fixed official core archives, one at a time."""
import pathlib,subprocess,tempfile,shutil
from model_inventory import download_exact,load_pins
pins,observed=load_pins()
with tempfile.TemporaryDirectory(prefix="datatype-models-") as tmp:
 root=pathlib.Path(tmp)
 for version in ("1.0.2","3.0.2","4.0.1","4.3.0","5.0.0","6.0.0-snapshot1"):
    model=download_exact(version,root/version,pins,observed,False)
    (root/version/"package.tgz").unlink()
    subprocess.run(["Rscript","tools/datatype_model_audit.R",version,str(model)],check=True,timeout=120)
    shutil.rmtree(root/version)
