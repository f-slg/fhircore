"""Audit exact official model package versions; archive hashes are not assumed."""
import argparse
import csv
import hashlib
import json
import os
import pathlib
import re
import subprocess
import tarfile
import tempfile

PACKAGES = {
    "1.0.2": "hl7.fhir.r2.core",
    "3.0.2": "hl7.fhir.r3.core",
    "4.0.1": "hl7.fhir.r4.core",
    "4.3.0": "hl7.fhir.r4b.core",
    "5.0.0": "hl7.fhir.r5.core",
    "6.0.0-snapshot1": "hl7.fhir.r6.core",
}
MAX_ARCHIVE = 100 * 1024**2
MAX_FILE = 16 * 1024**2
MAX_SELECTED = 512 * 1024**2

def extract_selected(archive, output):
    """Never extract arbitrary paths, links, scripts, or examples."""
    selected = set()
    selected_size = 0
    seen_size = 0
    with tarfile.open(archive, mode="r|gz") as tar:
        for member in tar:
            seen_size += member.size
            if seen_size > 1024**3:
                raise ValueError("archive expansion limit")
            m = re.fullmatch(r"package/(package\.json|StructureDefinition-[A-Za-z0-9._-]+\.json)", member.name)
            if not m:
                continue
            name = m.group(1)
            if (not member.isfile() or member.size < 1 or member.size > MAX_FILE
                    or name.lower() in selected or len(selected) >= 5000):
                raise ValueError("invalid selected archive member")
            selected.add(name.lower())
            selected_size += member.size
            if selected_size > MAX_SELECTED:
                raise ValueError("selected expansion limit")
            source = tar.extractfile(member)
            if source is None:
                raise ValueError("selected file missing")
            with source:
                data = source.read(MAX_FILE + 1)
            if len(data) != member.size:
                raise ValueError("selected file length mismatch")
            with open(output / name, "xb") as out:
                out.write(data)
    if "package.json" not in selected or len(selected) < 2:
        raise ValueError("archive missing expected flat package layout")

def load_pins():
    pins = json.loads(os.environ.get("FHIR_ARCHIVE_PINS", "{}") or "{}")
    if not isinstance(pins, dict) or any(k not in PACKAGES or
         not isinstance(v,str) or not re.fullmatch(r"[a-f0-9]{64}",v)
         for k,v in pins.items()):
        raise ValueError("invalid archive hash pins")
    observed_file = pathlib.Path(__file__).resolve().parents[1] / "inst/extdata/model-observed-packages.csv"
    with observed_file.open(newline="") as source:
        observed = {row["version"]: row["archive_sha256"] for row in csv.DictReader(source)}
    return pins, observed

def download_exact(version, root, pins, observed, strict):
    pin = pins.get(version)
    if strict and not pin:
        raise ValueError("manual replay requires an independently approved archive SHA-256")
    pin_source = "independently_supplied" if pin else "observed_discovery"
    pin = pin or observed.get(version)
    package = PACKAGES[version]
    url = f"https://packages2.fhir.org/packages/{package}/{version}"
    root.mkdir()
    archive, output = root / "package.tgz", root / "package"
    output.mkdir()
    subprocess.run(["curl", "--fail", "--silent", "--show-error", "--location",
                    "--proto", "=https", "--proto-redir", "=https",
                    "--max-redirs", "4", "--max-time", "180",
                    "--retry", "2", "--retry-delay", "2", "--retry-all-errors",
                    "--retry-max-time", "180",
                    "--max-filesize", str(MAX_ARCHIVE),
                    "--header", "FHIR-Package-Download: tarball",
                    "--output", str(archive), url], check=True)
    if archive.stat().st_size > MAX_ARCHIVE:
        raise ValueError("archive size limit")
    with archive.open("rb") as source:
        sha = hashlib.file_digest(source, "sha256").hexdigest()
    print(f"{package}#{version} archive_sha256={sha} "
          f"pin={pin_source if pin == sha else 'mismatch_or_discovery'}", flush=True)
    if not pin or pin != sha:
        raise ValueError("archive hash mismatch or missing pin")
    extract_selected(archive, output)
    meta = json.loads((output / "package.json").read_bytes())
    if meta.get("name") != package or meta.get("version") != version:
        raise ValueError("registry returned another release")
    return output

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("version", choices=PACKAGES)
    parser.add_argument("--compare-version", choices=PACKAGES)
    parser.add_argument("--strict", action="store_true")
    args = parser.parse_args()
    pins, observed = load_pins()
    with tempfile.TemporaryDirectory(prefix="fhir-models-") as work:
        d = pathlib.Path(work)
        left = download_exact(args.version, d / "left", pins, observed, args.strict)
        if args.compare_version:
            right = download_exact(args.compare_version, d / "right", pins, observed, args.strict)
            subprocess.run(["Rscript", "tools/model_diff.R", str(left), args.version,
                            str(right), args.compare_version], check=True)
        else:
            subprocess.run(["Rscript", "tools/model_inventory.R", str(left),
                            args.version], check=True)

if __name__ == "__main__":
    main()
