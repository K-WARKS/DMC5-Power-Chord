-- WILD STOMP, TWOSOME STOMP AND FREE RIDE IN THE PAUSE MENU'S LIST OF SKILLS (app.ui3110GUI), the stomps on Gunslinger's page, Free Ride among the abilities. build.py puts this file into moves.lua as one function (T: what it takes from there); only in the private build. The way is that of Unlimited Blake Works' src/menu.lua.
-- An entry is a copy of one of Dante's own, so the game itself says whether he has it: Wild Stomp of Ebony Shot, which he has with the style, Twosome Stomp of Honeycomb Fire, which comes with level 4, Free Ride of Jump. The game makes the list anew each time out of copies.
-- The ids of texts are those of names that no menu shows (the same names a second time, SkillName_D_tagW_*); what the game writes for them is replaced. The two pages with the clips and pictures are ours (tools/build_menu.py), and so are those (tools/build_clip.py).
local T = ...
local guarded = T.guarded
local LIST, PAGES = "app.ui3110GUI", { "SkillMovieHolder_D_Gunslinger.pfb", "SkillMovieHolder_D_Abilities.pfb" }
local OURS = "Prefab/Menu/Thumbnail/Dante/PC_"
local SHOT, JUMP = "b1d06fe8-d79c-49a5-8612-3075408d19dc", "01e45e78-e3f1-401f-8594-d1b2d58380d3"      -- what he always has on Gunslinger's page and among the abilities
local SHOTS = { "5520f619-ab93-48ef-9391-5bc9930cfdac", "5aac9ad7-95fa-4eff-a47d-27278a928f34", "8d2da26d-1ce5-457e-af3e-a658737f4161", "2442d35f-e2ce-4ac7-89a4-da4b518b0a89", SHOT }
-- on: the switch in our menu; home: the page is the one with this entry; like: the entry copied, else that one; after: behind which it goes, the first of these that is there. Ids and texts: name, what it is, input
local MOVES = {
    { on = "ride", home = JUMP, after = { "6124fdeb-8038-40a9-8a0d-660e1e1b8b23", "8b63a7a1-fca5-4a85-8f1f-5dad7068d294", JUMP },      -- among the abilities, it isn't an action of the style (K): behind Enemy Step, else Kick Jump
      ids = { "b5d97f75-aae5-4d44-9e1e-dac2742132ac", "bace89c4-07ce-4eca-a827-b8caa8e54b52", "e5202ec6-b44d-40c6-817d-3f44006b64af" },
      "FREE RIDE", "Land on a downed enemy and ride it into\r\nthe others. Tilt <ICON ACT_LS> to steer, press\r\n<ICON ACT_BtnL> to spin and fire the equipped gun.", "In mid-air, hold <ICON ACT_BtnD> while landing on\r\na downed enemy" },
    { on = "stomp", home = SHOT, after = SHOTS,
      ids = { "377e78b6-498e-4e4d-b4d6-76d82392b0fb", "f7630253-2db3-4118-8040-3392db4df925", "241bd844-b6ae-4f9f-b897-b9c126776906" },
      "WILD STOMP", "Pin a downed enemy under your boot and\r\nunload into it, then kick it away into\r\nthe others.", "With Ebony & Ivory equipped:\r\nNext to a downed enemy, tap <ICON ACT_BtnR>\r\nrepeatedly" },
    { on = "stomp", home = SHOT, like = "a9cd7862-35da-42b3-be39-50fc5cd6489d", after = { "a9cd7862-35da-42b3-be39-50fc5cd6489d" },
      ids = { "3595a726-0ea9-4814-a6ab-f49eef5c64f7", "29228cf6-0eb5-4fb3-85d5-5f76e8920095", "56831b68-28ab-4807-870f-a7c7882ee244" },
      "TWOSOME STOMP", "During Wild Stomp, shoot the other\r\nenemies with your right gun.\r\nTilt <ICON ACT_LS> to change direction.", "With Ebony & Ivory equipped:\r\nTap <ICON ACT_BtnR> repeatedly during Wild\r\nStomp with other enemies around" },
}
local words = {}; for _, m in ipairs(MOVES) do for i, id in ipairs(m.ids) do words[id] = m[i] end end
local function put(o, at, id)                            -- the id of a text, written as it lies in memory
    local h = id:gsub("-", ""); local b = {}; for i = 1, 32, 2 do b[#b + 1] = tonumber(h:sub(i, i + 1), 16) end
    local function word(p, q, r, s) return b[p] | b[q] << 8 | b[r] << 16 | b[s] << 24 end
    o:write_dword(at, word(4, 3, 2, 1)); o:write_dword(at + 4, word(6, 5, 8, 7)); o:write_dword(at + 8, word(9, 10, 11, 12)); o:write_dword(at + 12, word(13, 14, 15, 16))
end
local function guid(x) return x:call("ToString()") end
local function find(list, id) for i = 0, list:call("get_Count") - 1 do local x = list:call("get_Item", i); if guid(x:get_field("NameID")) == id then return x, i end end end
local function fill(ui)
    if ui:get_field("playerID") ~= 1 then return end      -- app.PlayerID: Dante
    local pages = ui:get_field("categoryData"); if not pages then return end
    for i = 0, pages:call("get_Count") - 1 do
        local page = pages:call("get_Item", i); local list = page:get_field("DataList")
        if list then
            for _, m in ipairs(MOVES) do if T.on(m.on) and find(list, m.home) then
                local from, at = find(list, m.like or m.home), nil; page:set_field("TotalNum", page:get_field("TotalNum") + 1)
                for _, id in ipairs(m.after) do if not at then local _, k = find(list, id); at = k end end
                if from and at then
                    local x = sdk.create_instance("app.SkillInfo"):add_ref(); for o = 0x10, 0x4C, 4 do x:write_dword(o, from:read_dword(o)) end      -- SkillID, OpenType, Mission; then the three ids
                    for k, id in ipairs(m.ids) do put(x, 0x10 + 0x10 * k, id) end
                    list:call("Insert", at + 1, x); page:set_field("PossessNum", page:get_field("PossessNum") + 1)
                end
            end end
        end
    end
end
local function walk(c, f)                                -- everything under a panel
    while c do local t = c:get_type_definition(); f(c, t); if t:is_a("via.gui.TransformObject") then walk(c:call("get_Child"), f) end; c = c:call("get_Next") end
end
local function write(c) walk(c, function(x, t) if t:is_a("via.gui.Text") then local w = words[guid(x:call("get_MessageId"))]; if w then x:call("set_Message", sdk.create_managed_string(w)) end end end) end
local function after(name, f)                            -- f(menu, first argument) when one of its methods is done
    sdk.hook(sdk.find_type_definition(LIST):get_method(name), function(args) local st = thread.get_hook_storage(); st.ui, st.x = args[2], args[3] end, function(r)
        local st = thread.get_hook_storage(); guarded("list of skills, " .. name, function() f(sdk.to_managed_object(st.ui), st.x) end); return r
    end)
end
after("setupSkillData", fill)
after("setupSkillInfo", function(_, item) local i = sdk.to_managed_object(item); if i then write(i:call("get_Child")) end end)
after("updateMemo", function(ui) local p = ui:get_field("descPanel"); if p then write(p:call("get_Child")) end end)
sdk.hook(sdk.find_type_definition("app.SkillMovieManager"):get_method("requestReadyPrefab"), function(args)
    guarded("list of skills, clips", function()
        local l = sdk.to_managed_object(args[2]):get_field("MovieResoucePrefabList"); if not l then return end
        for i = 0, l:call("get_Count") - 1 do
            local had = l:call("get_Item", i); local path = had and had:call("get_Path") or ""
            for _, page in ipairs(PAGES) do if path ~= OURS .. page and path:sub(-#page) == page then local p = sdk.create_instance("via.Prefab"):add_ref(); p:call(".ctor"); p:call("set_Path", OURS .. page); l:call("set_Item", i, p) end end
        end
    end)
end, function(r) return r end)
-- The clips themselves. This menu only shows pictures; its rows are those of Customize (ui2015.gui) with a play state for the clip, but its layout takes the texture the clip is drawn into out of the row: it is put back, with the part of it that Customize shows. The game puts the pictures into all rows again in every frame: not while a clip plays.
-- Unlimited Blake Works does the same, for everybody, and so does this. The two may be there together: after half a second on a row Blake Works asks for its clip; this waits a few frames more and leaves the row alone if somebody has asked by then.
local WAIT, MORE, WIDE, HIGH = 0.5, 3, 320, 170          -- seconds; frames; as in ui2015.gui
local film, asking = nil, false                          -- { row, since, frames, theirs, asked, shown, screen }
local function rowOf(ui) return ui:get_field("categoryIndex") .. ":" .. ui:get_field("listIndex") end
after("doUpdate", function(ui)
    local movies = sdk.get_managed_singleton("app.SkillMovieManager"); local l, i = ui:get_field("listData"), ui:get_field("listIndex"); if not movies or not l then return end
    local row = rowOf(ui)
    if not film or film.row ~= row then
        if film and film.screen then film.screen:call("set_Visible", false) end
        film = { row = row, since = os.clock(), frames = 0 }
    elseif film.theirs then return
    elseif not film.asked then
        if os.clock() - film.since <= WAIT or not movies:get_field("MovieHolderList") or i < 0 or i >= l:call("get_Count") then return end
        film.frames = film.frames + 1; if film.frames <= MORE then return end
        film.asked, asking = true, true; local ok, e = pcall(movies.call, movies, "requestMoviePlay", l:call("get_Item", i):get_field("NameID")); asking = false; if not ok then error(e) end
    elseif not film.shown and movies:call("isMoviePlay") then
        film.shown = true; local screen = movies:get_field("MoviePlayer"):call("get_MovieTextureResource"); if not screen then error("the clip has no texture") end
        local item = ui:get_field("skillList"):call("get_SelectedItem"); if not item then return end
        walk(item:call("get_Child"), function(c, t)
            local name = c:call("get_Name")
            if name == "t_movie" and t:is_a("via.gui.Texture") then film.screen = c:add_ref(); c:call("setTexture", screen); c:call("set_U0", 0); c:call("set_V0", 0); c:call("set_U1", WIDE); c:call("set_V1", HIGH); c:call("set_Visible", true)
            elseif name == "c_movie" and t:is_a("via.gui.Control") then ui:call("setPlayState", c, sdk.create_managed_string("MOVIE"), 0) end
        end)
    end
end)
sdk.hook(sdk.find_type_definition("app.SkillMovieManager"):get_method("requestMoviePlay"), function() if film and not asking then film.theirs = true end end, function(r) return r end)
sdk.hook(sdk.find_type_definition(LIST):get_method("setupSkillThumbnail_Texture"), function(args)
    if film and film.shown and guarded("list of skills, pictures", function() return rowOf(sdk.to_managed_object(args[2])) == film.row end) then return sdk.PreHookResult.SKIP_ORIGINAL end
end, function(r) return r end)
sdk.hook(sdk.find_type_definition(LIST):get_method("doOnClose"), function() film = nil end, function(r) return r end)      -- the manager goes with the menu
