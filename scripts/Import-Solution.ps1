<#
.SYNOPSIS
    Imports the managed solution into Test or Prod with environment-specific settings.

.EXAMPLE
    ./Import-Solution.ps1 -EnvironmentUrl https://contoso-test.crm.dynamics.com -SettingsFile solution/deployment-settings.test.json
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)] [string] $EnvironmentUrl,
    [Parameter(Mandatory)] [string] $SettingsFile,
    [string] $SolutionName = 'RequestIntakeApproval'
)

$ErrorActionPreference = 'Stop'

$root    = Split-Path $PSScriptRoot -Parent
$managed = Join-Path $root "out/${SolutionName}_managed.zip"

if (-not (Test-Path $managed))      { throw "Managed package not found at $managed. Run Export-Solution.ps1 first." }
if (-not (Test-Path $SettingsFile)) { throw "Settings file not found: $SettingsFile" }

pac auth create --environment $EnvironmentUrl
if ($LASTEXITCODE -ne 0) { throw 'pac auth failed' }

pac solution import --path $managed --settings-file $SettingsFile --activate-plugins --publish-changes
if ($LASTEXITCODE -ne 0) { throw 'Import failed' }

Write-Host 'Imported. Next: turn on both flows, share the app, and run one test request.'
