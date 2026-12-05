#!/bin/bash
# Maximize toggle that keeps a strip of the neighbor visible on scrolling
# workspaces. Used by Super+Alt+F and the titlebar maximize button.
#
#   maximize.sh [window-address]    default: the focused window
#
# Scrolling workspace, tiled window: widen its column to 97%, and back.
# Anywhere else: Hyprland's ordinary maximize toggle.
set -euo pipefail

wide=0.97
state_dir="${XDG_RUNTIME_DIR:-/tmp}/bk-maximize"

dispatch() { hyprctl dispatch "$1" >/dev/null; }
settle() { sleep 0.35; }
client() { hyprctl clients -j | jq -c --arg a "$address" '.[] | select(.address == $a)'; }

address=${1:-$(hyprctl activewindow -j | jq -r '.address // empty')}
[ -n "$address" ] || exit 0
info=$(client)
[ -n "$info" ] || exit 0

layout=$(hyprctl workspaces -j | jq -r --argjson id "$(jq .workspace.id <<<"$info")" '.[] | select(.id == $id) | .tiledLayout')
if [ "$layout" != scrolling ] || [ "$(jq .floating <<<"$info")" = true ]; then
  dispatch "hl.dsp.window.fullscreen({ mode = \"maximized\", action = \"toggle\", window = \"address:$address\" })"
  exit 0
fi

dispatch "hl.dsp.focus({ window = \"address:$address\" })"
if [ "$(jq .fullscreen <<<"$info")" != 0 ]; then
  dispatch "hl.dsp.window.fullscreen({ mode = \"maximized\", action = \"unset\", window = \"address:$address\" })"
  settle
  info=$(client)
fi

mkdir -p "$state_dir"
state="$state_dir/$address"
width=$(jq '.size[0]' <<<"$info")
wide_width="" back=""
[ ! -f "$state" ] || read -r wide_width back <"$state"

if [ -n "$wide_width" ] && [ "$width" = "$wide_width" ]; then
  dispatch "hl.dsp.layout(\"colresize $back\")"
  rm -f "$state"
  exit 0
fi

dispatch "hl.dsp.layout(\"colresize $wide\")"
settle
info=$(client)
new_width=$(jq '.size[0]' <<<"$info")
# The old column fraction, worked out from how the width changed. A column that
# was wide already has none to go back to, so it gets the default width.
if [ "$new_width" != "$width" ]; then
  back=$(awk -v w="$wide" -v a="$width" -v b="$new_width" 'BEGIN { printf "%.3f", w * a / b }')
else
  back=$(hyprctl getoption scrolling:column_width -j | jq .float)
fi
echo "$new_width $back" >"$state"

# The view only scrolls when focus moves. With a column to the left, step there
# and back so this one sits against the right edge and the neighbor shows.
if hyprctl clients -j | jq -e --argjson me "$info" '
  any(.[]; .workspace.id == $me.workspace.id and (.floating | not) and .at[0] < $me.at[0])' >/dev/null; then
  dispatch 'hl.dsp.focus({ direction = "left" })'
  settle
  dispatch "hl.dsp.focus({ window = \"address:$address\" })"
fi
