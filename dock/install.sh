#!/bin/bash
# Add status dots and a minimized-windows section to the Omarchy dock.
#
#   bash install.sh          copy the stock dock to your plugins and patch the copy
#   bash install.sh --undo   remove the copy and go back to the stock dock
#
# The stock dock is not touched. The patched copy does not receive dock updates.
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
stock="${OMARCHY_PATH:-/usr/share/omarchy}/shell/plugins/dock"
id="${USER:-$(id -un)}.dock" # the name `omarchy plugin clone` gives the copy
dir="$HOME/.config/omarchy/plugins/$id"

die() { echo "ERROR: $*" >&2; exit 1; }
apply() { patch --batch --forward -p1 -d "$1" "${@:2}" <"$here/dock-status.patch"; }

for cmd in omarchy patch; do
  command -v "$cmd" >/dev/null || die "$cmd is not installed"
done

case ${1:-install} in
  install) ;;
  --undo)
    [[ -d $dir ]] || { echo "$id is not installed. Nothing to undo."; exit 0; }
    omarchy plugin remove "$id" --yes
    omarchy restart shell
    echo "Back to the stock dock."
    exit 0
    ;;
  *) die "usage: bash install.sh [--undo]" ;;
esac

if [[ -d $dir ]]; then
  if patch --batch --reverse --dry-run -p1 -d "$dir" <"$here/dock-status.patch" >/dev/null 2>&1; then
    echo "Already installed in $dir. Nothing changed."
    exit 0
  fi
  die "$dir exists but does not match this patch. Move your changes aside, or run --undo first."
fi

# Try the patch on a spare copy before changing anything
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cp -r "$stock/." "$work/"
apply "$work" >/dev/null || die "the patch does not fit this Omarchy version. Nothing was changed."

omarchy plugin clone omarchy.dock
if ! apply "$dir"; then
  omarchy plugin remove "$id" --yes
  die "patching failed; the stock dock was restored"
fi
# A reload alone keeps showing the unpatched dock
omarchy restart shell
echo "Installed. To undo: bash $0 --undo"
