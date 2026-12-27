-- HIDE THE HUD, for recording clips. A small script of its own, for every character: reframework/autorun/hide_hud.lua. Not part of the mod.
-- F8 switches everything the game draws over the picture off and on again (health, orbs, style rank, lock-on, health bars, texts). In the pause menu it is always there. After every start of the game, or Reset Scripts, it is on.
-- The glass, the style letters and the health bar's frame are models in the HUD's windows, drawn another way: so the windows themselves (via.gui.View) are hidden, too. Those hidden by the game are left alone.
local KEY, hidden, down, paused, n, ours = 0x77, false, false, false, 0, {}
local function off() return hidden and not paused end
local function look()                                    -- windows that have come since
    local scene = sdk.call_native_func(sdk.get_native_singleton("via.SceneManager"), sdk.find_type_definition("via.SceneManager"), "get_CurrentScene"); local all = scene and scene:call("findComponents(System.Type)", sdk.typeof("via.gui.GUI")); if not all then return end
    for i = 0, all:get_size() - 1 do pcall(function()
        local v = all:get_element(i):call("get_View"); if v and not ours[v:get_address()] and v:call("get_Visible") then ours[v:get_address()] = v:add_ref() end
    end) end
end
local function show(on) for _, v in pairs(ours) do pcall(v.call, v, "set_Visible", on) end end
re.on_frame(function()
    local now = reframework:is_key_down(KEY); if now and not down then hidden = not hidden end; down = now
    if hidden then local ok, p = pcall(function() return sdk.get_managed_singleton("app.GameManager"):call("get_isPause") end); paused = ok and p == true end
end)
re.on_pre_application_entry("LateUpdateBehavior", function()      -- the game has set up its HUD for this frame
    if off() then if n % 30 == 0 then pcall(look) end; n = n + 1; show(false) elseif next(ours) then show(true); ours, n = {}, 0 end
end)
re.on_script_reset(function() show(true) end)
re.on_pre_gui_draw_element(function() return not off() end)
re.on_draw_ui(function() local c, v = imgui.checkbox("Hide the HUD (F8)", hidden); if c then hidden = v end end)
