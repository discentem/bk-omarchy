# Touch ID and deep sleep on the 13" M4 MacBook Air (J713), Omarchy Mac

How I got both working on my machine. The kernel already supports this board
([aurora-silicon/linux#457](https://github.com/aurora-silicon/linux/pull/457));
Omarchy's `omarchy-mac` package does not offer Touch ID on it. This folder
rebuilds that package with the J713 added.

**Experimental. Use at your own risk.** Touch ID lets the driver write to Secure
Enclave storage that macOS also uses. Back up macOS first and know your macOS
password. A bug there can cost macOS data; with FileVault on it can mean a DFU
restore.

## What it was tested with

| | |
|---|---|
| Mac | 13" M4 MacBook Air (J713), OS firmware 26.6.2 |
| Kernel | linux-aurora 7.3.0.aurora7-1 |
| Boot | omarchy-mac-boot 20261204-1, uboot-aurora 2026.07.aurora12-1 |
| Upstream | omarchy-mac 0.2.13, commit `de87dd6e8e1663acd6c2f1d1a47402b98bb29120` |
| Result | omarchy-mac 0.2.13-1.1 |

## What the patch changes

The code changes are not mine: they are `themartiano`'s open pull request
[omacom/omarchy-mac-pkgs#205](https://github.com/omacom/omarchy-mac-pkgs/pull/205),
unmerged when I used it.

[j713.diff](j713.diff) adds the J713 (SoC T8132) to the boards that rebuild their
sensor files from factory records, next to the 16" M4 Pro and Max:

- `touchid-eligibility`: allows the board;
- `touchid-enable`: builds its calibration and sensor root key;
- `touchid-root-key`: accepts the T8132 seal record;
- `disable-fingerprint`: removes the two J713 files again;
- tests and documentation to match.

The two sensor files, `mesacal-j713.bin` and `msrk-j713.bin`, are built on your
Mac from the factory records in `asahi/all_firmware.tar.gz` on its EFI partition.
They belong to that one Mac. **Do not copy or publish them.**

## Steps

1. Build, as your normal user. `makepkg` fetches the upstream commit, applies the
   patch and runs the package's tests:

       cd m4/touch-id
       makepkg --nodeps

2. Install it over the stock package:

       sudo pacman -U ./omarchy-mac-0.2.13-1.1-aarch64.pkg.tar.*

3. Check that the board is now accepted. This should print `available`:

       /usr/lib/omarchy-mac/touchid-eligibility

4. Set up the fingerprint from Omarchy's menu (Setup, Security, Fingerprint), or
   run `omarchy setup security fingerprint`. Read its warning before agreeing. It
   installs `fprintd` and `libfprint-git`, builds the sensor files and records
   your agreement in `/etc/omarchy-mac/touchid-on`.
5. Reboot if setup asks. If the deep sleep package had already loaded the driver
   read-only, Touch ID only turns on after a restart.
6. Enrol a finger and test it:

       fprintd-list "$USER"
       fprintd-verify

## Deep sleep

Suspend on this Mac needs the Secure Enclave driver, `apple_sep`, to be loaded
([aurora-silicon/linux#3465](https://github.com/aurora-silicon/linux/issues/3465)).

- **With Touch ID on**, Omarchy loads the driver at boot, and that is enough.
- **Without Touch ID**, the [m4-deep-sleep package](../deep-sleep/) loads it
  read-only.

Both can stay installed: the deep sleep service skips itself while
`/etc/omarchy-mac/touchid-on` exists.

Check after a suspend:

    cat /sys/power/mem_sleep                  # [deep] is selected
    journalctl -k -b | grep 'PM: suspend'     # entry (deep), then exit

Closing the lid suspends on battery. On external power or docked it does nothing.

## Tested and not tested

Tested:

- enrolling and matching a finger;
- one short deep sleep (about 6 seconds) with Touch ID on, and a match right
  after waking;
- a match after a restart;
- Touch ID in macOS afterwards;
- lid close on battery with Touch ID on, including a deep sleep of about two and
  a half hours: a match seconds after waking, and the battery gauge down less
  than half a percent (from nearly full, one run).

Seen once: a suspend failed because `phy_apple_atc` (the USB-C PHY) returned
error -16. It fell back to `s2idle`, which ended at once; the next deep sleep,
30 seconds later, worked.

Not tested:

- sleeps longer than that, such as overnight or days;
- turning it off again.

## Updates replace this package

A newer `omarchy-mac` from Omarchy will install over this build and drop the J713
changes, unless Omarchy has added the board by then. Check after updating:

    pacman -Q omarchy-mac
    /usr/lib/omarchy-mac/touchid-eligibility

If J713 is gone, apply the patch to the new upstream version: update `pkgver`,
`_commit` and `sha256sums` in the `PKGBUILD`, then build and install again. The
patch may not apply cleanly.

## Turn it off

Run `omarchy remove security fingerprint`, which deletes the fingerprints, the
agreement and the sensor files. Then reboot, and reinstall the stock package:

    sudo pacman -S omarchy-mac

The key store the driver created stays, and writes already made to the enclave are
not undone.

## Credits

The `PKGBUILD`, and the code the patch changes, come from
[omacom/omarchy-mac-pkgs](https://github.com/omacom/omarchy-mac-pkgs), under the
MIT [license](LICENSE).
