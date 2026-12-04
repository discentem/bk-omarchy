# USB-C monitor on the 13" M4 MacBook Air (J713), Omarchy Mac

The `m4-dp-alt-mode` package adds a device tree overlay that sets
`apple,dp-alt-mode` on both USB-C ports.

**This changes how the Mac boots. Use at your own risk.** The monitor works with
this overlay on my M4 MacBook Air (linux-aurora 7.3.0.aurora7, OS firmware
26.6.2).

## Install

Back up the boot images first:

    sudo sh -c 'mkdir -p /boot/efi/m4-usbc-boot-backup && cp /boot/efi/m1n1/boot.bin /boot/efi/m1n1/boot-ctxr.bin /boot/efi/m4-usbc-boot-backup/'

If Linux then will not start, open Terminal in macOS, mount the Linux EFI
partition (`diskutil list`, then `sudo diskutil mount <partition>`) and copy the
two files from `m4-usbc-boot-backup` back into `m1n1`. This recovery has not
been tested.

Download the `.pkg.tar.zst` and `SHA256SUMS` from the latest
[m4-dp-alt-mode release](https://github.com/discentem/bk-omarchy/releases) into
one folder, then:

    sha256sum -c SHA256SUMS
    sudo pacman -U ./m4-dp-alt-mode-*-any.pkg.tar.zst

The package is not signed. Installing it rebuilds the boot images. Check them
before rebooting:

    sudo env OMARCHY_BOOT_CHECK_ALLOW_PENDING_REBOOT=1 omarchy-apple-silicon-boot-check

### If you used the old script

It left a file that no package owns. Let the package take it over:

    sudo pacman -U --overwrite 'usr/lib/omarchy-mac-boot/dtb-overlays/t8132-j713/dp-alt-mode.dtbo' ./m4-dp-alt-mode-*-any.pkg.tar.zst

## Remove

    sudo pacman -R m4-dp-alt-mode

Do this once the kernel's own device tree has the property.

## Releasing

[release-please](https://github.com/googleapis/release-please) handles versions.
Merge `feat:` or `fix:` commits that touch `package/` into `main`, then merge the
release PR it opens. CI attaches the built package to that release. Do not edit
`pkgver` by hand.

The repository must allow this under Settings, Actions, General: "Allow GitHub
Actions to create and approve pull requests".
