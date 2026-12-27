-- HIDE THE HUD, for recording clips. A small script of its own, for every character: reframework/autorun/hide_hud.lua. Not part of the mod.
-- F8 switches the HUD off and on again; in the pause menu everything is there. After every start of the game, or Reset Scripts, it is on.
-- 1) What the game draws flat over the picture (texts, lock-on, health bars) is left out. 2) The style's glass and letters and the health bar's frame are models, drawn another way. Every part of the HUD (app.HudBase) asks once a frame whether it may be seen (checkDrawParameter); the game says no while it is paused and in cutscenes, here it says no, too, and the part closes by its own animation
local KEY, hidden, down, paused = 0x77, false, false, false
local seen, since = {}, nil                              -- TEST: which parts there are and what became of them, 1.5 s after F8
local function off() return hidden and not paused end
sdk.hook(sdk.find_type_definition("app.HudBase"):get_method("checkDrawParameter"), function(args) thread.get_hook_storage().me = args[2] end, function(r)
    local ok, e = pcall(function()
        local me = sdk.to_managed_object(thread.get_hook_storage().me); if off() then me:call("set_IsDrawOK", false); me:set_field("dispTimer", 0.0) end
        if since then seen[me:get_type_definition():get_full_name()] = me end
    end)
    if not ok and not seen.error then seen.error = true; log.info("[hide_hud] error: " .. tostring(e)) end return r
end)
re.on_frame(function()
    local now = reframework:is_key_down(KEY); if now and not down then hidden = not hidden; since = os.clock() end; down = now
    if hidden then local ok, p = pcall(function() return sdk.get_managed_singleton("app.GameManager"):call("get_isPause") end); paused = ok and p == true end
    if since and os.clock() - since > 1.5 then
        for n, o in pairs(seen) do if n ~= "error" then local _, x = pcall(function() return string.format("may be seen %s, open %s, closed %s", tostring(o:call("get_IsDrawOK")), tostring(o:call("get_IsOpen")), tostring(o:call("get_IsClosed"))) end); log.info("[hide_hud] " .. (hidden and "off: " or "on: ") .. n .. ": " .. tostring(x)) end end
        seen, since = {}, nil
    end
end)
re.on_pre_gui_draw_element(function() return not off() end)
re.on_draw_ui(function() local c, v = imgui.checkbox("Hide the HUD (F8)", hidden); if c then hidden, since = v, os.clock() end end)
