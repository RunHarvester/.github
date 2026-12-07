# AGENTS.md

Working rules for this repository, for people and coding agents alike.

## What this repository is

`RunHarvester/.github`: the organisation profile, the default community health files, and the PowerShell scripts that
publish repositories and apply their security settings. The scripts change a live GitHub organisation, so they are
written to be read before they are run.

## Rules

- Every script runs as a dry run by default and prints each command it would execute; it changes something only with
  `-Execute`. Keep it that way for every new action.
- Scripts are idempotent where GitHub allows it: re-running after a partial failure must not break what already exists.
  Check for existing state (`gh repo view`, `gh api`) before creating.
- Repository security settings are part of the product: default workflow permissions `read`, approval of first-time
  contributors' workflow runs, secret scanning with push protection, private vulnerability reporting, Dependabot
  alerts, the branch ruleset on `main` (pull request, green CI, no force push, no deletion, admin bypass). Do not
  weaken them; tightening needs the maintainer.
- `check-workflows.ps1` encodes the workflow rules of the organisation (no `pull_request_target`, read-only default
  permissions, third-party actions pinned to a full commit SHA with a version comment). Update it together with the
  rules, never to make a failing workflow pass.
- No secrets, tokens, personal paths, user names or e-mail addresses in scripts or docs. Paths are parameters, with
  defaults relative to the script.
- PowerShell 7, `Set-StrictMode -Version Latest`, `$ErrorActionPreference = 'Stop'`; check `$LASTEXITCODE` after every
  native command.
- English text, Conventional Commits, and a DCO sign-off on every commit (`git commit -s`).
- Turn on the repository hooks once per clone: `git config core.hooksPath .githooks`. The `commit-msg` hook rejects a
  subject that is not Conventional Commits or a message without a sign-off; CI checks the same and the pull request title.

## What not to do

- Do not run anything with `-Execute` unless the maintainer asked for exactly that run.
- Do not change organisation settings by hand that a script manages; change the script.
