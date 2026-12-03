#!/bin/bash
# Build omarchy-hyprland-titlebars with edge snapping and turn it on.
# Safe to run again after a Hyprland update.
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
base=044a2ddd927a7e6c6ae005f9e0ea8678116d3ea2 # upstream v0.7.2
lib=$HOME/.local/lib/omarchy-titlebars
plugin=$HOME/.config/omarchy/plugins/bk.snap-preview
config=$HOME/.config/hypr/hyprland.lua

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
git clone --quiet https://github.com/omacom/omarchy-hyprland-titlebars "$work/src"
git -C "$work/src" checkout --quiet "$base"
git -C "$work/src" apply "$here/titlebars-edge-snap.patch"
cmake -S "$work/src" -B "$work/build" -DCMAKE_BUILD_TYPE=Release >/dev/null
cmake --build "$work/build"

# Moved into place, never written over: Hyprland may have the old file mapped.
mkdir -p "$lib" "$plugin" "$(dirname "$config")"
cp "$work/build/titlebars.so" "$lib/titlebars.so.new"
mv "$lib/titlebars.so.new" "$lib/titlebars.so"
pacman -Q hyprland | tr ' ' '-' >"$lib/built-for"

cp "$here"/snap-preview/* "$plugin/"
omarchy-shell shell rescanPlugins >/dev/null
omarchy plugin enable bk.snap-preview

cp "$here/snap.lua" "$HOME/.config/hypr/snap.lua"
if ! grep -qF 'require("hypr.snap")' "$config"; then
  grep -qx 'require("default.hypr.toggles")' "$config" ||
    { echo "Add require(\"hypr.snap\") to $config before default.hypr.toggles." >&2; exit 1; }
  cp "$config" "$config.bak.$(date +%s)"
  sed -i 's|^require("default.hypr.toggles")$|require("hypr.snap")\n&|' "$config"
fi

echo "Installed. Log out and back in to load the new build."
