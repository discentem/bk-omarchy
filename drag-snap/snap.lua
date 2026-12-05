-- Load the locally built titlebars (with edge snapping) in place of the packaged
-- add-on, only while it matches the installed Hyprland. Otherwise Omarchy's own
-- loads as usual. Must run before default.hypr.toggles in hyprland.lua.
local dir = os.getenv("HOME") .. "/.local/lib/omarchy-titlebars"
local packaged = "/usr/lib/omarchy-hyprland-titlebars/titlebars.so"

local function readable(path)
  local file = io.open(path, "r")
  if not file then return nil end
  local first = file:read("l")
  file:close()
  return first or ""
end

-- "built-for" holds the package the build was made against, e.g. hyprland-0.57.2-12.
local built_for = readable(dir .. "/built-for")
if built_for and readable("/var/lib/pacman/local/" .. built_for .. "/desc") and readable(dir .. "/titlebars.so") then
  local load = hl.plugin.load
  hl.plugin.load = function(path)
    if path ~= packaged then return load(path) end
    local result = load(dir .. "/titlebars.so")
    if hl.plugin.hyprbars then
      hl.config({ plugin = { hyprbars = { edge_snap = true } } })
      -- Titlebars on tiled windows too. A build loaded before this option
      -- existed stays in use until log out, so check before setting it.
      if hl.get_config("plugin.hyprbars.tiled_bars") ~= nil then
        hl.config({ plugin = { hyprbars = { tiled_bars = true } } })
      end
      -- What the maximize button does on a tiled window.
      if hl.get_config("plugin.hyprbars.tiled_maximize") ~= nil then
        hl.config({ plugin = { hyprbars = { tiled_maximize = "bash ~/.config/hypr/maximize.sh %WINDOW%" } } })
      end
    end
    return result
  end
end
