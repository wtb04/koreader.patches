#!/usr/bin/env bash
# Runs in the container: starts KOReader on a virtual Kobo Clara screen and photographs one scene.
set -euo pipefail
export SCENE="$1" DISPLAY=:0 HOME=/root LC_ALL=C.UTF-8 SDL_VIDEODRIVER=x11
export EMULATE_READER_W=1072 EMULATE_READER_H=1448 EMULATE_READER_DPI=300

if [[ "$SCENE" == setup ]]; then
  cd /demo/koreader
else
  cp -r /demo/koreader /tmp/koreader
  cd /tmp/koreader
fi

Xvfb :0 -screen 0 1072x1448x24 >/dev/null 2>&1 &
sleep 1
./luajit reader.lua > "/demo/log-$SCENE.txt" 2>&1 &
koreader=$!

tap() { xdotool mousemove "$1" "$2"; sleep .3; xdotool mousedown 1; sleep .1; xdotool mouseup 1; sleep 3; }
hold() { xdotool mousemove "$1" "$2"; sleep .3; xdotool mousedown 1; sleep 2; }
shot() { import -window root "/demo/out/$1.png"; }

case "$SCENE" in
  setup) timeout 60 tail --pid="$koreader" -f /dev/null ;;
  home) sleep 12; shot simpleui-home; tap 536 880; shot simpleui-news ;;
  tabs) sleep 12; tap 736 1375; shot simpleui-highlights ;;
  stats) sleep 12; tap 936 1375; shot simpleui-stats ;;
  buttons) sleep 12; shot simpleui-buttons; mogrify -crop 1072x412+0+0 +repage /demo/out/simpleui-buttons.png ;;
  hold) sleep 12; hold 400 1100; shot simpleui-long-press; xdotool mouseup 1 ;;
  reader)
    sleep 17; shot reader
    convert "/demo/out/reader.png" -crop 1072x40+0+0 +repage "/demo/out/reader-header.png"
    convert "/demo/out/reader.png" -gravity south -crop 1072x60+0+0 +repage "/demo/out/reader-footer-chapter-section.png"
    rm /demo/out/reader.png
    ;;
esac
