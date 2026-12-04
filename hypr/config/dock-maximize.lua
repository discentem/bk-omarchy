-- Maximizing a window stops above the dock. A tiled window gets a wider bottom
-- gap while it is maximized. A floating one has no gaps to widen, and the stock
-- dock hides under a truly maximized window, so its maximize is undone and the
-- window is resized instead. Maximizing it again puts it back. Remove the
-- require in hyprland.lua to turn this off.
local DOCK = 56    -- height kept free at the bottom
local TITLEBAR = 32
local EDGE = 2     -- window border
local before = {}  -- address -> geometry to return to

-- "f[1]" matches a workspace only while it has a maximized window.
local gap = hl.get_config("general.gaps_out")
local function side(name)
  if type(gap) == "number" then return gap end
  return gap and gap[name] or 10
end
hl.workspace_rule({
  workspace = "f[1]",
  gaps_out = { top = side("top"), left = side("left"), right = side("right"), bottom = DOCK },
})

local function later(fn)
  hl.timer(fn, { type = "oneshot", timeout = 20 })
end

local function geometry(w)
  return { x = w.at.x, y = w.at.y, width = w.size.x, height = w.size.y }
end

local function set(w, g)
  hl.dispatch(hl.dsp.window.resize({ x = g.width, y = g.height, relative = false, window = w }))
  hl.dispatch(hl.dsp.window.move({ x = g.x, y = g.y, relative = false, window = w }))
end

local function target(w)
  local m = w.monitor
  local r = m.reserved or {}
  local top = o.has_tag(w, "omarchy-titlebar") and TITLEBAR or EDGE
  return {
    x = m.x + (r.left or 0) + EDGE,
    y = m.y + (r.top or 0) + top,
    width = math.floor(m.width / m.scale) - (r.left or 0) - (r.right or 0) - EDGE * 2,
    height = math.floor(m.height / m.scale) - (r.top or 0) - (r.bottom or 0) - top - DOCK,
  }
end

hl.on("window.fullscreen", function(window)
  later(function()
    if window.fullscreen ~= 1 or not window.floating then return end
    hl.dispatch(hl.dsp.window.fullscreen({ mode = "maximized", action = "unset", window = window }))
    later(function()
      local now, goal = geometry(window), target(window)
      local filled = math.abs(now.x - goal.x) < 3 and math.abs(now.y - goal.y) < 3
        and math.abs(now.width - goal.width) < 3 and math.abs(now.height - goal.height) < 3
      if filled then
        -- A reload forgets the saved size, so fall back to a centred one.
        local width, height = math.floor(goal.width * 0.64), math.floor(goal.height * 0.8)
        set(window, before[window.address] or {
          x = goal.x + math.floor((goal.width - width) / 2),
          y = goal.y + math.floor((goal.height - height) / 2),
          width = width,
          height = height,
        })
        before[window.address] = nil
      else
        before[window.address] = now
        set(window, goal)
      end
    end)
  end)
end)
