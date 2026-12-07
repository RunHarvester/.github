# Contributing to RunHarvester

Thank you for helping. Each repository has its own `CONTRIBUTING.md` with build and test commands; this file is the
default for repositories without one and the summary of what they share.

## Where to go

| You want to | Go to |
| --- | --- |
| report a bug | the issue form of the affected repository ([node-desktop](https://github.com/RunHarvester/node-desktop/issues/new/choose), [node-mobile](https://github.com/RunHarvester/node-mobile/issues/new/choose), [node-esp32](https://github.com/RunHarvester/node-esp32/issues/new/choose), [node-core](https://github.com/RunHarvester/node-core/issues/new/choose)) |
| ask a question or discuss an idea | Discussions of the affected repository |
| report a security problem | privately, see [SECURITY.md](SECURITY.md) |
| read how things work | [docs.runharvester.com/node](https://docs.runharvester.com/node) |

## Rules every repository shares

- **Developer Certificate of Origin.** Every commit is signed off (`git commit -s`), certifying the
  [DCO 1.1](https://developercertificate.org/). The `DCO` check fails otherwise; `git rebase --signoff origin/main`
  fixes existing commits. There is no contributor license agreement.
- **Conventional Commits** for commit messages and pull request titles (`fix(update): …`, `feat(ui): …`).
- **Pull requests only.** `main` is protected: changes land through a pull request with green CI and are
  squash-merged by a maintainer. The first workflow run of a new contributor waits for approval.
- **Code rules.** English comments that explain why; no ticket IDs, personal paths, hosts or secrets in code, tests or
  docs; product addresses only in the `config` module of each repository. The full rules are in each repository's
  `AGENTS.md`.
- **License.** Contributions are licensed under the license of the files they change (GPL-3.0-or-later; Apache-2.0 for
  the protocol crate in node-core). The RunHarvester name and logo are trademarks of Isentró Kft. and are not part of
  any open-source license.

Everyone taking part follows the [Code of Conduct](CODE_OF_CONDUCT.md).

## Commit messages

Commits follow [Conventional Commits](https://www.conventionalcommits.org/en/v1.0.0/) (`docs(profile): …`,
`ci: …`) and carry a DCO sign-off. Every repository of the organisation ships a `commit-msg` hook that checks both;
turn it on once per clone with `git config core.hooksPath .githooks`. CI checks the same on every pull request.
