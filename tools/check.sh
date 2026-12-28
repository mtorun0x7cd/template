#!/usr/bin/env bash
# SPDX-FileCopyrightText: Mert Torun
# SPDX-License-Identifier: MIT
#
# The checks of this repository, one per argument, run the same way on a
# workstation and in the workflows under .github/workflows/, which call this
# script, so that each check is written once.
#
#   tools/check.sh markdown   lint every Markdown file (*.md, *.markdown) that git
#                             does not ignore, with markdownlint-cli2 and the
#                             rules of .markdownlint.jsonc (needs npx)
#   tools/check.sh citation   every citation file (*.cff) holds schema 1.2.0, as
#                             cffconvert validates it and as a plain YAML loader
#                             reads it (needs cffconvert and PyYAML in $PYTHON)
#   tools/check.sh reuse      every file carries its licence and copyright, as
#                             REUSE 3.3 defines it (needs reuse, or $REUSE)
#   tools/check.sh card       docs/social/social-card.png is the picture that
#                             docs/social/render.sh made of the SVG beside it, as
#                             both are now (needs shasum); skipped (3) without the
#                             SVG, or while it carries placeholders
#   tools/check.sh secrets    gitleaks finds no secret in the history, with its
#                             default rules, or those of a .gitleaks.toml of the
#                             repository (needs gitleaks, or $GITLEAKS, and a
#                             clone with the whole history)
#   tools/check.sh release    the version tag that started the run, or else each one
#                             of this commit, is signed and has a message for the
#                             release notes, origin/main holds the commit, and
#                             CITATION.cff, CMakeLists.txt, Cargo.toml, package.json
#                             and pyproject.toml give its version, where they exist
#                             and state one; names the package files that it did
#                             not compare (needs perl and origin/main as last
#                             fetched); skipped (3) without such a tag
#   tools/check.sh all        each check above in turn (the default)
#   tools/check.sh --help     print this text
#
# Exit status: 0 the check holds; 1 a finding; 2 a tool error: an argument that
# is not understood, a tool that is missing or fails, or a file or a history
# that cannot be read whole, so that nothing was checked; 3 skipped. A tool
# error is never reported as a finding or as a pass. For "all", 2 beats 1, 1
# beats 0, and 3 is returned only when every check was skipped. This script
# writes nothing.
#
# tools/requirements.txt and tools/package.json pin the versions of the tools.

set -uo pipefail

PYTHON=${PYTHON:-python3}
REUSE=${REUSE:-reuse}
GITLEAKS=${GITLEAKS:-gitleaks}

if [ "${1:-}" = --help ] || [ "${1:-}" = -h ]; then
    sed -n '5,/^$/s/^# \{0,1\}//p' "$0"
    exit 0
fi

cd "$(dirname "$0")/.." || exit 2

# Fills the array "files" with the files git tracks or would track that match one
# of the patterns: a new file counts before it is added, an ignored one never does.
list_files() { # <pattern>...
    local file
    files=()
    while IFS= read -r -d '' file; do
        [ -f "$file" ] && files+=("$file")
    done < <(git ls-files -z --cached --others --exclude-standard -- "$@")
}

# npx also exits 1 when it cannot fetch or start the tool, so an exit code
# counts only once the pinned markdownlint-cli2 has printed its banner, which
# opens its standard output. A colon before a path keeps the linter from reading
# it as a pattern.
check_markdown() {
    if ! command -v npx >/dev/null 2>&1; then
        echo "markdown: npx is not installed; nothing was linted" >&2
        return 2
    fi
    local rc=0 report version files
    list_files ':(icase)*.md' ':(icase)*.markdown'
    if [ "${#files[@]}" -eq 0 ]; then
        echo "markdown: git lists no Markdown file; nothing was linted" >&2
        return 2
    fi
    version=$(sed -nE 's/^ *"markdownlint-cli2": "([^"]+)".*/\1/p' tools/package.json)
    report=$(npx --yes "markdownlint-cli2@$version" "${files[@]/#/:}") || rc=$?
    if [ -n "$report" ]; then
        printf '%s\n' "$report"
    fi
    case $report in
        "markdownlint-cli2 v$version "*) ;;
        *) echo "markdown: markdownlint-cli2 $version did not start (exit code $rc); nothing was linted" >&2
           return 2 ;;
    esac
    case $rc in
        0) return 0 ;;
        1) echo "markdown: the files above break a rule of .markdownlint.jsonc" >&2; return 1 ;;
        *) echo "markdown: markdownlint-cli2 failed with exit code $rc" >&2; return 2 ;;
    esac
}

# cffconvert refuses a key given twice, which a plain YAML loader passes over;
# a plain YAML loader turns an unquoted date into a date object, which the
# schema refuses, while cffconvert reads it as text. This check therefore reads
# the file both ways. Python also exits 1 when it crashes, so a finding has an
# exit code of its own here, 9.
check_citation() {
    local files
    list_files '*.cff'
    if [ "${#files[@]}" -eq 0 ]; then
        echo "citation: git lists no citation file; nothing was checked" >&2
        return 2
    fi
    "$PYTHON" -B - "${files[@]}" <<'PYEOF'
import json
import pathlib
import sys

try:
    import cffconvert
    import jsonschema
    import yaml
    from ruamel.yaml.error import YAMLError
except ImportError as error:
    print(f"citation: {error}; nothing was checked", file=sys.stderr)
    sys.exit(2)

schema_file = pathlib.Path(cffconvert.__file__).parent / "schemas" / "1.2.0" / "schema.json"
try:
    schema = json.loads(schema_file.read_text(encoding="utf-8"))
    texts = {path: pathlib.Path(path).read_text(encoding="utf-8") for path in sys.argv[1:]}
except (OSError, ValueError) as error:
    print(f"citation: {error}; nothing was checked", file=sys.stderr)
    sys.exit(2)

status = 0
for path, text in texts.items():
    try:
        cffconvert.Citation(text).validate()
        jsonschema.validate(yaml.safe_load(text), schema)
    except (jsonschema.ValidationError, YAMLError, yaml.YAMLError, ValueError) as error:
        reason = getattr(error, "message", None) or getattr(error, "problem", None) or error
        print(f"citation: {path} breaks schema 1.2.0: {reason}", file=sys.stderr)
        status = 9
    else:
        print(f"citation: {path} holds schema 1.2.0, as cffconvert validates it and as a plain YAML loader reads it")
sys.exit(status)
PYEOF
    case $? in
        0) return 0 ;;
        9) return 1 ;;
        *) echo "citation: $PYTHON could not run the check; nothing was checked" >&2; return 2 ;;
    esac
}

# Python also exits 1 when reuse crashes, for example on a missing library,
# so an exit code counts only once reuse has printed its whole report: the
# JSON report carries the key "non_compliant" and is printed only at the end.
check_reuse() {
    if ! command -v "$REUSE" >/dev/null 2>&1; then
        echo "reuse: $REUSE is not installed; nothing was checked" >&2
        return 2
    fi
    local rc=0 report
    report=$("$REUSE" lint --json) || rc=$?
    case $report in
        *'"non_compliant":'*) ;;
        *) echo "reuse: reuse lint gave no report (exit code $rc); nothing was checked" >&2
           return 2 ;;
    esac
    case $rc in
        0) echo "reuse: every file carries its licence and copyright information"; return 0 ;;
        1) "$REUSE" lint --lines || true
           echo "reuse: the files above lack licence or copyright information" >&2; return 1 ;;
        *) echo "reuse: reuse failed with exit code $rc" >&2; return 2 ;;
    esac
}

# The card is uploaded by hand, and nothing else shows that it lags behind its SVG.
# Comparing what render.sh recorded needs no librsvg here.
check_card() {
    local record
    if [ ! -f docs/social/social-card.svg ] || grep -q '{{' docs/social/social-card.svg; then
        echo "card: skipped, docs/social/ holds no SVG of a card, or its skeleton"
        return 3
    fi
    if ! command -v shasum >/dev/null 2>&1; then
        echo "card: shasum is not installed; nothing was compared" >&2
        return 2
    fi
    record=$(cat docs/social/social-card.sha256 2>/dev/null)
    if [ "$(cd docs/social && shasum -a 256 social-card.svg social-card.png 2>/dev/null)" != "$record" ]; then
        echo "card: docs/social/social-card.png is not the picture of its SVG as both are now; run docs/social/render.sh" >&2
        return 1
    fi
    echo "card: docs/social/social-card.png is the picture of its SVG"
}

# gitleaks also exits 0 when it has read no commit, scans the history of a
# repository around this folder when the folder is none itself, and reads only
# what a shallow clone holds, so all three are refused before it runs. It
# reports a find with the exit code given here, 9, so that any other failure is
# told apart as a tool error. The two variables would put other rules in place of
# those of the repository. Left to itself, gitleaks reads no merge commit; the
# options read each against its first parent, so that what only the merge brings
# is scanned as well.
check_secrets() {
    if ! command -v "$GITLEAKS" >/dev/null 2>&1; then
        echo "secrets: $GITLEAKS is not installed; nothing was scanned" >&2
        return 2
    fi
    local rc=0 prefix
    if ! prefix=$(git rev-parse --show-prefix) || [ -n "$prefix" ]; then
        echo "secrets: this folder is not the top of a git repository; nothing was scanned" >&2
        return 2
    fi
    if ! git rev-parse --verify --quiet HEAD >/dev/null; then
        echo "secrets: the repository holds no commit; nothing was scanned" >&2
        return 2
    fi
    if [ "$(git rev-parse --is-shallow-repository)" != false ]; then
        echo "secrets: the clone is shallow and lacks a part of the history; nothing was scanned" >&2
        return 2
    fi
    env -u GITLEAKS_CONFIG -u GITLEAKS_CONFIG_TOML \
        "$GITLEAKS" git --no-banner --no-color --redact --exit-code 9 \
        --log-opts='--full-history --all --diff-merges=first-parent' . || rc=$?
    case $rc in
        0) return 0 ;;
        9) echo "secrets: gitleaks found a potential secret in the history" >&2; return 1 ;;
        *) echo "secrets: gitleaks failed with exit code $rc" >&2; return 2 ;;
    esac
}

# The version in a table of a TOML file, or nothing where it stands elsewhere.
toml_version() { # <file> <regular expression over the name of the table>
    awk -v name="^ *[[]($2)[]]" '/^ *\[/ { inside = $0 ~ name } inside' "$1" |
        sed -nE "s/^[[:space:]]*version *= *[\"']([^\"']+).*/\1/p" | grep .
}

# The version a file states, or nothing where it states none: a pyproject.toml may
# leave it to the build ("dynamic"), a CMakeLists.txt may take it from a variable
# and a Cargo.toml from its workspace.
version_in() { # <file>
    case $1 in
        CITATION.cff) sed -nE "s/^version: *[\"']?([^\"' ]+).*/\1/p" "$1" ;;
        CMakeLists.txt) sed 's/#.*//' "$1" | tr '\n' ' ' | grep -oiE '(^|[^[:alnum:]_])project *\([^)]*' |
            sed -nE '1s/.*[[:space:]]VERSION[[:space:]]+"?([0-9.]+).*/\1/p' ;;
        Cargo.toml) toml_version "$1" package || toml_version "$1" 'workspace[.]package' ;;
        package.json) perl -MJSON::PP -0777 -ne 'print decode_json($_)->{version} // ""' "$1" || echo 'no JSON' ;;
        pyproject.toml) toml_version "$1" 'project|tool[.]poetry' ;;
    esac | head -n 1
}

# None of this can be corrected once the tag is pushed, because it cannot move.
check_release() {
    local tags tag key file found wanted compared='' status=0
    tags=$(git tag --points-at HEAD --list 'v[0-9]*')
    if [ "${GITHUB_REF_TYPE:-}" = tag ]; then
        tags=$(grep -xF -e "${GITHUB_REF_NAME:-}" <<<"$tags")
    fi
    if [ -z "$tags" ]; then
        echo "release: skipped, this commit has no version tag"
        return 3
    fi
    if ! perl -MJSON::PP -e 1 2>/dev/null; then
        echo "release: perl with its module JSON::PP is not installed; nothing was compared" >&2
        return 2
    fi
    git merge-base --is-ancestor HEAD refs/remotes/origin/main 2>/dev/null
    case $? in
        0) ;;
        1) echo "release: origin/main does not hold the commit of ${tags//$'\n'/, }" >&2
           status=1 ;;
        *) echo "release: this clone has no origin/main to look for the commit in; nothing was compared" >&2
           return 2 ;;
    esac
    for tag in $tags; do
        # A lightweight tag shows the message of its commit, so its type is asked first.
        if [ "$(git cat-file -t "refs/tags/$tag")" != tag ] ||
            [ -z "$(git for-each-ref --format='%(contents:subject)%(contents:body)' "refs/tags/$tag")" ]; then
            echo "release: $tag has no message, which gives the release its notes" >&2
            status=1
        elif [ -z "$(git for-each-ref --format='%(contents:signature)' "refs/tags/$tag")" ]; then
            echo "release: $tag is not signed" >&2
            status=1
        fi
    done
    for key in version date-released; do
        if [ -f CITATION.cff ] && ! grep -qE "^$key: *[\"']?[^\"' #]" CITATION.cff; then
            echo "release: CITATION.cff lacks $key" >&2
            status=1
        fi
    done
    for file in CITATION.cff CMakeLists.txt Cargo.toml package.json pyproject.toml; do
        [ -f "$file" ] || continue
        found=$(version_in "$file")
        if [ -z "$found" ]; then
            [ "$file" = CITATION.cff ] || echo "release: $file states no version of its own and was not compared"
            continue
        fi
        compared="$compared $file"
        for tag in $tags; do
            wanted=${tag#v}
            # CMake takes numbers alone, so its version lacks the suffix of a pre-release.
            [ "$file" = CMakeLists.txt ] && wanted=${wanted%%-*}
            if [ "$found" != "$wanted" ]; then
                echo "release: $file gives $found, not the version of $tag" >&2
                status=1
            fi
        done
    done
    for file in build.gradle build.gradle.kts composer.json gradle.properties meson.build mix.exs pom.xml \
        pubspec.yaml setup.cfg setup.py ./*.csproj ./*.gemspec; do
        [ ! -f "$file" ] || echo "release: ${file#./} was not compared, because this check does not read it"
    done
    if [ "$status" -eq 0 ]; then
        echo "release: signed, with a message: ${tags//$'\n'/, }; files that give the same version:${compared:- none}"
    fi
    return "$status"
}

run_all() {
    local worst=0 ran=0 name rc
    for name in markdown citation reuse card secrets release; do
        rc=0
        "check_$name" || rc=$?
        echo "== $name: exit $rc"
        if [ "$rc" -ne 3 ]; then
            ran=1
        fi
        if [ "$rc" -eq 2 ]; then
            worst=2
        elif [ "$rc" -eq 1 ] && [ "$worst" -ne 2 ]; then
            worst=1
        fi
    done
    if [ "$ran" -eq 0 ]; then
        return 3
    fi
    return "$worst"
}

case "$#:${1:-all}" in
    1:markdown|1:citation|1:reuse|1:card|1:secrets|1:release) "check_$1" ;;
    0:all|1:all) run_all ;;
    *) echo "usage: tools/check.sh [markdown|citation|reuse|card|secrets|release|all|--help]" >&2
       exit 2 ;;
esac
