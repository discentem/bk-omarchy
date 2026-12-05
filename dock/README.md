# dock

Additions to the Omarchy dock, with its look unchanged:

- Clicking a running app always brings its window forward, even for apps that
  would otherwise open a new one. Middle click still opens a new window.
- A window brought forward is never left covered: a tiled one under floating
  windows is floated. This part needs `hypr/bk-hypr.sh setup`.
- A green dot under apps with an open window (maximized ones included).
- A yellow dot under apps whose windows are all minimized.
- A section past a divider with one icon per minimized window, like macOS.

## Install

    bash install.sh

Undo with `bash install.sh --undo`.

It copies the stock dock into `~/.config/omarchy/plugins/` and patches the copy,
so dock updates from Omarchy do not reach it. After an update, run `--undo` and
install again to pick them up.

A plain `omarchy plugin clone omarchy.dock` loses the pinned apps and themed
icons, because a user plugin is not given the dock settings or the full app
library. The patch loads both itself.

## License

The patch modifies the dock from [Omarchy](https://github.com/omacom/omarchy);
its license applies to that code.
