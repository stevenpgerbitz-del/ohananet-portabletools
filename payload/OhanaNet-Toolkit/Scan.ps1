# OhanaNet Portable Toolkit v0.12 - Windows PowerShell 5.1
# Reads file metadata only. Does not run or modify cataloged files.
[CmdletBinding()]
param([switch]$NoOpen)

$ErrorActionPreference = 'Stop'
$root = [System.IO.DirectoryInfo] (Split-Path -Parent $PSScriptRoot)
$prefix = $root.FullName.TrimEnd('\') + '\'
$driveRoot = [System.IO.Path]::GetPathRoot($root.FullName)
if ($root.FullName.TrimEnd('\') -eq $env:SystemDrive.TrimEnd('\')) {
    throw 'Do not place the toolkit in the Windows system drive root.'
}
if ($root.Attributes -band [System.IO.FileAttributes]::ReparsePoint) {
    throw 'The scan root must not be a symbolic link or junction.'
}
$skipRoot = @(
    'OhanaNet-Toolkit', 'START HERE.cmd', 'OhanaNet-Toolkit-README.txt',
    'System Volume Information', '$RECYCLE.BIN'
)
$files = New-Object 'System.Collections.Generic.List[object]'
$warnings = New-Object 'System.Collections.Generic.List[string]'
$pending = New-Object 'System.Collections.Generic.Stack[System.IO.DirectoryInfo]'
$pending.Push($root)
$skippedLinks = 0
$canReadIcons = $false
try {
    Add-Type -AssemblyName System.Drawing
    $canReadIcons = $true
} catch {
    # Icons are optional; the inventory must work without System.Drawing.
}

Write-Host "Scan location: $($root.FullName)"
while ($pending.Count -gt 0) {
    $directory = $pending.Pop()
    try {
        $children = $directory.GetFileSystemInfos()
    } catch {
        $warnings.Add($directory.FullName)
        continue
    }

    foreach ($item in $children) {
        try {
            if ($directory.FullName -eq $root.FullName -and $skipRoot -contains $item.Name) {
                continue
            }
            if ($item.Attributes -band [System.IO.FileAttributes]::ReparsePoint) {
                $skippedLinks++
                continue
            }
            if ($item -is [System.IO.DirectoryInfo]) {
                $pending.Push($item)
                continue
            }
            if ($item -isnot [System.IO.FileInfo]) {
                continue
            }

            $extension = $item.Extension.TrimStart('.').ToLowerInvariant()
            $productName = ''
            $productVersion = ''
            $iconPng = ''
            # Read PE version resources only; never load or run an executable.
            if ($extension -eq 'exe') {
                try {
                    $versionInfo = [System.Diagnostics.FileVersionInfo]::GetVersionInfo($item.FullName)
                    $productName = ([string]$versionInfo.ProductName).Trim()
                    $productVersion = ([string]$versionInfo.ProductVersion).Trim()
                } catch {
                    # Missing or unreadable version resources are normal.
                }
                if ($canReadIcons) {
                    $icon = $null
                    $bitmap = $null
                    $stream = $null
                    try {
                        # Extract the associated icon without running the EXE.
                        $icon = [System.Drawing.Icon]::ExtractAssociatedIcon($item.FullName)
                        if ($null -ne $icon) {
                            $bitmap = $icon.ToBitmap()
                            $stream = New-Object System.IO.MemoryStream
                            $bitmap.Save($stream, [System.Drawing.Imaging.ImageFormat]::Png)
                            if ($stream.Length -le 75000) {
                                $iconPng = [Convert]::ToBase64String($stream.ToArray())
                            }
                        }
                    } catch {
                        # Icon extraction failure must not affect indexing.
                    } finally {
                        if ($null -ne $stream) { $stream.Dispose() }
                        if ($null -ne $bitmap) { $bitmap.Dispose() }
                        if ($null -ne $icon) { $icon.Dispose() }
                    }
                }
            }
            $files.Add([ordered]@{
                name = $item.Name
                path = $item.FullName.Substring($prefix.Length)
                extension = $extension
                productName = $productName
                productVersion = $productVersion
                iconPng = $iconPng
                bytes = $item.Length
                modified = $item.LastWriteTime.ToString('yyyy-MM-dd HH:mm')
            })
        } catch {
            $warnings.Add($item.FullName)
        }
    }
}

$capacity = $null
$free = $null
$label = ''
try {
    $drive = New-Object System.IO.DriveInfo -ArgumentList $driveRoot
    $capacity = $drive.TotalSize
    $free = $drive.AvailableFreeSpace
    $label = $drive.VolumeLabel
} catch {
    Write-Host 'Drive capacity information unavailable.'
}

$data = [ordered]@{
    version = ([IO.File]::ReadAllText((Join-Path $PSScriptRoot 'Toolkit-version.txt'))).Trim()
    downloadTools = (Get-Content -LiteralPath (Join-Path $PSScriptRoot 'Tool-downloads.json') -Encoding UTF8 -Raw | ConvertFrom-Json)
    root = $prefix
    label = $label
    scanned = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')
    capacity = $capacity
    free = $free
    skippedLinks = $skippedLinks
    warnings = @($warnings.ToArray())
    files = @($files.ToArray())
}

# Base64-encode JSON before embedding it in HTML. Filenames can never
# introduce HTML or JavaScript markup through this data boundary.
$json = ConvertTo-Json -InputObject $data -Depth 8 -Compress
$encoded = [Convert]::ToBase64String([System.Text.Encoding]::UTF8.GetBytes($json))
$template = [System.IO.File]::ReadAllText((Join-Path $PSScriptRoot 'Catalog.template.html'))
$output = Join-Path $PSScriptRoot 'catalog.html'
$temp = Join-Path $PSScriptRoot ('catalog-' + [Guid]::NewGuid().ToString('N') + '.tmp')
try {
    [System.IO.File]::WriteAllText($temp, $template.Replace('__CATALOG_BASE64__', $encoded), (New-Object System.Text.UTF8Encoding($false)))
    Move-Item -LiteralPath $temp -Destination $output -Force
} finally {
    if (Test-Path -LiteralPath $temp) {
        Remove-Item -LiteralPath $temp -Force
    }
}

Write-Host "Indexed $($files.Count) files. Skipped $skippedLinks linked items."
if ($warnings.Count -gt 0) {
    Write-Warning "$($warnings.Count) items could not be read. See the catalog."
}
if (-not $NoOpen) {
    Start-Process -FilePath $output
}
