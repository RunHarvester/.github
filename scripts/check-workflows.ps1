<#
.SYNOPSIS
Checks GitHub Actions workflows against the organisation's security rules.

.DESCRIPTION
For every .github/workflows/*.yml under each -Path:
- no pull_request_target trigger (it runs untrusted pull request code with a write token and secrets);
- top-level `permissions:` is exactly `contents: read`;
- write permissions only in release.yml, never `write-all`;
- every third-party action is pinned to a full 40-character commit SHA with a `# vX.Y.Z` comment.
Exits with 1 and lists file:line for each violation.

.EXAMPLE
scripts\check-workflows.ps1 -Path ..\node-core, ..\node-desktop, ..\node-mobile, ..\node-esp32
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string[]]$Path
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$problems = [System.Collections.Generic.List[string]]::new()
$checked = 0

foreach ($root in $Path) {
    $dir = Join-Path $root '.github/workflows'
    if (-not (Test-Path $dir)) { $problems.Add("${root}: no .github/workflows"); continue }
    foreach ($file in Get-ChildItem $dir -File | Where-Object Extension -in '.yml', '.yaml') {
        $checked++
        $lines = @(Get-Content -LiteralPath $file.FullName)
        $where = { param($i) "$($file.FullName):$($i + 1)" }
        $isRelease = $file.BaseName -eq 'release'
        $topPermissions = $null

        for ($i = 0; $i -lt $lines.Count; $i++) {
            $line = $lines[$i]
            $code = ($line -replace '\s+#.*$', '')
            if ($code -match '^\s*#') { continue }

            if ($code -match '\bpull_request_target\b') {
                $problems.Add("$(& $where $i): pull_request_target is not allowed")
            }
            if ($code -match '\bwrite-all\b') {
                $problems.Add("$(& $where $i): write-all is not allowed")
            }
            # Block, flow (`{ contents: write }`) and quoted forms all grant the same.
            elseif ($code -match '(^\s+|[{,]\s*)["'']?[\w-]+["'']?\s*:\s*["'']?write["'']?\s*([,}]|$)' -and -not $isRelease) {
                $problems.Add("$(& $where $i): write permission outside release.yml")
            }

            if ($code -match '^permissions:\s*(.*)$') {
                # Collect the indented block (or the inline value) of the top-level key.
                $inline = $Matches[1].Trim()
                $entries = @()
                if ($inline) { $entries = @($inline) }
                for ($j = $i + 1; $j -lt $lines.Count -and $lines[$j] -match '^(\s+\S|\s*$)'; $j++) {
                    $entry = ($lines[$j] -replace '\s+#.*$', '').Trim()
                    if ($entry -and -not $entry.StartsWith('#')) { $entries += $entry }
                }
                $topPermissions = @{ Line = $i; Entries = $entries }
            }

            if ($code -match '^\s*(-\s+)?uses:\s*["'']?([^"''\s]+)') {
                $ref = $Matches[2]
                if ($ref.StartsWith('./')) { continue }
                if ($ref.StartsWith('docker://')) {
                    if ($ref -notmatch '@sha256:[0-9a-f]{64}$') { $problems.Add("$(& $where $i): docker image not pinned by digest: $ref") }
                    continue
                }
                if ($ref -notmatch '^[\w.-]+/[\w./-]+@[0-9a-f]{40}$') {
                    $problems.Add("$(& $where $i): action not pinned to a full commit SHA: $ref")
                }
                elseif ($line -notmatch '#\s*v\d+(\.\d+)*\s*$') {
                    $problems.Add("$(& $where $i): pinned action without a '# vX.Y.Z' comment: $ref")
                }
            }
        }

        if (-not $topPermissions) {
            $problems.Add("$($file.FullName): no top-level permissions (expected contents: read)")
        }
        elseif ($topPermissions.Entries.Count -ne 1 -or $topPermissions.Entries[0] -notmatch '^contents:\s*read$') {
            $problems.Add("$(& $where $topPermissions.Line): top-level permissions must be exactly 'contents: read'")
        }
    }
}

if ($checked -eq 0) { $problems.Add('no workflow files found') }
if ($problems.Count) {
    $problems | ForEach-Object { Write-Host $_ -ForegroundColor Red }
    Write-Host "$($problems.Count) problem(s) in $checked workflow file(s)."
    exit 1
}
Write-Host "$checked workflow file(s): OK"
