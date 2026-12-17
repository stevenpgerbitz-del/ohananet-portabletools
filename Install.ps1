# OhanaNet Portable Toolkit 0.13 - safe offline Windows installer
# Replace only the toolkit's three managed root items, with rollback.
$ErrorActionPreference = 'Stop'

$managed = @('OhanaNet-Toolkit', 'START HERE.cmd', 'OhanaNet-Toolkit-README.txt')
$required = @(
    'OhanaNet-Toolkit\Scan.ps1',
    'OhanaNet-Toolkit\Catalog.template.html',
    'OhanaNet-Toolkit\Toolkit-version.txt',
    'OhanaNet-Toolkit\Tool-downloads.json',
    'OhanaNet-Toolkit\CHECK FOR UPDATES.cmd',
    'OhanaNet-Toolkit\Check-Toolkit-Update.ps1',
    'OhanaNet-Toolkit\Rust-tools.json',
    'OhanaNet-Toolkit\Download-Rust-Tools.ps1',
    'OhanaNet-Toolkit\DOWNLOAD RUST TOOLS.cmd',
    'START HERE.cmd',
    'OhanaNet-Toolkit-README.txt'
)
$payload = Join-Path $PSScriptRoot 'payload'

function Assert-PlainItem {
    param([string]$Path, [bool]$Directory)
    $item = Get-Item -LiteralPath $Path -Force
    if ($item.Attributes -band [System.IO.FileAttributes]::ReparsePoint) {
        throw "Linked item is not safe to replace: $Path"
    }
    if ([bool]$item.PSIsContainer -ne $Directory) {
        throw "Unexpected file or folder: $Path"
    }
}

function Assert-ExistingToolkit {
    param([string]$Root)
    foreach ($name in $managed) {
        $path = Join-Path $Root $name
        if (-not (Test-Path -LiteralPath $path)) { continue }
        if ($name -eq 'OhanaNet-Toolkit') {
            Assert-PlainItem $path $true
            foreach ($child in (Get-ChildItem -LiteralPath $path -Force)) {
                Assert-PlainItem $child.FullName $false
                $known = $child.Name -in @('Scan.ps1', 'Catalog.template.html', 'catalog.html', 'Rust-tools.json', 'Download-Rust-Tools.ps1', 'DOWNLOAD RUST TOOLS.cmd', 'Toolkit-version.txt', 'Tool-downloads.json', 'CHECK FOR UPDATES.cmd', 'Check-Toolkit-Update.ps1')
                $temporary = $child.Name -match '^catalog-[0-9a-f]{32}\.tmp$'
                if (-not ($known -or $temporary)) {
                    throw "Unexpected file in toolkit folder: $($child.FullName). Move it somewhere safe before upgrading."
                }
            }
        } else {
            Assert-PlainItem $path $false
            $body = [System.IO.File]::ReadAllText($path)
            if ($body -notmatch 'OhanaNet Portable Toolkit') {
                throw "Existing file does not look like an OhanaNet toolkit file: $path"
            }
        }
    }
}

function Confirm-Hashes {
    param([string]$Source, [string]$Destination)
    foreach ($name in $required) {
        $from = Join-Path $Source $name
        $to = Join-Path $Destination $name
        Assert-PlainItem $to $false
        $hash1 = (Get-FileHash -LiteralPath $from -Algorithm SHA256).Hash
        $hash2 = (Get-FileHash -LiteralPath $to -Algorithm SHA256).Hash
        if ($hash1 -ne $hash2) { throw "Copy verification failed: $name" }
    }
}

function Get-EligibleDrives {
    foreach ($drive in [System.IO.DriveInfo]::GetDrives()) {
        try {
            if (-not $drive.IsReady) { continue }
            if ($drive.DriveType -notin @([System.IO.DriveType]::Removable, [System.IO.DriveType]::Fixed)) { continue }
            if ($drive.Name.TrimEnd('\') -eq $env:SystemDrive.TrimEnd('\')) { continue }
            if ($drive.VolumeLabel -eq 'VTOYEFI' -or $drive.TotalSize -lt 1GB) { continue }
            if (Test-Path -LiteralPath (Join-Path $drive.Name 'Windows\System32')) { continue }
            $drive
        } catch {
            # Ignore inaccessible or disconnected volumes.
        }
    }
}

function Show-Drive {
    param($Drive)
    Write-Host ('  {0}  {1}  ({2:N1} GiB, {3:N1} GiB free)' -f $Drive.Name, $Drive.VolumeLabel, ($Drive.TotalSize / 1GB), ($Drive.AvailableFreeSpace / 1GB))
}

try {
    Write-Host 'OhanaNet Portable Toolkit 0.13 Installer' -ForegroundColor Cyan
    Write-Host 'Only toolkit files will be replaced. Your ISOs, programs and Rust Tools folder are not touched.'
    Write-Host ''

    Assert-PlainItem $payload $true
    Assert-PlainItem (Join-Path $payload 'OhanaNet-Toolkit') $true
    foreach ($file in $required) {
        Assert-PlainItem (Join-Path $payload $file) $false
    }

    $drives = @(Get-EligibleDrives)
    if ($drives.Count -eq 0) { throw 'No eligible data drives were found. Plug in your Ventoy drive.' }
    $preferred = @($drives | Where-Object { $_.VolumeLabel -eq 'Ventoy' })
    if ($preferred.Count -eq 1) {
        $target = $preferred[0]
        Write-Host 'Detected Ventoy data drive:'
        Show-Drive $target
        $choice = (Read-Host 'Press Enter to select it, or type a different drive letter').Trim()
    } else {
        Write-Host 'Select the correct data drive from the list below:'
        foreach ($drive in $drives) { Show-Drive $drive }
        $choice = (Read-Host 'Enter the drive letter, for example D').Trim()
        $target = $null
    }

    if ($choice) {
        if ($choice -notmatch '^[A-Za-z]:?$') { throw 'Please enter a drive letter only.' }
        $letter = $choice.Substring(0, 1).ToUpperInvariant() + ':\'
        $matches = @($drives | Where-Object { $_.Name -eq $letter })
        if ($matches.Count -ne 1) { throw "Drive is not eligible: $letter" }
        $target = $matches[0]
    }
    if ($null -eq $target) { throw 'No drive was selected.' }
    $root = $target.Name
    if ([System.IO.Path]::GetPathRoot($PSScriptRoot) -eq $root) {
        throw 'Extract this installer to your Windows computer (for example Downloads), not the destination drive.'
    }

    Assert-ExistingToolkit $root
    $expected = 'INSTALL ' + $root.TrimEnd('\')
    Write-Host ''
    Show-Drive $target
    Write-Host 'The previous toolkit folder, launcher, and README will be replaced.'
    $confirm = (Read-Host "Type $expected to continue, or press Enter to cancel").Trim()
    if ($confirm -ne $expected) {
        Write-Host 'Cancelled. No files were changed.' -ForegroundColor Yellow
        exit 0
    }

    # Unique staging folder on the target allows safe same-volume renames.
    $stage = Join-Path $root ('OhanaNet-Install-' + [Guid]::NewGuid().ToString('N'))
    $fresh = Join-Path $stage 'new'
    $backup = Join-Path $stage 'previous'
    $movedOld = New-Object 'System.Collections.Generic.List[string]'
    $movedNew = New-Object 'System.Collections.Generic.List[string]'

    try {
        New-Item -ItemType Directory -Path $stage | Out-Null
        New-Item -ItemType Directory -Path $fresh | Out-Null
        New-Item -ItemType Directory -Path $backup | Out-Null
        New-Item -ItemType Directory -Path (Join-Path $fresh 'OhanaNet-Toolkit') | Out-Null

        Write-Host 'Staging and verifying new toolkit files...'
        foreach ($file in $required) {
            Copy-Item -LiteralPath (Join-Path $payload $file) -Destination (Join-Path $fresh $file)
        }
        Confirm-Hashes $payload $fresh

        # Recheck the existing installation just before making changes.
        Assert-ExistingToolkit $root
        foreach ($name in $managed) {
            $current = Join-Path $root $name
            if (Test-Path -LiteralPath $current) {
                Move-Item -LiteralPath $current -Destination (Join-Path $backup $name)
                $movedOld.Add($name)
            }
        }

        Write-Host 'Installing new files...'
        foreach ($name in $managed) {
            $destination = Join-Path $root $name
            if (Test-Path -LiteralPath $destination) { throw "Destination appeared during install: $destination" }
            Move-Item -LiteralPath (Join-Path $fresh $name) -Destination $destination
            $movedNew.Add($name)
        }
        Confirm-Hashes $payload $root
    } catch {
        $originalError = $_
        Write-Warning 'Installation failed. Attempting to restore the previous toolkit.'
        $rollbackErrors = New-Object 'System.Collections.Generic.List[string]'
        foreach ($name in $movedNew) {
            try {
                Move-Item -LiteralPath (Join-Path $root $name) -Destination (Join-Path $fresh $name)
            } catch {
                $rollbackErrors.Add($_.Exception.Message)
            }
        }
        foreach ($name in $movedOld) {
            try {
                $destination = Join-Path $root $name
                if (Test-Path -LiteralPath $destination) { throw "Cannot restore over existing item: $destination" }
                Move-Item -LiteralPath (Join-Path $backup $name) -Destination $destination
            } catch {
                $rollbackErrors.Add($_.Exception.Message)
            }
        }
        if ($rollbackErrors.Count -gt 0) {
            Write-Warning "Rollback incomplete. Keep this backup: $stage"
            foreach ($message in $rollbackErrors) { Write-Warning $message }
        } else {
            Write-Host 'Previous toolkit restored (if present).' -ForegroundColor Yellow
            Write-Warning "Temporary staging files, if present, were left at $stage for inspection."
        }
        throw $originalError
    }

    # The installation is verified. Only this uniquely created staging folder
    # (containing the known old toolkit files) is removed.
    try {
        Remove-Item -LiteralPath $stage -Recurse -Force
    } catch {
        Write-Warning "Installed successfully, but temporary backup cleanup failed: $stage"
    }

    Write-Host ''
    Write-Host "Installation successful: $root" -ForegroundColor Cyan
    Write-Host 'Ready! Double-click START HERE.cmd on the drive to refresh your catalog.'
    exit 0
} catch {
    Write-Host ('ERROR: ' + $_.Exception.Message) -ForegroundColor Yellow
    exit 1
}
