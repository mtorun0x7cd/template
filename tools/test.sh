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
# Needs git, perl, tar and the tools of tools/check.sh but gitleaks, which a
# stand-in replaces. The copies lie in a temporary folder that is removed at the
# end.
#
# Exit status: 0 every case gave its exit code; 1 at least one did not; 2 a tool
# error, so that nothing was tested.

set -uo pipefail

# A git variable of the caller would point the commands below at its repository.
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GITHUB_REPOSITORY
export GIT_AUTHOR_NAME=test GIT_AUTHOR_EMAIL=test@example.org
export GIT_COMMITTER_NAME=test GIT_COMMITTER_EMAIL=test@example.org

cd "$(dirname "$0")/.." || exit 2
work=$(mktemp -d) || exit 2
# Removes the copies of this run and nothing else.
trap 'rm -rf "$work"' EXIT
git ls-files -z --cached --others --exclude-standard | tar --null -T - -cf "$work/files.tar" || exit 2

# Commits every file of the copy. commit-tree runs no hook and signs nothing, so
# the settings of the machine do not reach the copy.
commit() {
    local tree parent id
    parent=$(git rev-parse --quiet --verify HEAD)
    git add -A && tree=$(git write-tree) &&
        id=$(git commit-tree -m "Test" ${parent:+-p "$parent"} "$tree") && git update-ref HEAD "$id"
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
    fill && replace LICENSE '(c) 2026' "(c) $(date +%Y)" && echo example >docs/social/social-card.png
}

# Puts the details of another owner in place of the author's, but for the
# copyright lines of the files.
hand_over() {
    local file
    while IFS= read -r file; do
        perl -pi -e 's/mtorun0x7cd/alice/g; s/0009-0003-7932-9043/0000-0002-1825-0097/g;
            s/Mert Torun|Torun/Alice Example/ if !/SPDX/' "$file"
    done < <(git grep -lE 'mtorun0x7cd|0009-0003-7932-9043|Torun' -- . ':(exclude)docs/TEMPLATE.md' \
        ':(exclude)tools' ':(exclude).github/workflows/template.yml')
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
expect 1 'setup: the template speaks of itself outside the marks' "$template" \
    "echo 'This template has a new rule.' >>CONTRIBUTING.md"
expect 1 'setup: a text of the template without its end mark' "$template" \
    "replace SECURITY.md '<!-- TEMPLATE END -->' ''"
expect 1 'setup: the list of kept files names one that is gone' "$template" 'git mv cliff.toml notes.toml'
expect 1 'setup: a placeholder on the page of the template' "$template" "echo '{{TAGLINE}}' >>README.md"
expect 1 'setup: a placeholder the guide does not list' "$template" "echo '{{OTHER}}' >>docs/README.template.md"
expect 1 'setup: a new repository, untouched' "$project"
expect 1 'setup: placeholders filled, no sentence rewritten' "$project" fill
expect 0 'setup: complete' "$project" complete
expect 0 'setup: complete, with double braces that are no placeholder' "$project" \
    "complete && echo 'author = {{IEEE}},' >references.bib"
expect 1 'setup: half a sentence of the template left' "$project" \
    "complete && echo 'It holds a tool, which every repository created from it inherits.' >>SECURITY.md"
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
expect 1 'setup: another owner, LICENSE names the author alone' "$other" \
    "complete && hand_over && replace LICENSE 'Alice Example' 'Mert Torun'"
expect 2 'setup: the owner is not known' 'tools/setup.sh' complete
expect 2 'setup: a clone without the whole history' "$project" 'complete && commit && git rev-parse HEAD >.git/shallow'
expect 2 'setup: files of the template changed before the first commit' "$project" 'complete && restart'
expect 2 'setup: no commit yet' "$project" 'git update-ref -d HEAD'
expect 2 'setup: an index that git cannot read' "$project" 'complete && echo broken >.git/index'
expect 2 'setup: no guide that lists the placeholders' "$project" 'git rm -q docs/TEMPLATE.md'

expect 1 'card: the skeleton is not rendered before it is filled' 'docs/social/render.sh'

echo "test: $((n - failed)) of $n cases gave their exit code"
[ "$failed" -eq 0 ]
