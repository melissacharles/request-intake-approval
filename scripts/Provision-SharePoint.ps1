<#
.SYNOPSIS
    Creates the SharePoint lists for the Request Intake & Approval platform.

.DESCRIPTION
    Creates the Requests and Approval Routing lists, their columns and indexes.
    Safe to rerun: lists and columns that already exist are skipped.
    Indexes are created before any data is loaded, so the lists stay usable past 5,000 items.

.PARAMETER SiteUrl
    The SharePoint site to provision.

.PARAMETER ClientId
    Client ID of the Entra app registration PnP PowerShell signs in with.

.PARAMETER IncludeSampleRouting
    Adds sample routing rows for a dev or test environment. Leave off in prod.

.EXAMPLE
    ./Provision-SharePoint.ps1 -SiteUrl https://contoso.sharepoint.com/sites/requests-dev -ClientId 00000000-0000-0000-0000-000000000000 -IncludeSampleRouting
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)] [string] $SiteUrl,
    [Parameter(Mandatory)] [string] $ClientId,
    [switch] $IncludeSampleRouting
)

$ErrorActionPreference = 'Stop'

$RequestTypes = @('Software Access', 'Equipment', 'Facilities', 'Training', 'Other')
$Departments  = @('Finance', 'HR', 'IT', 'Operations', 'Member Services')
$Statuses     = @('Submitted', 'Pending Approval', 'Escalated', 'Approved', 'Rejected', 'Cancelled', 'Completed', 'Error')

Import-Module PnP.PowerShell
Connect-PnPOnline -Url $SiteUrl -ClientId $ClientId -Interactive

function Ensure-List {
    param([string] $Title, [string] $Url)
    $list = Get-PnPList -Identity $Title -ErrorAction SilentlyContinue
    if (-not $list) {
        Write-Host "Creating list $Title"
        New-PnPList -Title $Title -Url "Lists/$Url" -Template GenericList -EnableVersioning | Out-Null
        # New-PnPList doesn't return the list in PnP PowerShell 3.x, so read it back to get the ID.
        $list = Get-PnPList -Identity $Title
    }
    else {
        Write-Host "List $Title already exists"
    }
    return $list
}

function Ensure-Field {
    param(
        [string] $List,
        [string] $Name,
        [string] $Type,
        [string[]] $Choices,
        [switch] $Required,
        [switch] $Indexed
    )
    $existing = Get-PnPField -List $List -Identity $Name -ErrorAction SilentlyContinue
    if (-not $existing) {
        Write-Host "  Adding $Name ($Type)"
        $params = @{
            List         = $List
            DisplayName  = $Name
            InternalName = $Name
            Type         = $Type
            AddToDefaultView = $true
        }
        if ($Choices)  { $params.Choices = $Choices }
        if ($Required) { $params.Required = $true }
        Add-PnPField @params | Out-Null
    }
    if ($Indexed) {
        Set-PnPField -List $List -Identity $Name -Values @{ Indexed = $true } | Out-Null
        Write-Host "  Indexed $Name"
    }
}

# Requests
$requests = Ensure-List -Title 'Requests' -Url 'Requests'
Ensure-Field -List 'Requests' -Name 'RequestType'          -Type Choice   -Choices $RequestTypes -Required
Ensure-Field -List 'Requests' -Name 'Department'           -Type Choice   -Choices $Departments  -Required
Ensure-Field -List 'Requests' -Name 'Description'          -Type Note
Ensure-Field -List 'Requests' -Name 'Priority'             -Type Choice   -Choices @('Low', 'Normal', 'High')
Ensure-Field -List 'Requests' -Name 'RequesterEmail'       -Type Text     -Required -Indexed
Ensure-Field -List 'Requests' -Name 'RequesterName'        -Type Text
Ensure-Field -List 'Requests' -Name 'Status'               -Type Choice   -Choices $Statuses -Required -Indexed
Ensure-Field -List 'Requests' -Name 'CurrentStage'         -Type Number
Ensure-Field -List 'Requests' -Name 'TotalStages'          -Type Number
Ensure-Field -List 'Requests' -Name 'CurrentApproverEmail' -Type Text
Ensure-Field -List 'Requests' -Name 'SubmittedOn'          -Type DateTime -Indexed
Ensure-Field -List 'Requests' -Name 'DecisionOn'           -Type DateTime
Ensure-Field -List 'Requests' -Name 'DecisionComments'     -Type Note
Ensure-Field -List 'Requests' -Name 'ApprovalHistory'      -Type Note
Ensure-Field -List 'Requests' -Name 'FormResponseId'       -Type Text
Ensure-Field -List 'Requests' -Name 'FlowRunUrl'           -Type URL

# Approval Routing
$routing = Ensure-List -Title 'Approval Routing' -Url 'ApprovalRouting'
Ensure-Field -List 'Approval Routing' -Name 'RequestType'         -Type Choice  -Choices $RequestTypes -Required -Indexed
Ensure-Field -List 'Approval Routing' -Name 'Department'          -Type Choice  -Choices ($Departments + 'Any') -Required
Ensure-Field -List 'Approval Routing' -Name 'Stage'               -Type Number  -Required
Ensure-Field -List 'Approval Routing' -Name 'ApproverEmail'       -Type Text    -Required
Ensure-Field -List 'Approval Routing' -Name 'BackupApproverEmail' -Type Text
Ensure-Field -List 'Approval Routing' -Name 'EscalationHours'     -Type Number
Ensure-Field -List 'Approval Routing' -Name 'Active'              -Type Boolean

if ($IncludeSampleRouting) {
    $hasRows = Get-PnPListItem -List 'Approval Routing' -PageSize 1 | Select-Object -First 1
    if ($hasRows) {
        Write-Host 'Approval Routing already has rows, skipping sample data'
    }
    else {
        Write-Host 'Adding sample routing rows'
        $rows = @(
            @{ RequestType = 'Software Access'; Department = 'Any';     Stage = 1; ApproverEmail = 'manager@contoso.com';        BackupApproverEmail = 'deputy.manager@contoso.com'; EscalationHours = 24 },
            @{ RequestType = 'Software Access'; Department = 'Any';     Stage = 2; ApproverEmail = 'it.security@contoso.com';    BackupApproverEmail = 'it.lead@contoso.com';        EscalationHours = 48 },
            @{ RequestType = 'Equipment';       Department = 'Any';     Stage = 1; ApproverEmail = 'manager@contoso.com';        BackupApproverEmail = 'deputy.manager@contoso.com'; EscalationHours = 48 },
            @{ RequestType = 'Equipment';       Department = 'Finance'; Stage = 2; ApproverEmail = 'finance.director@contoso.com'; BackupApproverEmail = 'finance.lead@contoso.com'; EscalationHours = 48 },
            @{ RequestType = 'Facilities';      Department = 'Any';     Stage = 1; ApproverEmail = 'facilities@contoso.com';     BackupApproverEmail = 'operations.lead@contoso.com'; EscalationHours = 72 },
            @{ RequestType = 'Training';        Department = 'Any';     Stage = 1; ApproverEmail = 'manager@contoso.com';        BackupApproverEmail = 'hr.partner@contoso.com';     EscalationHours = 48 },
            @{ RequestType = 'Other';           Department = 'Any';     Stage = 1; ApproverEmail = 'manager@contoso.com';        BackupApproverEmail = 'deputy.manager@contoso.com'; EscalationHours = 48 }
        )
        foreach ($row in $rows) {
            $row.Title  = "$($row.RequestType) / $($row.Department) / Stage $($row.Stage)"
            $row.Active = $true
            Add-PnPListItem -List 'Approval Routing' -Values $row | Out-Null
        }
    }
}

Write-Host ''
Write-Host 'Done. List IDs for deployment settings:'
Write-Host "  Requests:         $($requests.Id)"
Write-Host "  Approval Routing: $($routing.Id)"
