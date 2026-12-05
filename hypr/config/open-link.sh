#!/bin/bash
# The Browser entry runs this. An app opening a link (Slack, say) does not get
# the browser to ask for attention, so bring its window forward here. Without a
# link it only launches the browser. To undo, set Exec in
# ~/.local/share/applications/omarchy-browser.desktop back to
# omarchy-launch-browser %U.

omarchy-launch-browser "$@" &

[[ " $* " =~ \ (https?|file):// ]] || exit 0

# The window the link went to is the browser's most recently focused one; a
# browser that was not running needs a moment to open it.
for _ in {1..20}; do
  sleep 0.3
  address=$(hyprctl clients -j | jq -r '[.[] | select(.class == "google-chrome")] | min_by(.focusHistoryID).address // empty')
  [[ -n $address ]] || continue
  hyprctl dispatch "hl.dsp.focus({ window = \"address:$address\" })" >/dev/null
  hyprctl eval "bk_surface('$address')" >/dev/null
  exit 0
done
