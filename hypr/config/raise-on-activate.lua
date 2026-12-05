-- A window asked for, from the dock or by an app (a link opened in the browser,
-- say), has to end up where it can be seen. focus_on_activate gives it the
-- keyboard but leaves a floating window where it was in the stack, and a tiled
-- one can never be raised above floating windows, so one that is covered is
-- floated first. Remove the require in hyprland.lua to turn this off.

local function overlaps(a, b)
  return a.at.x < b.at.x + b.size.x and b.at.x < a.at.x + a.size.x
    and a.at.y < b.at.y + b.size.y and b.at.y < a.at.y + a.size.y
end

local function covered(window)
  if not window.workspace then return false end
  for _, other in ipairs(hl.get_workspace_windows(tostring(window.workspace.id))) do
    if other.address ~= window.address and other.floating and overlaps(window, other) then
      return true
    end
  end
  return false
end

local function surface(window)
  if not window.floating then
    if (window.fullscreen or 0) ~= 0 or not covered(window) then return end
    hl.dispatch(hl.dsp.window.float({ action = "on", window = window }))
  end
  hl.dispatch(hl.dsp.window.alter_zorder({ mode = "top", window = window }))
end

-- After a moment, so the focus change or move that asked for it has landed. The
-- dock calls this through hyprctl eval.
function bk_surface(address, only_if_active)
  hl.timer(function()
    for _, window in ipairs(hl.get_windows()) do
      if window.address == address then
        local active = hl.get_active_window()
        if not only_if_active or (active and active.address == address) then surface(window) end
        return
      end
    end
  end, { type = "oneshot", timeout = 40 })
end

hl.on("window.urgent", function(window) bk_surface(window.address, true) end)
