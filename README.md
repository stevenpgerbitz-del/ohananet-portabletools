# OhanaNet Portable Toolkit

A portable Windows catalog for a Ventoy data drive. It indexes boot images and
application packages without executing them, using Windows PowerShell 5.1 and a
local HTML interface.

## Download and install

Open the [published packages](releases/) folder and download the latest installer ZIP
referenced by [latest.json](releases/latest.json). Extract it on your Windows PC,
review the scripts, and run `INSTALL.cmd`. Select the correct Ventoy data drive
and confirm. Run `START HERE.cmd` on the drive to build the catalog.

The installer replaces only three managed toolkit items. It does not format
disks, install Ventoy, or delete ISO, Programs, or Rust Tools folders.

## Download tools and keep the toolkit current

Open Settings in the catalog for General IT Tools, Web Browsers, Desktop Customization,
and Rust Tools. The latter also offers a download-only script. The catalog is offline;
opening external links or explicitly running a downloader requires Internet.

For updates, open **Settings > Update toolkit** and run the named
`CHECK FOR UPDATES.cmd` launcher in File Explorer. The checker compares versions
using GitHub, confirms downloads, checks size and SHA-256, and saves a local ZIP.
Extract it and run the reviewed installer to apply the update. It does not
execute downloaded code or alter Windows security policy.

## Maintainer workflow

All source lives in this repository. Keep existing features and avoid touching
users' ISO or application files.

- General, browser and desktop download links: `payload/OhanaNet-Toolkit/Tool-downloads.json`.
- Rust package selectors: `payload/OhanaNet-Toolkit/Rust-tools.json`.
- UI / detection: `payload/OhanaNet-Toolkit/Catalog.template.html`.
- Scanner / version: `payload/OhanaNet-Toolkit/Scan.ps1`, `Toolkit-version.txt`.
- Updater: `payload/OhanaNet-Toolkit/Check-Toolkit-Update.ps1`.

To release changes, bump the toolkit version in `Toolkit-version.txt` and
appropriate installer/docs, update CHANGELOG.md, test the change, and run:

```sh
python3 tools/build_release.py
```

Commit the source changes, installer ZIP, and `releases/latest.json` together
to main. Updates read the manifest and package at the same commit. Old packages
can remain in releases/ for rollback. This is a repository-hosted release channel;
a GitHub Releases workflow and optional local mirror can be added later.

SHA-256 verifies file integrity, not the safety of software. Review scripts and
third-party packages and follow organizational security controls. The initial
Windows updater and installation require testing on a real device.
