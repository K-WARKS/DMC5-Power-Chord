-- DMC5 Power Chord: unified Dante control scheme (REFramework script)
-- v0.15
--
-- Controls. The mod's own buttons are set in the mod menu (defaults in brackets); Melee, Gun, Jump
-- and Style follow the game's key config, and the mod fires vanilla actions (Devil Trigger, weapon
-- changes, style changes) through whatever buttons the game binds them to.
--   Stylish Chord  [LB]   Home Style [RT]   Devil Trigger [LT]
--   Change Sword   [D-pad Right]            Change Gun    [D-pad Left]
--   Chord + Melee / Gun / Jump / Style = Swordmaster / Gunslinger / Trickster / Royal Guard action
--   Home  + Melee / Gun / Jump / Style = set Home Style to that style
--   Style alone    = Home Style action (vanilla behaviour)
--
-- How it works (native seams found by disassembling this game build):
--   Input:  app.PadInput.update reads the controller into PadInput.padButton, then calls
--           checkButton(keyAssignArray[action], actionFlag) per action. Before the first of those
--           calls on Dante's pad, padButton / padButtonDown / padButtonUp are replaced with the
--           scheme's button state. The game's own code then derives every flag, hold and buffer
--           from it with the player's own bindings.
--   Style:  PlayerDante.checkSpecial0 (Style Action dispatch), checkCommand (directional style
--           commands) and the charge/hold callbacks read currentStyle. While a chord is held, those
--           functions alone see the chorded style, only for the duration of the call.

local CFG_FILE = "dante_power_chord.json"
local cfg = { enabled = true, debug = false, eventLog = true,
              roles = { chord = 256, home = 2048, dt = 512, sword = 8, gun = 4 } }
do
    local c = json.load_file(CFG_FILE)
    if c then
        for k, v in pairs(c) do if k ~= "roles" then cfg[k] = v end end
        if type(c.roles) == "table" then for k, v in pairs(c.roles) do cfg.roles[k] = v end end
    end
end

local function L(msg) log.info("[PowerChord] " .. msg) end
local CNT = {}
local function C(k) CNT[k] = (CNT[k] or 0) + 1 end

local PI  = sdk.find_type_definition("app.PadInput")
local PD  = sdk.find_type_definition("app.PlayerDante")
local HID = sdk.find_type_definition("via.hid.GamePad")

local GP = { DU = 1, DD = 2, DL = 4, DR = 8, Y = 16, A = 32, X = 64, B = 128, LB = 256, LT = 512, RB = 1024, RT = 2048 }
local STYLE_NAME = { [0] = "Trickster", "Swordmaster", "Gunslinger", "Royal Guard" }

---------------------------------------------------------------------------------------------------
-- Action flags (static fields of app.PadInput; flag = 1 << GameAction)
local A, FACES
local function resolve()
    if A then return true end
    local t = {}
    for _, n in ipairs({ "AttackS", "AttackL", "Jump", "Style", "DevilTrigger", "ChangeWeaponS",
                         "ChangeWeaponL", "ChgStyleTS", "ChgStyleSM", "ChgStyleGS", "ChgStyleRG" }) do
        local ok, v = pcall(function() return PI:get_field(n):get_data(nil) end)
        if not ok or v == nil then return false end
        t[n] = v
    end
    A = t
    FACES = {
        { flag = A.AttackS, def = GP.Y, style = 1, chg = A.ChgStyleSM },
        { flag = A.AttackL, def = GP.X, style = 2, chg = A.ChgStyleGS },
        { flag = A.Jump,    def = GP.A, style = 0, chg = A.ChgStyleTS },
        { flag = A.Style,   def = GP.B, style = 3, chg = A.ChgStyleRG },
    }
    return true
end

---------------------------------------------------------------------------------------------------
-- Player bindings, from the pad's key-assignment table (GameAction index -> button)
local bind = {}
local function B(flag, def) local b = bind[flag]; if b and b ~= 0 then return b end return def end
local function elem(arr, i)
    local ok, v = pcall(arr.get_element, arr, i)
    if ok and v ~= nil then
        if type(v) == "number" then return v end
        local ok2, x = pcall(v.get_field, v, "value__")
        if ok2 and type(x) == "number" then return x end
    end
    return nil
end
local bindsLogged = false
local function readBinds(pad)
    local arr = pad:get_field("<keyAssignArray>k__BackingField")
    if not arr then return false end
    local n = arr:get_size()
    if not n or n < 17 then return false end
    local t = {}
    for i = 0, 16 do
        local v = elem(arr, i)
        if v == nil then return false end
        v = v & 0xFFFFFFFF
        if v ~= 0 then t[1 << i] = v end
    end
    if not t[1] then return false end
    bind = t
    if not bindsLogged then
        bindsLogged = true
        local b = {}
        for i = 0, 16 do b[#b + 1] = string.format("%d:%X", i, t[1 << i] or 0) end
        L("bindings " .. table.concat(b, " "))
    end
    return true
end

---------------------------------------------------------------------------------------------------
-- Chord / Home latches. A face press while the chord (or home) button is held latches that face
-- until it is released; the chord style stays live through the release frame.
local latch = {}            -- face index -> "chord" | "home"
local override = nil        -- chorded style while a chord is latched
local clearNext = false
local prevRaw = 0

local function updateLatches(raw)
    if clearNext then override = nil; clearNext = false end
    local down = raw & ~prevRaw
    prevRaw = raw
    for i, f in ipairs(FACES) do
        local fb = B(f.flag, f.def)
        if latch[i] and raw & fb == 0 then
            if latch[i] == "chord" then clearNext = true end
            latch[i] = nil
        end
        if down & fb ~= 0 then
            if raw & cfg.roles.chord ~= 0 then latch[i] = "chord"; override = f.style; clearNext = false
            elseif raw & cfg.roles.home ~= 0 then latch[i] = "home" end
        end
    end
end

-- Physical controller state the scheme means, expressed in the game's own bindings:
--   the mod's buttons are removed; their vanilla actions are fired through the buttons the game
--   binds them to; buttons the game binds to Devil Trigger, weapon changes and style changes only
--   fire when the mod asks for them (face buttons excepted).
local function buildSynth(R)
    local r = cfg.roles
    local gDT, gWS, gWL = B(A.DevilTrigger, 0), B(A.ChangeWeaponS, 0), B(A.ChangeWeaponL, 0)
    local gSlots = B(A.ChgStyleTS, 0) | B(A.ChgStyleSM, 0) | B(A.ChgStyleGS, 0) | B(A.ChgStyleRG, 0)
    local faces = 0
    for _, f in ipairs(FACES) do faces = faces | B(f.flag, f.def) end
    local S = R & ~(r.chord | r.home | r.dt | r.sword | r.gun)
    S = S & ~((gDT | gWS | gWL | gSlots) & ~faces)
    if R & r.dt    ~= 0 then S = S | gDT end
    if R & r.sword ~= 0 then S = S | gWS end
    if R & r.gun   ~= 0 then S = S | gWL end
    for i, f in ipairs(FACES) do
        local Lt = latch[i]
        if Lt then
            S = S & ~B(f.flag, f.def)
            if Lt == "chord" then S = S | B(A.Style, GP.B) else S = S | B(f.chg, 0) end
        end
    end
    return S
end

---------------------------------------------------------------------------------------------------
local function getDante()
    local pm = sdk.get_managed_singleton("app.PlayerManager")
    if not pm then return nil end
    local p = pm:call("get_manualPlayer")
    if p and p:get_type_definition():get_full_name() == "app.PlayerDante" then return p end
    return nil
end

local function rawPad(pad)
    local s = sdk.get_native_singleton("via.hid.GamePad")
    if s and HID then
        local ok, dev = pcall(sdk.call_native_func, s, HID, "getMergedDevice", 0)
        if ok and dev then
            local ok2, b = pcall(function() return dev:call("get_Button") end)
            if ok2 and b then return b end
        end
    end
    return pad:get_field("<padButton>k__BackingField") or 0
end

---------------------------------------------------------------------------------------------------
-- Input seam
local frameId, lastFrame = 0, -1
local stack = {}            -- PadInput.update nests; true entries are Dante's pad
local pendingWrite = false
local synth, prevSynth = 0, 0
local dbg = { raw = 0, synth = 0, lastEv = -1, lastMis = -1 }

local function preUpdate(args)
    if not cfg.enabled or not resolve() then return false end
    local pad = sdk.to_managed_object(args[2])
    local d = getDante()
    if not d or not pad then return false end
    local p = d:call("get_padInput")
    if not p or p:get_address() ~= pad:get_address() then return false end
    C("upd_dante")
    if frameId ~= lastFrame then
        lastFrame = frameId
        pcall(readBinds, pad)
        local raw = rawPad(pad)
        updateLatches(raw)
        prevSynth = synth
        synth = buildSynth(raw)
        dbg.raw, dbg.synth = raw, synth
    end
    pendingWrite = true
    return true
end

sdk.hook(PI:get_method("update"),
    function(args)
        local ok, isD = pcall(preUpdate, args)
        if not ok then L("pre error: " .. tostring(isD)); isD = false end
        stack[#stack + 1] = isD
    end,
    function(retval)
        local isD = table.remove(stack)
        if isD then
            if pendingWrite then C("no_check_this_update") end
            pendingWrite = false
            local dd = getDante(); local pp = dd and dd:call("get_padInput")
            if pp then
                local pb = pp:get_field("<padButton>k__BackingField")
                if pb ~= synth then
                    C("pb_mismatch_at_end")
                    if cfg.eventLog and dbg.raw ~= dbg.lastMis then
                        dbg.lastMis = dbg.raw
                        L(string.format("MISMATCH end padButton=0x%X synth=0x%X raw=0x%X", pb or -1, synth, dbg.raw))
                    end
                end
            end
            if cfg.eventLog and dbg.raw ~= dbg.lastEv then
                dbg.lastEv = dbg.raw
                local d = getDante()
                local pad = d and d:call("get_padInput")
                if pad then
                    L(string.format("EV raw=0x%X synth=0x%X on=0x%X trg=0x%X style=%s override=%s latch=%s,%s,%s,%s",
                        dbg.raw, dbg.synth, pad:get_field("<buttonOnFlags>k__BackingField") or -1,
                        pad:get_field("<buttonTriggerFlags>k__BackingField") or -1,
                        tostring(d:get_field("<currentStyle>k__BackingField")), tostring(override),
                        tostring(latch[1]), tostring(latch[2]), tostring(latch[3]), tostring(latch[4])))
                end
            end
        end
        return retval
    end)

-- First binding check on Dante's pad this update: hand the game the scheme's button state.
local function onCheck(args)
    if not stack[#stack] then return end
    if not pendingWrite then
        local pad = sdk.to_managed_object(args[2])
        if pad and pad:get_field("<padButton>k__BackingField") ~= synth then C("pb_clobbered_midcheck") end
        return
    end
    pendingWrite = false
    local ok, e = pcall(function()
        local pad = sdk.to_managed_object(args[2])
        pad:set_field("<padButton>k__BackingField", synth)
        pad:set_field("<padButtonDown>k__BackingField", synth & ~prevSynth)
        pad:set_field("<padButtonUp>k__BackingField", prevSynth & ~synth)
        C("synthWrite")
        local after = pad:get_field("<padButton>k__BackingField")
        if after ~= synth then C("write_failed") end
    end)
    if not ok then L("write error: " .. tostring(e)) end
end
for _, m in ipairs(PI:get_methods()) do
    local n = m:get_name()
    if n == "checkButton" or n == "checkButtonDelay" then sdk.hook(m, onCheck, function(r) return r end) end
end

---------------------------------------------------------------------------------------------------
-- Style seam: scoped currentStyle for the functions that decide style moves
local CS = "<currentStyle>k__BackingField"
local scopedStack = {}
local function makeScoped(name)
    return function(args)
        C("sp_" .. name)
        local entry = false
        if cfg.enabled and override ~= nil then
            local me = sdk.to_managed_object(args[2])
            local d = getDante()
            if me and d and me:get_address() == d:get_address() then
                local saved = me:get_field(CS)
                if saved ~= override then
                    me:set_field(CS, override)
                    entry = { me, saved }
                    C("swap_" .. name)
                end
            end
        end
        scopedStack[#scopedStack + 1] = entry
    end
end
local function scopedPost(retval)
    local e = table.remove(scopedStack)
    if e then e[1]:set_field(CS, e[2]) end
    return retval
end
local scopedNames = {}
for _, m in ipairs(PD:get_methods()) do
    local n = m:get_name()
    if n == "checkSpecial0" or n == "checkCommand" or n == "updateCommand" or n == "updateCharge"
       or n == "udpatechargeSpecial0" or n:find("^onCharge") or n:find("^onCheckCharge") then
        sdk.hook(m, makeScoped(n), scopedPost)
        scopedNames[#scopedNames + 1] = n
    end
end
L("v0.15 loaded; scoped style hooks: " .. #scopedNames)

---------------------------------------------------------------------------------------------------
re.on_frame(function()
    frameId = frameId + 1
    if cfg.eventLog and frameId % 600 == 0 and next(CNT) then
        local parts = {}
        for k, v in pairs(CNT) do parts[#parts + 1] = k .. "=" .. v end
        table.sort(parts)
        L("counts " .. table.concat(parts, " "))
        CNT = {}
    end
end)

local BUTTON_OPTS = {
    { "LB", 256 }, { "RB", 1024 }, { "LT", 512 }, { "RT", 2048 },
    { "D-pad Up", 1 }, { "D-pad Down", 2 }, { "D-pad Left", 4 }, { "D-pad Right", 8 },
    { "L3", 4096 }, { "R3", 8192 }, { "View / Back", 16384 },
}
local ROLE_ORDER = { { "chord", "Stylish Chord" }, { "home", "Home Style" }, { "dt", "Devil Trigger" },
                     { "sword", "Change Sword" }, { "gun", "Change Gun" } }

re.on_draw_ui(function()
    if imgui.tree_node("DMC5 Power Chord") then
        local ch, c = false, false
        c, cfg.enabled  = imgui.checkbox("Enabled", cfg.enabled); ch = ch or c
        c, cfg.debug    = imgui.checkbox("Debug readout", cfg.debug); ch = ch or c
        c, cfg.eventLog = imgui.checkbox("Event log (re2_framework_log.txt)", cfg.eventLog); ch = ch or c
        imgui.text("Mod buttons")
        for _, role in ipairs(ROLE_ORDER) do
            local idx = 1
            for i, o in ipairs(BUTTON_OPTS) do if o[2] == cfg.roles[role[1]] then idx = i end end
            local names = {}
            for i, o in ipairs(BUTTON_OPTS) do names[i] = o[1] end
            local changed, ni = imgui.combo(role[2], idx, names)
            if changed then cfg.roles[role[1]] = BUTTON_OPTS[ni][2]; ch = true end
        end
        if ch then json.dump_file(CFG_FILE, cfg) end
        if cfg.debug then
            local d = getDante()
            if d then
                local cur = d:get_field(CS)
                imgui.text("Home style: " .. (STYLE_NAME[cur] or tostring(cur)) ..
                           "   Chord: " .. (override and STYLE_NAME[override] or "none"))
                imgui.text(string.format("Raw 0x%X  ->  scheme 0x%X", dbg.raw, dbg.synth))
            else
                imgui.text("Manual player is not Dante.")
            end
        end
        imgui.tree_pop()
    end
end)
