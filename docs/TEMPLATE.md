<!--
SPDX-FileCopyrightText: Mert Torun
SPDX-License-Identifier: MIT
-->

# Using this template

This repository is a project template. In a new repository created from it, three kinds of places wait:

- **Placeholders**, the names in double braces listed below. They stand in `docs/README.template.md`, `docs/CITATION.template.cff`, `docs/social/social-card.svg` and `.github/ISSUE_TEMPLATE/config.yml`.
- **Texts that speak of the template**, each between the comments `TEMPLATE BEGIN:` and `TEMPLATE END`. The first comment says what belongs there; write the text anew and remove both comments. What stands outside these marks is true of any repository and may stay.
- **Comments that start with `TEMPLATE:`**. Each says what to add or to decide at its place; remove it once that is done.

`tools/setup.sh` names what is still open and exits with 0 when it finds nothing more; the workflow `template.yml` runs it on every push to `main` and every pull request. It compares the repository with the template itself, which the first commit holds, since GitHub creates a repository from a template with a single commit of its files. Every file has to change but those the script lists as kept, and a text between the marks, or of a comment, counts as written anew once no six words of it in a row are left. In a repository of another owner, each line with the name, an address or an account of the author of the template has to change as well, except for copyright notices, and the lettering mtorun0x7cd on the social card has to go, with every text about it. Where the files of the template came into a repository in another way, commit them as they are before the first step.

The script does not see everything. A sentence of the template passes where words were exchanged so that no six in a row are left; in a short sentence one word is enough. So does the stub of the build in other words. It does not notice a section of the README that was left empty, the value `ignore` left in `ci.yml`, which hides a build that leaves no files, a licence that `LICENSE` and the other places of step 7 name differently, the university of the author of the template in the `CITATION.cff` of another owner, or a rewritten file that names the author of the template alone as its copyright holder. It cannot tell whether a new text is true either. Read the README, `SECURITY.md`, `CONTRIBUTING.md` and `ci.yml` once yourself before the last step.

## Placeholders

| Placeholder | Meaning |
| --- | --- |
| `{{PROJECT_NAME}}` | Human-readable project title. |
| `{{TAGLINE}}` | One-line summary shown under the title, in the README and on the social card. |
| `{{STATUS}}` | Status badge text: `WIP`, `Active` or `Inactive`, the three values of repostatus.org this template uses. `WIP` until a first stable, usable release; `Active` claims that release, so a repository holding only a design stays at `WIP`. |
| `{{STATUS_SLUG}}` | The same status in lower case, `wip`, `active` or `inactive`; it completes the badge's link to repostatus.org. |
| `{{PROGRAMME}}` | Degree programme of the author, for example `Computer Science & Engineering (Technische Informatik), TH Köln`; remove the whole row where the project has no academic context. |
| `{{CONTEXT}}` | Course, thesis, or research context. |
| `{{ABSTRACT}}` | Short abstract, in the README's Overview and in `CITATION.cff`. |
| `{{KEYWORDS}}` | Citation keywords in `CITATION.cff`: replace the whole item `- "{{KEYWORDS}}"` by one quoted item per keyword. |
| `{{REPO_SLUG}}` | Repository name, the `name` half of the `owner/name` slug; the owner is already fixed in the URLs. |

The README skeleton also carries placeholders for whole sections, filled with prose: `{{FEATURE}}`, `{{ARCHITECTURE}}`, `{{TECH_STACK}}`, `{{TREE}}`, `{{GETTING_STARTED}}`, `{{DOCUMENTATION}}`, `{{REFERENCES}}`.

`CITATION.cff` carries no `version` and no `date-released` before the first release. `CONTRIBUTING.md` gives the steps of a release under Releases.

The `affiliation` line of the citation skeleton names the university; keep it for work done there and remove it, with its comment, for independent work, which names no institution.

## Setup steps

1. Replace the README with the skeleton and put the citation skeleton in place: `git mv -f docs/README.template.md README.md` and `git mv docs/CITATION.template.cff CITATION.cff`. The template itself carries no `CITATION.cff`, so its page offers no citation of a template.
2. Fill every placeholder in `README.md`, `CITATION.cff`, `docs/social/social-card.svg` and `.github/ISSUE_TEMPLATE/config.yml`, and give the years of the work in `LICENSE`: this year alone, or `2021, 2026` or `2021-2026` for work begun earlier. In the SVG, write `&` as `&amp;` and `<` as `&lt;`; in the title and the keywords of `CITATION.cff`, which stand in double quotes, put a backslash before a double quote and before a backslash.
3. Write every text between `TEMPLATE BEGIN:` and `TEMPLATE END` anew and settle every comment that starts with `TEMPLATE:`. `SECURITY.md` and `CONTRIBUTING.md` become statements of fact about this project; `.editorconfig`, `.gitattributes` and `.gitignore` name the files of its toolchain. The text of the build follows in step 6.
4. Set `{{STATUS}}` to `WIP`, `Active` or `Inactive` and `{{STATUS_SLUG}}` to match, and align `CONTRIBUTING.md`: a project in progress or active accepts contributions; an inactive one is kept as a record and takes corrections only.
5. Render the social card with `./docs/social/render.sh` (requires `rsvg-convert`; the fonts lie beside it in `docs/social/fonts/`), and commit the SVG, the PNG and `social-card.sha256` together; until then the PNG is the card of the template. The last file records which SVG the picture was made of, so that `tools/check.sh card` finds a card that no longer matches; run the script again after every change of the SVG. A line of the title holds about 28 characters and the line under it about 70; a longer title gets a second `<text>` 80 px above the first. The lettering mtorun0x7cd at the top is drawn as shapes, the group `wordmark` of the SVG; another owner removes the group or draws their own there, and step 7 says what goes with it. The README shows no banner; the card is only the preview image of links, uploaded in step 8.
6. Add the project's package ecosystems to `.github/dependabot.yml` and the build and test steps to `.github/workflows/ci.yml`. A check the project adds goes into `tools/check.sh` as one more argument, so that a workstation and the workflows run it the same way.
7. Confirm the licence. MIT is the default and is stated in `LICENSE`, the README badge, the README's Licence section, the `license:` field of `CITATION.cff`, the SPDX lines of the files, `REUSE.toml` and the licence text `LICENSES/MIT.txt`. A project under a different licence must change all of them and add its licence text to `LICENSES/`; `tools/check.sh reuse` refuses a licence without its text. The fonts of the social card stay under their own licence, OFL-1.1. The lettering mtorun0x7cd on the card is not covered by the MIT License and has its own terms. Another owner removes every text about it, and so does a project whose card does not show it: the file `LICENSES/LicenseRef-mtorun0x7cd-lettering.txt`, the entry of `REUSE.toml` that names it, with its comment, and the sentence about it in the README's Licence section. The SPDX lines name no year, so `LICENSE` is the only file to keep up. Another owner stands in `LICENSE` in place of the author of the template, whose copyright notices in the other files stay, because the files began as theirs; where such a file is rewritten, add a notice of your own beside it, in the file or in its entry in `REUSE.toml`. A file the project adds carries its own SPDX lines, or an entry in `REUSE.toml` where it has no room for them.
8. Configure the repository settings:
   - **Description:** one sentence on what the repository holds, without a dash. **Homepage:** `https://mtorun0x7cd.com`. **Topics:** accurate ones only, at most 20.
   - **Social preview** (Settings, General): upload `docs/social/social-card.png`.
   - **Features** (Settings, General): Wiki, Projects and Discussions off unless used. Issues on for an active project and off for an inactive one; with Issues off, delete `.github/ISSUE_TEMPLATE/`, whose forms are then unreachable. Sponsorships on, so that `.github/FUNDING.yml` shows the Sponsor button.
   - **Pull requests** (Settings, General): allow merge commits only. They bring every signed commit of the branch to the default branch as it is; squashing puts one commit signed by GitHub in their place, and rebase-merged commits come without a signature, which the rule below refuses. The same rule refuses the merge while a commit of the branch is unsigned.
   - **Rulesets** (Settings, Rulesets): one on the default branch that restricts deletions, blocks force pushes, requires signed commits and requires the status checks to pass, with no bypass and no linear history, which would refuse a merge commit; where the project makes releases, one on `refs/tags/v*` that restricts updates and deletions and blocks force pushes, and leaves creations free. The status checks are the jobs of the workflows, each under its `name`, except `Publish release`, which only a tag starts, and the jobs of `template.yml`, which step 10 removes; once they are required, every change comes by pull request.
   - **Code security** (Settings, Advanced Security): secret scanning and push protection on, private vulnerability reporting on (`SECURITY.md` names it), Dependabot alerts and security updates on.
   - **Releases** (Settings, General): immutable releases on, before the first release exists. The release job of `ci.yml` keeps the order this needs: it attaches the files that the build job left in `.tmp.nosync/dist/` to a draft, compares them and only then publishes the release; without such files it stops before the draft exists.
   - **Actions** (Settings, Actions, General): require actions to be pinned to a full-length commit SHA; workflow permissions read-only; workflows may not create or approve pull requests; fork pull requests from every outside contributor need approval; artifacts, logs and the results of the checks are kept for 90 days, the longest period GitHub allows for a public repository.
   - **Commits:** messages follow Conventional Commits, in English and ASCII, and are signed; `cliff.toml` lists them by type as release notes.
9. On a machine without git hooks of its own, enable the pre-commit secret scan in the clone with `git config core.hooksPath .githooks` (requires the `gitleaks` CLI). The setting takes the place of any `core.hooksPath` set for the whole machine: where one is set, its hooks no longer run in this clone, so leave the step out. The scan uses the default rules of gitleaks. Only a project that discloses a demo credential needs a `.gitleaks.toml`, which extends the default rules and excuses that one value.
10. Run `tools/setup.sh`. It exits with 1 and names each file and each line while it finds anything of the template. Once it exits with 0 and you have read your texts, run the command it prints: it removes the setup files, which a finished repository does not need: this one, the script, the tests of the scripts, and the workflow that runs both. `tools/check.sh` stays and runs every check of the repository.

## A repository for a publication

The repository of a thesis, a report or a paper follows the same steps and differs in these parts:

| Part | In the repository of a publication |
| --- | --- |
| `README.md` | the sections Abstract, Publication, Version of record, The work in brief, Contents, Reproducing, Limitations, Corrections, Citation, Licence and Contact in place of those of the skeleton, and a badge each for the DOI, the licence of the text and that of the code |
| `CITATION.cff` | the sources at the top level, the publication with its DOI under `preferred-citation`, of type `thesis`, `report`, `article` or `conference-paper`, and a `message` that says which of the two to cite |
| `LICENSES/`, `REUSE.toml`, `NOTICE` | the licence of the text beside that of the code: `reuse download CC-BY-4.0`, for example, adds its wording, `REUSE.toml` assigns the paths, and `NOTICE` says the same in words |
| the deposited file | kept byte for byte: its SHA-256 in `SHA256SUMS`, and `-text -diff` for its path in `.gitattributes` |
| `ERRATA.md` | the corrections, since the deposited file never changes |
| Homepage, in step 8 | the DOI as a link, in place of the website |
