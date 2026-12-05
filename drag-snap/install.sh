#!/bin/bash
# Build omarchy-hyprland-titlebars with edge snapping and turn it on.
# Safe to run again, e.g. after a Hyprland update. Everything it replaces is
# backed up first; restore.sh puts it back.
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
base=044a2ddd927a7e6c6ae005f9e0ea8678116d3ea2 # upstream v0.7.2
lib=$HOME/.local/lib/omarchy-titlebars
plugin=$HOME/.config/omarchy/plugins/bk.snap-preview
config=$HOME/.config/hypr/hyprland.lua
snap=$HOME/.config/hypr/snap.lua
maximize=$HOME/.config/hypr/maximize.sh
backups=${XDG_STATE_HOME:-$HOME/.local/state}/bk-omarchy/drag-snap/backups

die() { echo "install.sh: $*" >&2; exit 1; }
# An active line only: a commented-out one does not load anything.
has_require() { grep -qE '^[[:space:]]*require\("hypr\.snap"\)' "$config"; }

# Check everything that can be checked before changing anything.
for cmd in git cmake pacman omarchy omarchy-shell; do
  command -v "$cmd" >/dev/null || die "$cmd is not installed"
done
[[ -f $config ]] || die "$config not found"
[[ -f $here/../hypr/config/maximize.sh ]] || die "hypr/config/maximize.sh is missing; run this from a full clone"
has_require || grep -qx 'require("default.hypr.toggles")' "$config" ||
  die "add require(\"hypr.snap\") to $config before default.hypr.toggles, then rerun"
built_for=$(pacman -Q hyprland | tr ' ' '-')

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
git clone --quiet https://github.com/omacom/omarchy-hyprland-titlebars "$work/src"
git -C "$work/src" checkout --quiet "$base"
git -C "$work/src" apply "$here/titlebars-edge-snap.patch"
cmake -S "$work/src" -B "$work/build" -DCMAKE_BUILD_TYPE=Release >/dev/null
cmake --build "$work/build"

# Back up what is there now. What is missing from a backup did not exist, and
# restore.sh removes it again.
mkdir -p "$backups"
backup=$(mktemp -d "$backups/$(date +%Y%m%d-%H%M%S)-XXXX")
cp "$config" "$backup/hyprland.lua"
if has_require; then touch "$backup/had-require"; fi
if [[ -f $snap ]]; then cp "$snap" "$backup/snap.lua"; fi
if [[ -d $plugin ]]; then cp -r "$plugin" "$backup/plugin"; fi
if [[ -d $lib ]]; then cp -r "$lib" "$backup/lib"; fi
cp "$here/restore.sh" "$backup/restore.sh"
touch "$backup/complete"
echo "Backup: $backup"
trap 'echo "Install failed part way. To undo: bash $backup/restore.sh" >&2' ERR

# Moved into place, never written over: Hyprland may have the old file mapped.
mkdir -p "$lib" "$plugin"
cp "$work/build/titlebars.so" "$lib/titlebars.so.new"
mv "$lib/titlebars.so.new" "$lib/titlebars.so"
echo "$built_for" >"$lib/built-for"

cp "$here"/snap-preview/* "$plugin/"
omarchy-shell shell rescanPlugins >/dev/null
omarchy plugin enable bk.snap-preview

if [[ -f $snap ]] && ! cmp -s "$here/snap.lua" "$snap"; then
  echo "Replacing your changed snap.lua; the old one is in the backup."
fi
cp "$here/snap.lua" "$snap"
# snap.lua runs this from the maximize button on tiled windows. One that is
# already there is left alone.
if [[ ! -f $maximize ]]; then
  cp "$here/../hypr/config/maximize.sh" "$maximize"
  touch "$backup/added-maximize"
fi
if ! has_require; then
  sed -i 's|^require("default.hypr.toggles")$|require("hypr.snap")\n&|' "$config"
fi

echo "Installed. Log out and back in to load the new build."
echo "To undo: bash $backup/restore.sh"
