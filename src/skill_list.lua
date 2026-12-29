-- WILD STOMP, TWOSOME STOMP AND FREE RIDE IN THE GAME'S OWN MENUS: the pause menu's list of skills (app.ui3110GUI) and Nico's reports in the gallery (app.ui5010GUI), the stomps on Gunslinger's page, Free Ride among the abilities; Free Ride in Customize (app.ui2027GUI), too, where the stomps are part of the style. build.py puts this file into moves.lua as one function (T: what it takes from there); only in the private build. The way is that of Unlimited Blake Works' src/menu.lua.
-- An entry is a copy of one of Dante's own, so the game itself says whether he has it: Wild Stomp of Ebony Shot, which he has with the style, Twosome Stomp of Honeycomb Fire, which comes with level 4, Free Ride of Jump. The game makes the list anew each time out of copies.
-- The ids of texts are those of names that no menu shows (the same names a second time, SkillName_D_tagW_*); what the game writes for them is replaced. The two pages with the clips and pictures are ours (tools/build_menu.py), and so are those (tools/build_clip.py).
local T = ...
local guarded = T.guarded
local LIST, GALLERY, SHOP, PAGES = "app.ui3110GUI", "app.ui5010GUI", "app.ui2027GUI", { "SkillMovieHolder_D_Gunslinger.pfb", "SkillMovieHolder_D_Abilities.pfb" }
local OURS, DANTE = "Prefab/Menu/Thumbnail/Dante/PC_", 1      -- app.PlayerID
local SHOT, JUMP = "b1d06fe8-d79c-49a5-8612-3075408d19dc", "01e45e78-e3f1-401f-8594-d1b2d58380d3"      -- what he always has on Gunslinger's page and among the abilities
local SHOTS = { "5520f619-ab93-48ef-9391-5bc9930cfdac", "5aac9ad7-95fa-4eff-a47d-27278a928f34", "8d2da26d-1ce5-457e-af3e-a658737f4161", "2442d35f-e2ce-4ac7-89a4-da4b518b0a89", SHOT }
-- on: the switch in our menu; owned: listed also when it is off, as the game does with a skill taken off in Customize; home: the page is the one with this entry; like: the entry copied, else that one; after: behind which it goes, the first of these that is there. Ids and texts: name, what it is, input
local MOVES = {
    { on = "ride", owned = true, home = JUMP, after = { "6124fdeb-8038-40a9-8a0d-660e1e1b8b23", "8b63a7a1-fca5-4a85-8f1f-5dad7068d294", JUMP },      -- among the abilities, it isn't an action of the style (K): behind Enemy Step, else Kick Jump
      ids = { "b5d97f75-aae5-4d44-9e1e-dac2742132ac", "bace89c4-07ce-4eca-a827-b8caa8e54b52", "e5202ec6-b44d-40c6-817d-3f44006b64af" },
      "FREE RIDE", "Land on a downed enemy and ride it into\r\nthe others. Tilt <ICON ACT_LS> to steer, press\r\n<ICON ACT_BtnL> to spin and fire the equipped gun.\r\nWorks on:\r\nHell Caina\r\nHell Antenora\r\nHell Judecca\r\nEmpusa, Red Empusa\r\nScudo Angelo, Proto Angelo\r\nBaphomet",      -- those of KINDS in free_ride.lua; an eleventh line would run into "Command" below
      "In mid-air, hold <ICON ACT_BtnD> while landing on\r\na downed enemy" },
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
local function guid(x)                                   -- by what lies in memory: Guid.ToString gives garbage here in REFramework from 2026-05-24 to 11-17
    local a, b, c, d = x:read_dword(0), x:read_dword(4), x:read_dword(8), x:read_dword(12)
    return string.format("%08x-%04x-%04x-%02x%02x-%02x%02x%02x%02x%02x%02x", a, b & 0xFFFF, b >> 16, c & 255, c >> 8 & 255, c >> 16 & 255, c >> 24, d & 255, d >> 8 & 255, d >> 16 & 255, d >> 24)
end
local function find(list, id) for i = 0, list:call("get_Count") - 1 do local x = list:call("get_Item", i); if guid(x:get_field("NameID")) == id then return x, i end end end
-- ours into the list of a page; told(is it there now) for each that belongs on it
local function add(list, told)
    for _, m in ipairs(MOVES) do if (m.owned or T.on(m.on)) and find(list, m.home) then
        local from, at = find(list, m.like or m.home), nil
        for _, id in ipairs(m.after) do if not at then local _, k = find(list, id); at = k end end
        if from and at then
            local x = sdk.create_instance("app.SkillInfo"):add_ref(); for o = 0x10, 0x4C, 4 do x:write_dword(o, from:read_dword(o)) end      -- SkillID, OpenType, Mission; then the three ids
            for k, id in ipairs(m.ids) do put(x, 0x10 + 0x10 * k, id) end
            list:call("Insert", at + 1, x)
        end
        if told then told(from and at) end
    end end
end
local function fill(ui)
    if ui:get_field("playerID") ~= DANTE then return end
    local pages = ui:get_field("categoryData"); if not pages then return end
    for i = 0, pages:call("get_Count") - 1 do
        local page = pages:call("get_Item", i); local list = page:get_field("DataList")
        if list then add(list, function(has) page:set_field("TotalNum", page:get_field("TotalNum") + 1); if has then page:set_field("PossessNum", page:get_field("PossessNum") + 1) end end) end
    end
end
local function walk(c, f)                                -- everything under a panel
    while c do local t = c:get_type_definition(); f(c, t); if t:is_a("via.gui.TransformObject") then walk(c:call("get_Child"), f) end; c = c:call("get_Next") end
end
-- A description's box (500 x 336, layout ui0030) holds ten lines, just; what it doesn't hold goes to a page that is never shown. A long one gets a little more, so that its last line can't get lost
local function room(x) local z = ValueType.new(sdk.find_type_definition("via.Size")); z:set_field("w", 500.0); z:set_field("h", 360.0); x:call("set_RegionSize", z) end
local function write(c) walk(c, function(x, t) if t:is_a("via.gui.Text") then
    local w = words[guid(x:call("get_MessageId"))]; if w then if select(2, w:gsub("\n", "")) > 7 then guarded("list of skills, room", room, x) end; x:call("set_Message", sdk.create_managed_string(w)) end
end end) end
local function after(menu, name, f)                      -- f(menu, first argument) when one of its methods is done
    sdk.hook(sdk.find_type_definition(menu):get_method(name), function(args) local st = thread.get_hook_storage(); st.ui, st.x = args[2], args[3] end, function(r)
        local st = thread.get_hook_storage(); guarded("list of skills, " .. name, function() f(sdk.to_managed_object(st.ui), st.x) end); return r
    end)
end
local function under(c) if c then write(c:call("get_Child")) end end
after(LIST, "setupSkillData", fill)
after(LIST, "setupSkillInfo", function(_, item) under(sdk.to_managed_object(item)) end)
after(LIST, "updateMemo", function(ui) under(ui:get_field("descPanel")) end)

-- The gallery makes its pages out of a list of all skills (registerCategoryData, one page at a time) and asks for each whether he has it. Ours are in that list only while it does so
sdk.hook(sdk.find_type_definition(GALLERY):get_method("registerCategoryData"), function(args)
    local st = thread.get_hook_storage(); st.list = nil
    guarded("gallery", function() local list = sdk.to_managed_object(args[4]):get_field("DataList"); if list then st.list = list; add(list) end end)
end, function(r)
    local list = thread.get_hook_storage().list
    if list then guarded("gallery, after it", function() for _, m in ipairs(MOVES) do local _, i = find(list, m.ids[1]); if i then list:call("RemoveAt", i) end end end) end
    return r
end)
after(GALLERY, "updateMenuLabel", function(ui) under(ui:get_field("SkillItem_List")) end)
after(GALLERY, "updateExplanationText", function(ui) local l = ui:get_field("c_PreviewPanel_List"); if l then under(l:call("get_Item", 7)) end end)      -- 7: the one that method writes into

-- Customize lists what is or was for sale. Free Ride is his from the start, so nothing is to be bought, only to be taken off and put on again: that is our menu's switch. Its id is one that the game doesn't have (Blake Works has 900 to 916); whoever asks for it (app.UserCapabilityManager) gets the answer from here, and a save never holds anything of it
local RIDE, ENEMY_STEP, EQUIP = 950, 202, 3               -- app.menu.SkillMemory.Access.Equip
local manager = sdk.find_type_definition("app.UserCapabilityManager")
local lines, asked = 0, nil; local function log(fmt, ...) lines = lines + 1; if lines <= 60 then T.say("log, Customize: " .. fmt, ...) end end      -- TEST LOG
local function mine(args) return sdk.to_int64(args[3]) & 0xFFFFFFFF == RIDE end
local function change(to) return function(args)
    if not mine(args) then return end
    if sdk.to_int64(args[2]) & 0xFFFFFFFF == EQUIP then guarded("Customize, switch", T.set, "ride", to) end return sdk.PreHookResult.SKIP_ORIGINAL
end end
sdk.hook(manager:get_method("checkSkillMemory"), change(true), function(r) return r end)
sdk.hook(manager:get_method("resetSkillMemory"), change(false), function(r) return r end)
sdk.hook(manager:get_method("isCheckSkillMemory"), function(args)
    local st = thread.get_hook_storage(); st.has = nil; if not mine(args) then return end
    st.has = (sdk.to_int64(args[2]) & 0xFFFFFFFF ~= EQUIP or T.on("ride")) and 1 or 0; asked = sdk.to_int64(args[2]) & 0xFFFFFFFF; return sdk.PreHookResult.SKIP_ORIGINAL
end, function(r)
    local st = thread.get_hook_storage(); local has = st and st.has; if asked then log("asked for %d, answer %s, the game's was %s", asked, tostring(has), tostring(sdk.to_int64(r))); asked = nil end      -- TEST LOG
    return has and sdk.to_ptr(has) or r
end)
local function offer(ui)
    if ui:get_field("playerID") ~= DANTE then return end
    local all = ui:get_field("SellSkillData"); local pages = all and all:call("get_Count") > DANTE and all:call("get_Item", DANTE):get_field("CategoryList"); if not pages then return end
    for i = 0, pages:call("get_Count") - 1 do
        local page = pages:call("get_Item", i); local goods = page:get_field("Category") == 0 and page:get_field("PriceList")      -- 0: the abilities
        if goods and not find(goods, MOVES[1].ids[1]) then
            local from, at; for k = 0, goods:call("get_Count") - 1 do local x = goods:call("get_Item", k); if x:get_field("SkillID") == ENEMY_STEP then from, at = x, k end end; if not from then error("Enemy Step isn't for sale") end
            local x = sdk.create_instance("app.SkillPriceParameter"):add_ref(); for o = 0x10, 0x5C, 4 do x:write_dword(o, from:read_dword(o)) end
            x:set_field("SkillID", RIDE); x:set_field("IsCanTry", false); for k, id in ipairs(MOVES[1].ids) do put(x, 0x20 + 0x10 * k, id) end
            goods:call("Insert", at + 1, x)
            log("put in at %d of %d, SkillID %d (Enemy Step's %d), found again: %s", at + 1, goods:call("get_Count"), x:read_dword(0x18), from:read_dword(0x18), tostring(find(goods, MOVES[1].ids[1]) ~= nil))      -- TEST LOG
        end
    end
end
sdk.hook(sdk.find_type_definition(SHOP):get_method("updateSkillCategoryList"), function(args) guarded("Customize", function() offer(sdk.to_managed_object(args[2])) end) end, function(r) return r end)
sdk.hook(sdk.find_type_definition(SHOP):get_method("setupSkillInfo"), function(args) guarded("log", function() local x = sdk.to_managed_object(args[4]); if x and x:read_dword(0x2C) > 0 and guid(x:get_field("NameID")) == MOVES[1].ids[1] then log("its row is made, SkillID %d", x:read_dword(0x18)) end end) end, function(r) return r end)      -- TEST LOG
after(SHOP, "setupSkillInfo", function(ui, item) if ui:get_field("playerID") == DANTE then under(sdk.to_managed_object(item)) end end)
for _, name in ipairs({ "updateMemo", "updateSkillCommandMemo" }) do after(SHOP, name, function(ui) if ui:get_field("playerID") == DANTE then under(ui:get_field("descPanel")); under(ui:get_field("memoPanel")) end end) end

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
after(LIST, "doUpdate", function(ui)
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
