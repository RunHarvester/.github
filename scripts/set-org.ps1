<#
.SYNOPSIS
Sets the RunHarvester organisation profile and its organisation-wide GitHub Actions defaults.

.DESCRIPTION
Without -Execute it only prints the commands. Needs `gh` signed in as an organisation owner with the admin:org scope
(`gh auth refresh -s admin:org`). Requiring two-factor authentication for members is a manual step in
Settings > Authentication security: GitHub has no API for it.

.EXAMPLE
scripts\set-org.ps1            # dry run
scripts\set-org.ps1 -Execute
#>
[CmdletBinding()]
param(
    [string]$Org = 'RunHarvester',
    [switch]$Execute
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Invoke-Gh {
    param([string[]]$Arguments, [string]$Json)
    Write-Host "gh $($Arguments -join ' ')$($Json ? ' <<JSON' : '')"
    if ($Json) { Write-Host $Json -ForegroundColor DarkGray }
    if (-not $Execute) { return }
    if ($Json) { $Json | gh @Arguments } else { gh @Arguments }
    if ($LASTEXITCODE -ne 0) { throw "failed ($LASTEXITCODE): gh $($Arguments -join ' ')" }
}

if (-not $Execute) { Write-Host 'Dry run: nothing is changed. Add -Execute to apply.' -ForegroundColor Yellow }

Invoke-Gh @('api', '-X', 'PATCH', "orgs/$Org", '--input', '-') -Json (@{
        description = 'Open-source node apps for the RunHarvester network: share your connection safely from Windows, macOS, Android and ESP32.'
        blog        = 'https://runharvester.com'
    } | ConvertTo-Json -Compress)

# Every repository: actions must be pinned to a full commit SHA, workflows get a read-only token by default and may not
# approve pull requests, and a first-time contributor's workflow waits for a maintainer's approval.
Invoke-Gh @('api', '-X', 'PUT', "orgs/$Org/actions/permissions", '--input', '-') -Json (@{
        enabled_repositories = 'all'
        allowed_actions      = 'all'
        sha_pinning_required = $true
    } | ConvertTo-Json -Compress)
Invoke-Gh @('api', '-X', 'PUT', "orgs/$Org/actions/permissions/workflow", '-f', 'default_workflow_permissions=read',
    '-F', 'can_approve_pull_request_reviews=false')
Invoke-Gh @('api', '-X', 'PUT', "orgs/$Org/actions/permissions/fork-pr-contributor-approval",
    '-f', 'approval_policy=first_time_contributors')

Write-Host "`nManual: https://github.com/organizations/$Org/settings/security > Require two-factor authentication."
