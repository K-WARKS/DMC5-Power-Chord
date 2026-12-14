-- DMC5 Power Chord: unified Dante control scheme (REFramework script)
-- v0.27
--
-- Controls. The mod's own buttons are set in the mod menu (defaults in brackets); Melee, Gun, Jump
-- and Style follow the game's key config, and the mod fires vanilla actions (Devil Trigger, weapon
-- changes, style changes) through whatever buttons the game binds them to.
--   Stylish Chord  [LB]   Home Style [RT]   Devil Trigger [LT]
--   Change Sword   [D-pad Right]            Change Gun    [D-pad Left]
--   Chord + Melee / Gun / Jump / Style = Swordmaster / Gunslinger / Trickster / Royal Guard action
--   Home  + Melee / Gun / Jump / Style = set Home Style to that style
--   Style alone    = Home Style action (vanilla behaviour)
--   Option (on by default): Chord + Gun with Ebony & Ivory = Twosome Time (Gun + Style) instead of
--   Power Shot, since Chord + Style is Royal Guard.
--   Option (off by default): holding the chord also locks on. Neutral style moves are unchanged, but any
--   stick direction then gives the locked-on directional variants, and Trickster dashes toward the target.
--
-- How it works: "vanilla with perfect execution". A chord sends exactly what a frame-perfect vanilla
-- player would: the style-change input for that style, then Style Action once the game reports the new
-- style (plus a settle frame, e.g. for DSD's Swordmaster state). Plain Style switches back to the Home
-- Style the same way, and Dante returns to the Home Style as soon as the chord is released. Every cancel, buffer, follow-up, string and hold is the game's
-- own style-switch behaviour. Nothing is written into Dante's state.
--   Input:  app.PadInput.update reads the controller into PadInput.padButton, then calls
--           checkButton(keyAssignArray[action], actionFlag) per action. Each check on Dante's pad sees
--           the scheme's button state, built in the player's own bindings.
--   Pins:   optional, off by default. HUD (PlayerDante.get_currentStyle, which gameplay never calls);
--           Swords Formation (DevilSwordSheathController.checkSupportType / checkAutoGuard). The latter
--           also sets DSD's sword type, so pinning it blocks DSD's Swordmaster action.

local CFG_FILE = "dante_power_chord.json"
local cfg = { enabled = true, debug = false, eventLog = true, settleFrames = 1, returnDelay = 0,
              hudShowsHome = false, formationPin = false, twosomeChord = true, chordLocksOn = false, hudRemap = true, hudSpread = 1.0,
              hudNudge = { T = { 0, 0 }, S = { 0, 0 }, G = { 0, 0 }, R = { 0, 0 } },
              roles = { chord = 256, home = 2048, dt = 512, sword = 8, gun = 4 } }
do
    local c = json.load_file(CFG_FILE)
    if c then
        for k, v in pairs(c) do if k ~= "roles" and k ~= "hudNudge" then cfg[k] = v end end
        if type(c.hudNudge) == "table" then
            for k, v in pairs(c.hudNudge) do if type(v) == "table" then cfg.hudNudge[k] = { v[1] or 0, v[2] or 0 } end end
        end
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
                         "ChangeWeaponL", "ChgStyleTS", "ChgStyleSM", "ChgStyleGS", "ChgStyleRG", "LockOn" }) do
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
-- Latches. A face press while the chord (or home) button is held latches that face until released.
--   chord: tap the style-change input for that style, then Style Action (held while the face is held)
--   home:  Home Style = that style; tap its style-change input now
--   plain Style press while Dante isn't in the Home Style: tap the Home Style's style-change input too
local latch = {}            -- face index -> { kind, start, target, landed = frame the style landed }
local plainStyleTap = -1    -- frame of a plain Style press that needs a switch back to Home Style
local homeStyle = nil       -- the mod's Home Style (initialised from Dante's style)
local actualStyle = nil
local currentGun = nil      -- app.PlayerDante.WeaponL (Ebony_Ivory = 0)
local frameNo = 0
local prevRaw = 0
local lastChordFrame = -100000   -- last frame the chord button was held or a chord latch was live
local returnTapFrame = -100000   -- last auto-return tap
local plainLanded = nil   -- frame the Home Style landed after a plain Style press

local function updateLatches(raw)
    frameNo = frameNo + 1
    local down = raw & ~prevRaw
    prevRaw = raw
    for i, f in ipairs(FACES) do
        local fb = B(f.flag, f.def)
        if latch[i] and raw & fb == 0 then latch[i] = nil end
        if down & fb ~= 0 then
            if raw & cfg.roles.chord ~= 0 then
                latch[i] = { kind = "chord", start = frameNo, target = f.style,
                             landed = (actualStyle == f.style) and (frameNo - 1000) or nil }
            elseif raw & cfg.roles.home ~= 0 then
                latch[i] = { kind = "home", start = frameNo }
                homeStyle = f.style
            elseif f.flag == A.Style and homeStyle ~= nil and actualStyle ~= homeStyle then
                plainStyleTap = frameNo
                plainLanded = nil
            end
        end
    end
    for i = 1, 4 do
        local Lt = latch[i]
        if Lt and Lt.kind == "chord" and Lt.landed == nil and actualStyle == Lt.target then Lt.landed = frameNo end
    end
    if plainStyleTap >= 0 and plainLanded == nil and actualStyle == homeStyle then plainLanded = frameNo end
    local chordLive = raw & cfg.roles.chord ~= 0
    for i = 1, 4 do if latch[i] and latch[i].kind == "chord" then chordLive = true end end
    if chordLive then lastChordFrame = frameNo end
end

-- Auto-return: shortly after the chord is released, switch back to the Home Style.
local function wantsReturnTap()
    if homeStyle == nil or actualStyle == nil or actualStyle == homeStyle then return false end
    if frameNo - lastChordFrame <= cfg.returnDelay then return false end
    if frameNo - returnTapFrame < 10 then return false end   -- give the switch time to land
    for i = 1, 4 do if latch[i] then return false end end
    return true
end

local SLOT_OF = {}   -- style -> style-change action flag
local function slotButton(style)
    if not SLOT_OF[0] then
        SLOT_OF[0], SLOT_OF[1], SLOT_OF[2], SLOT_OF[3] = A.ChgStyleTS, A.ChgStyleSM, A.ChgStyleGS, A.ChgStyleRG
    end
    return B(SLOT_OF[style], 0)
end

-- Physical controller state the scheme means, expressed in the game's own bindings:
--   the mod's buttons are removed; their vanilla actions are fired through the buttons the game binds
--   them to; buttons bound to Devil Trigger, weapon changes and style changes only fire when the mod
--   asks for them (face buttons excepted).
local function buildSynth(R)
    local r = cfg.roles
    local gDT, gWS, gWL = B(A.DevilTrigger, 0), B(A.ChangeWeaponS, 0), B(A.ChangeWeaponL, 0)
    local gSlots = slotButton(0) | slotButton(1) | slotButton(2) | slotButton(3)
    local styleB = B(A.Style, GP.B)
    local faces = 0
    for _, f in ipairs(FACES) do faces = faces | B(f.flag, f.def) end
    local S = R & ~(r.chord | r.home | r.dt | r.sword | r.gun)
    S = S & ~((gDT | gWS | gWL | gSlots) & ~faces)
    if cfg.chordLocksOn and R & r.chord ~= 0 then S = S | B(A.LockOn or 0, GP.RB) end
    if R & r.dt    ~= 0 then S = S | gDT end
    if R & r.sword ~= 0 then S = S | gWS end
    if R & r.gun   ~= 0 then S = S | gWL end
    for i, f in ipairs(FACES) do
        local Lt = latch[i]
        if Lt then
            S = S & ~B(f.flag, f.def)
            local age = frameNo - Lt.start
            if Lt.kind == "chord" then
                if Lt.landed == nil then
                    if age % 3 == 0 and age < 9 then S = S | slotButton(f.style) end   -- switch (re-tap if it didn't land)
                    if age >= 8 then S = S | styleB end                                 -- give up waiting
                elseif frameNo - Lt.landed >= cfg.settleFrames or Lt.landed < Lt.start then
                    S = S | styleB                                                      -- the action, held with the face
                    if cfg.twosomeChord and f.flag == A.AttackL and currentGun == 0 then
                        S = S | B(A.AttackL, GP.X)                                      -- E&I: Gun + Style = Twosome Time
                    end
                end
            elseif age == 0 then
                S = S | slotButton(f.style)                           -- Home Style: switch now
            end
        end
    end
    if plainStyleTap == frameNo and homeStyle ~= nil then
        S = S | slotButton(homeStyle)
    end
    if plainStyleTap >= 0 and frameNo - plainStyleTap < 8 and R & styleB ~= 0 then
        local ready = plainLanded ~= nil and frameNo - plainLanded >= cfg.settleFrames
        if not ready then S = S & ~styleB end                         -- Style once the Home Style has landed
    end
    if wantsReturnTap() then
        returnTapFrame = frameNo
        S = S | slotButton(homeStyle)
        C("autoReturn")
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
-- Every checkButton call on Dante's pad sees the scheme's button state. Each call checks its own
-- target pad, so it doesn't depend on update order or threading (the two pad updates are not
-- reliably nested).
local PB, PBD, PBU = "<padButton>k__BackingField", "<padButtonDown>k__BackingField", "<padButtonUp>k__BackingField"
local frameId, lastFrame = 0, -1
local dantePadAddr = nil
local synth, prevSynth = 0, 0
local dbg = { raw = 0, synth = 0, lastEv = -1 }

local function refreshDantePad()
    dantePadAddr = nil
    if not cfg.enabled or not resolve() then return end
    local d = getDante()
    local p = d and d:call("get_padInput")
    if p then dantePadAddr = p:get_address() end
end

local function newFrame(pad)
    lastFrame = frameId
    pcall(readBinds, pad)
    local raw = rawPad(pad)
    local d = getDante()
    if d then
        actualStyle = d:get_field("<currentStyle>k__BackingField")
        currentGun = d:get_field("<currentWeaponL>k__BackingField")
        if homeStyle == nil then homeStyle = actualStyle end
    end
    updateLatches(raw)
    prevSynth = synth
    synth = buildSynth(raw)
    dbg.raw, dbg.synth = raw, synth
    local tracing = false
    for i = 1, 4 do if latch[i] and frameNo - latch[i].start <= 6 then tracing = true end end
    if cfg.eventLog and (raw ~= dbg.lastEv or tracing) then
        dbg.lastEv = raw
        local d = getDante()
        local function k(x) return x and x.kind or "-" end
        L(string.format("EV f=%d raw=0x%X synth=0x%X style=%s home=%s latch=%s,%s,%s,%s", frameNo, raw, synth,
            tostring(actualStyle), tostring(homeStyle), k(latch[1]), k(latch[2]), k(latch[3]), k(latch[4])))
    end
end

local function onCheck(args)
    if not dantePadAddr then return end
    if (sdk.to_int64(args[2]) or 0) ~= dantePadAddr then return end
    local ok, e = pcall(function()
        local pad = sdk.to_managed_object(args[2])
        if frameId ~= lastFrame then newFrame(pad) end
        if pad:get_field(PB) ~= synth then
            pad:set_field(PB, synth)
            pad:set_field(PBD, synth & ~prevSynth)
            pad:set_field(PBU, prevSynth & ~synth)
            C("synthWrite")
        end
    end)
    if not ok then C("check_error"); L("check error: " .. tostring(e)) end
end
for _, m in ipairs(PI:get_methods()) do
    local n = m:get_name()
    if n == "checkButton" or n == "checkButtonDelay" then sdk.hook(m, onCheck, function(r) return r end) end
end

---------------------------------------------------------------------------------------------------
-- Pins: the HUD and Swords Formation report the Home Style
local CS = "<currentStyle>k__BackingField"
local function hookPinned(typeName, methodNames, enabledKey)
    local td = sdk.find_type_definition(typeName)
    if not td then L("type not found: " .. typeName); return end
    for _, m in ipairs(td:get_methods()) do
        local mname = m:get_name()
        if methodNames[mname] then
            local saved = {}
            sdk.hook(m, function(args)
                local entry = false
                if cfg.enabled and cfg[enabledKey] and homeStyle ~= nil then
                    local d = getDante()
                    if d then
                        local cur = d:get_field(CS)
                        if cur ~= homeStyle then d:set_field(CS, homeStyle); entry = { d, cur }; C("pin_" .. mname) end
                    end
                end
                saved[#saved + 1] = entry
            end, function(r)
                local e = table.remove(saved)
                if e then e[1]:set_field(CS, e[2]) end
                return r
            end)
        end
    end
end
hookPinned("app.DevilSwordSheathController", { checkSupportType = true, checkAutoGuard = true }, "formationPin")

-- HUD: gameplay code reads the field directly; the getter is used by the UI
do
    local m = PD:get_method("get_currentStyle")
    local me = nil
    sdk.hook(m, function(args) me = sdk.to_managed_object(args[2]) end, function(r)
        local x = me; me = nil
        if cfg.enabled and cfg.hudShowsHome and homeStyle ~= nil and x then
            local d = getDante()
            if d and d:get_address() == x:get_address() then C("pin_hud"); return sdk.to_ptr(homeStyle) end
        end
        return r
    end)
end
L("v0.27 loaded (perfect-execution mode)")


---------------------------------------------------------------------------------------------------
local updateHud   -- defined in the HUD section below
re.on_frame(function()
    frameId = frameId + 1
    refreshDantePad()
    local okH, eH = pcall(updateHud)
    if not okH and cfg.eventLog then C("hud_error"); if frameId % 600 == 0 then L("HUD error: " .. tostring(eH)) end end
    if cfg.eventLog and frameId % 600 == 0 and next(CNT) then
        local parts = {}
        for k, v in pairs(CNT) do parts[#parts + 1] = k .. "=" .. v end
        table.sort(parts)
        L("counts " .. table.concat(parts, " "))
        CNT = {}
    end
end)

---------------------------------------------------------------------------------------------------
-- HUD style diamond: move each style letter to the face-button slot of its chord.
-- ui1015GUI: View/c_all/c_direction/c_StyleChange/{c_T,c_R,c_G,c_S}; letter art in SC_{T,R,G,S}.
-- Vanilla slots: top = Trickster, bottom = Royal Guard, left = Gunslinger, right = Swordmaster.
local HUD_LETTERS = { [0] = "T", [1] = "S", [2] = "G", [3] = "R" }            -- style -> letter
local SLOT_LETTER = { top = "T", bottom = "R", left = "G", right = "S" }        -- diamond slot -> vanilla letter
local FACE_SLOT = { [GP.Y] = "top", [GP.A] = "bottom", [GP.X] = "left", [GP.B] = "right" }
local hud = { panels = nil, orig = nil, art = nil, applied = false }

local function findChild(po, name)
    local c = nil
    pcall(function() c = po:call("get_Child") end)
    while c do
        if tostring(c:call("get_Name")) == name then return c end
        local n = nil
        pcall(function() n = c:call("get_Next") end)
        c = n
    end
    return nil
end

local function locateHud()
    hud.panels = nil
    local scene = sdk.call_native_func(sdk.get_native_singleton("via.SceneManager"),
        sdk.find_type_definition("via.SceneManager"), "get_CurrentScene")
    if not scene then return end
    local found = scene:call("findComponents(System.Type)", sdk.typeof("app.ui1015GUI"))
    if not found or found:get_size() == 0 then return end
    local go = found:get_element(0):call("get_GameObject")
    local gui = go:call("getComponent(System.Type)", sdk.typeof("via.gui.GUI"))
    local po = gui and gui:call("get_View")
    for _, n in ipairs({ "c_all", "c_direction", "c_StyleChange" }) do
        po = po and findChild(po, n)
    end
    if not po then return end
    local panels, orig, art = {}, {}, {}
    for _, letter in pairs(HUD_LETTERS) do
        local pnl = findChild(po, "c_" .. letter)
        if not pnl then return end
        panels[letter] = pnl
        local pos = pnl:call("get_Position")
        orig[letter] = { pos.x, pos.y, pos.z }
        local sc = findChild(pnl, "SC_" .. letter)
        local ap = sc and sc:call("get_Position")
        art[letter] = ap and { ap.x, ap.y } or { 0, 0 }
    end
    hud.panels, hud.orig, hud.art = panels, orig, art
    L("HUD style diamond found")
end

local function setPanel(letter, x, y)
    local o = hud.orig[letter]
    hud.panels[letter]:call("set_Position", Vector3f.new(x, y, o[3]))
end

updateHud = function()
    if not A then return end
    if hud.panels then
        local ok = pcall(function() hud.panels.T:call("get_Name") end)
        if not ok then hud.panels = nil end
    end
    if not hud.panels then
        if frameId % 60 ~= 0 then return end   -- look for the HUD once a second until it exists
        pcall(locateHud)
        if not hud.panels then return end
        hud.applied = false
    end
    if not (cfg.enabled and cfg.hudRemap) then
        if hud.applied then
            for letter, o in pairs(hud.orig) do setPanel(letter, o[1], o[2]) end
            hud.applied = false
        end
        return
    end
    local faceOf = { [1] = B(A.AttackS, GP.Y), [2] = B(A.AttackL, GP.X), [0] = B(A.Jump, GP.A), [3] = B(A.Style, GP.B) }
    local cx, cy = 0, 0
    for _, o in pairs(hud.orig) do cx = cx + o[1] / 4; cy = cy + o[2] / 4 end
    for style, letter in pairs(HUD_LETTERS) do
        local slot = FACE_SLOT[faceOf[style]]
        local host = slot and SLOT_LETTER[slot] or letter      -- non-face binding: stay put
        local ho = hud.orig[host]
        local nd = cfg.hudNudge[letter] or { 0, 0 }
        local x = cx + (ho[1] - cx) * cfg.hudSpread + nd[1]
        local y = cy + (ho[2] - cy) * cfg.hudSpread + nd[2]
        setPanel(letter, x, y)
    end
    hud.applied = true
end

---------------------------------------------------------------------------------------------------
-- HUD diagnostic: dump the GUI tree of the style HUD candidates to the log
local function dumpHud()
    local smType = sdk.find_type_definition("via.SceneManager")
    local scene = sdk.call_native_func(sdk.get_native_singleton("via.SceneManager"), smType, "get_CurrentScene")
    if not scene then L("HUD dump: no scene"); return end
    local comps = scene:call("findComponents(System.Type)", sdk.typeof("via.gui.GUI"))
    if not comps then L("HUD dump: no GUI components"); return end
    local names, lines = {}, 0
    local function v2s(v)
        if v == nil then return "-" end
        local ok, s = pcall(function() return string.format("(%.1f,%.1f)", v.x, v.y) end)
        return ok and s or tostring(v)
    end
    local function walk(po, depth, path)
        if not po or depth > 10 or lines > 4000 then return end
        local nm = tostring(po:call("get_Name"))
        local tn = po:get_type_definition():get_full_name()
        local pos = nil
        pcall(function() pos = po:call("get_Position") end)
        local vis = nil
        pcall(function() vis = po:call("get_Visible") end)
        local p = path .. "/" .. nm
        L(string.format("HUD   %s%s [%s] pos=%s vis=%s", string.rep("  ", depth), p, tn:gsub("^via%.gui%.", ""), v2s(pos), tostring(vis)))
        lines = lines + 1
        local child = nil
        pcall(function() child = po:call("get_Child") end)
        while child do
            walk(child, depth + 1, p)
            local nxt = nil
            pcall(function() nxt = child:call("get_Next") end)
            child = nxt
        end
    end
    local guiType = sdk.typeof("via.gui.GUI")
    -- 1) every GUI object with the script components on its GameObject (to identify the HUD)
    for i = 0, comps:get_size() - 1 do
        local gui = comps:get_element(i)
        local go = gui and gui:call("get_GameObject")
        local gname = go and tostring(go:call("get_Name")) or "?"
        local ct = {}
        pcall(function()
            local arr = go:call("get_Components")
            for j = 0, arr:get_size() - 1 do
                local cn = arr:get_element(j):get_type_definition():get_full_name()
                if not cn:find("^via%.") then ct[#ct + 1] = cn end
            end
        end)
        names[#names + 1] = gname .. (#ct > 0 and ("{" .. table.concat(ct, "|") .. "}") or "")
    end
    -- 2) full trees for the style HUD candidates, found by their script component
    for _, tn in ipairs({ "app.ui1015GUI", "app.ui1016GUI", "app.ui1027GUI" }) do
        local found = scene:call("findComponents(System.Type)", sdk.typeof(tn))
        local n = found and found:get_size() or 0
        L("HUD component " .. tn .. " x" .. n)
        for i = 0, n - 1 do
            local comp = found:get_element(i)
            local go = comp:call("get_GameObject")
            local gui = go:call("getComponent(System.Type)", guiType)
            L("HUD GUI " .. tn .. " on " .. tostring(go:call("get_Name")))
            local view = nil
            pcall(function() view = gui:call("get_View") end)
            walk(view, 0, "")
        end
    end
    L("HUD all GUI objects: " .. table.concat(names, ", "))
end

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
        local cl, lv = imgui.slider_int("Settle frames after a switch", cfg.settleFrames, 0, 3)
        if cl then cfg.settleFrames = lv; ch = true end
        local cr, rv = imgui.slider_int("Return to Home Style delay (frames)", cfg.returnDelay, 0, 60)
        if cr then cfg.returnDelay = rv; ch = true end
        c, cfg.twosomeChord = imgui.checkbox("Chord + Gun with Ebony & Ivory = Twosome Time", cfg.twosomeChord); ch = ch or c
        c, cfg.hudRemap = imgui.checkbox("HUD style letters follow chord buttons", cfg.hudRemap); ch = ch or c
        if cfg.hudRemap and imgui.tree_node("HUD letter layout") then
            local cs, sv = imgui.slider_float("Spread", cfg.hudSpread, 0.5, 3.0)
            if cs then cfg.hudSpread = sv; ch = true end
            for _, lt in ipairs({ { "T", "Trickster" }, { "S", "Swordmaster" }, { "G", "Gunslinger" }, { "R", "Royal Guard" } }) do
                local nd = cfg.hudNudge[lt[1]]
                local cxn, xv = imgui.slider_int(lt[2] .. " X", nd[1], -120, 120)
                local cyn, yv = imgui.slider_int(lt[2] .. " Y", nd[2], -120, 120)
                if cxn or cyn then nd[1], nd[2] = xv, yv; ch = true end
            end
            if imgui.button("Reset layout") then
                cfg.hudSpread = 1.0
                for _, nd in pairs(cfg.hudNudge) do nd[1], nd[2] = 0, 0 end
                ch = true
            end
            imgui.tree_pop()
        end
        c, cfg.chordLocksOn = imgui.checkbox("Chord also locks on (moving stick = directional moves)", cfg.chordLocksOn); ch = ch or c
        c, cfg.hudShowsHome = imgui.checkbox("HUD always shows Home Style", cfg.hudShowsHome); ch = ch or c
        c, cfg.formationPin = imgui.checkbox("Pin Swords Formation to Home Style (experimental: breaks DSD Swordmaster)", cfg.formationPin); ch = ch or c
        if imgui.button("Dump HUD layout to log") then
            local ok, e = pcall(dumpHud)
            if not ok then L("HUD dump error: " .. tostring(e)) end
        end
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
                imgui.text("Home style: " .. (STYLE_NAME[homeStyle] or "?") ..
                           "   Dante's style: " .. (STYLE_NAME[cur] or tostring(cur)))
                imgui.text(string.format("Raw 0x%X  ->  scheme 0x%X", dbg.raw, dbg.synth))
            else
                imgui.text("Manual player is not Dante.")
            end
        end
        imgui.tree_pop()
    end
end)
