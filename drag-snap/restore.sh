#!/bin/bash
# Put back what was there before an install.sh run. Works from a text console.
#   restore.sh [backup-dir]   default: the backup this copy sits in, else the newest
set -euo pipefail

lib=$HOME/.local/lib/omarchy-titlebars
plugin=$HOME/.config/omarchy/plugins/bk.snap-preview
config=$HOME/.config/hypr/hyprland.lua
snap=$HOME/.config/hypr/snap.lua
maximize=$HOME/.config/hypr/maximize.sh
backups=${XDG_STATE_HOME:-$HOME/.local/state}/bk-omarchy/drag-snap/backups

die() { echo "restore.sh: $*" >&2; exit 1; }

backup=${1:-}
if [[ -z $backup ]]; then
  here=$(cd "$(dirname "$0")" && pwd)
  if [[ -f $here/complete ]]; then
    backup=$here
  else
    for dir in "$backups"/*/; do
      if [[ -f ${dir}complete ]]; then backup=${dir%/}; fi
    done
  fi
fi
[[ -n $backup && -f $backup/complete ]] || die "no complete backup found in ${backup:-$backups}"
echo "Restoring from $backup"

# Only the one line is undone, so later edits to hyprland.lua survive. A full
# copy from before the install is in the backup.
if [[ ! -f $backup/had-require && -f $config ]]; then
  sed -i '/^[[:space:]]*require("hypr\.snap")/d' "$config"
fi

if [[ -f $backup/snap.lua ]]; then
  cp "$backup/snap.lua" "$snap"
else
  rm -f "$snap"
fi

if [[ -f $backup/added-maximize ]]; then rm -f "$maximize"; fi

# The current build is moved aside, not deleted.
if [[ -d $lib ]]; then
  rm -rf "$lib.replaced"
  mv "$lib" "$lib.replaced"
fi
if [[ -d $backup/lib ]]; then cp -r "$backup/lib" "$lib"; fi

if [[ -d $backup/plugin ]]; then
  rm -rf "$plugin"
  cp -r "$backup/plugin" "$plugin"
else
  # There may be no shell to talk to, as on a text console.
  omarchy plugin disable bk.snap-preview >/dev/null 2>&1 || true
  rm -rf "$plugin"
fi
omarchy-shell shell rescanPlugins >/dev/null 2>&1 || true

echo "Restored. Reboot, or log out and back in."
