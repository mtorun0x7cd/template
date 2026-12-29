#!/bin/sh
# SPDX-FileCopyrightText: Mert Torun
# SPDX-License-Identifier: MIT
#
# Writes docs/social/social-card.png (1280 x 640) from social-card.svg with
# rsvg-convert (librsvg), and the SHA-256 of both files to social-card.sha256,
# by which tools/check.sh card sees that they still belong together. The card is
# set in IBM Plex Sans and IBM Plex Mono, which lie in the folder fonts,
# unchanged from https://github.com/IBM/plex; no font of the computer is used. A
# character they lack is drawn as an empty box, so look at the PNG before the
# three files are committed together and it is uploaded under Settings, Social
# preview.
#
# Exit status: 0 written; 1 the SVG still carries a placeholder; 2 a tool or a
# font is missing, so that nothing was written; 4 rsvg-convert failed, as it
# does on an SVG that is not well-formed.
set -eu
cd "$(dirname "$0")"
if grep -q '{{' social-card.svg; then
    echo "render.sh: social-card.svg still carries a placeholder" >&2
    exit 1
fi
if ! command -v shasum >/dev/null; then
    echo "render.sh: shasum, which comes with perl, is missing; nothing was rendered" >&2
    exit 2
fi
if ! command -v rsvg-convert >/dev/null || ! command -v fc-match >/dev/null; then
    echo "render.sh: rsvg-convert or fc-match is missing; nothing was rendered. Both come with librsvg:" >&2
    echo "render.sh: brew install librsvg, or on Debian and Ubuntu apt-get install librsvg2-bin" >&2
    exit 2
fi
FONTCONFIG_FILE="$PWD/fonts/fonts.conf"
PANGOCAIRO_BACKEND="fc"
export FONTCONFIG_FILE PANGOCAIRO_BACKEND
# Another font would take the place of a missing one unseen.
for font in 'IBM Plex Sans:semibold' 'IBM Plex Sans:regular' 'IBM Plex Mono:regular'; do
    found=$(fc-match --format '%{family[0]}:%{style[0]}' "$font" | tr '[:upper:]' '[:lower:]')
    if [ "$found" != "$(echo "$font" | tr '[:upper:]' '[:lower:]')" ]; then
        echo "render.sh: the font $font is missing in docs/social/fonts/; nothing was rendered" >&2
        exit 2
    fi
done
if ! rsvg-convert --width 1280 --height 640 --output social-card.png social-card.svg; then
    echo "render.sh: rsvg-convert failed for the reason above; nothing was rendered" >&2
    echo "render.sh: in a text of social-card.svg, & is written as &amp; and < as &lt;" >&2
    exit 4
fi
shasum -a 256 social-card.svg social-card.png >social-card.sha256
