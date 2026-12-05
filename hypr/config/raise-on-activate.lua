-- An app asking to be activated (a link opened in the browser, say) gets focus
-- from focus_on_activate, but a floating window keeps its place in the stack and
-- can stay hidden under others. Bring it to the top as well. Remove the require
-- in hyprland.lua to turn this off.
hl.on("window.urgent", function(window)
  hl.timer(function()
    local active = hl.get_active_window()
    if window.floating and active and active.address == window.address then
      hl.dispatch(hl.dsp.window.alter_zorder({ mode = "top", window = window }))
    end
  end, { type = "oneshot", timeout = 20 })
end)
