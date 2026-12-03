# drag-snap

macOS-style drag-to-edge snapping for floating windows on Omarchy.

- Drag a title bar to the left or right edge to fill that half.
- Drag it to the top to fill the screen (title bar stays).
- An outline previews where the window will land.
- Drag a snapped window away to get its old size back.

It is a patch to [omarchy-hyprland-titlebars](https://github.com/omacom/omarchy-hyprland-titlebars)
v0.7.2 plus a small Omarchy shell plugin that draws the outline.
Tested on Hyprland 0.57.2, aarch64.

## Install

    ./install.sh

Needs git, cmake, a C++ compiler and the Hyprland headers. Log out and back in afterwards.

## After a Hyprland update

The packaged titlebars load instead, without snapping. Run `./install.sh` again.
The patch may need updating if Hyprland's internals changed. While this build is
in use, upstream titlebar updates do not reach you.

## Turn it off or recover

From a text console (Ctrl+Alt+F3) if the desktop is unusable:

    mv ~/.local/lib/omarchy-titlebars ~/.local/lib/omarchy-titlebars.off
    reboot

With a working desktop, run the same `mv`, then:

    omarchy plugin disable bk.snap-preview
    hyprctl reload

## Related upstream work

Similar features are proposed in omacom/omarchy#19513 and #19405. Prefer those once merged.

## Licenses

The patch modifies code under the licenses in `LICENSE.hyprbars` (BSD-3-Clause)
and `LICENSE.omarchy-titlebars` (MIT).
