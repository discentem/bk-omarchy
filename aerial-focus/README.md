# aerial-focus

A fix for the [Aerial](https://github.com/ReidenXerx/omarchy-aerial) window overview (three-finger swipe up) on Omarchy.

## The problem

Picking a window in the overview did not give it focus. It showed up on a scrolling workspace.

## The fix

When you pick a window, the overview now:

1. lets go of the keyboard,
2. focuses and raises the window while still covering the screen,
3. reads where the windows moved to,
4. closes, with the thumbnails landing in those positions,
5. focuses the window once more, in case closing moved the focus.

A first attempt only focused the window after the overview had closed. Focus worked, but the old view showed for a moment before scrolling to the picked window.

The likely cause is that focus set while the overview held the keyboard was lost when it closed. That was worked out from the code, not reproduced.

## Install

Install Aerial first, then:

    bash install.sh

To remove the fix:

    bash install.sh --undo

Updating Aerial may remove the fix; run the script again. The patch was made against Aerial commit `bd5ca11`.

The patch contains parts of Aerial, under its license in [LICENSE.omarchy-aerial](LICENSE.omarchy-aerial).
