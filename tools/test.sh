#!/usr/bin/env bash
# SPDX-FileCopyrightText: Mert Torun
# SPDX-License-Identifier: MIT
#
# Tests of the scripts in this folder: each case takes a copy of the repository,
# changes one thing in it, runs one script there and expects the exit code given,
# so that a check which no longer finds its error shows as a failed case.
#
#   tools/test.sh
#
# Needs git, perl, tar, rsvg-convert and the tools of tools/check.sh but gitleaks,
# which a stand-in replaces. The copies lie in a temporary folder that is removed
# at the end.
#
# Exit status: 0 every case gave its exit code; 1 at least one did not; 2 a tool
# error, so that nothing was tested.

set -uo pipefail

# A git variable of the caller would point the commands below at its repository.
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GITHUB_REPOSITORY GITHUB_REF_NAME GITHUB_REF_TYPE
export GIT_AUTHOR_NAME=test GIT_AUTHOR_EMAIL=test@example.org
export GIT_COMMITTER_NAME=test GIT_COMMITTER_EMAIL=test@example.org

cd "$(dirname "$0")/.." || exit 2
work=$(mktemp -d) || exit 2
# Removes the copies of this run and nothing else.
trap 'rm -rf "$work"' EXIT
git ls-files -z --cached --others --exclude-standard | tar --null -T - -cf "$work/files.tar" || exit 2

# Commits every file of the copy. commit-tree runs no hook and signs nothing, so
# the settings of the machine do not reach the copy. SIDE, where it is set, names a
# second parent, which makes the commit a merge.
commit() {
    local tree parent id
    parent=$(git rev-parse --quiet --verify HEAD)
    git add -A && tree=$(git write-tree) &&
        id=$(git commit-tree -m "Test" ${parent:+-p "$parent"} ${SIDE:+-p "$SIDE"} "$tree") && git update-ref HEAD "$id"
}

# Replaces a text and fails where it is missing, so that no case passes by
# changing nothing.
replace() { # <file> <old> <new>
    grep -qF -e "$2" "$1" && OLD=$2 NEW=$3 perl -0pi -e 's/\Q$ENV{OLD}\E/$ENV{NEW}/g' "$1"
}

# The setup as a careless reader does it: files moved, placeholders filled and
# the comments of the template removed, but no sentence rewritten.
fill() {
    git mv -f docs/README.template.md README.md && git mv docs/CITATION.template.cff CITATION.cff || return 1
    local file
    while IFS= read -r file; do
        perl -0pi -e 's/\{\{[A-Z_]+\}\}/example/g;
            s/<!-- TEMPLATE.*?-->\n+//gs; s/^[ \t]*# TEMPLATE.*\n//gm' "$file"
    done < <(git grep -lE '\{\{[A-Z_]+\}\}|TEMPLATE( BEGIN:|:)' -- . ':(exclude)docs/TEMPLATE.md' \
        ':(exclude)tools' ':(exclude).github/workflows/template.yml')
}

# The complete setup: every text of the template written anew and the card
# rendered, whichever files hold them.
complete() {
    local file
    while IFS= read -r file; do
        perl -0pi -e 's/(TEMPLATE BEGIN:[^\n]*\n).*?(\n[^\n]*TEMPLATE END)/$1Example$2/gs' "$file"
    done < <(git grep -l 'TEMPLATE BEGIN:' -- . ':(exclude)docs/TEMPLATE.md' ':(exclude)tools')
    fill && replace LICENSE '(c) 2026' "(c) $(date +%Y)" && docs/social/render.sh
}

# What another owner does who changes the lines the check names and no other: the
# details, the notice in LICENSE and the wordmark, which is taken off the card with
# all that docs/TEMPLATE.md says goes with it; then the card is rendered again.
hand_over() { # [<given name> <surname>]
    local given=${1:-Alice} surname=${2:-Example} path line
    replace LICENSE 'Mert Torun' "$given $surname" || return 1
    GITHUB_REPOSITORY=alice/example tools/setup.sh >"$work/named" 2>&1
    while IFS=: read -r path line _; do
        [ ! -f "$path" ] || GIVEN=$given SURNAME=$surname LINE=$line perl -pi -e 'if ($. == $ENV{LINE}) {
            s/mtorun0x7cd/alice/g; s/0009-0003-7932-9043/0000-0002-1825-0097/g;
            s/\bMert\b/$ENV{GIVEN}/g; s/\bTorun\b/$ENV{SURNAME}/g }' "$path"
    done <"$work/named"
    if grep -q 'the wordmark mtorun0x7cd or its terms' "$work/named"; then
        perl -0pi -e 's/ *<g id="wordmark".*?<\/g>\n//s' docs/social/social-card.svg
        git rm -q LICENSES/LicenseRef-mtorun0x7cd-lettering.txt || return 1
        perl -0pi -e 's/\n\n# The social card shows the lettering.*/\n/s' REUSE.toml
        perl -pi -e 's/ The lettering mtorun0x7cd on the social card is not.*//' README.md
    fi
    docs/social/render.sh
}

# Puts the commit that holds the files of the template in place of the first one.
restart() {
    git update-ref -d HEAD && commit
}

n=0
failed=0
expect() { # <exit code> <name> <command> [<change>]
    n=$((n + 1))
    local copy="$work/$n" rc=0
    if ! (mkdir "$copy" && tar -xf "$work/files.tar" -C "$copy" && cd "$copy" &&
        git init -q && commit && eval "${4:-true}") >"$copy.out" 2>&1; then
        cat "$copy.out" >&2
        echo "test: the case '$2' could not be prepared; nothing was tested" >&2
        exit 2
    fi
    (cd "$copy" && eval "$3") </dev/null >"$copy.out" 2>&1 || rc=$?
    if [ "$rc" -eq "$1" ]; then
        echo "ok    $2: exit $rc"
    else
        failed=$((failed + 1))
        echo "FAIL  $2: exit $rc, expected $1"
        sed 's/^/      /' "$copy.out"
    fi
}

template='GITHUB_REPOSITORY=mtorun0x7cd/template tools/setup.sh'
project='GITHUB_REPOSITORY=mtorun0x7cd/example tools/setup.sh'
other='GITHUB_REPOSITORY=alice/example tools/setup.sh'
expect 0 'setup: the template itself' "$template"
expect 0 'setup: the template itself, where git always colours' "$template" 'git config color.ui always'
expect 1 'setup: the template speaks of itself outside the marks' "$template" \
    "echo 'This template has a new rule.' >>CONTRIBUTING.md"
expect 1 'setup: a text of the template without its end mark' "$template" \
    "replace SECURITY.md '<!-- TEMPLATE END -->' ''"
expect 1 'setup: the list of kept files names one that is gone' "$template" 'git mv cliff.toml notes.toml'
expect 1 'setup: README.md does not list a new file' "$template" 'cp cliff.toml notes.toml'
expect 1 'setup: README.md lists a file that is gone' "$template" 'git rm -q -f .editorconfig'
expect 1 'setup: a placeholder on the page of the template' "$template" "echo '{{TAGLINE}}' >>README.md"
expect 1 'setup: a placeholder the guide does not list' "$template" "echo '{{OTHER}}' >>docs/README.template.md"
expect 1 'setup: a new repository, untouched' "$project"
expect 1 'setup: placeholders filled, no sentence rewritten' "$project" fill
expect 0 'setup: complete' "$project" complete
expect 0 'setup: complete, with double braces that are no placeholder' "$project" \
    "complete && echo 'author = {{IEEE}},' >references.bib"
expect 1 'setup: a placeholder with blanks' "$project" "complete && echo '{{ TAGLINE }}' >>README.md"
expect 1 'setup: a placeholder that lost a brace' "$project" "complete && echo '{TAGLINE}}' >>README.md"
expect 0 'setup: complete, with a variable of the name of a placeholder' "$project" \
    "complete && echo 'project(\${PROJECT_NAME})' >>README.md && echo 'print(f\"{STATUS}\")' >status.py"
expect 1 'setup: half a sentence of the template left' "$project" \
    "complete && echo 'It holds a tool, which every repository created from it inherits.' >>SECURITY.md"
expect 1 'setup: the same, where git always colours' "$project" \
    "complete && echo 'It holds a tool, which every repository created from it inherits.' >>SECURITY.md &&
        git config color.ui always"
expect 1 'setup: a short sentence of the template left' "$project" \
    "complete && echo 'The newest state is kept; there are no versions.' >>SECURITY.md"
expect 1 'setup: a comment of CONTRIBUTING.md left without its mark' "$project" \
    "complete && git show HEAD:CONTRIBUTING.md | sed -n 's/TEMPLATE: //p' >>CONTRIBUTING.md"
expect 1 'setup: a comment of .gitignore left without its mark' "$project" \
    "complete && git show HEAD:.gitignore | sed -n 's/TEMPLATE: //p' >>.gitignore"
expect 1 'setup: the degree programme not filled' "$project" \
    "complete && git show HEAD:docs/README.template.md | grep '^| Programme' >>README.md"
expect 1 'setup: the page of the template kept in place of the skeleton' "$project" \
    'complete && git show HEAD:README.md | grep -v TEMPLATE >README.md'
expect 0 'setup: complete, with five words the template also has in a row' "$project" \
    "complete && echo 'The files hold the social card of this project.' >>README.md"
expect 1 'setup: a text of the template in a file of the project' "$project" \
    "complete && echo 'This repository is a template for new repositories.' >about.md"
expect 1 'setup: the card not rendered' "$project" 'complete && git checkout -q -- docs/social/social-card.png'
expect 1 'setup: the SVG of the card changed after it was rendered' "$project" \
    "complete && replace docs/social/social-card.svg '>example<' '>another<'"
expect 0 'setup: no social card' "$project" 'complete && git rm -q -r -f docs/social'
expect 1 'setup: the card of the template under another name' "$project" \
    'complete && git show HEAD:docs/social/social-card.png >docs/card.png'
expect 1 'setup: a file that is new in the template and unchanged' "$project" \
    "echo 'The history so far.' >docs/history.md && restart && complete"
expect 1 'setup: a text that is new in the template and left' "$project" \
    "printf '%s\n' '# TEMPLATE BEGIN: name the source.' '# These notes come with each new project.' '# TEMPLATE END' \
        >>cliff.toml && restart && complete && echo '# These notes come with each new project.' >>cliff.toml"
expect 1 'setup: a placeholder in a file that is not added yet' "$project" "complete && echo '{{TAGLINE}}' >NEW.md"
expect 1 'setup: another year in LICENSE' "$project" "complete && replace LICENSE \"(c) \$(date +%Y)\" '(c) 2020'"
expect 0 'setup: begun in one year and finished in another' "$project" \
    "GIT_COMMITTER_DATE='2023-12-30T12:00:00' restart && complete &&
        replace LICENSE \"(c) \$(date +%Y)\" '(c) 2023' && commit"
expect 1 'setup: no LICENSE' "$project" 'complete && git rm -q -f LICENSE'
expect 1 'setup: the year in LICENSE not filled' "$project" \
    "complete && replace LICENSE \"(c) \$(date +%Y)\" '(c) <year>'"
expect 1 'setup: years in LICENSE that end before the first commit' "$project" \
    "complete && replace LICENSE \"(c) \$(date +%Y)\" '(c) 2019-2020'"
expect 0 'setup: years in LICENSE that reach the first commit' "$project" \
    "complete && replace LICENSE '(c) ' '(c) 2019-'"
expect 0 'setup: another licence, with the notice of its own author' "$project" \
    "complete && echo ' Copyright (C) 2007 Free Software Foundation, Inc.' >LICENSE"
expect 1 'setup: another owner, the details of the author kept' "$other" complete
expect 0 'setup: another owner, the details replaced' "$other" 'complete && hand_over'
expect 1 'setup: another owner, the given name of the author kept' "$other" \
    "complete && hand_over && perl -pi -e 's/(given-names: ).*/\${1}Mert/' CITATION.cff"
expect 1 'setup: another owner, the wordmark of the author kept' "$other" \
    'complete && hand_over && git show HEAD:docs/social/social-card.svg | grep "M80 70h10v5h-10z" >docs/mark.svg'
expect 1 'setup: another owner, a sentence on the wordmark of the author kept' "$other" \
    "complete && hand_over && echo 'The lettering mtorun0x7cd has its own terms.' >>README.md"
expect 1 'setup: another owner, the terms of the wordmark kept with another name in them' "$other" \
    'complete && hand_over && git show HEAD:LICENSES/LicenseRef-mtorun0x7cd-lettering.txt |
        sed "s/mtorun0x7cd/alice/g; s/Mert Torun/Alice Example/" >LICENSES/LicenseRef-mtorun0x7cd-lettering.txt'
expect 0 'setup: another owner whose name holds that of the author' "$other" 'complete && hand_over Torunn Hansen'
expect 0 'setup: another owner of the same surname' "$other" 'complete && hand_over Ada Torun'
expect 0 'setup: another owner of the same given name' "$other" 'complete && hand_over Mert Example'
expect 0 'setup: another owner, a link to the template' "$other" \
    "complete && hand_over && echo 'Begun from https://github.com/mtorun0x7cd/template.' >>README.md"
expect 1 'setup: another owner, an address of the author that begins like that link' "$other" \
    "complete && hand_over && echo 'https://github.com/mtorun0x7cd/template-engine' >>README.md"
expect 1 'setup: another owner, a repository of the same name as the template' \
    'GITHUB_REPOSITORY=alice/template tools/setup.sh' \
    "complete && hand_over && echo 'https://github.com/mtorun0x7cd/template' >>README.md"
expect 1 'setup: another owner, LICENSE names the author alone' "$other" \
    "complete && hand_over && replace LICENSE 'Alice Example' 'Mert Torun'"
expect 2 'setup: the owner is not known' 'tools/setup.sh' complete
expect 2 'setup: a clone without the whole history' "$project" 'complete && commit && git rev-parse HEAD >.git/shallow'
expect 2 'setup: files of the template changed before the first commit' "$project" 'complete && restart'
expect 2 'setup: no commit yet' "$project" 'git update-ref -d HEAD'
expect 2 'setup: an index that git cannot read' "$project" 'complete && echo broken >.git/index'
expect 2 'setup: no guide that lists the placeholders' "$project" 'git rm -q docs/TEMPLATE.md'

expect 1 'card: the skeleton is not rendered before it is filled' 'docs/social/render.sh'
expect 0 'card: rendered in a home folder without fonts' \
    "env -i PATH=\"\$PATH\" HOME=\"\$PWD\" docs/social/render.sh && ! git diff --quiet -- docs/social/social-card.png" fill
expect 4 'card: an & in the title that is not written as &amp;' 'docs/social/render.sh' \
    "fill && replace docs/social/social-card.svg '>example<' '>Pulse counter & display<'"
expect 2 'card: a font is missing' 'docs/social/render.sh' \
    'fill && git rm -q docs/social/fonts/IBMPlexMono-Regular.otf'

expect 3 'card: the skeleton is not compared' 'tools/check.sh card'
expect 0 'card: the picture of its SVG' 'tools/check.sh card' 'fill && docs/social/render.sh'
expect 1 'card: never rendered' 'tools/check.sh card' fill
expect 1 'card: the SVG changed after it was rendered' 'tools/check.sh card' \
    'fill && docs/social/render.sh && echo "<!-- -->" >>docs/social/social-card.svg'
expect 1 'card: another picture in its place' 'tools/check.sh card' \
    'fill && docs/social/render.sh && git checkout -q -- docs/social/social-card.png'

expect 0 'markdown: the repository as it is' 'tools/check.sh markdown'
expect 0 'markdown: an error in folders git ignores' 'tools/check.sh markdown' \
    "echo 'node_modules/' >>.gitignore && mkdir node_modules .tmp.nosync &&
        echo '#No space' | tee node_modules/a.md >.tmp.nosync/b.md"
expect 1 'markdown: an error in a file that is not added yet' 'tools/check.sh markdown' "echo '#No space' >new.md"
expect 1 'markdown: an error in a file named like a pattern' 'tools/check.sh markdown' "echo '#No space' >'[a].md'"
expect 1 'markdown: an error in a file with the ending in capitals' 'tools/check.sh markdown' "echo '#No space' >new.MD"
expect 1 'markdown: an error in a file with the long ending' 'tools/check.sh markdown' "echo '#No space' >new.markdown"
expect 2 'markdown: no Markdown file' 'tools/check.sh markdown' "git rm -q -- '*.md'"
expect 2 'markdown: a linter that cannot start' 'tools/check.sh markdown' \
    "replace tools/package.json '\"markdownlint-cli2\": \"' '\"markdownlint-cli2\": \"0.0.0-'"

cff=docs/CITATION.template.cff
expect 0 'citation: the skeleton as it is' 'tools/check.sh citation'
expect 1 'citation: a key given twice' 'tools/check.sh citation' "echo 'license: MIT' >>$cff"
expect 1 'citation: a date without quotation marks' 'tools/check.sh citation' "echo 'date-released: 2026-01-31' >>$cff"
expect 1 'citation: broken YAML' 'tools/check.sh citation' "echo 'version: \"1.0' >>$cff"
expect 1 'citation: an empty file' 'tools/check.sh citation' ": >$cff"
expect 2 'citation: no citation file' 'tools/check.sh citation' "git rm -q $cff"
expect 2 'citation: a Python that does not start' 'PYTHON=false tools/check.sh citation'

expect 0 'reuse: the repository as it is' 'tools/check.sh reuse'
expect 0 'reuse: a project of the author' 'tools/check.sh reuse' complete
expect 0 'reuse: a project of another owner' 'tools/check.sh reuse' 'complete && hand_over'
expect 1 'reuse: a file without a licence' 'tools/check.sh reuse' 'echo text >new.txt'
expect 2 'reuse: not installed' 'REUSE=no-such-tool tools/check.sh reuse'

# The stand-in reads the index or the history as gitleaks does, with the options it
# is given, finds a secret where a change adds the file planted.txt, and fails where
# one adds broken.txt. Where a variable names other rules than those of the
# repository, as it does for every case below, it finds nothing.
# shellcheck disable=SC2016 # the stand-in expands these when it runs
printf '%s\n' '#!/bin/sh' '[ -z "$GITLEAKS_CONFIG$GITLEAKS_CONFIG_TOML" ] || exit 0' 'read="log --full-history --all"' \
    'while [ $# -gt 0 ]; do case $1 in --staged) read="diff --cached" ;; --log-opts=*) read="log ${1#*=}" ;;' \
    '--exit-code) code=$2 ;; esac; shift; done' 'added=$(git $read --format= --name-only) || exit 1' \
    'case $added in *planted.txt*) exit "$code" ;; *broken.txt*) exit 1 ;; esac' >"$work/gitleaks"
chmod +x "$work/gitleaks"
export GITLEAKS="$work/gitleaks" GITLEAKS_CONFIG=rules.toml GITLEAKS_CONFIG_TOML=rules
expect 1 'hook: a secret that is staged' "PATH='$work':\$PATH .githooks/pre-commit" \
    'echo x >planted.txt && git add planted.txt'
expect 0 'secrets: the repository as it is' 'tools/check.sh secrets'
expect 1 'secrets: a secret in a commit' 'tools/check.sh secrets' 'echo x >planted.txt && commit'
expect 1 'secrets: a secret that only a merge commit brings' 'tools/check.sh secrets' \
    'commit && echo x >planted.txt && SIDE=HEAD^ commit'
expect 2 'secrets: gitleaks fails' 'tools/check.sh secrets' 'echo x >broken.txt && commit'
expect 2 'secrets: gitleaks is not installed' 'GITLEAKS=no-such-tool tools/check.sh secrets'
expect 2 'secrets: a shallow clone' 'tools/check.sh secrets' 'git rev-parse HEAD >.git/shallow'
expect 2 'secrets: a repository without a commit' 'tools/check.sh secrets' 'git update-ref -d HEAD'
expect 2 'secrets: a folder inside another repository' 'inner/tools/check.sh secrets' \
    'mkdir inner && cp -R tools inner/'

# Tags the commit with a message. The signature is a stand-in: the check asks
# whether there is one, not whose it is.
tag() { # <version> [<message>]
    local id
    id=$(printf '%s\n' "object $(git rev-parse HEAD)" 'type commit' "tag v$1" 'tagger test <test@example.org> 0 +0000' \
        '' "${2-Notes}" '-----BEGIN SSH SIGNATURE-----' example '-----END SSH SIGNATURE-----' | git mktag) &&
        git update-ref "refs/tags/v$1" "$id"
}

# Gives the files their version and tags the commit, which main at the remote holds.
release() { # <version of the tag> [<version of the files>]
    local version=${2:-1.2.3}
    git mv docs/CITATION.template.cff CITATION.cff &&
        printf 'version: "%s"\ndate-released: "2026-01-31"\n' "$version" >>CITATION.cff &&
        printf '[project]\nversion = "%s"\n' "$version" >pyproject.toml &&
        printf '{\n  "version": "%s"\n}\n' "$version" >package.json &&
        commit && git update-ref refs/remotes/origin/main HEAD && tag "$1"
}
expect 3 'release: no version tag' 'tools/check.sh release'
expect 0 'release: tag and files agree' 'tools/check.sh release' 'release 1.2.3'
expect 1 'release: the tag gives another version' 'tools/check.sh release' 'release 1.2.4'
expect 1 'release: CITATION.cff gives another version' 'tools/check.sh release' \
    "release 1.2.3 && replace CITATION.cff '\"1.2.3\"' '\"1.2.30\"'"
expect 1 'release: no date in CITATION.cff' 'tools/check.sh release' \
    "release 1.2.3 && replace CITATION.cff 'date-released' '# date-released'"
expect 1 'release: an empty version in CITATION.cff' 'tools/check.sh release' \
    "release 1.2.3 && replace CITATION.cff 'version: \"1.2.3\"' 'version: \"\"'"
expect 1 'release: pyproject.toml gives another version' 'tools/check.sh release' \
    "release 1.2.3 && replace pyproject.toml 1.2.3 1.2.2"
expect 1 'release: package.json gives another version' 'tools/check.sh release' \
    "release 1.2.3 && replace package.json 1.2.3 1.2.2"
expect 1 'release: package.json with tabs gives another version' 'tools/check.sh release' \
    "release 1.2.3 && printf '{\n\t\"version\": \"1.2.2\"\n}\n' >package.json"
expect 1 'release: package.json on one line gives another version' 'tools/check.sh release' \
    "release 1.2.3 && echo '{\"name\":\"example\",\"version\":\"1.2.2\"}' >package.json"
expect 1 'release: package.json gives the version only in another object' 'tools/check.sh release' \
    "release 1.2.3 && echo '{\"config\":{\"version\":\"1.2.3\"},\"version\":\"1.2.2\"}' >package.json"
expect 1 'release: package.json is no JSON' 'tools/check.sh release' "release 1.2.3 && echo '{' >package.json"
expect 0 'release: package.json states no version' 'tools/check.sh release | grep "package.json states no version"' \
    "release 1.2.3 && echo '{\"config\":{\"version\":\"1.2.2\"}}' >package.json"
expect 1 'release: Cargo.toml gives another version' 'tools/check.sh release' \
    "release 1.2.3 && printf '[workspace.package]\nversion = \"1.2.3\"\n[package]\nversion = \"0.1.0\"\n' >Cargo.toml"
expect 1 'release: Cargo.toml takes another version from its workspace' 'tools/check.sh release' \
    "release 1.2.3 && printf '[package]\nversion.workspace = true\n[workspace.package]\nversion = \"0.1.0\"\n' >Cargo.toml"
expect 0 'release: Cargo.toml gives the version' 'tools/check.sh release | grep "same version:.* Cargo.toml"' \
    "release 1.2.3 && printf '[package]\nversion = \"1.2.3\"\n[dependencies.a]\nversion = \"9.9.9\"\n' >Cargo.toml"
expect 0 'release: a package file that is not read is named' 'tools/check.sh release | grep "pom.xml was not compared"' \
    'release 1.2.3 && echo "<project/>" >pom.xml'
expect 1 'release: CMakeLists.txt gives another version' 'tools/check.sh release' \
    "printf 'cmake_minimum_required(VERSION 3.28)\nproject(example\n  VERSION 0.1.0\n  LANGUAGES C)\n' >CMakeLists.txt &&
        release 1.2.3"
expect 0 'release: CMakeLists.txt gives the version' 'tools/check.sh release' \
    "printf 'cmake_minimum_required(VERSION 3.28)\nproject(example VERSION 1.2.3)\n' >CMakeLists.txt && release 1.2.3"
expect 0 'release: pyproject.toml leaves the version to the build' 'tools/check.sh release' \
    "release 1.2.3 && printf '%s\n' '[project]' 'dynamic = [\"version\"]' '[tool.setuptools.dynamic]' \
        'version = {attr = \"example.version\"}' >pyproject.toml"
expect 1 'release: a tag without a message' 'tools/check.sh release' \
    "release 1.2.3 && git tag -d v1.2.3 && git -c tag.gpgSign=false tag v1.2.3"
expect 1 'release: a tag without a signature' 'tools/check.sh release' \
    "release 1.2.3 && git tag -d v1.2.3 && git -c tag.gpgSign=false tag -a -m Notes v1.2.3"
expect 1 'release: a signed tag with an empty message' 'tools/check.sh release' "release 1.2.3 && tag 1.2.3 ''"
expect 1 'release: a tag on a commit that main does not hold' 'tools/check.sh release' \
    'release 1.2.3 && git update-ref refs/remotes/origin/main HEAD^'
expect 0 'release: a tag on a commit that main has passed' 'tools/check.sh release' \
    'release 1.2.3 && commit && git update-ref refs/remotes/origin/main HEAD && git update-ref HEAD HEAD^'
expect 2 'release: a clone without main' 'tools/check.sh release' \
    'release 1.2.3 && git update-ref -d refs/remotes/origin/main'
started='GITHUB_REF_TYPE=tag GITHUB_REF_NAME=v1.2.3 tools/check.sh release'
expect 0 'release: started by the final tag beside a candidate' "$started" 'release 1.2.3 && tag 1.2.3-rc.1'
expect 1 'release: started by the final tag, the files give the candidate' "$started" \
    'release 1.2.3 1.2.3-rc.1 && tag 1.2.3-rc.1'
expect 1 'release: two tags on one commit, the files give one of them' 'tools/check.sh release' \
    'release 1.2.3 1.2.3-rc.1 && tag 1.2.3-rc.1'
expect 3 'release: started by a tag that is no version' \
    'GITHUB_REF_TYPE=tag GITHUB_REF_NAME=vnext tools/check.sh release' 'release 1.2.3'

# Runs the step of ci.yml that drafts the release, with a stand-in for gh, which
# knows no release yet and prints what it is asked to create.
# shellcheck disable=SC2016 # the stand-in expands these when it runs
mkdir "$work/bin" && printf '%s\n' '#!/bin/sh' '[ "$2" = create ] && echo "$*"' >"$work/bin/gh" && chmod +x "$work/bin/gh"
drafts() { # <tag> <what the call has to hold>
    "${PYTHON:-python3}" -c 'import yaml
steps = yaml.safe_load(open(".github/workflows/ci.yml"))["jobs"]["release"]["steps"]
print(next(step["run"] for step in steps if "gh release create" in step.get("run", "")))' >"$work/draft.sh" &&
        PATH="$work/bin:$PATH" GITHUB_REF_NAME=$1 bash "$work/draft.sh" | grep -F -e "$2"
}
expect 0 'draft: a version with a hyphen is a pre-release' 'drafts v1.2.3-rc.1 --prerelease=true'
expect 0 'draft: a version without one is none' 'drafts v1.2.3 --prerelease=false'
expect 0 'draft: a hyphen behind a plus sign is none' 'drafts v1.2.3+build-5 --prerelease=false'

# Every check in one run: 2 beats 1, 1 beats 0, and 3 needs that all are skipped.
expect 0 'all: every check holds' 'tools/check.sh all'
expect 1 'all: a finding between checks that hold' 'tools/check.sh all' "echo '#No space' >new.md"
expect 2 'all: a tool error between two findings' 'PYTHON=false tools/check.sh' "echo '#No space' >new.md"
expect 3 'all: every check is skipped' 'tools/check.sh all' \
    "replace tools/check.sh 'in markdown citation reuse card secrets release' 'in release'"

expect 0 'check: --help' 'tools/check.sh --help'
expect 2 'check: an unknown argument' 'tools/check.sh other'
expect 2 'check: two arguments' 'tools/check.sh citation reuse'

echo "test: $((n - failed)) of $n cases gave their exit code"
[ "$failed" -eq 0 ]
