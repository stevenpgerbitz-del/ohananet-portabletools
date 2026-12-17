# OhanaNet Portable Toolkit - explicit update checker (Windows PowerShell 5.1)
# Downloads verified packages only; never runs downloaded scripts or installers.
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$repository = 'stevenpgerbitz-del/ohananet-portabletools'
$branch = 'main'
$headers = @{
    'User-Agent' = 'OhanaNet-Portable-Toolkit'
    'Accept' = 'application/vnd.github+json'
}

$temp = $null
try {
    $installedText = ([IO.File]::ReadAllText((Join-Path $PSScriptRoot 'Toolkit-version.txt'))).Trim()
    $installed = [version]$installedText
    Write-Host "Installed toolkit: v$installedText" -ForegroundColor Cyan
    Write-Host "Checking GitHub: $repository"

    # Pin the manifest and package to the same immutable commit.
    $revision = Invoke-RestMethod -Uri "https://api.github.com/repos/$repository/commits/$branch" -Headers $headers -TimeoutSec 45
    $commit = [string]$revision.sha
    if ($commit -notmatch '^[0-9a-f]{40}$') { throw 'Invalid source revision.' }
    $base = "https://raw.githubusercontent.com/$repository/$commit/releases"
    $manifestResponse = Invoke-WebRequest -Uri "$base/latest.json" -UseBasicParsing -TimeoutSec 45
    $manifest = $manifestResponse.Content | ConvertFrom-Json
    if ($manifest.schema -ne 1) { throw 'Unsupported update manifest.' }
    $latestText = [string]$manifest.version
    if ($latestText -notmatch '^\d{1,5}\.\d{1,5}(?:\.\d{1,5})?$') { throw 'Invalid published version.' }
    $latest = [version]$latestText
    if ($latest -le $installed) {
        Write-Host "You're up to date. Published version: v$latestText" -ForegroundColor Cyan
        exit 0
    }
    $filename = "OhanaNet-Portable-Toolkit-v$latestText-Installer.zip"
    if ([string]$manifest.filename -cne $filename) { throw 'Unexpected package name.' }
    $digest = [string]$manifest.sha256
    if ($digest -notmatch '^[0-9a-fA-F]{64}$') { throw 'Invalid package digest.' }
    $size = [long]$manifest.size_bytes
    if ($size -le 0 -or $size -gt 20MB) { throw 'Unexpected package size.' }

    Write-Host "New version available: v$latestText"
    Write-Host "Package: $filename ($size bytes)"
    Write-Host 'The ZIP is downloaded to a local update folder, not installed on your USB drive.'
    Write-Host 'Review the package and run INSTALL.cmd yourself.'
    if ((Read-Host 'Type DOWNLOAD to continue, or press Enter to cancel').Trim() -cne 'DOWNLOAD') {
        Write-Host 'Cancelled.'
        exit 0
    }

    $updates = Join-Path $env:LOCALAPPDATA 'OhanaNet-Toolkit-Updates'
    if (-not (Test-Path -LiteralPath $updates)) {
        New-Item -ItemType Directory -Path $updates | Out-Null
    }
    $folder = Get-Item -LiteralPath $updates -Force
    if (-not $folder.PSIsContainer -or ($folder.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        throw 'Update directory is not a plain folder.'
    }

    $destination = Join-Path $updates $filename
    if (Test-Path -LiteralPath $destination) {
        $existing = Get-Item -LiteralPath $destination -Force
        if ($existing.PSIsContainer -or ($existing.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
            throw 'Existing package is not a plain file.'
        }
        if ($existing.Length -ne $size -or (Get-FileHash -LiteralPath $destination -Algorithm SHA256).Hash -ne $digest) {
            throw "An existing package failed verification and was left untouched: $destination"
        }
        Write-Host 'Verified update ZIP already present.'
    } else {
        $temp = Join-Path $updates ('.update-' + [Guid]::NewGuid().ToString('N') + '.partial')
        Invoke-WebRequest -Uri "$base/$filename" -UseBasicParsing -OutFile $temp -TimeoutSec 120
        if ((Get-Item -LiteralPath $temp).Length -ne $size) { throw 'Downloaded file size mismatch.' }
        if ((Get-FileHash -LiteralPath $temp -Algorithm SHA256).Hash -ne $digest) { throw 'SHA-256 mismatch.' }
        [IO.File]::Move($temp, $destination)
        $temp = $null
    }
    Write-Host "Verified ZIP: $destination" -ForegroundColor Cyan
    Write-Host 'Hash verification confirms integrity, not software safety or publisher authenticity.'
    Write-Host 'Extract the ZIP locally, review the scripts, and run INSTALL.cmd if approved.'
    Write-Host 'No toolkit files or security settings have been changed.'
    Start-Process -FilePath explorer.exe -ArgumentList ('/select,"' + $destination + '"')
} catch {
    Write-Host ('Update unavailable: ' + $_.Exception.Message) -ForegroundColor Yellow
    exit 1
} finally {
    if ($temp -and (Test-Path -LiteralPath $temp)) {
        Remove-Item -LiteralPath $temp -Force -ErrorAction SilentlyContinue
    }
}
