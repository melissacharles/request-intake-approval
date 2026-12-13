<#
.SYNOPSIS
    Exports the solution from Dev and unpacks it for source control.

.DESCRIPTION
    Exports the unmanaged and managed packages, unpacks the unmanaged one into solution/src,
    copies the canvas app's .pa.yaml files into solution/canvas-src, and leaves both zips in out/.
    Commit solution/src and solution/canvas-src after running this.

.EXAMPLE
    ./Export-Solution.ps1 -EnvironmentUrl https://contoso-dev.crm.dynamics.com
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)] [string] $EnvironmentUrl,
    [string] $SolutionName = 'RequestIntakeApproval',
    # Optional, for example 1.2.0.0. Leave off to keep the current version.
    [string] $Version
)

$ErrorActionPreference = 'Stop'

$root   = Split-Path $PSScriptRoot -Parent
$outDir = Join-Path $root 'out'
$srcDir = Join-Path $root 'solution/src'
$canvasSrc = Join-Path $root 'solution/canvas-src'
New-Item -ItemType Directory -Force -Path $outDir | Out-Null

pac auth create --environment $EnvironmentUrl
if ($LASTEXITCODE -ne 0) { throw 'pac auth failed' }

if ($Version) {
    # Set the version in Dev before exporting, so each package maps to a release tag.
    pac solution online-version --solution-name $SolutionName --solution-version $Version
    if ($LASTEXITCODE -ne 0) { throw 'Version update failed' }
}

$unmanaged = Join-Path $outDir "$SolutionName.zip"
$managed   = Join-Path $outDir "${SolutionName}_managed.zip"

pac solution export --name $SolutionName --path $unmanaged --overwrite
if ($LASTEXITCODE -ne 0) { throw 'Unmanaged export failed' }

pac solution export --name $SolutionName --path $managed --managed --overwrite
if ($LASTEXITCODE -ne 0) { throw 'Managed export failed' }

if (Test-Path $srcDir) { Remove-Item $srcDir -Recurse -Force }
pac solution unpack --zipfile $unmanaged --folder $srcDir --packagetype Unmanaged
if ($LASTEXITCODE -ne 0) { throw 'Unpack failed' }

# pac no longer unpacks canvas apps, so the app stays as an .msapp in solution/src.
# The .msapp has a readable .pa.yaml file per screen. Copy those out so app changes show up in git.
# This copy is for review only. The .msapp is what gets packed and imported.
if (Test-Path $canvasSrc) { Remove-Item $canvasSrc -Recurse -Force }
Add-Type -AssemblyName System.IO.Compression.FileSystem
Get-ChildItem (Join-Path $srcDir 'CanvasApps') -Filter '*.msapp' | ForEach-Object {
    $appDir = Join-Path $canvasSrc ($_.Name -replace '_DocumentUri\.msapp$', '')
    New-Item -ItemType Directory -Force -Path $appDir | Out-Null
    $zip = [System.IO.Compression.ZipFile]::OpenRead($_.FullName)
    try {
        $zip.Entries |
            Where-Object { $_.FullName -match '^Src[\\/][^\\/]+\.pa\.yaml$' -and $_.Name -ne '_EditorState.pa.yaml' } |
            ForEach-Object { [System.IO.Compression.ZipFileExtensions]::ExtractToFile($_, (Join-Path $appDir $_.Name), $true) }
    }
    finally { $zip.Dispose() }
}

Write-Host "Exported to $outDir, unpacked to $srcDir, app screens copied to $canvasSrc"
