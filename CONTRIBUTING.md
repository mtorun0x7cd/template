# Contributing

<!-- TEMPLATE: state the stance of the project. An active project takes contributions; a finished one is kept as a record and takes corrections only. -->

This template is maintained by its author. Corrections and proposals are welcome.

## Reporting

- **Security matters** follow [`SECURITY.md`](SECURITY.md).
- **Factual corrections**, such as a broken link or an error in the documentation: open an issue where issues are enabled, or write to the address below.

## Pull requests

Keep a pull request to one subject. Where issues are enabled, open one first for a change large enough to need discussion. Pull requests are squash-merged, so the commits inside one need no signature.

## Commits

Commit messages follow [Conventional Commits](https://www.conventionalcommits.org/), in English and ASCII, with the subject in the imperative.

## Checks

The workflows run their checks through `tools/check.sh`, which runs them locally the same way, one per argument, or all of them when called without an argument. It exits with 0 when every check holds, 1 on a finding, 2 when a tool is missing or fails, so that nothing was checked, and 3 when a check is skipped, as `setup` is in the template itself:

```bash
tools/check.sh
```

The pre-commit hook scans the staged changes for secrets. It requires the `gitleaks` command-line tool and is enabled once per clone. The setting takes the place of any hooks the machine sets for all its repositories, so leave it out where there are such hooks:

```bash
git config core.hooksPath .githooks
```

## Contact

Mert Torun, M.Sc.: <info@mtorun0x7cd.com> · <https://mtorun0x7cd.com>
