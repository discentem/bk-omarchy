# bk-omarchy

My Omarchy customizations.

- [drag-snap](drag-snap/): drag a window to a screen edge to split or fill, with a preview, and title bar buttons (including maximize) on tiled windows too.
- [dock](dock/): status dots and a section for minimized windows in the Omarchy dock.
- [aerial-focus](aerial-focus/): make picking a window in the Aerial overview focus it.
- [m4](m4/): a package that enables a USB-C monitor on the 13" M4 MacBook Air. Changes how the Mac boots; read its README first.
- [m4/touch-id](m4/touch-id/): how I got Touch ID and deep sleep working on the 13" M4 MacBook Air. Writes to the Secure Enclave; read it first.
- [m4/deep-sleep](m4/deep-sleep/): a package that makes suspend work on the 13" M4 MacBook Air. Experimental; read its README first.
- [hypr](hypr/bk-hypr.sh): back up or set up my Hyprland customizations (`backup`, `setup`, `diff`), including keeping maximized windows clear of the dock and raising a window an app asks to activate, bringing the browser forward when a link is opened (Google Chrome only), Super+T for a new tab, and floating workspaces that stay floating (saved workspace layouts, no keys for cycling them). Snapping and the title bar buttons also need drag-snap.
- [pkgs](pkgs/bk-pkgs.sh): install the apps I added on top of Omarchy (`check` only lists them).
- [reboot-to-macos](reboot-to-macos/install.sh): a "Reboot to macOS" entry in the Omarchy menu, for one boot.

## Disclaimer

These customizations have worked well on my machine, and I hope they're useful on yours. Every setup is a little different, though, so please use them at your own risk: I can't take responsibility if something breaks. Do yourself a favor and make backups before trying anything.
