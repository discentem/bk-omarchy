-- On a floating workspace, a window that drops to tiled (the titlebar's tile
-- button, say) is floated again at once. Omarchy tags those windows and removes
-- the tag before it tiles them for a layout change or a move elsewhere, so
-- those are left alone, as are maximized and fullscreen windows. Remove the
-- require in hyprland.lua to turn this off.
local function stray(window)
  return not window.floating and (window.fullscreen or 0) == 0 and o.has_tag(window, "omarchy-floating-workspace")
end

hl.on("window.update_state", function(window)
  if not stray(window) then return end
  local address = window.address
  hl.timer(function()
    for _, w in ipairs(hl.get_windows()) do
      if w.address == address and stray(w) then
        hl.dispatch(hl.dsp.window.float({ action = "on", window = w }))
        hl.dispatch(hl.dsp.window.alter_zorder({ mode = "top", window = w }))
      end
    end
  end, { type = "oneshot", timeout = 50 })
end)
