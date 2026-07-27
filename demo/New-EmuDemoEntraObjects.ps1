<#
.SYNOPSIS
    Creates demo Microsoft Entra security groups, a stand-in EMU application with
    GitHub app roles, and the group-to-app-role assignments used by the
    GitHub Enterprise Managed Users (EMU) + Entra guide.

.DESCRIPTION
    This is a DEMO script. It creates disposable objects prefixed with "DEMO-" so
    they are obvious in a shared tenant and can be removed cleanly with -Remove.

    In the real EMU design the enterprise roles are APP ROLES on the
    "GitHub Enterprise Managed User (OIDC)" application, which Entra installs only
    when you consent during the GitHub OIDC setup flow. That application cannot be
    created by hand, so this script registers a stand-in application carrying the
    same three roles. The Guest Collaborator role uses GitHub's real documented
    role ID so the demo mirrors production.

    Nothing here writes to GitHub. This only populates Entra for demonstration.

.PARAMETER Prefix
    Name prefix for all created objects. Default "DEMO-GH".

.PARAMETER AppDisplayName
    Display name of the stand-in application. Default "DEMO-GitHub-EMU-OIDC".

.PARAMETER Remove
    Delete every object this script would create, instead of creating them.

.EXAMPLE
    .\New-EmuDemoEntraObjects.ps1 -WhatIf
    Shows exactly what would be created. Makes no changes.

.EXAMPLE
    .\New-EmuDemoEntraObjects.ps1
    Creates the demo groups, application, and assignments.

.EXAMPLE
    .\New-EmuDemoEntraObjects.ps1 -Remove
    Removes everything the script created.

.NOTES
    Requires: Azure CLI (az), signed in with `az login --allow-no-subscriptions`.
    Permissions: default-user rights are enough when the tenant authorization
    policy allows allowedToCreateSecurityGroups and allowedToCreateApps. The
    creator becomes the owner of each object.
    Licensing: assigning a GROUP to an app role requires Microsoft Entra ID P1 or
    P2. Without it, group assignment fails and the script reports it as a warning
    rather than stopping.
    Re-runnable: every action checks for an existing object first.
#>

#Requires -Version 7.0

[CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'High')]
param(
    [ValidatePattern('^[A-Za-z0-9-]+$')]
    [string]$Prefix = 'DEMO-GH',

    [ValidatePattern('^[A-Za-z0-9-]+$')]
    [string]$AppDisplayName = 'DEMO-GitHub-EMU-OIDC',

    [switch]$Remove
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$GraphBase = 'https://graph.microsoft.com/v1.0'

# Ownership marker. Every object this script creates carries it, and -Remove
# refuses to delete anything without it. In a shared tenant, display names are
# NOT unique, so name-only matching could otherwise adopt or delete somebody
# else's objects.
$ScriptMarker = '[EmuDemoEntraObjects:v1]'

# GitHub's real, documented Guest Collaborator app role ID. Do not change it:
# GitHub rejects the manifest update if a different ID is used.
$GuestCollaboratorRoleId = '1ebc4a02-e56c-43a6-92a5-02ee09b90824'

# Stable demo GUIDs so re-runs are idempotent.
$EnterpriseOwnerRoleId = '7f4e6a1c-9b2d-4c3a-8e5f-1a2b3c4d5e6f'
$UserRoleId            = '2c8d5b3e-4f6a-4d7b-9c1e-3a5b7d9f1c2e'

#region Helpers -----------------------------------------------------------------

function Invoke-Graph {
    <#
        Wraps `az rest`. Request bodies are written to a temp file and passed with
        `@file` because the Windows az.cmd wrapper mangles inline JSON, parentheses,
        and ampersands.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][ValidateSet('GET', 'POST', 'PATCH', 'DELETE')][string]$Method,
        [Parameter(Mandatory)][string]$Url,
        [hashtable]$Body,
        [switch]$AllowNotFound
    )

    # --only-show-errors suppresses CLI warnings (for example the CDN extension
    # notice) which would otherwise be merged into stdout by 2>&1 and corrupt
    # otherwise-valid JSON.
    $azArgs = @('rest', '--method', $Method, '--url', $Url, '--output', 'json', '--only-show-errors')
    $tempFile = $null

    if ($Body) {
        $tempFile = [System.IO.Path]::GetTempFileName()
        # -Depth 10 keeps nested appRoles arrays intact.
        $Body | ConvertTo-Json -Depth 10 | Set-Content -Path $tempFile -Encoding utf8
        $azArgs += @('--headers', 'Content-Type=application/json', '--body', "@$tempFile")
    }

    try {
        $raw = & az @azArgs 2>&1
        $exit = $LASTEXITCODE
    }
    finally {
        if ($tempFile -and (Test-Path $tempFile)) { Remove-Item $tempFile -Force }
    }

    # 2>&1 merges stderr into the pipeline, but stderr lines arrive as ErrorRecord
    # objects, so they can be separated back out. Without this, a single az warning
    # would corrupt the JSON and every lookup would look like "not found",
    # producing duplicate objects on each run.
    $out = ($raw | Where-Object { $_ -isnot [System.Management.Automation.ErrorRecord] } |
        ForEach-Object { $_.ToString() }) -join "`n"
    $err = ($raw | Where-Object { $_ -is [System.Management.Automation.ErrorRecord] } |
        ForEach-Object { $_.ToString() }) -join "`n"

    if ($exit -ne 0) {
        # Match only explicit not-found codes. A bare "404" would also match a GUID
        # fragment inside an unrelated error and mask a real failure.
        if ($AllowNotFound -and "$err$out" -match '(?i)Request_ResourceNotFound|ResourceNotFound') {
            return $null
        }
        throw "Graph $Method $Url failed (exit $exit): $err$out"
    }

    $text = $out.Trim()

    if ([string]::IsNullOrWhiteSpace($text)) { return $null }

    # Never swallow a parse failure: treating corrupt output as "not found"
    # would make the caller create duplicate objects.
    try {
        return $text | ConvertFrom-Json -ErrorAction Stop
    }
    catch {
        throw "Graph $Method $Url returned output that is not valid JSON: $text"
    }
}

function ConvertTo-EncodedFilter {
    # Percent-encodes an OData filter so parentheses, commas, and quotes never
    # reach cmd.exe, which would otherwise break the az.cmd wrapper.
    param([Parameter(Mandatory)][string]$Filter)
    return [System.Uri]::EscapeDataString($Filter)
}

function Get-GroupByName {
    param([Parameter(Mandatory)][string]$DisplayName)
    $filter = ConvertTo-EncodedFilter "displayName eq '$DisplayName'"
    $result = Invoke-Graph -Method GET -Url "$GraphBase/groups?`$filter=$filter"
    $found = @()
    if ($result -and $result.PSObject.Properties.Name -contains 'value') { $found = @($result.value) }
    if ($found.Count -eq 0) { return $null }
    if ($found.Count -gt 1) {
        throw "Multiple groups are named '$DisplayName'. Refusing to guess which one is the demo group. Resolve the duplicate, or re-run with a different -Prefix."
    }
    return $found[0]
}

function Get-ApplicationByName {
    param([Parameter(Mandatory)][string]$DisplayName)
    $filter = ConvertTo-EncodedFilter "displayName eq '$DisplayName'"
    $result = Invoke-Graph -Method GET -Url "$GraphBase/applications?`$filter=$filter"
    $found = @()
    if ($result -and $result.PSObject.Properties.Name -contains 'value') { $found = @($result.value) }
    if ($found.Count -eq 0) { return $null }
    if ($found.Count -gt 1) {
        throw "Multiple applications are named '$DisplayName'. Refusing to guess which one is the demo app. Resolve the duplicate, or re-run with a different -AppDisplayName."
    }
    return $found[0]
}

function Test-ScriptOwned {
    # Guards -Remove against deleting an object this script did not create.
    param([Parameter(Mandatory)][AllowNull()]$Object)
    if (-not $Object) { return $false }
    foreach ($field in @('description', 'notes')) {
        if ($Object.PSObject.Properties.Name -contains $field) {
            $value = $Object.$field
            if ($value -and $value.Contains($ScriptMarker)) { return $true }
        }
    }
    return $false
}

function Get-ServicePrincipalByAppId {
    param([Parameter(Mandatory)][string]$AppId)
    $filter = ConvertTo-EncodedFilter "appId eq '$AppId'"
    $result = Invoke-Graph -Method GET -Url "$GraphBase/servicePrincipals?`$filter=$filter"
    $found = @()
    if ($result -and $result.PSObject.Properties.Name -contains 'value') { $found = @($result.value) }
    if ($found.Count -eq 0) { return $null }
    return $found[0]
}

function New-MailNickname {
    # Mail nicknames cannot contain spaces or most punctuation.
    param([Parameter(Mandatory)][string]$DisplayName)
    $nickname = ($DisplayName -replace '[^A-Za-z0-9]', '')
    if ($nickname.Length -gt 60) { $nickname = $nickname.Substring(0, 60) }
    return $nickname
}

#endregion Helpers --------------------------------------------------------------

#region Desired state -----------------------------------------------------------

# Role groups map to a single enterprise role each.
# Team groups are deliberately assigned the "User" role so they stay
# role-homogeneous. A team group carrying a different role could hand a
# contractor the User role, or an employee the Guest Collaborator role, and
# AppRoleAssignmentComplex would then emit a conflicting `roles` value.
$GroupPlan = @(
    @{ Name = "$Prefix-EMU-Enterprise-Owners";              Role = 'Enterprise Owner';  Description = 'Demo: GitHub EMU enterprise owners (Tier 0, direct membership only).' }
    @{ Name = "$Prefix-EMU-Users-Pilot";                    Role = 'User';              Description = 'Demo: GitHub EMU pilot cohort.' }
    @{ Name = "$Prefix-EMU-Users-Production";               Role = 'User';              Description = 'Demo: GitHub EMU production members.' }
    @{ Name = "$Prefix-EMU-Guest-Collaborators";            Role = 'Guest Collaborator'; Description = 'Demo: sponsored contractors and vendors.' }
    @{ Name = "$Prefix-TEAM-DataPlatform-Engineers-Write";  Role = 'User';              Description = 'Demo: team group connected to a GitHub team (write).' }
    @{ Name = "$Prefix-TEAM-MineSystems-Integration-Write"; Role = 'User';              Description = 'Demo: team group connected to a GitHub team (write).' }
    @{ Name = "$Prefix-TEAM-Security-AppSec-Maintain";      Role = 'User';              Description = 'Demo: team group connected to a GitHub team (maintain).' }
    @{ Name = "$Prefix-TEAM-Platform-EnterpriseAdmins";     Role = 'User';              Description = 'Demo: team group connected to a GitHub team (admin).' }
)

# Mirrors the three roles exposed by the real GitHub EMU OIDC application.
# `value` is null to match GitHub's documented manifest block; the SCIM `roles`
# attribute is populated from the role displayName via AppRoleAssignmentComplex.
# NOTE: GitHub's documented block includes "origin": "Application" because it is
# written for the Azure portal manifest editor. `origin` is READ-ONLY in Microsoft
# Graph and must not appear in a POST or PATCH body, so it is omitted here.
$AppRoles = @(
    @{
        allowedMemberTypes = @('User')
        description        = 'Enterprise Owner'
        displayName        = 'Enterprise Owner'
        id                 = $EnterpriseOwnerRoleId
        isEnabled          = $true
        value              = $null
    },
    @{
        allowedMemberTypes = @('User')
        description        = 'User'
        displayName        = 'User'
        id                 = $UserRoleId
        isEnabled          = $true
        value              = $null
    },
    @{
        allowedMemberTypes = @('User')
        description        = 'Guest Collaborator'
        displayName        = 'Guest Collaborator'
        id                 = $GuestCollaboratorRoleId
        isEnabled          = $true
        value              = $null
    }
)

#endregion Desired state --------------------------------------------------------

#region Preflight ---------------------------------------------------------------

Write-Host ''
Write-Host '=== GitHub EMU demo objects in Microsoft Entra ID ===' -ForegroundColor Cyan

if (-not (Get-Command az -ErrorAction SilentlyContinue)) {
    throw 'Azure CLI (az) was not found on PATH. Install it, then run: az login --allow-no-subscriptions'
}

$account = & az account show --output json 2>$null | ConvertFrom-Json
if (-not $account) {
    throw 'Not signed in. Run: az login --allow-no-subscriptions'
}

$org = Invoke-Graph -Method GET -Url "$GraphBase/organization"
$tenantName = if ($org -and $org.value.Count -gt 0) { $org.value[0].displayName } else { '(unknown)' }

Write-Host ("Tenant   : {0} ({1})" -f $tenantName, $account.tenantId)
Write-Host ("Signed in: {0}" -f $account.user.name)
Write-Host ("Mode     : {0}" -f $(if ($Remove) { 'REMOVE' } else { 'CREATE' }))
Write-Host ("Prefix   : {0}" -f $Prefix)
Write-Host ''

#endregion Preflight ------------------------------------------------------------

#region Remove ------------------------------------------------------------------

if ($Remove) {
    $existingApp = Get-ApplicationByName -DisplayName $AppDisplayName
    if (-not $existingApp) {
        Write-Host "  application $AppDisplayName not present" -ForegroundColor DarkGray
    }
    elseif (-not (Test-ScriptOwned -Object $existingApp)) {
        Write-Warning "Skipping application '$AppDisplayName': it does not carry the $ScriptMarker marker, so this script did not create it."
    }
    elseif ($PSCmdlet.ShouldProcess($AppDisplayName, 'Delete application (and its service principal)')) {
        # Deleting the application cascades to its service principal,
        # which removes the app role assignments with it.
        Invoke-Graph -Method DELETE -Url "$GraphBase/applications/$($existingApp.id)" -AllowNotFound | Out-Null
        Write-Host "  removed application $AppDisplayName" -ForegroundColor Yellow
    }

    foreach ($g in $GroupPlan) {
        $existing = Get-GroupByName -DisplayName $g.Name
        if (-not $existing) {
            Write-Host ("  group {0} not present" -f $g.Name) -ForegroundColor DarkGray
            continue
        }
        if (-not (Test-ScriptOwned -Object $existing)) {
            Write-Warning ("Skipping group '{0}': it does not carry the {1} marker, so this script did not create it." -f $g.Name, $ScriptMarker)
            continue
        }
        if ($PSCmdlet.ShouldProcess($g.Name, 'Delete security group')) {
            Invoke-Graph -Method DELETE -Url "$GraphBase/groups/$($existing.id)" -AllowNotFound | Out-Null
            Write-Host ("  removed group {0}" -f $g.Name) -ForegroundColor Yellow
        }
    }

    Write-Host ''
    Write-Host 'Removal complete. Deleted groups and applications sit in the Entra recycle bin for 30 days.' -ForegroundColor Cyan
    return
}

#endregion Remove ---------------------------------------------------------------

#region Create groups -----------------------------------------------------------

Write-Host '--- Security groups ---' -ForegroundColor Cyan
$groupResults = @()

foreach ($g in $GroupPlan) {
    $existing = Get-GroupByName -DisplayName $g.Name

    if ($existing) {
        Write-Host ("  exists  {0}" -f $g.Name) -ForegroundColor DarkGray
        $groupResults += [pscustomobject]@{ Name = $g.Name; Id = $existing.id; Role = $g.Role; Created = $false }
        continue
    }

    if (-not $PSCmdlet.ShouldProcess($g.Name, 'Create security group')) {
        $groupResults += [pscustomobject]@{ Name = $g.Name; Id = $null; Role = $g.Role; Created = $false }
        continue
    }

    $body = @{
        displayName     = $g.Name
        description     = "$($g.Description) $ScriptMarker"
        mailNickname    = New-MailNickname -DisplayName $g.Name
        mailEnabled     = $false
        securityEnabled = $true
    }

    $created = Invoke-Graph -Method POST -Url "$GraphBase/groups" -Body $body
    Write-Host ("  created {0}" -f $g.Name) -ForegroundColor Green
    $groupResults += [pscustomobject]@{ Name = $g.Name; Id = $created.id; Role = $g.Role; Created = $true }
}

#endregion Create groups --------------------------------------------------------

#region Create application ------------------------------------------------------

Write-Host ''
Write-Host '--- Stand-in EMU application ---' -ForegroundColor Cyan

$app = Get-ApplicationByName -DisplayName $AppDisplayName

if ($app) {
    Write-Host ("  exists  {0}" -f $AppDisplayName) -ForegroundColor DarkGray

    # An app left behind by an earlier or edited run may be missing the three
    # roles. Without this, every assignment below fails with an unhelpful
    # "appRoleId does not exist".
    $haveRoleIds = @()
    if ($app.PSObject.Properties.Name -contains 'appRoles' -and $app.appRoles) {
        $haveRoleIds = @($app.appRoles | ForEach-Object { $_.id })
    }
    $wantRoleIds = @($EnterpriseOwnerRoleId, $UserRoleId, $GuestCollaboratorRoleId)
    $missingRoleIds = @($wantRoleIds | Where-Object { $_ -notin $haveRoleIds })

    if ($missingRoleIds.Count -gt 0) {
        if ($PSCmdlet.ShouldProcess($AppDisplayName, 'Update appRoles to match the three EMU roles')) {
            Invoke-Graph -Method PATCH -Url "$GraphBase/applications/$($app.id)" -Body @{ appRoles = $AppRoles } | Out-Null
            Write-Host ("  updated appRoles ({0} missing)" -f $missingRoleIds.Count) -ForegroundColor Green
            Start-Sleep -Seconds 5
        }
    }
}
elseif ($PSCmdlet.ShouldProcess($AppDisplayName, 'Create application with EMU app roles')) {
    $appBody = @{
        displayName    = $AppDisplayName
        signInAudience = 'AzureADMyOrg'
        appRoles       = $AppRoles
        # Marks the object as demo scaffolding for anyone auditing the tenant,
        # and is what -Remove checks before deleting.
        notes          = "Demo stand-in for the GitHub Enterprise Managed User (OIDC) app. Safe to delete. $ScriptMarker"
    }
    $app = Invoke-Graph -Method POST -Url "$GraphBase/applications" -Body $appBody
    Write-Host ("  created {0}" -f $AppDisplayName) -ForegroundColor Green
    # Entra needs a moment before the new appId is resolvable for SP creation.
    Start-Sleep -Seconds 10
}

$sp = $null
if ($app) {
    $sp = Get-ServicePrincipalByAppId -AppId $app.appId
    if ($sp) {
        Write-Host '  exists  service principal' -ForegroundColor DarkGray
    }
    elseif ($PSCmdlet.ShouldProcess($AppDisplayName, 'Create service principal')) {
        $sp = Invoke-Graph -Method POST -Url "$GraphBase/servicePrincipals" -Body @{ appId = $app.appId }
        Write-Host '  created service principal' -ForegroundColor Green
        Start-Sleep -Seconds 5
    }
}

#endregion Create application ---------------------------------------------------

#region Assign groups to app roles ----------------------------------------------

Write-Host ''
Write-Host '--- Group to app role assignments ---' -ForegroundColor Cyan

$licenceWarningShown = $false
$assignmentFailures = 0

if (-not $sp) {
    if ($WhatIfPreference) {
        # Under -WhatIf the app and SP were never created, so the real assignment
        # loop cannot run. List the planned operations anyway, otherwise -WhatIf
        # would silently hide most of what the script does.
        Write-Host '  What if: Performing the operation "Create service principal".'
        foreach ($gr in $groupResults) {
            Write-Host ('  What if: Performing the operation "Assign group to app role" on target "{0} -> {1}".' -f $gr.Name, $gr.Role)
        }
    }
    else {
        Write-Host '  skipped: service principal not available in this run' -ForegroundColor DarkGray
    }
}
else {
    $roleIdByName = @{
        'Enterprise Owner'  = $EnterpriseOwnerRoleId
        'User'              = $UserRoleId
        'Guest Collaborator' = $GuestCollaboratorRoleId
    }

    $existingAssignments = Invoke-Graph -Method GET -Url "$GraphBase/servicePrincipals/$($sp.id)/appRoleAssignedTo"
    $assignedPairs = @{}
    if ($existingAssignments -and $existingAssignments.value) {
        foreach ($a in $existingAssignments.value) {
            $assignedPairs["$($a.principalId)|$($a.appRoleId)"] = $true
        }
    }

    foreach ($gr in $groupResults) {
        if (-not $gr.Id) {
            Write-Host ("  skipped {0} (group not created in this run)" -f $gr.Name) -ForegroundColor DarkGray
            continue
        }

        $roleId = $roleIdByName[$gr.Role]
        if ($assignedPairs.ContainsKey("$($gr.Id)|$roleId")) {
            Write-Host ("  exists  {0} -> {1}" -f $gr.Name, $gr.Role) -ForegroundColor DarkGray
            continue
        }

        if (-not $PSCmdlet.ShouldProcess("$($gr.Name) -> $($gr.Role)", 'Assign group to app role')) { continue }

        $assignBody = @{
            principalId = $gr.Id
            resourceId  = $sp.id
            appRoleId   = $roleId
        }

        try {
            Invoke-Graph -Method POST -Url "$GraphBase/servicePrincipals/$($sp.id)/appRoleAssignedTo" -Body $assignBody | Out-Null
            Write-Host ("  assigned {0} -> {1}" -f $gr.Name, $gr.Role) -ForegroundColor Green
        }
        catch {
            $assignmentFailures++
            $msg = $_.Exception.Message
            if ($msg -match '(?i)license|licence|subscription|Directory_QuotaExceeded|premium') {
                if (-not $licenceWarningShown) {
                    Write-Warning 'Group-based app role assignment requires Microsoft Entra ID P1 or P2. Assign users directly, or enable a P1/P2 trial in this tenant.'
                    $licenceWarningShown = $true
                }
                Write-Host ("  FAILED  {0} -> {1} (licensing)" -f $gr.Name, $gr.Role) -ForegroundColor Yellow
            }
            else {
                Write-Host ("  FAILED  {0} -> {1}: {2}" -f $gr.Name, $gr.Role, $msg) -ForegroundColor Red
            }
        }
    }
}

#endregion Assign groups to app roles -------------------------------------------

#region Summary -----------------------------------------------------------------

Write-Host ''
Write-Host '--- Summary ---' -ForegroundColor Cyan
$groupResults | Format-Table -AutoSize Name, Role, Id

Write-Host 'Demo notes:' -ForegroundColor Cyan
Write-Host '  * These app roles live on a STAND-IN application. The real roles appear on the'
Write-Host '    "GitHub Enterprise Managed User (OIDC)" app, which Entra installs only when you'
Write-Host '    consent during the GitHub OIDC setup flow (guide step S3).'
Write-Host '  * Guest Collaborator uses GitHub''s real role ID 1ebc4a02-e56c-43a6-92a5-02ee09b90824.'
Write-Host '  * Team groups must be assigned to the application before GitHub can connect them'
Write-Host '    to a team (guide step S6).'
Write-Host ''

# $PSCommandPath is empty when the script is dot-sourced or piped, which would
# make Split-Path throw and end an otherwise successful run with a red error.
$scriptName = if ($PSCommandPath) { Split-Path -Leaf $PSCommandPath } else { 'New-EmuDemoEntraObjects.ps1' }
Write-Host ("Clean up with:  .\{0} -Prefix {1} -AppDisplayName {2} -Remove" -f $scriptName, $Prefix, $AppDisplayName) -ForegroundColor Yellow
Write-Host ''

if ($assignmentFailures -gt 0) {
    Write-Host ("{0} app role assignment(s) failed. The groups exist but are not linked to a role." -f $assignmentFailures) -ForegroundColor Red
    exit 1
}

#endregion Summary --------------------------------------------------------------
