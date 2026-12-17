OHANANET PORTABLE TOOLKIT  |  v0.14
Windows pilot - 2026-12-17

INSTALL
1. Extract the ZIP to a temporary folder.
2. Copy these three items directly to the MAIN Ventoy data partition
   (the large partition where your ISO files already live):
     START HERE.cmd
     OhanaNet-Toolkit (folder)
     OhanaNet-Toolkit-README.txt
   Do not copy them to VTOYEFI. Do not format the USB drive.
   If these names already exist, review them before replacing anything.
3. For an upgrade from v0.1, replace only the toolkit files and folder.
   Keep your existing ISOs and programs.
4. Double-click START HERE.cmd. The console shows scan progress and opens
   the freshly generated catalog in your default browser.

USE
Add, remove or rename files as usual. Run START HERE.cmd again to rescan.
Use search, file-type filters, sort or Cards / Files to find your tools.
The default Folder browser shows a card for each actual top-level folder.
Click a folder to see its detected software and files, including files in
subfolders. Use Home to return to the folder dashboard. Search and file-type
filters work across the drive on the home page and within an opened folder.
Other group modes: Folder sections, Smart detection, Folder file lists and
File type. Newly created folders appear after files are added and rescanned.
Files in the drive root are shown on a separate Root files card.
Smart detection infers software identity from filenames and EXE product
metadata when available. Ventoy archives get a Ventoy card; versions
of detected programs are grouped when their inferred names match.
Folder cards use real top-level folder names and include nested files.
Empty folders are not listed. The actual file path is always displayed.
OS cards reuse the ISO01 recognition catalog, embedded Simple Icons brand
marks, architecture/lineage/purpose tags and version/build-date chips.
EXE icons are extracted locally where available. Archives and unknown
applications use a generic icon. No icon downloads or external calls.
Inferred software names and versions can be inaccurate; check filenames.
Unrecognized images remain under Other boot images.
Version 0.6 adds KolibriOS (MenuetOS lineage), openmediavault (Debian),
ReactOS (NT-compatible independent implementation), and Wild OS (Debian).
These four use generic marks; no official brand artwork is bundled.
The ISO filename may omit its version or architecture; unknown details
are not guessed. Project references for the recognition catalog:
  https://kolibrios.org/en/
  https://www.openmediavault.org/about.html
  https://reactos.org/architecture/
  https://sourceforge.net/projects/wild-os-official/
  https://help.wildos.io/getting-started/make-a-usb-stick/
No installer or archive content is executed, extracted, or uploaded.
Click View files on a card to see matching files. Copy path gives you a
Windows path to paste into File Explorer. Browse folder opens a browser
directory listing (if your browser permits local folder navigation).
The catalog is never an automatic installer or boot menu.

UPDATES (v0.14)
- Settings > Update toolkit shows the installed version and launcher.
- In File Explorer run OhanaNet-Toolkit\CHECK FOR UPDATES.cmd.
- The updater checks the GitHub repository for a newer release on demand,
  downloads a ZIP after confirmation, verifies its size and SHA-256, and
  opens its local folder. Extract and review it before running INSTALL.cmd.
- SHA-256 detects corruption, not malware or compromise of the publisher.
- No auto-execution, policy bypass, or background network access.
- New general and desktop links are maintained in Tool-downloads.json;
  Rust downloader package definitions remain in Rust-tools.json.

TOOL DOWNLOADS (v0.14)
- Open Settings to find tool collections.
- Desktop Customization links to Microsoft PowerToys, Rainmeter, Windhawk,
  the Mond skin download page, Monterey Rainmeter and Stardock Fences. Save these files to
  Programs. The catalog recognizes .rmskin packages; Mond and Monterey
  require Rainmeter. Review third-party skins and mods before running.
- General IT tools links to official publisher download pages for 7-Zip,
  Rufus, Sysinternals Suite, CrystalDiskInfo, CrystalDiskMark, BCUninstaller,
  IrfanView and Chris Titus Tech WinUtil. Fences is paid with a trial;
  IrfanView is free for non-commercial use. Review license terms.
  WinUtil can change system settings; its project link is provided for
  review rather than running a downloaded script.
  Also includes UNetbootin, Angry IP Scanner and WinDirStat Portable,
  plus FileZilla Client, PuTTY and qBittorrent. Use network scanners
  only on networks you are authorized to scan.
  Password utilities: KeePass, KeePassXC, Bitwarden and Password Safe.
  Keep actual vaults, key files, exports and recovery codes separate;
  the portable toolkit is a software catalog, not a password vault.
  Save desired packages to Programs on the drive, creating it if needed.
  The browser does not install or execute downloaded applications.
- Web Browsers provides current official download pages for Chrome,
  Firefox, Waterfox, Edge, Brave and Vivaldi. Versions are not pinned.
- Internet access is required only when visiting an external download site.
- No automatic system or toolkit updates are performed.

RUST TOOLS
- Click Settings, then Rust tools in the catalog for the list and official release pages.
- Run OhanaNet-Toolkit\DOWNLOAD RUST TOOLS.cmd in File Explorer to
  download the latest stable Windows x64 releases to Rust Tools.
- The downloader asks for confirmation and requires Internet access. It
  preserves existing versions and writes a dated download report.
- It verifies asset sizes and published SHA-256 hashes when available.
  Integrity checks do not prove that software is safe. Keep Defender on;
  try experimental shell replacements on a spare system or VM.
- The toolkit installer never replaces or deletes the Rust Tools folder.
- Rescan with START HERE.cmd after downloading. No app is automatically
  installed, extracted or executed. The inventory remains offline.

NOTES
- Scans the folder containing START HERE.cmd and its descendants.
  Installing it at the data partition root indexes the whole partition.
  It does not scan other drives, nor does it automatically run on insertion.
- Needs built-in Windows PowerShell 5.1 and a modern browser, with permission
  to read the files and write to the OhanaNet-Toolkit support folder.
- Skips its own support files, root recycle/system-volume directories and
  junctions/symlinks. Reports inaccessible items. Does not open image
  contents; OS names are inferred from filenames and folder names. EXE
  product/version resources are read locally when available.
- The only generated file is OhanaNet-Toolkit\catalog.html.
  Temporary files in that folder are removed after a refresh.
- Scan results may include private filenames. They stay on the drive;
  no Internet, server, telemetry, or external dependencies for the scan.
  Downloads and update checks are separate, explicitly launched tools.
- Ventoy files, partition layout and boot behavior are not changed.
- Windows may block downloaded scripts or managed devices may disallow
  PowerShell. Review the source. On your own PC, you can check Properties
  on the ZIP or Scan.ps1 for the Windows Unblock checkbox before running
  if you trust it. Do not bypass organizational security policy.
- If the browser does not open, open OhanaNet-Toolkit\catalog.html manually
  after a successful scan. If the scan fails, the previous catalog may
  remain; check the scan time. Do not assume stale listings are current.

REMOVAL
Delete only the three toolkit items listed in INSTALL. Existing ISO and
application files are not affected.
