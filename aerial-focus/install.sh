#!/bin/bash
# Make picking a window in the Aerial overview (three-finger swipe up) focus it.
#
#   bash install.sh          patch the installed Aerial plugin
#   bash install.sh --undo   take the patch out again
#
# Updating the plugin may remove the patch; run this again afterwards.
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
dir="$HOME/.config/omarchy/plugins/reidenxerx.aerial"

die() { echo "ERROR: $*" >&2; exit 1; }
# --force, not --batch: --batch flips a reverse check around on unpatched files and it passes
run() { patch --force -p1 -d "$dir" "$@" <"$here/aerial-focus.patch"; }
applied() { run --reverse --dry-run >/dev/null 2>&1; }
fits() { run --forward --dry-run >/dev/null 2>&1; }

for cmd in omarchy patch; do
  command -v "$cmd" >/dev/null || die "$cmd is not installed"
done
[[ -d $dir ]] || die "Aerial is not installed in $dir (https://github.com/ReidenXerx/omarchy-aerial)"

case ${1:-install} in
  install)
    if applied; then echo "Already installed. Nothing changed."; exit 0; fi
    fits || die "the patch does not fit this version of Aerial. Nothing was changed."
    run --forward --no-backup-if-mismatch
    done_message="Installed. To undo: bash $0 --undo"
    ;;
  --undo)
    if ! applied; then
      fits && { echo "Not installed. Nothing to undo."; exit 0; }
      die "the plugin's files have changed since the patch. Nothing was changed."
    fi
    run --reverse --no-backup-if-mismatch
    done_message="Removed."
    ;;
  *) die "usage: bash install.sh [--undo]" ;;
esac

# A reload alone can keep showing the old code
omarchy restart shell
echo "$done_message"
