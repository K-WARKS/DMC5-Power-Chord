-- HIDE THE HUD, for recording clips. A small script of its own, for every character: reframework/autorun/hide_hud.lua. Not part of the mod.
-- F8 switches everything the game draws over the picture off and on again (health, orbs, style rank, lock-on, health bars, texts). In the pause menu it is always there. After every start of the game, or Reset Scripts, it is on.
local KEY, hidden, down, paused = 0x77, false, false, false
re.on_frame(function()
    local now = reframework:is_key_down(KEY); if now and not down then hidden = not hidden end; down = now
    if hidden then local ok, p = pcall(function() return sdk.get_managed_singleton("app.GameManager"):call("get_isPause") end); paused = ok and p == true end
end)
re.on_pre_gui_draw_element(function() return not hidden or paused end)
re.on_draw_ui(function() local c, v = imgui.checkbox("Hide the HUD (F8)", hidden); if c then hidden = v end end)
