#!/bin/bash
# Back up or set up my Hyprland customizations, and nothing else. Safe to rerun.
#
#   bash bk-hypr.sh backup   copy my customizations from ~/.config/hypr into config/
#   bash bk-hypr.sh setup    apply them to ~/.config/hypr
#   bash bk-hypr.sh diff     show how the two differ (changes nothing)
#
# What counts as a customization:
#   - my own files: snap.lua, dock-maximize.lua, raise-on-activate.lua,
#     maximize.sh, open-link.sh and keep-floating.lua
#   - which layout each workspace uses (floating, scrolling, ...), as Omarchy
#     saves it in ~/.local/state/omarchy/workspace-layouts/
#   - in the Browser entry (omarchy-browser.desktop), only the Exec line, which
#     setup points at open-link.sh
#   - in ~/.bashrc, only the line that points BROWSER at open-link.sh
#   - in bindings.lua, input.lua and looknfeel.lua, only the lines between
#     "-- >>> bk-omarchy" and "-- <<< bk-omarchy"
#   - in hyprland.lua, only the require lines for my .lua files
# Everything else in those files is left as it is. setup saves each file it
# changes under ~/.local/state/bk-omarchy/hypr/backups/ first.
set -euo pipefail

own=(snap.lua dock-maximize.lua raise-on-activate.lua maximize.sh open-link.sh keep-floating.lua)
blocks=(bindings.lua input.lua looknfeel.lua)
begin='-- >>> bk-omarchy'
end='-- <<< bk-omarchy'
repo="$(cd "$(dirname "$0")" && pwd)/config"
live="${XDG_CONFIG_HOME:-$HOME/.config}/hypr"
entry=omarchy-browser.desktop
user_entry="${XDG_DATA_HOME:-$HOME/.local/share}/applications/$entry"
stock_entry="${OMARCHY_PATH:-/usr/share/omarchy}/applications/$entry"
rc="$HOME/.bashrc"
layouts="${XDG_STATE_HOME:-$HOME/.local/state}/omarchy/workspace-layouts"
backups="${XDG_STATE_HOME:-$HOME/.local/state}/bk-omarchy/hypr/backups"

die() { echo "bk-hypr.sh: $*" >&2; exit 1; }
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

# Markers must be absent, or one begin followed by one end
check_markers() {
  awk -v b="$begin" -v e="$end" '
    $0 == b { if (n || open) bad = 1; open = 1; n++ }
    $0 == e { if (!open) bad = 1; open = 0 }
    END { exit (bad || open) }' "$1" || die "broken bk-omarchy markers in $1"
}
extract() { awk -v b="$begin" -v e="$end" '$0 == e { f = 0 } f { print } $0 == b { f = 1 }' "$1"; }

# Print file $1 with its marked block replaced by $2, or the block appended
with_block() {
  if grep -qxF -- "$begin" "$1"; then
    awk -v b="$begin" -v e="$end" -v src="$2" '
      $0 == b { print; while ((getline line < src) > 0) print line; skip = 1; next }
      $0 == e { skip = 0 }
      !skip { print }' "$1"
  else
    cat "$1"
    printf '\n%s\n' "$begin"
    cat "$2"
    printf '%s\n' "$end"
  fi
}

has_require() { grep -qE "^[[:space:]]*require\(\"hypr\.$1\"\)" "$2"; }

# Write into $work/new what each live file would look like after setup
plan() {
  mkdir -p "$work/new"
  local f main="$live/hyprland.lua"
  for f in "${own[@]}"; do
    [ -f "$repo/$f" ] || die "missing $repo/$f"
    cp "$repo/$f" "$work/new/$f"
  done
  for f in "${blocks[@]}"; do
    [ -f "$repo/$f.block" ] || die "missing $repo/$f.block"
    [ -f "$live/$f" ] || die "$live/$f not found; is this an Omarchy install?"
    check_markers "$live/$f"
    with_block "$live/$f" "$repo/$f.block" >"$work/new/$f"
  done
  [ -f "$main" ] || die "$main not found; is this an Omarchy install?"
  cp "$main" "$work/new/hyprland.lua"
  # snap.lua has to load before Omarchy's toggles
  if ! has_require snap "$main"; then
    grep -qx 'require("default.hypr.toggles")' "$main" ||
      die "add require(\"hypr.snap\") to $main by hand, then rerun"
    sed -i 's|^require("default.hypr.toggles")$|require("hypr.snap")\n&|' "$work/new/hyprland.lua"
  fi
  for f in dock-maximize raise-on-activate keep-floating; do
    has_require "$f" "$main" ||
      printf 'require("hypr.%s")\n' "$f" >>"$work/new/hyprland.lua"
  done
  # The user's own Browser entry wins over the packaged one, so start from it
  local source=$user_entry
  [ -f "$source" ] || source=$stock_entry
  if [ -f "$source" ]; then
    sed "s|^Exec=omarchy-launch-browser %U\$|Exec=$live/open-link.sh %U|" "$source" >"$work/new/$entry"
    grep -qxF "Exec=$live/open-link.sh %U" "$work/new/$entry" ||
      echo "note: unexpected Exec line in $source; links will not use open-link.sh" >&2
  else
    echo "note: $entry not found; links will not use open-link.sh" >&2
  fi
  # Omarchy's shell defaults set BROWSER, which terminal programs open links
  # with, bypassing the Browser entry
  if [ -f "$rc" ]; then cp "$rc" "$work/new/bashrc"; else : >"$work/new/bashrc"; fi
  grep -qE '^[^#]*export BROWSER=.*open-link\.sh' "$work/new/bashrc" || cat >>"$work/new/bashrc" <<'RC'

# Programs in the terminal open links with $BROWSER. Send them through the same
# handler as other apps, so the browser comes to the front.
[ -x "$HOME/.config/hypr/open-link.sh" ] && export BROWSER="$HOME/.config/hypr/open-link.sh"
RC
}

case ${1:-} in
  backup)
    mkdir -p "$repo"
    changed=0
    save() { # $1 = new content, $2 = name in config/
      cmp -s "$1" "$repo/$2" && return 0
      cp "$1" "$repo/$2"
      echo "backed up: $2"
      changed=$((changed + 1))
    }
    for f in "${own[@]}"; do
      if [ -f "$live/$f" ]; then save "$live/$f" "$f"; else echo "skipped (not found): $f"; fi
    done
    # Mirrored, so a workspace no longer saved is dropped from the repo too
    if compgen -G "$layouts/*.lua" >/dev/null; then
      mkdir -p "$repo/workspace-layouts"
      for f in "$layouts"/*.lua; do save "$f" "workspace-layouts/${f##*/}"; done
      for f in "$repo"/workspace-layouts/*.lua; do
        [ -f "$layouts/${f##*/}" ] && continue
        rm "$f"
        echo "removed: workspace-layouts/${f##*/}"
        changed=$((changed + 1))
      done
    else
      echo "skipped (none saved): workspace layouts"
    fi
    for f in "${blocks[@]}"; do
      if [ -f "$live/$f" ] && grep -qxF -- "$begin" "$live/$f"; then
        check_markers "$live/$f"
        extract "$live/$f" >"$work/block"
        save "$work/block" "$f.block"
      else
        echo "skipped (no marked block): $f"
      fi
    done
    echo "$changed item(s) updated in $repo"
    ;;
  setup)
    plan # checks everything before anything is changed
    saved=""
    changed=0
    for f in "${own[@]}" "${blocks[@]}" hyprland.lua; do
      cmp -s "$work/new/$f" "$live/$f" && continue
      if [ -e "$live/$f" ]; then
        if [ -z "$saved" ]; then
          mkdir -p "$backups"
          saved=$(mktemp -d "$backups/$(date +%Y%m%d-%H%M%S)-XXXX")
        fi
        cp "$live/$f" "$saved/$f"
      fi
      cp "$work/new/$f" "$live/$f"
      echo "set up: $f"
      changed=$((changed + 1))
    done
    chmod +x "$live/open-link.sh"
    # Layouts for other workspaces are left as they are
    for f in "$repo"/workspace-layouts/*.lua; do
      [ -f "$f" ] || continue
      name=${f##*/}
      cmp -s "$f" "$layouts/$name" && continue
      if [ -f "$layouts/$name" ]; then
        if [ -z "$saved" ]; then
          mkdir -p "$backups"
          saved=$(mktemp -d "$backups/$(date +%Y%m%d-%H%M%S)-XXXX")
        fi
        mkdir -p "$saved/workspace-layouts"
        cp "$layouts/$name" "$saved/workspace-layouts/$name"
      fi
      mkdir -p "$layouts"
      cp "$f" "$layouts/$name"
      echo "set up: workspace-layouts/$name"
      changed=$((changed + 1))
    done
    # Written only when it differs from what already applies
    current=$user_entry
    [ -f "$current" ] || current=$stock_entry
    if [ -f "$work/new/$entry" ] && ! cmp -s "$work/new/$entry" "$current"; then
      if [ -f "$user_entry" ]; then
        if [ -z "$saved" ]; then
          mkdir -p "$backups"
          saved=$(mktemp -d "$backups/$(date +%Y%m%d-%H%M%S)-XXXX")
        fi
        cp "$user_entry" "$saved/$entry"
      fi
      mkdir -p "$(dirname "$user_entry")"
      cp "$work/new/$entry" "$user_entry"
      echo "set up: $entry"
      changed=$((changed + 1))
    fi
    if ! cmp -s "$work/new/bashrc" "$rc"; then
      if [ -f "$rc" ]; then
        if [ -z "$saved" ]; then
          mkdir -p "$backups"
          saved=$(mktemp -d "$backups/$(date +%Y%m%d-%H%M%S)-XXXX")
        fi
        cp "$rc" "$saved/bashrc"
      fi
      cp "$work/new/bashrc" "$rc"
      echo "set up: .bashrc (open a new terminal to pick it up)"
      changed=$((changed + 1))
    fi
    echo "$changed file(s) changed"
    [ -z "$saved" ] || echo "Previous versions: $saved"
    if [ "$changed" != 0 ] && command -v hyprctl >/dev/null && hyprctl reload >/dev/null 2>&1; then
      errors=$(hyprctl configerrors)
      [ -z "$errors" ] || die "Hyprland reports config errors:
$errors"
      echo "Hyprland reloaded with no config errors."
    fi
    ;;
  diff)
    plan
    different=0
    for f in "${own[@]}" "${blocks[@]}" hyprland.lua; do
      diff -uN --label "live/$f" --label "after-setup/$f" "$live/$f" "$work/new/$f" || different=1
    done
    for f in "$repo"/workspace-layouts/*.lua; do
      [ -f "$f" ] || continue
      name=${f##*/}
      diff -uN --label "live/workspace-layouts/$name" --label "after-setup/workspace-layouts/$name" "$layouts/$name" "$f" || different=1
    done
    if [ -f "$work/new/$entry" ]; then
      current=$user_entry
      [ -f "$current" ] || current=$stock_entry
      diff -u --label "live/$entry" --label "after-setup/$entry" "$current" "$work/new/$entry" || different=1
    fi
    diff -uN --label "live/.bashrc" --label "after-setup/.bashrc" "$rc" "$work/new/bashrc" || different=1
    [ "$different" = 1 ] || echo "No differences."
    ;;
  *)
    die "usage: bash bk-hypr.sh backup|setup|diff"
    ;;
esac
