# RunHarvester/.github

The organisation-wide repository of [RunHarvester](https://github.com/RunHarvester) on GitHub.

| Path | What |
| --- | --- |
| `profile/README.md` | the profile shown on the organisation's page |
| `CODE_OF_CONDUCT.md`, `SECURITY.md`, `CONTRIBUTING.md` | default community health files for repositories that do not have their own |
| `scripts/publish.ps1` | creates a public repository from a local checkout, pushes it and applies the security settings and branch rules |
| `scripts/set-org.ps1` | organisation profile and organisation-wide Actions defaults |
| `scripts/check-workflows.ps1` | checks GitHub Actions workflows against the security rules of the organisation |

The scripts print what they would do and change nothing unless they are run with `-Execute`. They need the
[GitHub CLI](https://cli.github.com) signed in as an owner of the organisation (`gh auth status`; `set-org.ps1` also
needs the `admin:org` scope: `gh auth refresh -s admin:org`).

Publish `node-core` first: the other repositories build against its release tag. Before publishing an app repository,
commit its `Cargo.lock` resolved against that tag, without the local `[patch]` override described in its
`CONTRIBUTING.md`: CI and release builds run with `--locked`, and `publish.ps1` refuses a checkout with untracked files.

```powershell
scripts\check-workflows.ps1 -Path ..\node-core, ..\node-desktop, ..\node-mobile, ..\node-esp32
scripts\set-org.ps1                         # dry run: prints the commands
scripts\publish.ps1 -Repo node-core         # dry run
scripts\publish.ps1 -Repo node-core -Execute
```

Rules for changing this repository are in [AGENTS.md](AGENTS.md); its content is licensed under
[GPL-3.0-or-later](LICENSE), copyright (C) 2026 Isentró Kft.
