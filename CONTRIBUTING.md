# Contributing

<!-- TEMPLATE: state the stance of the project. An active project takes contributions; a finished one is kept as a record and takes corrections only. -->

This repository is maintained by its author. Corrections and proposals are welcome.

## Reporting

- **Security matters** follow [`SECURITY.md`](SECURITY.md).
- **Factual corrections**, such as a broken link or an error in the documentation: open an issue where issues are enabled, or write to the address below.

## Pull requests

Keep a pull request to one subject. Where issues are enabled, open one first for a change large enough to need discussion. It is merged with a merge commit, so every commit in it reaches the default branch as it is and has to be signed: the branch takes signed commits only.

## Commits

Commit messages follow [Conventional Commits](https://www.conventionalcommits.org/), in English and ASCII, with the subject in the imperative.

## Checks

The workflows run their checks through `tools/check.sh`, which runs them locally the same way, one per argument, or all of them when called without an argument. It exits with 0 when every check holds, 1 on a finding, 2 when a tool is missing or fails, so that nothing was checked, and 3 when a check is skipped, as `release` is at a commit without a version tag:

```bash
tools/check.sh
```

The pre-commit hook scans the staged changes for secrets. It requires the `gitleaks` command-line tool and is enabled once per clone. The setting takes the place of any hooks the machine sets for all its repositories, so leave it out where there are such hooks:

```bash
git config core.hooksPath .githooks
```

## Releases

<!-- TEMPLATE: remove this section where the project makes no releases. -->

Where this repository makes a release, it follows these steps.

1. A pull request sets `version` and `date-released` in `CITATION.cff`, and the version in the package file of the project.
2. After its merge, the tag is signed on `main`. Its message holds the release notes, which `git cliff` writes from the commits:

   ```bash
   git cliff --unreleased --tag v1.2.3 --strip header | git tag --sign --cleanup=whitespace --file=- v1.2.3
   tools/check.sh release
   ```

3. Once the check exits with 0 and names the files that carry the version, `git push origin v1.2.3` starts the release job of `ci.yml`, which attaches the files of the build job to a draft, compares them and publishes the release; a version with a hyphen, such as 1.2.3-rc.1, becomes a pre-release.

A run that fails publishes nothing. Neither the tag nor a published release changes afterwards; a fault in them is corrected by the next version.

## Contact

Mert Torun, M.Sc.: <https://mtorun0x7cd.com/contact>
