<#
.SYNOPSIS
Publishes one local checkout as a public repository of the RunHarvester organisation.

.DESCRIPTION
Creates the repository, applies the security settings, pushes main, protects it with a ruleset and pushes the first
release tag. Without -Execute it only prints the commands. Safe to run again: an existing repository, remote, tag or
ruleset is reused, settings are re-applied.

Publish node-core first: the other repositories build against its tag.

.EXAMPLE
scripts\publish.ps1 -Repo node-core            # dry run
scripts\publish.ps1 -Repo node-core -Execute
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [ValidateSet('node-core', 'node-desktop', 'node-mobile', 'node-esp32', '.github')]
    [string]$Repo,

    # Folder that holds the local checkouts (node-core, node-desktop, ..., node-github for `.github`).
    [string]$Root = (Split-Path (Split-Path $PSScriptRoot -Parent) -Parent),

    [string]$Owner = 'RunHarvester',

    # First public release; `.github` is not tagged.
    [string]$Tag = 'v0.1.1',

    [switch]$Execute
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repos = @{
    'node-core'    = @{
        Description = 'Tunnel protocol, node runtime and signed self-update shared by the RunHarvester Node apps.'
        Topics      = 'rust', 'networking', 'proxy', 'websocket', 'runharvester'
        Checks      = 'CI result', 'DCO', 'Conventional Commits'
    }
    'node-desktop' = @{
        Description = 'RunHarvester Node for Windows, macOS and Linux: share your connection safely. Desktop app and headless CLI.'
        Topics      = 'rust', 'desktop-app', 'windows', 'macos', 'linux', 'proxy', 'runharvester'
        Checks      = 'CI result', 'DCO', 'Conventional Commits'
    }
    'node-mobile'  = @{
        Description = 'RunHarvester Node for Android: share your connection safely from your phone.'
        Topics      = 'flutter', 'rust', 'android', 'proxy', 'runharvester'
        Checks      = 'CI result', 'DCO', 'Conventional Commits'
    }
    'node-esp32'   = @{
        Description = 'RunHarvester Node firmware for ESP32-S3 boards: a small always-on node with a screen.'
        Topics      = 'rust', 'esp32', 'esp32-s3', 'firmware', 'embedded', 'runharvester'
        Checks      = 'CI result', 'DCO', 'Conventional Commits'
    }
    '.github'      = @{
        Description = 'Organisation profile, default community health files and organisation scripts of RunHarvester.'
        Topics      = 'runharvester'
        Checks      = @()
    }
}
$spec = $repos[$Repo]
$full = "$Owner/$Repo"
$dir = Join-Path $Root ($Repo -eq '.github' ? 'node-github' : $Repo)
$homepage = 'https://runharvester.com'
# The GitHub Actions app: required checks must come from it, not from any status a token can post.
$actionsAppId = 15368
# Built-in repository role "Admin": the maintainer can still push a fix to main when CI itself is broken.
$adminRoleId = 5

function Write-Step([string]$Text) { Write-Host "`n== $Text" -ForegroundColor Cyan }

# Prints a command and runs it only with -Execute. A JSON body goes to stdin of `gh api --input -`.
function Invoke-Cmd {
    param([string]$Exe, [string[]]$Arguments, [string]$Json)
    $shown = ($Arguments | ForEach-Object { $_ -match '\s' ? "'$_'" : $_ }) -join ' '
    Write-Host "$Exe $shown$($Json ? ' <<JSON' : '')"
    if ($Json) { Write-Host $Json -ForegroundColor DarkGray }
    if (-not $Execute) { return }
    if ($Json) { $Json | & $Exe @Arguments } else { & $Exe @Arguments }
    if ($LASTEXITCODE -ne 0) { throw "failed ($LASTEXITCODE): $Exe $shown" }
}

# Read-only lookup of the current state; in a dry run the repository may not exist yet, so nothing is read.
function Get-Gh([string[]]$Arguments) {
    if (-not $Execute) { return $null }
    $out = & gh @Arguments 2>$null
    return $LASTEXITCODE -eq 0 ? $out : $null
}

Write-Step "Local checkout $dir"
if (-not (Test-Path (Join-Path $dir '.git'))) { throw "$dir is not a git checkout" }
$branch = git -C $dir branch --show-current
if ($branch -ne 'main') { throw "$dir is on branch '$branch', expected main" }
if (git -C $dir status --porcelain) { throw "$dir has uncommitted changes" }
Write-Host "main at $(git -C $dir rev-parse --short HEAD), clean"
if ($Execute) {
    gh auth status | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'gh is not signed in: run gh auth login' }
}
else {
    Write-Host 'Dry run: nothing is changed. Add -Execute to apply.' -ForegroundColor Yellow
}

Write-Step "Repository $full"
if (Get-Gh @('repo', 'view', $full, '--json', 'name')) {
    Write-Host 'exists, reusing it'
}
else {
    Invoke-Cmd gh @('repo', 'create', $full, '--public', '--description', $spec.Description, '--homepage', $homepage,
        '--disable-wiki')
}
$edit = @('repo', 'edit', $full, '--enable-discussions', '--enable-issues', '--enable-projects=false',
    '--enable-squash-merge', '--enable-merge-commit=false', '--enable-rebase-merge=false', '--delete-branch-on-merge',
    '--allow-update-branch')
foreach ($topic in $spec.Topics) { $edit += '--add-topic', $topic }
Invoke-Cmd gh $edit
# A squash merge takes the pull request title (checked as Conventional Commits) and keeps the commits' sign-offs.
Invoke-Cmd gh @('api', '-X', 'PATCH', "repos/$full", '-f', 'squash_merge_commit_title=PR_TITLE',
    '-f', 'squash_merge_commit_message=COMMIT_MESSAGES')

Write-Step 'Security settings'
Invoke-Cmd gh @('api', '-X', 'PATCH', "repos/$full", '--input', '-') -Json (@{
        security_and_analysis = @{
            secret_scanning                 = @{ status = 'enabled' }
            secret_scanning_push_protection = @{ status = 'enabled' }
        }
    } | ConvertTo-Json -Depth 5 -Compress)
Invoke-Cmd gh @('api', '-X', 'PUT', "repos/$full/private-vulnerability-reporting")
Invoke-Cmd gh @('api', '-X', 'PUT', "repos/$full/vulnerability-alerts")
Invoke-Cmd gh @('api', '-X', 'PUT', "repos/$full/automated-security-fixes")

Write-Step 'GitHub Actions'
# Workflows get a read-only token by default; release jobs ask for more themselves.
Invoke-Cmd gh @('api', '-X', 'PUT', "repos/$full/actions/permissions/workflow", '-f', 'default_workflow_permissions=read',
    '-F', 'can_approve_pull_request_reviews=false')
# A first-time contributor's workflow runs only after a maintainer approves it.
Invoke-Cmd gh @('api', '-X', 'PUT', "repos/$full/actions/permissions/fork-pr-contributor-approval",
    '-f', 'approval_policy=first_time_contributors')
if ($Repo -eq 'node-desktop') {
    # The SignPath secrets live in this environment; only release tags may deploy to it (docs/RELEASING.md).
    Invoke-Cmd gh @('api', '-X', 'PUT', "repos/$full/environments/release", '--input', '-') -Json (@{
            deployment_branch_policy = @{ protected_branches = $false; custom_branch_policies = $true }
        } | ConvertTo-Json -Compress)
    $policy = Get-Gh @('api', "repos/$full/environments/release/deployment-branch-policies", '--jq',
        '.branch_policies[] | select(.name == "v*" and .type == "tag") | .id')
    if ($policy) {
        Write-Host 'tag rule v* exists'
    }
    else {
        Invoke-Cmd gh @('api', '-X', 'POST', "repos/$full/environments/release/deployment-branch-policies",
            '-f', 'name=v*', '-f', 'type=tag')
    }
}

Write-Step 'Push main'
$url = "https://github.com/$full.git"
$remote = git -C $dir remote get-url origin 2>$null
if (-not $remote) {
    Invoke-Cmd git @('-C', $dir, 'remote', 'add', 'origin', $url)
}
elseif ($remote -ne $url) {
    throw "origin of $dir is $remote, expected $url"
}
Invoke-Cmd git @('-C', $dir, 'push', '-u', 'origin', 'main')

Write-Step 'Ruleset for main'
$rules = @(
    @{ type = 'deletion' }
    @{ type = 'non_fast_forward' }
    @{
        type       = 'pull_request'
        parameters = @{
            required_approving_review_count   = 0
            dismiss_stale_reviews_on_push     = $false
            require_code_owner_review         = $false
            require_last_push_approval        = $false
            required_review_thread_resolution = $false
            allowed_merge_methods             = @('squash')
        }
    }
)
if ($spec.Checks) {
    $rules += @{
        type       = 'required_status_checks'
        parameters = @{
            strict_required_status_checks_policy = $false
            do_not_enforce_on_create             = $false
            required_status_checks               = @($spec.Checks | ForEach-Object { @{ context = $_; integration_id = $actionsAppId } })
        }
    }
}
$ruleset = @{
    name          = 'main'
    target        = 'branch'
    enforcement   = 'active'
    conditions    = @{ ref_name = @{ include = @('~DEFAULT_BRANCH'); exclude = @() } }
    bypass_actors = @(@{ actor_id = $adminRoleId; actor_type = 'RepositoryRole'; bypass_mode = 'always' })
    rules         = $rules
} | ConvertTo-Json -Depth 8 -Compress
$existing = Get-Gh @('api', "repos/$full/rulesets", '--jq', '.[] | select(.name == "main") | .id')
if ($existing) {
    Invoke-Cmd gh @('api', '-X', 'PUT', "repos/$full/rulesets/$existing", '--input', '-') -Json $ruleset
}
else {
    Invoke-Cmd gh @('api', '-X', 'POST', "repos/$full/rulesets", '--input', '-') -Json $ruleset
}

if ($Repo -ne '.github') {
    Write-Step "Release tag $Tag"
    # Pushing the tag starts release.yml, which builds the files and creates a draft release.
    git -C $dir rev-parse -q --verify "refs/tags/$Tag" *> $null
    if ($LASTEXITCODE -ne 0) {
        Invoke-Cmd git @('-C', $dir, 'tag', '-a', $Tag, '-m', "RunHarvester $Repo $($Tag.TrimStart('v'))")
    }
    else {
        Write-Host "$Tag exists locally"
    }
    Invoke-Cmd git @('-C', $dir, 'push', 'origin', $Tag)
}

Write-Step 'Done'
Write-Host "https://github.com/$full"
