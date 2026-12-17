#!/usr/bin/env python3
"""Build the installer ZIP and GitHub update manifest from tracked source."""
from hashlib import sha256
import json
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED

ROOT = Path(__file__).resolve().parents[1]
SUPPORT = ROOT / "payload" / "OhanaNet-Toolkit"
VERSION = (SUPPORT / "Toolkit-version.txt").read_text().strip()
FILES = [
    "INSTALL.cmd",
    "Install.ps1",
    "READ ME FIRST.txt",
    "payload/START HERE.cmd",
    "payload/OhanaNet-Toolkit-README.txt",
    "payload/OhanaNet-Toolkit/Catalog.template.html",
    "payload/OhanaNet-Toolkit/Scan.ps1",
    "payload/OhanaNet-Toolkit/Toolkit-version.txt",
    "payload/OhanaNet-Toolkit/Tool-downloads.json",
    "payload/OhanaNet-Toolkit/Rust-tools.json",
    "payload/OhanaNet-Toolkit/Download-Rust-Tools.ps1",
    "payload/OhanaNet-Toolkit/DOWNLOAD RUST TOOLS.cmd",
    "payload/OhanaNet-Toolkit/Check-Toolkit-Update.ps1",
    "payload/OhanaNet-Toolkit/CHECK FOR UPDATES.cmd",
]
# Validate the link catalog before packaging.
links = json.loads((SUPPORT / "Tool-downloads.json").read_text(encoding="utf-8"))
assert set(links) == {"general", "desktop", "browsers"}
for collection in links.values():
    assert isinstance(collection, list)
    for link in collection:
        assert link["name"] and link["description"]
        assert link["url"].startswith("https://") and isinstance(link["aliases"], list)

assert all((ROOT / path).is_file() for path in FILES)
releases = ROOT / "releases"
releases.mkdir(exist_ok=True)
package = releases / f"OhanaNet-Portable-Toolkit-v{VERSION}-Installer.zip"
with ZipFile(package, "w", ZIP_DEFLATED) as archive:
    for path in FILES:
        archive.write(ROOT / path, path)
with ZipFile(package) as archive:
    assert archive.testzip() is None
    assert set(archive.namelist()) == set(FILES)

data = package.read_bytes()
manifest = {
    "schema": 1,
    "version": VERSION,
    "filename": package.name,
    "size_bytes": len(data),
    "sha256": sha256(data).hexdigest(),
}
(releases / "latest.json").write_text(json.dumps(manifest, indent=2) + "\n")
print(json.dumps(manifest, indent=2))
