"""One bounded runner; six pinned official packages; temporary CSV only."""
import pathlib
import subprocess
import tempfile
from model_inventory import PACKAGES, download_exact, load_pins

VERSIONS=("1.0.2","3.0.2","4.0.1","4.3.0","5.0.0","6.0.0-snapshot1")

def main():
    pins, observed=load_pins()
    # Replay previously observed exact archive hashes; no dynamic version.
    assert all(v in PACKAGES and v in observed for v in VERSIONS)
    with tempfile.TemporaryDirectory(prefix="all-fhir-models-") as work:
        root=pathlib.Path(work)
        args=[]
        for v in VERSIONS:
            sub=root/v
            package=download_exact(v,sub,pins,observed,False)
            # Only selected StructureDefinitions/package metadata retained
            # temporarily. No archives or generated CSV exposed as artifacts.
            (sub/"package.tgz").unlink()
            args.extend((v,str(package)))
        subprocess.run(["Rscript","tools/all_model_audit.R",str(root),*args],
                       check=True,timeout=840)

if __name__=="__main__":
    main()
