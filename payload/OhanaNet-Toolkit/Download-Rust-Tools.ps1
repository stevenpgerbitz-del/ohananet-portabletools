# OhanaNet Portable Toolkit 0.14 - Windows PowerShell 5.1
# Fetches release packages only. Never installs or executes them.
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$drive = Split-Path -Parent $PSScriptRoot
$root = Join-Path $drive 'Rust Tools'
$apps = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'Rust-tools.json') -Raw | ConvertFrom-Json
$headers = @{
    'User-Agent' = 'OhanaNet-Portable-Toolkit'
    'Accept' = 'application/vnd.github+json'
}

function Assert-PlainPath {
    param([string]$Path, [bool]$Directory)
    $item = Get-Item -LiteralPath $Path -Force
    if (($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -or
        ([bool]$item.PSIsContainer -ne $Directory)) {
        throw "Unexpected or linked path: $Path"
    }
}

function Ensure-PlainDirectory {
    param([string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) {
        New-Item -ItemType Directory -Path $Path | Out-Null
    }
    Assert-PlainPath $Path $true
}

function Assert-SafeName {
    param([string]$Name)
    if ($Name -notmatch '^[A-Za-z0-9][A-Za-z0-9._ -]{0,150}$' -or
        $Name.EndsWith('.') -or $Name.EndsWith(' ') -or
        $Name -match '^(?i:con|prn|aux|nul|com[1-9]|lpt[1-9])(?:\.|$)') {
        throw "Unsafe filename or version: $Name"
    }
}

Assert-PlainPath $drive $true
Assert-PlainPath $PSScriptRoot $true
if ($drive.TrimEnd('\') -eq $env:SystemDrive.TrimEnd('\')) {
    throw 'Do not download the portable toolkit into the Windows system drive root.'
}
Write-Host "OhanaNet Rust Tools - $($apps.Count) Windows x64 applications" -ForegroundColor Cyan
Write-Host "Destination: $root"
Write-Host 'Existing files and versions are preserved. Internet access is required.'
Write-Host 'Release packages may include installers; nothing will be installed or launched.'
if ((Read-Host 'Type DOWNLOAD to continue, or press Enter to cancel').Trim() -cne 'DOWNLOAD') {
    Write-Host 'Cancelled. No files were downloaded.'
    exit 0
}
Ensure-PlainDirectory $root
$results = @()

foreach ($app in $apps) {
    $page = "https://github.com/$($app.repo)/releases"
    $row = [ordered]@{
        App = $app.name; Version = ''; File = ''; SHA256 = ''
        Verification = ''; Status = ''; Source = $page; Error = ''
    }
    $temp = $null
    try {
        Write-Host "Checking $($app.name)..."
        Assert-SafeName $app.name
        if ($app.repo -notmatch '^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$') {
            throw 'Invalid repository in tool list.'
        }
        $release = Invoke-RestMethod -Uri "https://api.github.com/repos/$($app.repo)/releases/latest" -Headers $headers -TimeoutSec 60
        if ($release.draft -or $release.prerelease) { throw 'No stable release returned.' }
        $row.Version = [string]$release.tag_name
        Assert-SafeName $row.Version
        $asset = $null
        foreach ($pattern in $app.patterns) {
            $candidates = @($release.assets | Where-Object {
                $_.name -match $pattern -and $_.name -notmatch '(?i)arm64|aarch64|win32|i686|i386|x86(?![_-]64)'
            })
            if ($candidates.Count -gt 0) {
                $asset = $candidates[0]
                break
            }
        }
        if (-not $asset) { throw 'No matching Windows x64 package. See the official release page.' }
        Assert-SafeName $asset.name
        if ($asset.browser_download_url -notlike "https://github.com/$($app.repo)/releases/download/*") {
            throw 'Unexpected download URL.'
        }
        if ([long]$asset.size -le 0) { throw 'Invalid release asset size.' }
        $appDir = Join-Path $root $app.name
        Ensure-PlainDirectory $appDir
        $versionDir = Join-Path $appDir $row.Version
        Ensure-PlainDirectory $versionDir
        $file = Join-Path $versionDir $asset.name
        $row.File = "$($app.name)\$($row.Version)\$($asset.name)"
        $row.Source = $asset.browser_download_url
        $expectedHash = ''
        if ([string]$asset.digest -match '^sha256:([a-fA-F0-9]{64})$') {
            $expectedHash = $Matches[1].ToLowerInvariant()
        }
        if (Test-Path -LiteralPath $file) {
            Assert-PlainPath $file $false
            if ((Get-Item -LiteralPath $file).Length -ne [long]$asset.size) {
                throw 'Existing file has a different size; left untouched.'
            }
            $row.SHA256 = (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash.ToLowerInvariant()
            if ($expectedHash -and $row.SHA256 -ne $expectedHash) {
                throw 'Existing file does not match the published digest; left untouched.'
            }
            $row.Verification = if ($expectedHash) { 'Matched GitHub SHA256' } else { 'Size checked; no published SHA256' }
            $row.Status = 'Already present'
            Write-Host "  Already present: $($asset.name)"
        } else {
            $available = ([IO.DriveInfo]::new([IO.Path]::GetPathRoot($root))).AvailableFreeSpace
            if ($available -lt [long]$asset.size) { throw 'Insufficient free space.' }
            $temp = Join-Path $versionDir ('.download-' + [Guid]::NewGuid().ToString('N') + '.partial')
            Invoke-WebRequest -Uri $asset.browser_download_url -UseBasicParsing -OutFile $temp -TimeoutSec 600
            Assert-PlainPath $temp $false
            if ((Get-Item -LiteralPath $temp).Length -ne [long]$asset.size) {
                throw 'Downloaded size differs from release metadata.'
            }
            $row.SHA256 = (Get-FileHash -LiteralPath $temp -Algorithm SHA256).Hash.ToLowerInvariant()
            if ($expectedHash -and $row.SHA256 -ne $expectedHash) {
                throw 'SHA256 mismatch; download rejected.'
            }
            $row.Verification = if ($expectedHash) { 'Matched GitHub SHA256' } else { 'Size checked; no published SHA256' }
            # File.Move will fail rather than overwrite another file.
            [IO.File]::Move($temp, $file)
            $temp = $null
            $row.Status = 'Downloaded'
            Write-Host "  Downloaded: $($asset.name)"
        }
    } catch {
        $row.Status = 'Failed'
        $row.Error = $_.Exception.Message
        Write-Warning "$($app.name): $($row.Error) -- $page"
    } finally {
        if ($temp -and (Test-Path -LiteralPath $temp)) {
            try {
                Assert-PlainPath $temp $false
                Remove-Item -LiteralPath $temp -Force
            } catch {
                Write-Warning "Temporary file was left for inspection: $temp"
            }
        }
    }
    $results += [pscustomobject]$row
}

$report = Join-Path $root ('Download-Report-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '-' + [Guid]::NewGuid().ToString('N').Substring(0,8) + '.csv')
$results | Export-Csv -LiteralPath $report -NoTypeInformation -Encoding UTF8 -NoClobber
$downloaded = @($results | Where-Object Status -eq 'Downloaded').Count
$present = @($results | Where-Object Status -eq 'Already present').Count
$failed = @($results | Where-Object Status -eq 'Failed').Count
Write-Host ("{0} downloaded, {1} already present, {2} failed." -f $downloaded, $present, $failed)
Write-Host "Report: $report"
Write-Host 'Run START HERE.cmd again to refresh the catalog. No apps have been installed.'
if ($failed) { exit 1 }
