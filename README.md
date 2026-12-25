<!--
SPDX-FileCopyrightText: Mert Torun
SPDX-License-Identifier: MIT
-->

<!-- TEMPLATE BEGIN: docs/README.template.md takes the place of this page. -->

# Project template

A GitHub repository template for my projects. A repository created from it starts with the files each of them carries: a README skeleton, citation metadata in the Citation File Format, licensing information as REUSE defines it, a security policy, contribution notes, an issue form, the sponsor links, Dependabot updates for the pinned actions and check tools, workflows for Markdown lint, citation metadata, licensing information and a secret scan, one script that runs these checks on a workstation as the workflows run them, an opt-in pre-commit secret scan, release notes from the commit history, and a social card with the script that renders it. The author and the contact address in these files are mine; whoever else uses the template puts their own there, and adds their copyright notice to the files they rewrite.

[![Licence: MIT](https://img.shields.io/badge/Licence-MIT-1D4ED8?style=flat)](LICENSE)

## Usage

1. Select **Use this template** on this page and create the new repository.
2. Follow the steps in [`docs/TEMPLATE.md`](docs/TEMPLATE.md): the skeleton `docs/README.template.md` replaces this README, every placeholder is filled, the security policy and the contribution notes are rewritten for the project, and the repository settings are set.
3. Run `tools/setup.sh`, which the workflow `template.yml` runs as well. It compares the repository with its first commit, which holds the files of the template, and names each file, sentence and placeholder of the template it still finds; once it finds none, it prints the command that removes the setup files.

## Contents

| Path | Content | In a new repository |
| --- | --- | --- |
| `README.md` | this page | replaced by the skeleton |
| `docs/README.template.md` | the README skeleton: title, tagline, badge row, and the sections from Overview to Contact | moved over `README.md` and filled |
| `docs/TEMPLATE.md`, `tools/setup.sh`, `tools/test.sh`, `.github/workflows/template.yml` | the placeholders, the setup steps and the list of repository settings; the check that the setup is complete, the tests of the scripts, and the workflow that runs both | removed by the last step |
| `docs/CITATION.template.cff` | the skeleton of the citation metadata, Citation File Format 1.2.0, without a version; the template itself carries no `CITATION.cff` | moved to `CITATION.cff` and filled; a version is added at the first release |
| `LICENSE` | the MIT License | the years of the work given |
| `LICENSES/`, `REUSE.toml` | the licence text in the form REUSE 3.3 expects, and the licence and copyright of the files without room for an SPDX comment | extended for every licence and every such file the project adds |
| `SECURITY.md` | the security policy of this template, in five sections | rewritten for the project |
| `CONTRIBUTING.md` | how to report, propose and check a change, and how to make a release | rewritten for the project |
| `.github/ISSUE_TEMPLATE/` | an issue form for factual corrections beside the blank issue, and a link to the security policy | the repository name filled |
| `.github/workflows/` | `ci.yml`, a build job as a stub and a release job, which publishes the files of the build with the message of the signed tag as the notes, once the files on GitHub match the build; `docs.yml`, Markdown lint; `checks.yml`, citation metadata, licensing information and the social card; `secret-scan.yml`, gitleaks over the history | build and test steps added to `ci.yml` |
| `.github/dependabot.yml` | one pull request a month that raises the pinned actions and check tools | the package ecosystems of the project added |
| `.github/FUNDING.yml` | the sponsor links: GitHub Sponsors, Buy Me a Coffee and the support page of my website | kept |
| `tools/check.sh` | the checks of the workflows, one per argument, with exit status 0 for a pass, 1 for a finding, 2 for a tool error and 3 for a skipped check | extended by the checks of the project |
| `tools/requirements.txt`, `tools/package.json` | the versions of the tools `tools/check.sh` runs | kept |
| `.githooks/pre-commit` | a gitleaks scan of the staged changes, enabled per clone | kept |
| `cliff.toml` | the git-cliff configuration that lists the commits by type as release notes | kept |
| `.editorconfig`, `.gitattributes`, `.gitignore`, `.markdownlint.jsonc` | editor, git and Markdown lint configuration | trimmed to the toolchain |
| `docs/social/` | the social card of this template as PNG, the skeleton of a card as SVG, `render.sh`, which renders it with rsvg-convert and records what it made, and the three fonts of IBM Plex it is set in, 379 kB | the skeleton filled and rendered |

<!-- TEMPLATE END -->

## Checks

Every push to `main` and every pull request runs these checks, each through `tools/check.sh`, which runs them on a workstation as well:

- `docs.yml` lints the Markdown files with markdownlint-cli2 and the rules of [`.markdownlint.jsonc`](.markdownlint.jsonc);
- `checks.yml` validates the citation files (`*.cff`) with cffconvert and against schema 1.2.0 through a plain YAML loader, checks with reuse that every file carries its licence and copyright, and compares the picture of the social card and its SVG with what `render.sh` recorded;
- `secret-scan.yml` scans the whole history with gitleaks and its default rules.

Every action is pinned to a full commit SHA, the tools in `tools/requirements.txt` and `tools/package.json` to a version, and gitleaks to a version and its SHA-256. Dependabot raises all of them but gitleaks, which `secret-scan.yml` pins. Each workflow grants its token read access to the contents and nothing more; only the release job of `ci.yml`, which runs on a version tag, raises it to write.

<!-- TEMPLATE BEGIN: the README of a project says nothing of this. -->

A fourth workflow, `template.yml`, runs `tools/setup.sh`. In a repository created from the template it fails until the setup is complete; here it fails if a text that speaks of the template stands outside its marks, or if this page carries a placeholder. Here it also runs `tools/test.sh`, which breaks copies of the repository on purpose and expects each check to notice.

## What it leaves out

- Source code, a build and tests: `ci.yml` holds a stub, because they depend on the toolchain of the project.
- Versions: the template has no tags and no releases, and the citation skeleton carries no version. A project adds `version` and `date-released` at its first release.
- A banner image in the README. The social card serves only as the preview image of links, uploaded under the repository settings.
- A code of conduct, a pull request template and `codemeta.json`. A project adds them where it needs them; `codemeta.json` repeats the citation metadata and so needs a check that both agree.
- The files of a publication, such as the deposited file with its checksum, a notice and a list of errata. [`docs/TEMPLATE.md`](docs/TEMPLATE.md) says what the repository of a thesis, a report or a paper adds.
- A changelog file. `cliff.toml` writes the release notes from the commit history when they are needed.

<!-- TEMPLATE END -->

## Licence

Released under the [MIT License](LICENSE). The fonts in `docs/social/fonts/` are IBM Plex, under the [SIL Open Font License 1.1](LICENSES/OFL-1.1.txt).

## Contact

**Mert Torun, M.Sc.**: Verification of Safety-Critical Systems · Information Security  
mtorun0x7cd

- **Website**: [mtorun0x7cd.com](https://mtorun0x7cd.com)
- **Email**: [info@mtorun0x7cd.com](mailto:info@mtorun0x7cd.com)
- **ORCID**: [orcid.org/0009-0003-7932-9043](https://orcid.org/0009-0003-7932-9043)
- **LinkedIn**: [linkedin.com/in/mtorun0x7cd](https://www.linkedin.com/in/mtorun0x7cd)
- **GitHub**: [github.com/mtorun0x7cd](https://github.com/mtorun0x7cd)
- **Instagram**: [instagram.com/iammtorun0x7cd](https://www.instagram.com/iammtorun0x7cd)
