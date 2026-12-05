# Deep sleep on the 13" M4 MacBook Air (J713), Omarchy Mac

Without the Secure Enclave driver (`apple_sep`), suspend wakes at once and logs
`refused: SEP has no prepared irreversible sleep request`. This package loads
the driver at each boot with its storage read-only. See
[aurora-silicon/linux#3465](https://github.com/aurora-silicon/linux/issues/3465).

**Experimental. Use at your own risk.** The driver talks to the Secure Enclave,
which macOS also uses. Back up your macOS data first.

Tested on a J713, linux-aurora 7.3.0.aurora7, after loading the driver by hand
with the same options: a short deep sleep with key-press wake, and a lid close
that slept for about 42 minutes. Not tested: this package loading the driver at
boot, battery drain, an external monitor.

## How it is built

[PKGBUILD](PKGBUILD) packages [one systemd unit](m4-deep-sleep.service);
nothing is compiled. [CI](../../.github/workflows/m4-dp-alt-mode.yml) runs
`makepkg` on pull requests and attaches the package to each release.

## Install

Download the `.pkg.tar.zst` and `SHA256SUMS` from the latest
[m4-deep-sleep release](https://github.com/discentem/bk-omarchy/releases) into
one folder, then:

    sha256sum -c SHA256SUMS
    sudo pacman -U ./m4-deep-sleep-*-any.pkg.tar.zst

The package is not signed. Before the first release, run `makepkg` in this
folder instead.

Reboot, then check that the log says `writes disabled` and suspend:

    journalctl -k -b | grep 'writes disabled'
    systemctl suspend

## Remove

    sudo pacman -R m4-deep-sleep

Then reboot.

With [Touch ID](../touch-id/) on, this service skips itself.
