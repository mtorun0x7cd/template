#!/usr/bin/env bash
# SPDX-FileCopyrightText: Mert Torun
# SPDX-License-Identifier: MIT
#
# Checks whether the setup of a repository created from this template is
# complete, before its last step removes this script with the other setup files.
#
#   tools/setup.sh
#
# The check compares the repository with the template itself, as the commit holds
# it that brought docs/TEMPLATE.md: the first one of a repository that GitHub
# creates from a template. The setup is complete once
#
#   - every file of that commit has changed, but for those listed as kept below;
#   - of the texts between TEMPLATE BEGIN and TEMPLATE END in that commit, and of
#     the comments that carry a mark, no six words in a row and no shorter
#     sentence is left in any file;
#   - no placeholder that docs/TEMPLATE.md lists and no mark TEMPLATE is left, nor,
#     in the files that held one, a placeholder with a brace lost or a blank more;
#   - the PNG of the social card is the picture of its SVG;
#   - LICENSE is there and, as long as it is the MIT License, its years cover the
#     one in which the repository begins;
#   - in a repository of another owner, no line but a copyright notice carries the
#     name, an address or an account of the author of the template, and no file
#     draws his wordmark or carries its terms.
#
# A sentence of the template with single words exchanged passes, as soon as no six
# words of it in a row are left.
#
# In the template itself a text that speaks of the template has to stand between
# those marks, unless the setup removes its file. A new text or a new file is
# therefore covered without an entry here. The table of files in README.md has to
# name every file, by itself or by its folder, and nothing that is gone.
#
# Exit status: 0 the check holds; 1 a finding; 2 a tool error, so that nothing
# was checked. This script writes nothing. It needs git and perl.

set -uo pipefail

cd "$(dirname "$0")/.." || exit 2

# The files the last step removes, and the skeletons the first step moves.
setup_files=(docs/TEMPLATE.md tools/setup.sh tools/test.sh .github/workflows/template.yml)
skeletons=(docs/README.template.md docs/CITATION.template.cff)

# The files a project may keep as they are, because they are true of any
# repository of this owner. The years in LICENSE are checked on their own.
kept=(
    .githooks/pre-commit
    .github/FUNDING.yml
    .github/ISSUE_TEMPLATE/correction.yml
    .github/workflows/checks.yml
    .github/workflows/docs.yml
    .github/workflows/secret-scan.yml
    .markdownlint.jsonc
    LICENSE
    LICENSES/LicenseRef-mtorun0x7cd-lettering.txt
    LICENSES/MIT.txt
    LICENSES/OFL-1.1.txt
    REUSE.toml
    cliff.toml
    docs/social/fonts/IBMPlexMono-Regular.otf
    docs/social/fonts/IBMPlexSans-Regular.otf
    docs/social/fonts/IBMPlexSans-SemiBold.otf
    docs/social/fonts/fonts.conf
    docs/social/render.sh
    tools/check.sh
    tools/package.json
    tools/requirements.txt
)

# The author of the template: his account, which his addresses carry as well, his
# ORCID and his name; the first shapes of each half of his wordmark, which is
# drawn, so that no search for the name finds it; and the texts on its terms.
owner=mtorun0x7cd
author="$owner|0009-0003-7932-9043|Mert Torun([^[:alpha:]]|$)"
wordmark='M80 70h10v5h-10z M95 70h5v5h-5z|M265 60h15v5h-15z M260 65h5v15h-5z'
terms="$owner-lettering|lettering $owner"

status=0
finding() {
    echo "setup: $*" >&2
    status=1
}
stop() {
    echo "setup: $*; nothing was checked" >&2
    exit 2
}

# Searches every file git tracks or would track, so that a new file counts
# before it is added. git grep exits 0 on a match, 1 on none, higher on an error.
searched=(. "${setup_files[@]/#/:(exclude)}")
search() { # <option of git grep>...
    local rc=0
    git grep --untracked --no-color -I "$@" -- "${searched[@]}" || rc=$?
    [ "$rc" -le 1 ] || stop "git grep failed with exit code $rc"
    return "$rc"
}

# Prints each line that speaks of the template outside the marks, and each mark
# that lacks its counterpart. Reads lines as git grep -n prints them.
# shellcheck disable=SC2016 # the variables are those of perl
outside_marks='
    my ($file, $inside) = ("", 0);
    while (<STDIN>) {
        my ($path, $text) = /^(.*?):\d+:(.*)/ or next;
        if ($path ne $file) {
            print "$file: TEMPLATE BEGIN without TEMPLATE END\n" if $inside;
            ($file, $inside) = ($path, 0);
        }
        if ($text =~ /TEMPLATE BEGIN:/) { print if $inside; $inside = 1 }
        elsif ($text =~ /TEMPLATE END/) { print if !$inside; $inside = 0 }
        elsif (!$inside && $text !~ /TEMPLATE:/) { print if $text =~ /template/i }
    }
    print "$file: TEMPLATE BEGIN without TEMPLATE END\n" if $inside;'

# Prints each sentence that carries a text of the template: one between the marks
# or one of a marked comment. Reads the lines of the template, the line of the
# commit, then the lines of this repository as git grep -n prints them. What the
# template also says outside the marks is true of any repository and does not
# count, and a line that still carries a mark is named for that already.
# shellcheck disable=SC2016 # the variables are those of perl
left_over='
    use List::Util qw(max min);
    my $commit = shift;
    my (%own, %general, $inside, $here);
    sub sentences { return split /<!--|-->|<[^>!]*>|[.;:!?](?=\s|$)/, shift }
    sub runs {
        my @words = lc(shift) =~ /\w+/g;
        return if @words < 2;
        return map { join " ", @words[$_ .. min($_ + 5, $#words)] } 0 .. max(0, @words - 6);
    }
    while (<STDIN>) {
        chomp;
        if ($_ eq $commit) { $here = 1 }
        elsif ($here) {
            my ($place, $text) = /^(.*?:\d+):(.*)/ or next;
            next if $text =~ /TEMPLATE( BEGIN)?:/;
            for my $sentence (sentences($text)) {
                next if !grep { $own{$_} && !$general{$_} } runs($sentence);
                $sentence =~ s/^\s+|\s+$//g;
                print "$place: $sentence\n";
            }
        }
        elsif (/TEMPLATE( BEGIN)?:(.*)/) {
            $inside = 1 if $1;
            $own{$_} = 1 for map { runs($_) } sentences($2);
        }
        elsif (/TEMPLATE END/) { $inside = 0 }
        else { ($inside ? \%own : \%general)->{$_} = 1 for map { runs($_) } sentences($_) }
    }'

# The owner and the name of this repository: from the workflow, or else from the
# address of the remote origin.
repository=${GITHUB_REPOSITORY:-$(git remote get-url origin 2>/dev/null | sed -E 's#\.git/?$##; s#^.*[:/]([^:/]+/[^:/]+)$#\1#')}

placeholder='\{\{[A-Z_]+\}\}'
listed=$(grep -ohE "$placeholder" docs/TEMPLATE.md | sort -u)
[ -n "$listed" ] || stop "docs/TEMPLATE.md lists no placeholder"

if [ "$repository" = "$owner/template" ]; then
    used=$(search -ohE "$placeholder" | sort -u) || true
    if [ "$used" != "$listed" ]; then
        diff <(printf '%s\n' "$listed") <(printf '%s\n' "$used") >&2
        finding "docs/TEMPLATE.md (<) and the skeletons (>) do not carry the same placeholders"
    fi
    if grep -nE "$placeholder" README.md >&2; then
        finding "README.md, the page of the template, carries the placeholders above"
    fi
    for path in "${kept[@]}"; do
        [ -f "$path" ] || finding "$path is listed as kept, but does not exist"
    done
    # shellcheck disable=SC2016 # the backticks are those of Markdown
    table=$(sed -nE 's/^\| (`[^|]+`) \|.*/\1/p' README.md | tr -d ' `' | tr ',' '\n')
    for path in $table; do
        [ -e "$path" ] || finding "README.md lists $path, which does not exist"
    done
    while IFS= read -r path; do
        entry=$path
        until grep -qxF -e "$entry" <<<"$table"; do
            entry=${entry%/}
            case $entry in
                */*) entry=${entry%/*}/ ;;
                *) finding "README.md does not list $path"; break ;;
            esac
        done
    done < <(git ls-files --cached --others --exclude-standard)
    [ "$(search -ohE "$wordmark" | sort -u | grep -c .)" -eq 2 ] ||
        finding "tools/setup.sh does not know the shapes of the wordmark in docs/social/social-card.svg"
    lines=$(search -n '' | perl -e "$outside_marks") || stop "the texts could not be read"
    if [ -n "$lines" ]; then
        printf '%s\n' "$lines" >&2
        finding "the lines above speak of the template, but do not stand between TEMPLATE BEGIN and TEMPLATE END"
    fi
    [ "$status" -eq 0 ] && echo "setup: this is the template, and every text that speaks of it carries its mark"
    exit "$status"
fi

[ -n "$repository" ] ||
    stop "the owner of this repository is not known; add the remote origin, or set GITHUB_REPOSITORY to owner/name"
[ "$(git rev-parse --is-shallow-repository 2>/dev/null)" = false ] ||
    stop "this is not a git repository with its whole history"
template=$(git log --diff-filter=A --format=%H -- docs/TEMPLATE.md 2>/dev/null | tail -n 1)
if [ -z "$template" ] || ! git grep -q 'TEMPLATE BEGIN:' "$template" -- README.md; then
    stop "no commit holds the files of the template as they were; commit them before the first step"
fi

# A skeleton is searched once it has taken its place, and the page of the template
# goes with that step.
for path in "${skeletons[@]}"; do
    [ -e "$path" ] && finding "$path is still present; step 1 of docs/TEMPLATE.md moves it"
    searched+=(":(exclude)$path")
done
[ -e docs/README.template.md ] && searched+=(':(exclude)README.md')

patterns=(-e 'TEMPLATE:' -e 'TEMPLATE BEGIN:' -e 'TEMPLATE END')
while IFS= read -r text; do
    patterns+=(-e "$text")
done <<<"$listed"
marked=$(search -nF "${patterns[@]}")
names=$(tr -d '{}' <<<"$listed" | paste -s -d '|' -)
damaged=$(git grep --untracked --no-color -nE "(^|[^\$])\{ *($names)([^A-Z_]|$)" -- \
    README.md CITATION.cff docs/social/social-card.svg .github/ISSUE_TEMPLATE/config.yml | grep -vE "$placeholder")
[ -z "$damaged" ] || marked=$marked${marked:+$'\n'}$damaged
if [ -n "$marked" ]; then
    printf '%s\n' "$marked" >&2
    finding "the lines above still carry a placeholder or a mark of the template; docs/TEMPLATE.md says what belongs there"
fi

copied=$({ git grep --no-color -hI '' "$template" -- . "${setup_files[@]/#/:(exclude)}" && echo "$template" && search -n ''; } |
    perl -e "$left_over" "$template") || stop "the texts could not be compared"
if [ -n "$copied" ]; then
    printf '%s\n' "$copied" >&2
    finding "the sentences above still carry words of a text on the template; write them anew"
fi

# A file counts by its content, so that another name does not hide it. Those
# named above are not named again.
here=$(git -c core.quotePath=false ls-files --cached --others --exclude-standard |
    while IFS= read -r path; do if [ -f "$path" ]; then printf '%s\n' "$path"; fi; done |
    git hash-object --stdin-paths) || stop "the files could not be read"
while read -r _ _ blob path; do
    case " ${kept[*]} ${setup_files[*]} ${skeletons[*]} " in *" $path "*) continue ;; esac
    case $here in *"$blob"*) ;; *) continue ;; esac
    case $'\n'$marked$'\n'$copied in *$'\n'"$path:"*) ;; *) finding "$path is still the file of the template" ;; esac
done < <(git ls-tree -r "$template")

card=$(tools/check.sh card 2>&1)
case $? in
    1) finding "${card#card: }" ;;
    2) stop "${card%%;*}" ;;
esac

# A copyright notice may stay, because each file began as the work of its author;
# step 7 of docs/TEMPLATE.md says where another one joins it. So may a link to the
# template, unless this repository has its name.
# A given name or a surname alone is the author's until a notice of someone else
# carries it as well. The terms of the wordmark go with it, as another name put
# there would make them false.
if [ "${repository%%/*}" != "$owner" ]; then
    allowed='SPDX-FileCopyrightText|:[0-9]+: *Copyright '
    [ "${repository#*/}" = template ] || allowed="$allowed|$owner/template([^-_[:alnum:]]|$)"
    others=$(search -hE 'SPDX-FileCopyrightText|^ *Copyright ' | grep -vE "$author")
    named=$author
    for name in Mert Torun; do
        grep -qw "$name" <<<"$others" || named="$named|(^|[^[:alpha:]])$name([^[:alpha:]]|$)"
    done
    details=$(search -nE "$named" | grep -vE "$allowed|$terms")
    if [ -n "$details" ]; then
        printf '%s\n' "$details" >&2
        finding "the lines above carry the name, an address or an account of the author of the template; put yours there"
    fi
    drawn=$({ search -lE "$wordmark|$terms"; ls "LICENSES/LicenseRef-$owner-lettering.txt" 2>/dev/null; } | sort -u)
    [ -z "$drawn" ] ||
        finding "the wordmark $owner or its terms stand in ${drawn//$'\n'/, }; remove them, as steps 5 and 7 of docs/TEMPLATE.md say"
fi

# Another licence than the MIT License has a notice of its own form, or none.
year=$(git log --max-parents=0 --format=%cs | tail -n 1 | cut -c 1-4)
if [ ! -f LICENSE ]; then
    finding "LICENSE is missing"
elif grep -q '^Permission is hereby granted, free of charge' LICENSE; then
    notices=$(grep -E '^ *Copyright' LICENSE)
    [ "${repository%%/*}" = "$owner" ] || notices=$(grep -vE "$author" <<<"$notices")
    years=$(sed -E 's/^ *Copyright( \([cC]\))? ([0-9]{4}((, ?|-)[0-9]{4})*),? [^ <[].*/\2/; t
        s/.*/unread/' <<<"$notices")
    if [[ $years = *unread* ]]; then
        finding "LICENSE has '${notices:-no notice of its own}' in place of 'Copyright (c) $year Name'; several years stand as '2021, $year' or '2021-$year'"
    elif ! tr -s ', ' '\n' <<<"$years" | awk -F- -v year="$year" '$1 <= year && year <= $NF { found = 1 } END { exit !found }'; then
        finding "LICENSE says '$notices', but this repository begins in $year"
    fi
fi

if [ "$status" -eq 0 ]; then
    echo "setup: nothing of the template was found; read your texts once more yourself, because a sentence of"
    echo "setup: the template with single words exchanged is not found; the last step removes the setup files:"
    echo "git rm ${setup_files[*]}"
fi
exit "$status"
