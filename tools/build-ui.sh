#!/usr/bin/env bash
# Run from repository root. Produces a development artifact only.
set -euo pipefail
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
ui="$stage/EvergreenUI"
mkdir -p "$ui/Libs" "$ui/Media" dist
cp EvergreenUI/*.lua EvergreenUI/EvergreenUI.toc "$ui/"
ace=WoWUIDev/Ace3/8767719942600158bd696f759391a6e0af8ad2b6
lab=Nevcairiel/LibActionButton-1.0/4fd370af977894c9ecf3593f5cc057f851062cc7
font=google/fonts/97b86ff6f36da243cc5de16185f9e82eebec2970/ofl/philosopher
fetch() {
    curl -fsSL --retry 3 "https://raw.githubusercontent.com/$1" -o "$ui/$2"
    test -s "$ui/$2"
}
fetch "$ace/LibStub/LibStub.lua" Libs/LibStub.lua
fetch "$ace/CallbackHandler-1.0/CallbackHandler-1.0.lua" Libs/CallbackHandler-1.0.lua
fetch "$ace/LICENSE.txt" Libs/Ace3-LICENSE.txt
fetch "$lab/LibActionButton-1.0.lua" Libs/LibActionButton-1.0.lua
fetch "$font/Philosopher-Bold.ttf" Media/Philosopher-Bold.ttf
fetch "$font/Philosopher-Regular.ttf" Media/Philosopher-Regular.ttf
fetch "$font/OFL.txt" Media/OFL.txt
while read -r file; do
    luac5.1 -p "$ui/$file"
done < <(sed -n 's/\r$//; /\.lua$/p' "$ui/EvergreenUI.toc")
(cd "$stage" && zip -qr EvergreenUI-preview.zip EvergreenUI)
mv "$stage/EvergreenUI-preview.zip" dist/
