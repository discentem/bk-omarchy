#!/bin/bash
# Enable a USB-C (DisplayPort alt mode) monitor on the 13" M4 MacBook Air
# (J713) running Omarchy Mac.
#
#   bash enable-external-usb-c-monitor.sh --check   build and test only, no sudo
#   bash enable-external-usb-c-monitor.sh           back up boot files and install
#   bash enable-external-usb-c-monitor.sh --undo    remove the overlay
#
# It adds a device tree overlay that sets apple,dp-alt-mode on both USB-C PHYs,
# as aurora-silicon/linux commit 80208db does, then rebuilds the m1n1 boot image.
# THIS CHANGES HOW THE MAC BOOTS. Use at your own risk.
# Tested on my own M4 MacBook Air (linux-aurora 7.3.0.aurora6, OS firmware
# 26.6.2): install, --undo and reinstall worked, and the monitor came up.
#
# Before installing, the current boot images are saved to m4-usbc-boot-backup/ on
# the Linux EFI partition, with a restore script to run from macOS. That macOS
# restore script has NOT been tested.
set -euo pipefail

nodes=(/soc/phy@402a90000 /soc/phy@40aa90000)
overlay=/usr/lib/omarchy-mac-boot/dtb-overlays/t8132-j713/dp-alt-mode.dtbo
overlay_lib=/usr/lib/omarchy-mac/boot/dtb-overlays.sh
esp_mnt=/run/.system-efi

die() { echo "ERROR: $*" >&2; exit 1; }
# Section heading; bold only on a terminal
step() {
  local bold="" off=""
  if [ -t 1 ]; then bold=$'\e[1m' off=$'\e[0m'; fi
  printf '\n%s== %s ==%s\n\n' "$bold" "$*" "$off"
}

rebuild() {
  local log
  log="$work/update-m1n1.log"
  # The log keeps everything; only the routine mount message is hidden
  sudo update-m1n1 2>&1 | tee "$log" | sed '/^Mounted System ESP/d' || die "update-m1n1 failed. Do NOT reboot until this is fixed."
  if grep -q 'dtb-overlays:' "$log"; then
    die "the overlay was not applied cleanly (see above). Do NOT reboot until this is fixed."
  fi
}

# A mirror toggle left on would make an external monitor copy the laptop screen
mirror_off() {
  step "Display mirroring"
  echo "  Turning mirroring off, so an external monitor extends your desktop."
  if ! command -v omarchy >/dev/null || ! omarchy hyprland monitor internal mirror off; then
    echo "  Could not turn it off. Use one of the options below."
  fi
  cat <<'EOF'

  To mirror instead (with the monitor connected), pick one:
    Super+Ctrl+Alt+Delete    toggles between mirror and extend
    Super+Ctrl+D             display panel, choose Mirror
    omarchy hyprland monitor internal mirror on

  The setting is this file, which exists only while mirroring is on:
    ~/.local/state/omarchy/toggles/hypr/internal-monitor-mirror.lua
EOF
  step "Arrange your displays"
  cat <<'EOF'
  Open the display panel: press Super+Ctrl+D,
  or click the monitor icon in the top bar. There you can:
    - drag the screens to match your desk (Extend mode only)
    - choose Mirror or Extend
    - set scale, resolution and refresh rate
  Your choices are saved for each monitor.
EOF
}

mode=${1:-install}
case $mode in
  install | --check | --undo) ;;
  *) die "usage: $0 [--check|--undo]" ;;
esac
[ "$EUID" -ne 0 ] || die "run as your normal user; the script calls sudo itself"

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

if [ "$mode" = --undo ]; then
  sudo rm -f "$overlay"
  rebuild
  step "Installed status"
  echo "  Removed. Reboot when ready."
  exit 0
fi

tr '\0' '\n' </proc/device-tree/compatible | grep -qx apple,j713 ||
  die "this is only for the 13-inch M4 MacBook Air (J713)"
[ -r "$overlay_lib" ] || die "no Omarchy device tree overlay support (update omarchy-mac-boot)"

if ! command -v fdtoverlay >/dev/null || ! command -v dtc >/dev/null; then
  [ "$mode" = install ] || die "dtc is not installed (sudo pacman -S dtc)"
  sudo pacman -S --needed dtc
fi

# The newest kernel's device tree, which is the one update-m1n1 uses
modules=$(ls -d /lib/modules/*-ARCH | sort -rV | head -1)
dtb="$modules/dtbs/t8132-j713.dtb"
[ -f "$dtb" ] || die "$dtb not found"

has_flag() { fdtget -p "$1" "$2" | grep -qx apple,dp-alt-mode; }

if has_flag "$dtb" "${nodes[0]}" && has_flag "$dtb" "${nodes[1]}"; then
  echo "Your kernel's device tree already has apple,dp-alt-mode; no overlay is needed."
  [ ! -e "$overlay" ] || echo "Remove the old overlay with: bash $0 --undo"
  exit 0
fi

# Build the overlay and prove it on a copy
{
  printf '/dts-v1/;\n/plugin/;\n'
  for node in "${nodes[@]}"; do
    printf '&{%s} { apple,dp-alt-mode; };\n' "$node"
  done
} >"$work/overlay.dtso"
dtc -@ -I dts -O dtb -o "$work/overlay.dtbo" "$work/overlay.dtso"
fdtoverlay -i "$dtb" -o "$work/test.dtb" "$work/overlay.dtbo"
for node in "${nodes[@]}"; do
  has_flag "$work/test.dtb" "$node" || die "test failed: $node did not get the flag"
done
if [ "$mode" = --check ]; then
  echo "Dry run passed: the fix works on a spare copy. Nothing on your Mac was changed."
  exit 0
fi

if [ -e "$overlay" ]; then
  step "Installed status"
  echo "  Already installed. No boot files were changed."
  echo "  If you haven't rebooted since installing, reboot now."
  mirror_off
  step "If you need to"
  cat <<EOF
  Fix a dark monitor:  run with --undo, reboot, then run again
  Remove the fix:      run with --undo
EOF
  exit 0
fi

# Back up the boot images before changing them
step "1/2 Backup"
  cat >"$work/restore-linux-boot-from-macos.sh" <<'EOF'
#!/bin/bash
# Run from macOS only, if Linux will not boot:
#   sudo bash restore-linux-boot-from-macos.sh
# Puts back the boot images saved before the overlay was installed.
set -euo pipefail
[ "$(uname)" = Darwin ] || { echo "Run this from macOS."; exit 1; }
here="$(cd "$(dirname "$0")" && pwd)"
(cd "$here" && shasum -a 256 -c SHA256SUMS)
for f in "$here"/boot*.bin; do
  cp "$f" "$here/../m1n1/${f##*/}"
  cmp "$f" "$here/../m1n1/${f##*/}"
done
sync
echo "Restored. Start Linux, then run the enable script with --undo."
EOF

  esp_uuid=$(tr -d '\0' </proc/device-tree/chosen/asahi,efi-system-partition)
  sudo bash -c '
    set -e
    . /usr/share/asahi-scripts/functions.sh
    mount_sys_esp "$1" >/dev/null
    trap "umount $1" EXIT
    dest="$1/m4-usbc-boot-backup"
    free=$(df --output=avail -k "$1" | tail -1)
    # An earlier backup is replaced below, so its space counts as free
    for f in "$dest"/boot*.bin; do
      if [ -f "$f" ]; then free=$((free + $(du -k "$f" | cut -f1))); fi
    done
    [ "$free" -ge 61440 ] || { echo "ERROR: less than 60 MB free on the EFI partition" >&2; exit 1; }
    mkdir -p "$dest"
    rm -f "$dest"/boot*.bin
    for f in "$1"/m1n1/boot.bin "$1"/m1n1/boot-ctxr.bin; do
      [ -f "$f" ] || continue
      cp "$f" "$dest/"
      cmp "$f" "$dest/${f##*/}"
    done
    (cd "$dest" && sha256sum boot*.bin >SHA256SUMS)
    cp "$2/restore-linux-boot-from-macos.sh" "$dest/"
    sync
  ' _ "$esp_mnt" "$work"

  esp_name=$(lsblk -dno LABEL "/dev/disk/by-partuuid/$esp_uuid" 2>/dev/null || true)
  cat <<EOF
  Saved a copy of your current boot files, in case Linux will not start.

  +--------------------------------------------------------------+
  | EMERGENCY ONLY - do not run now. Save these on your phone.   |
  +--------------------------------------------------------------+
  If Linux will not boot, start macOS, open Terminal and run:

    sudo diskutil mount $esp_uuid
    sudo bash "/Volumes/${esp_name:-<EFI volume>}/m4-usbc-boot-backup/restore-linux-boot-from-macos.sh"

  If the file is not found, run: ls /Volumes
EOF

step "2/2 Install"
read -rp "Install the overlay and rebuild the boot image? Type yes: " answer
[ "$answer" = yes ] || { echo "Not installed."; exit 1; }

sudo install -Dm644 "$work/overlay.dtbo" "$overlay"
rebuild
for node in "${nodes[@]}"; do
  has_flag /run/omarchy-dtb-overlays/t8132-j713.dtb "$node" ||
    die "the rebuilt device tree is missing the flag. Run: bash $0 --undo"
done

step "Installed status"
echo "  Installed just now. Reboot to activate it."
mirror_off

step "Done - next steps"
cat <<'EOF'
  1. Reboot.
  2. Plug in the monitor (try the other port if it stays dark).
  3. Press Super+Ctrl+D to arrange them (see above).
EOF
