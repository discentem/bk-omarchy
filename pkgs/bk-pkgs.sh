#!/bin/bash
# Install the apps I added on top of Omarchy. Safe to rerun.
#
#   bash bk-pkgs.sh          install whatever is missing
#   bash bk-pkgs.sh check    only list what is installed and what is missing
#
# Not listed because Omarchy already ships them: the Discord and WhatsApp web
# apps, and Superwhisper. Run as your normal user; sudo is asked for as needed.
set -euo pipefail

# From the package repositories
repo=(
  1password
  1password-cli
  flea          # file manager; to make it the default: flea --default
  ghostty       # terminal; to make it the default: omarchy default terminal ghostty
  jujutsu
  pods          # AirPods battery and listening modes
  slack-desktop
)
# Built from the AUR, which takes longer
aur=(
  spotify
)

die() { echo "ERROR: $*" >&2; exit 1; }
for cmd in pacman omarchy; do
  command -v "$cmd" >/dev/null || die "$cmd is not installed; is this Omarchy?"
done
[[ $EUID -ne 0 ]] || die "run as your normal user"

status() {
  local pkg
  for pkg in "${repo[@]}" "${aur[@]}"; do
    if pacman -Q "$pkg" &>/dev/null; then
      echo "  installed  $pkg"
    else
      echo "  missing    $pkg"
    fi
  done
}

case ${1:-install} in
  check)
    status
    ;;
  install)
    failed=()
    # One at a time, so one that fails does not stop the rest
    for pkg in "${repo[@]}"; do
      omarchy pkg add "$pkg" || failed+=("$pkg")
    done
    for pkg in "${aur[@]}"; do
      omarchy pkg aur add "$pkg" || failed+=("$pkg")
    done
    echo
    status
    (( ${#failed[@]} == 0 )) || die "could not install: ${failed[*]}"
    ;;
  *)
    die "usage: bash bk-pkgs.sh [check]"
    ;;
esac
