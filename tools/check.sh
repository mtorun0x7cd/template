#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Mert Torun
# SPDX-License-Identifier: MIT
#
# The checks of this repository, one per argument, run the same way on a
# workstation and in the workflows under .github/workflows/, which call this
# script, so that each check is written once.
#
#   tools/check.sh markdown   lint the Markdown files with markdownlint-cli2 and
#                             the rules of .markdownlint.jsonc (needs npx)
#   tools/check.sh citation   every citation file (*.cff) holds schema 1.2.0, as
#                             cffconvert validates it and as a plain YAML loader
#                             reads it (needs cffconvert and PyYAML in $PYTHON)
#   tools/check.sh reuse      every file carries its licence and copyright, as
#                             REUSE 3.3 defines it (needs reuse, or $REUSE)
#   tools/check.sh secrets    gitleaks finds no secret in the history, with its
#                             default rules, or those of a .gitleaks.toml of the
#                             repository (needs gitleaks, or $GITLEAKS, and a
#                             clone with the whole history)
#   tools/check.sh all        each check above in turn (the default)
#
# Exit status: 0 the check holds; 1 a finding; 2 a tool error: an argument that
# is not understood, a tool that is missing or fails, or a file or a history
# that cannot be read whole, so that nothing was checked; 3 skipped. A tool
# error is never reported as a finding or as a pass. For "all", 2 beats 1, 1
# beats 0, and 3 is returned only when every check was skipped. This script
# writes nothing.

set -uo pipefail

MARKDOWNLINT_VERSION=0.23.3
PYTHON=${PYTHON:-python3}
REUSE=${REUSE:-reuse}
GITLEAKS=${GITLEAKS:-gitleaks}

cd "$(dirname "$0")/.." || exit 2

# npx also exits 1 when it cannot fetch or start the tool, so an exit code
# counts only once the pinned markdownlint-cli2 has printed its banner, which
# opens its standard output.
check_markdown() {
    if ! command -v npx >/dev/null 2>&1; then
        echo "markdown: npx is not installed; nothing was linted" >&2
        return 2
    fi
    local rc=0 report
    report=$(npx --yes "markdownlint-cli2@${MARKDOWNLINT_VERSION}" "**/*.md") || rc=$?
    if [ -n "$report" ]; then
        printf '%s\n' "$report"
    fi
    case $report in
        "markdownlint-cli2 v${MARKDOWNLINT_VERSION} "*) ;;
        *) echo "markdown: markdownlint-cli2 ${MARKDOWNLINT_VERSION} did not start (exit code $rc); nothing was linted" >&2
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
# the file both ways.
check_citation() {
    local file files=()
    while IFS= read -r -d '' file; do
        [ -f "$file" ] && files+=("$file")
    done < <(git ls-files -z --cached --others --exclude-standard -- '*.cff')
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
        status = 1
    else:
        print(f"citation: {path} holds schema 1.2.0, as cffconvert validates it and as a plain YAML loader reads it")
sys.exit(status)
PYEOF
    local rc=$?
    case $rc in
        0|1) return "$rc" ;;
        *) return 2 ;;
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

# gitleaks also exits 0 when it has read no commit, scans the history of a
# repository around this folder when the folder is none itself, and reads only
# what a shallow clone holds, so all three are refused before it runs. It
# reports a find with the exit code given here, 9, so that any other failure is
# told apart as a tool error. The two variables would put other rules in place of
# those of the repository.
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
        "$GITLEAKS" git --no-banner --no-color --redact --exit-code 9 . || rc=$?
    case $rc in
        0) return 0 ;;
        9) echo "secrets: gitleaks found a potential secret in the history" >&2; return 1 ;;
        *) echo "secrets: gitleaks failed with exit code $rc" >&2; return 2 ;;
    esac
}

run_all() {
    local worst=0 ran=0 name rc
    for name in markdown citation reuse secrets; do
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

if [ "$#" -gt 1 ]; then
    echo "usage: tools/check.sh [markdown|citation|reuse|secrets|all]" >&2
    exit 2
fi
case "${1:-all}" in
    markdown|citation|reuse|secrets) "check_$1" ;;
    all) run_all ;;
    *) echo "usage: tools/check.sh [markdown|citation|reuse|secrets|all]" >&2
       exit 2 ;;
esac
