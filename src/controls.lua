-- A character's Controls screen with a mod's own actions. Shared by K's DMC5 mods: the same file everywhere, only the spec differs (see the end of this comment).
-- The game's own button menu does the work: rows, rebinding, icons, the warning for two rows on one button, saving. What it shows is the character's list in the save
-- (app.config.KeyAssign for the pad, KeyboardAssign for keys and mouse; Link{ID, GameAction, Default, Button / Key}), and the pad follows that list.
-- Two layouts: the mod's (while spec.wanted() is true) and the player's own vanilla one. The save holds the one in use, spec.file the other; switching swaps them.
-- Rules, all from the game's code (docs/NATIVE_NOTES.md, 4c):
--   * Only a link's place in the list and its button are changed. ID and Default stay: other parts of the game find an action by them (texts, the pause menu's overview).
--     So whether a list is the mod's is seen by its order.
--   * Row names and their descriptions go by position: the i-th text after the character's first one. Here each row gets the texts of the action that is on it.
--   * The pause menu's overview names a button by its action's Default, so renamed actions get their name written there afterwards.
-- spec: tag, player (app.PlayerID), file, wanted() -> bool, first = { mData1, mData2, mData3 } of the character's first row text, text = { GameAction = its text after the first },
--   names = { GameAction = "OUR NAME" }, first_desc and descs = the same for the descriptions (their texts are in the order of the names);
--   a description can be a function(icon, iconOf): icon(GameAction) and iconOf(pad button) give the icon tag of what is bound now, on the keyboard's page the key's; order = { GameActions, top to bottom; what isn't in it follows as the game has it },
--   defaults = { pad = { GameAction = button }, keys = { GameAction = key } } (only what differs from the game's),
--   first_layout(kind, now, default) -> { GameAction = button or key }: the mod's layout for a save that has never had it (kind "pad" / "keys"; both tables by GameAction)
-- returns { ready() -> the pad's list is the mod's, sync() -> switch at once after wanted() has changed }
return function(spec)
    local PAD  = { name = "pad",  field = "Button", get = "getKeyAssignArray",      class = "app.config.KeyAssign",      menu = "KeyAssignList" }
    local KEYS = { name = "keys", field = "Key",    get = "getKeyBoardAssignArray", class = "app.config.KeyboardAssign", menu = "KeyboardAssignList" }
    local BOTH = { PAD, KEYS }

    local failed = {}
    local function guarded(what, f, ...)
        local ok, e = pcall(f, ...)
        if not ok and not failed[what] then failed[what] = true; log.info("[" .. spec.tag .. " controls] " .. what .. " error: " .. tostring(e)) end
        return ok and e
    end

    -- the layouts not in use: { vanilla = { pad = { ["0"] = 16, ... }, keys = {...} }, ours = {...} }
    local store = json.load_file(spec.file)
    if type(store) ~= "table" then store = {} end
    if type(store.vanilla) ~= "table" then store.vanilla = {} end
    if type(store.ours) ~= "table" then store.ours = {} end
    local function save() json.dump_file(spec.file, store) end

    -- lists
    local function links(ka)
        local list = ka and ka:get_field("LinkList"); local t = {}
        for i = 0, (list and list:call("get_Count") or 0) - 1 do local l = list:call("get_Item", i); if l then t[#t + 1] = l end end
        return t, list
    end
    local function isOurs(t)
        for i, ga in ipairs(spec.order) do if not t[i] or t[i]:get_field("GameAction") ~= ga then return false end end
        return true
    end
    local function read(t, field) local r = {}; for _, l in ipairs(t) do r[l:get_field("GameAction")] = l:get_field(field) & 0xFFFFFFFF end return r end
    local function toStore(map) local r = {}; for ga, b in pairs(map) do r[tostring(ga)] = b end return r end
    local function fromStore(map) if type(map) ~= "table" then return nil end local r = {}; for ga, b in pairs(map) do r[tonumber(ga)] = b end return next(r) and r or nil end
    local function write(t, field, map) for _, l in ipairs(t) do local b = map[l:get_field("GameAction")]; if b then l:set_field(field, b) end end end
    local function reorder(t, list)
        local by, done, sorted = {}, {}, {}
        for _, l in ipairs(t) do by[l:get_field("GameAction")] = l end
        for _, ga in ipairs(spec.order) do if by[ga] then sorted[#sorted + 1] = by[ga]; done[ga] = true end end
        for _, l in ipairs(t) do if not done[l:get_field("GameAction")] then sorted[#sorted + 1] = l end end
        list:call("Clear"); for _, l in ipairs(sorted) do list:call("Add", l) end
    end
    local function saved(s) local m = sdk.get_managed_singleton("app.SaveDataManager"); return m and m:call(s.get, spec.player) end

    -- vanilla list -> the mod's; explicit: the player switched it on just now
    local function toOurs(ka, s, explicit)
        local t, list = links(ka); if #t == 0 or isOurs(t) then return false end
        local now, default = read(t, s.field), read(t, "Default")
        local own = false; for ga, b in pairs(now) do if b ~= default[ga] then own = true end end
        -- a list of plain defaults can be the one from before the save was read: it doesn't replace what was put away earlier
        if explicit or own or not store.vanilla[s.name] then store.vanilla[s.name] = toStore(now) end
        write(t, s.field, fromStore(store.ours[s.name]) or spec.first_layout(s.name, now, default)); reorder(t, list); save()
        return true
    end
    -- the mod's -> vanilla: the game's own list with the player's own buttons on it
    local plain = false                                  -- the game's init as it is
    local function toVanilla(ka, s)
        local t = links(ka); if #t == 0 or not isOurs(t) then return false end
        store.ours[s.name] = toStore(read(t, s.field)); save()
        plain = true; local ok, e = pcall(function() ka:call("init") end); plain = false; if not ok then error(e) end
        write(links(ka), s.field, fromStore(store.vanilla[s.name]) or {})
        return true
    end

    -- 1) the game's defaults (new save, the menu's default button): after its own init, in the mod's order and with the mod's defaults
    for _, s in ipairs(BOTH) do
        sdk.hook(sdk.find_type_definition(s.class):get_method("init"), function(args) thread.get_hook_storage().ka = args[2] end, function(r)
            local ka = sdk.to_managed_object(thread.get_hook_storage().ka)
            if not plain and spec.wanted() and ka and ka:get_field("TargetID") == spec.player then
                guarded("defaults", function() local t, list = links(ka); if #t > 0 then write(t, s.field, spec.defaults[s.name]); reorder(t, list) end end)
            end
            return r
        end)
    end

    -- 2) the save: looked at once a second (a save can be read at any time), never while the options are open
    local open, closed, next_, ready = false, false, 0, false
    local function sync(explicit)
        if open then return end
        guarded("save", function()
            local changed = false
            for _, s in ipairs(BOTH) do
                local ka = saved(s)
                if ka then
                    if spec.wanted() then if toOurs(ka, s, explicit) then changed = true end elseif toVanilla(ka, s) then changed = true end
                    if closed and spec.wanted() then store.ours[s.name] = toStore(read(links(ka), s.field)); save() end      -- the player may have changed it
                end
            end
            closed = false
            local p = saved(PAD); ready = spec.wanted() and p ~= nil and isOurs((links(p)))
            if changed then
                local g = sdk.get_managed_singleton("app.GameManager"); if g then g:call("updatePlayerPadInput") end
                log.info("[" .. spec.tag .. " controls] " .. (spec.wanted() and "the mod's layout" or "the vanilla layout") .. " put in")
            end
        end)
    end
    re.on_application_entry("UpdateBehavior", function()
        if os.clock() < next_ then return end
        next_ = os.clock() + 1.0; sync(false)
    end)

    local page = PAD                                     -- which of the two pages is shown
    -- 3) the options menu: open or not, and its own copies of the lists (made with the game's defaults when it opens; it counts its rows from them)
    local UI = sdk.find_type_definition("app.ui4000GUI")
    sdk.hook(UI:get_method("doOnOpen"), function() open = true end, function(r) return r end)
    sdk.hook(UI:get_method("doOnClose"), function() open, closed = false, true end, function(r) return r end)
    for _, name in ipairs({ "setupKeyConfigList", "setupKeyboardConfigList" }) do
        sdk.hook(UI:get_method(name), function(args)
            open = true
            if not spec.wanted() then return end
            guarded("menu lists", function()
                page = name == "setupKeyConfigList" and PAD or KEYS
                local ui = sdk.to_managed_object(args[2])
                for _, s in ipairs(BOTH) do
                    local all = ui:get_field(s.menu)
                    for i = 0, (all and all:call("get_Count") or 0) - 1 do
                        local ka = all:call("get_Item", i)
                        if ka and ka:get_field("TargetID") == spec.player then
                            local t, list = links(ka)
                            if #t > 0 and not isOurs(t) then
                                local own = links(saved(s)); write(t, s.field, isOurs(own) and read(own, s.field) or spec.defaults[s.name]); reorder(t, list)
                            end
                        end
                    end
                end
            end)
        end, function(r) return r end)
    end

    -- 4) the rows' names and descriptions: MenuBase.setMessageId(text, id, offset); its other form calls this one. Other mods may hook it, too: this one's storage has its own name
    local key = "controls" .. spec.player
    local function rowAction(i)                          -- keyboard and pad share their beginning; the keyboard's list is the longer one
        local x = links(saved(KEYS))[i + 1]; return x and x:get_field("GameAction")
    end
    -- Icons in texts: <ICON tag>, the tags of the game's icon font (ui0010.ift). For keys the game has a function, IconTagConverter.getKeyboardIconTag(key, isBindKey)
    -- Pad buttons with CFG_: always the button. Without it the game shows a key of its menus as soon as the keyboard is touched (BtnL: B, BtnU: V)
    local TAG = { [0x1] = "DirU", [0x2] = "DirD", [0x4] = "DirL", [0x8] = "DirR", [0x10] = "BtnU", [0x20] = "BtnD", [0x40] = "BtnL", [0x80] = "BtnR", [0x100] = "LB", [0x200] = "LT",
                  [0x400] = "RB", [0x800] = "RT", [0x1000] = "LStP", [0x2000] = "RStP", [0x4000] = "CenL", [0x8000] = "CenR" }
    local function icons(ui)                             -- from the lists the menu is working on: a button just changed is already in them
        local function now(s)
            local all = ui:get_field(s.menu)
            for i = 0, (all and all:call("get_Count") or 0) - 1 do
                local ka = all:call("get_Item", i)
                if ka and ka:get_field("TargetID") == spec.player then local t = links(ka); if isOurs(t) then return read(t, s.field) end end
            end
            return read(links(saved(s)), s.field)
        end
        local pads, keys = now(PAD), page == KEYS and now(KEYS) or nil
        local function icon(ga)
            local tag
            if keys then
                if (keys[ga] or 0) ~= 0 then
                    tag = sdk.find_type_definition("app.IconTagConverter"):get_method("getKeyboardIconTag"):call(nil, keys[ga], true)
                    if tag and type(tag) ~= "string" then tag = tag:call("ToString") end
                end
            else tag = TAG[pads[ga]] and "CFG_" .. TAG[pads[ga]] end
            return tag and "<ICON " .. tag .. ">" or "-"
        end
        local function iconOf(button)                    -- on the keyboard: the key of the action that has this pad button
            if not keys then return TAG[button] and "<ICON CFG_" .. TAG[button] .. ">" or "-" end
            for ga, b in pairs(pads) do if b == button then return icon(ga) end end
            return "-"
        end
        return icon, iconOf
    end
    local function makeRoom(text)                        -- the box holds two lines (1000 x 50, layout ui0010); more would go to a page that is never shown. It has 140 below it
        local size = ValueType.new(sdk.find_type_definition("via.Size")); size:set_field("w", 1000.0); size:set_field("h", 160.0)
        text:call("set_RegionSize", size)
    end
    sdk.hook(sdk.find_type_definition("app.MenuBase"):get_method("setMessageId(via.gui.Text, System.Guid, System.Int32)"), function(args)
        local st = thread.get_hook_storage(); st[key] = nil
        if not open or not spec.wanted() then return end
        guarded("names", function()
            local g = sdk.to_valuetype(args[4], "System.Guid")
            local a, b, c = g:get_field("mData1"), g:get_field("mData2"), g:get_field("mData3")
            local function is(first) return a == first[1] and b == first[2] and c == first[3] end
            local ours = is(spec.first) and spec.names or is(spec.first_desc) and spec.descs; if not ours then return end
            local ga = rowAction(sdk.to_int64(args[5]) & 0xFFFFFFFF)
            local say = ours[ga]; if type(say) == "function" then say = say(icons(sdk.to_managed_object(args[2]))) end
            if say then st[key] = { text = args[3], say = say } elseif spec.text[ga] then args[5] = sdk.to_ptr(spec.text[ga]) end
        end)
    end, function(r)
        local n = thread.get_hook_storage()[key]
        if n then guarded("our names", function()
            local text = sdk.to_managed_object(n.text)
            if select(2, n.say:gsub("\n", "")) > 1 then makeRoom(text) end
            text:call("set_Message", n.say)
        end) end
        return r
    end)

    -- 5) the overview of the buttons in the pause menus: text i belongs to button ActionButtonList[i]
    for _, name in ipairs({ "app.ui3105GUI", "app.ui8001GUI" }) do
        local td = sdk.find_type_definition(name)
        sdk.hook(td:get_method("updateControllerInfo"), function(args) thread.get_hook_storage().ui = args[2] end, function(r)
            if ready then guarded("overview", function()
                local ui = sdk.to_managed_object(thread.get_hook_storage().ui)
                if ui:get_field("playerID") ~= spec.player then return end
                local on = {}; for ga, b in pairs(read(links(saved(PAD)), "Button")) do if b ~= 0 then on[b] = spec.names[ga] end end
                local buttons, texts = td:get_field("ActionButtonList"):get_data(nil), ui:get_field("padInfoText")
                for i = 0, math.min(buttons:get_size(), texts:call("get_Count")) - 1 do
                    local b = buttons:get_element(i); if type(b) ~= "number" then b = b:get_field("value__") end
                    if on[b] then texts:call("get_Item", i):call("set_Message", on[b]) end
                end
            end) end
            return r
        end)
    end

    return { ready = function() return ready end, sync = function() sync(true) end }
end
