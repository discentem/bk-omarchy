#!/bin/bash
# Add "Reboot to macOS" to the Omarchy menu, under System. It restarts into
# macOS for one boot, after a password prompt. Apple Silicon with Aurora only.
#
#   bash install.sh          add the entry (safe to run again)
#   bash install.sh --undo   remove it
set -euo pipefail

menu="${XDG_CONFIG_HOME:-$HOME/.config}/omarchy/extensions/omarchy-menu.jsonc"
key='"system.reboot-macos"'
entry=$(cat <<'EOF'
  "system.reboot-macos": {"icon": "", "label": "Reboot to macOS", "description": "Restart into macOS for one boot", "action": "cmd=(/usr/bin/asahi-bless --next --set-boot-macos --yes); omarchy-shell -q omarchy.polkit expect \"${cmd[*]}\" \"Reboot into macOS once\"; pkexec \"${cmd[@]}\" && omarchy-system reboot"},
EOF
)

die() { echo "install.sh: $*" >&2; exit 1; }
present() { grep -qE "^[[:space:]]*$key[[:space:]]*:" "$menu"; }

case ${1:-} in
  "")
    [ -x /usr/bin/asahi-bless ] || die "asahi-bless not found (install aurora-bless)"
    if [ -f "$menu" ] && present; then echo "Already in the menu. Nothing changed."; exit 0; fi
    mkdir -p "$(dirname "$menu")"
    [ -f "$menu" ] || printf '{\n}\n' >"$menu"
    grep -qx '{' "$menu" || die "cannot find the opening { in $menu; nothing changed"
    cp "$menu" "$menu.bak.$(date +%s)"
    new=$(mktemp)
    ENTRY="$entry" awk '{ print } !done && $0 == "{" { print ENVIRON["ENTRY"]; done = 1 }' "$menu" >"$new"
    cat "$new" >"$menu"
    rm -f "$new"
    echo "Added. Find it in the Omarchy menu under System."
    ;;
  --undo)
    if [ ! -f "$menu" ] || ! present; then echo "Not in the menu. Nothing changed."; exit 0; fi
    cp "$menu" "$menu.bak.$(date +%s)"
    sed -i -E "/^[[:space:]]*$key[[:space:]]*:/d" "$menu"
    echo "Removed."
    ;;
  *)
    die "usage: bash install.sh [--undo]"
    ;;
esac
