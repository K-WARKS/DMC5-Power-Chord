-- DMC5 Power Chord: unified Dante control scheme (REFramework script)
-- v0.37
--
-- Controls. The mod's own buttons are set in the mod menu (defaults in brackets); Melee, Gun, Jump
-- and Style follow the game's key config, and the mod fires vanilla actions (Devil Trigger, weapon
-- changes, style changes) through whatever buttons the game binds them to.
--   Stylish Chord  [LB]   Home Style [RT]   Devil Trigger [LT]
--   Next / Previous Sword [D-pad Right / Left]   Next / Previous Gun [D-pad Up / Down]
--   Chord + Melee / Gun / Jump / Style = Swordmaster / Gunslinger / Trickster / Royal Guard action
--   Home  + Melee / Gun / Jump / Style = set Home Style to that style
--   Style alone    = Home Style action (vanilla behaviour)
--   Option (on by default): with Ebony & Ivory, the Gunslinger Style Action is Twosome Time (Gun + Style)
--   instead of Power Shot, for Chord + Gun and for plain Style with a Gunslinger Home Style.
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
--   Weapons: previous weapon = the game's own weapon change with its target set to the previous slot
--           (PlayerDante.changeWeaponS / changeWeaponL take a forced weapon).

local CFG_FILE = "dante_power_chord.json"
local cfg = { enabled = true, debug = false, debugLog = false, chordToggle = false,
              chordGlow = true, letterColor = { 1.0, 0.85, 0.1 }, settleFrames = 1, returnDelay = 0,
              twosomeChord = true, chordLocksOn = false,
              roles = { chord = 256, home = 2048, dt = 512, sword = 8, swordPrev = 4, gun = 1, gunPrev = 2 } }
do
    local c = json.load_file(CFG_FILE)
    if c then
        for k, v in pairs(c) do
            if k ~= "roles" and k ~= "letterColor" and cfg[k] ~= nil and type(v) == type(cfg[k]) then cfg[k] = v end
        end
        if type(c.letterColor) == "table" and #c.letterColor == 3 then cfg.letterColor = c.letterColor end
        if type(c.roles) == "table" then
            for k, v in pairs(c.roles) do cfg.roles[k] = v end
            -- configs from before reverse cycling: Change Gun defaulted to D-pad Left (now Previous Sword)
            if c.roles.swordPrev == nil and c.roles.gun == 4 then cfg.roles.gun = 1 end
        end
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
    if not bindsLogged and cfg.debugLog then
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
local chordOn = false        -- the chord layer is active (held, or toggled on)
local chordToggled = false   -- toggle mode state
local lastChordFrame = -100000   -- last frame the chord button was held or a chord latch was live
local returnTapFrame = -100000   -- last auto-return tap
local plainLanded = nil   -- frame the Home Style landed after a plain Style press

local function updateLatches(raw)
    frameNo = frameNo + 1
    local down = raw & ~prevRaw
    prevRaw = raw
    if cfg.chordToggle then
        if down & cfg.roles.chord ~= 0 then chordToggled = not chordToggled end
    else
        chordToggled = false
    end
    chordOn = chordToggled or (not cfg.chordToggle and raw & cfg.roles.chord ~= 0)
    for i, f in ipairs(FACES) do
        local fb = B(f.flag, f.def)
        if latch[i] and raw & fb == 0 then latch[i] = nil end
        if down & fb ~= 0 then
            if chordOn then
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
    local chordLive = chordOn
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

-- Last weapon-switch press per type: direction and frame. The game's change (changeWeaponS/L) and the
-- HUD slide (ui1018GUI.Watcher.update) can come later or in either order, so both follow the press.
local wpPress = { S = { dir = "next", frame = -1000, changed = false, hud = false },
                  L = { dir = "next", frame = -1000, changed = false, hud = false } }
local WP_WINDOW = 60
local prevRawForSynth = 0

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
    local S = R & ~(r.chord | r.home | r.dt | r.sword | r.gun | r.swordPrev | r.gunPrev)
    S = S & ~((gDT | gWS | gWL | gSlots) & ~faces)
    if cfg.chordLocksOn and chordOn then S = S | B(A.LockOn or 0, GP.RB) end
    if R & r.dt    ~= 0 then S = S | gDT end
    if R & r.sword ~= 0 then S = S | gWS end
    if R & r.gun   ~= 0 then S = S | gWL end
    -- previous weapon: the normal change input; changeWeapon* is pointed at the previous slot
    if R & r.swordPrev ~= 0 then S = S | gWS end
    if R & r.gunPrev   ~= 0 then S = S | gWL end
    local downR = R & ~prevRawForSynth
    local function press(which, dir) wpPress[which] = { dir = dir, frame = frameNo, changed = false, hud = false } end
    if downR & r.swordPrev ~= 0 then press("S", "prev") end
    if downR & r.gunPrev   ~= 0 then press("L", "prev") end
    if downR & r.sword ~= 0 then press("S", "next") end
    if downR & r.gun   ~= 0 then press("L", "next") end
    prevRawForSynth = R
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
    -- E&I Twosome Time for plain Style (Gunslinger Home Style): Gun joins Style once Style is sent
    if cfg.twosomeChord and currentGun == 0 and homeStyle == 2 and actualStyle == 2 and not latch[4]
       and R & styleB ~= 0 and S & styleB ~= 0 then
        S = S | B(A.AttackL, GP.X)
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
    if p then dantePadAddr = p:get_address() else chordToggled = false; chordOn = false end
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
    if cfg.debugLog and (raw ~= dbg.lastEv or tracing) then
        dbg.lastEv = raw
        local d = getDante()
        local function k(x) return x and x.kind or "-" end
        L(string.format("EV f=%d raw=0x%X synth=0x%X style=%s home=%s latch=%s,%s,%s,%s", frameNo, raw, synth,
            tostring(actualStyle), tostring(homeStyle), k(latch[1]), k(latch[2]), k(latch[3]), k(latch[4])))
    end
end

local checkWarned = false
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
    if not ok then
        C("check_error")
        if not checkWarned then checkWarned = true; L("input error (reported once): " .. tostring(e)) end
    end
end
for _, m in ipairs(PI:get_methods()) do
    local n = m:get_name()
    if n == "checkButton" or n == "checkButtonDelay" then sdk.hook(m, onCheck, function(r) return r end) end
end

---------------------------------------------------------------------------------------------------
-- Previous weapon: when the game runs its own weapon change right after a previous-weapon press,
-- point it at the previous weapon in the loadout.
local function prevInSlot(d, listField, curField)
    local list = d:get_field(listField)
    if not list then return nil end
    local n = list:call("get_Count")
    local items, cur = {}, d:get_field(curField)
    for i = 0, n - 1 do
        local v = list:call("get_Item", i)
        if type(v) ~= "number" then v = v and v:get_field("value__") end
        if v and v >= 0 then items[#items + 1] = v end
    end
    if #items < 2 then return nil end
    for i, v in ipairs(items) do
        if v == cur then return items[(i - 2) % #items + 1] end
    end
    return nil
end
local function hookWeaponChange(methodName, which)
    local m = PD:get_method(methodName)
    if not m then L("method not found: " .. methodName); return end
    sdk.hook(m, function(args)
        if not cfg.enabled then return end
        local me = sdk.to_managed_object(args[2])
        local d = getDante()
        if not (me and d and me:get_address() == d:get_address()) then return end
        local p = wpPress[which]
        local asked = sdk.to_int64(args[3]) & 0xFFFFFFFF
        local age = frameNo - p.frame
        local note = "untouched"
        if p.dir == "prev" and not p.changed and age <= WP_WINDOW then
            local prev = (which == "S") and prevInSlot(d, "<slotWeaponS>k__BackingField", "<currentWeaponS>k__BackingField")
                                         or prevInSlot(d, "<slotWeaponL>k__BackingField", "<currentWeaponL>k__BackingField")
            p.changed = true
            if prev ~= nil then
                args[3] = sdk.to_ptr(prev)
                note = "-> previous " .. prev
                C("reverse" .. which)
            else
                note = "no previous found"
            end
        end
        if cfg.debugLog then
            local cur = d:get_field(which == "S" and "<currentWeaponS>k__BackingField" or "<currentWeaponL>k__BackingField")
            L(string.format("WP change%s asked=0x%X cur=%s press=%s age=%d %s", which, asked, tostring(cur), p.dir, age, note))
        end
    end, function(r) return r end)
end
hookWeaponChange("changeWeaponS", "S")
hookWeaponChange("changeWeaponL", "L")

-- Weapon HUD (app.ui1018GUI.Watcher.update(SlotChange change, int index)): the slide animation and
-- switch sound are picked from static tables indexed by the change type: SlideState = [SLIDE_IN,
-- SLIDE_OUT, SLIDE_IN, SLIDE_OUT], 3 = reverse. But Dante's HUD sound container doesn't play the
-- reverse sounds (ReverseChangeSE), so for a previous-weapon change keep Next (2), with its working
-- sound, and point SlideState[2] at SLIDE_OUT for that one call.
do
    local WT = sdk.find_type_definition("app.ui1018GUI.Watcher")
    if WT then
        if cfg.debugLog then pcall(function()
            local function strs(fname)
                local arr = WT:get_field(fname):get_data(nil)
                local out = {}
                for i = 0, arr:get_size() - 1 do
                    local e = arr:get_element(i)
                    out[#out + 1] = e and (e.call and e:call("ToString") or tostring(e)) or "nil"
                end
                return table.concat(out, ",")
            end
            L("weapon HUD SlideState=[" .. strs("SlideState") .. "] ChangeSE=[" .. strs("ChangeSE") ..
              "] ReverseChangeSE=[" .. strs("ReverseChangeSE") .. "]")
        end) end
        local slideArr, swapped = nil, nil
        pcall(function() slideArr = WT:get_field("SlideState"):get_data(nil) end)
        local m = WT:get_method("update")
        sdk.hook(m, function(args)
            swapped = nil
            if not cfg.enabled then return end
            local change = sdk.to_int64(args[3]) & 0xFFFFFFFF
            local w = sdk.to_managed_object(args[2])
            local t = w and w:get_field("slotType")            -- WL = 0, WS = 1
            local which = (t == 1) and "S" or "L"
            local p = wpPress[which]
            local age = frameNo - p.frame
            local note = ""
            if change == 2 and p.dir == "prev" and not p.hud and age <= WP_WINDOW and slideArr then
                p.hud = true
                local ok = pcall(function()
                    local inState, outState = slideArr:get_element(2), slideArr:get_element(3)
                    slideArr:call("SetValue(System.Object, System.Int32)", outState, 2)
                    swapped = inState
                end)
                note = ok and " -> reverse slide" or " -> swap failed"
                C("hudReverse" .. which)
            end
            if cfg.debugLog and change >= 2 then
                L(string.format("WP hud%s change=%d press=%s age=%d%s", which, change, p.dir, age, note))
            end
        end, function(r)
            if swapped ~= nil then
                pcall(function() slideArr:call("SetValue(System.Object, System.Int32)", swapped, 2) end)
                swapped = nil
            end
            return r
        end)
    end
end
L("v0.37 loaded")


---------------------------------------------------------------------------------------------------
local restoreHudOnce, updateGlow   -- defined below
re.on_frame(function()
    frameId = frameId + 1
    refreshDantePad()
    if not hudRestored then pcall(restoreHudOnce) end
    updateGlow()
    if cfg.debugLog and frameId % 600 == 0 and next(CNT) then
        local parts = {}
        for k, v in pairs(CNT) do parts[#parts + 1] = k .. "=" .. v end
        table.sort(parts)
        L("counts " .. table.concat(parts, " "))
        CNT = {}
    end
end)

---------------------------------------------------------------------------------------------------
-- One-time cleanup: earlier test builds moved the HUD style letters, and the HUD keeps moved positions
-- until the game restarts. Put them back to vanilla once, then stop.
local hudRestored = false
local VANILLA = { T = { 73, 32 }, S = { 102, 60 }, G = { 52, 62 }, R = { 71, 109 } }
restoreHudOnce = function()
    if hudRestored or frameId % 60 ~= 0 then return end
    local scene = sdk.call_native_func(sdk.get_native_singleton("via.SceneManager"),
        sdk.find_type_definition("via.SceneManager"), "get_CurrentScene")
    local found = scene and scene:call("findComponents(System.Type)", sdk.typeof("app.ui1015GUI"))
    if not found or found:get_size() == 0 then return end
    local gui = found:get_element(0):call("get_GameObject"):call("getComponent(System.Type)", sdk.typeof("via.gui.GUI"))
    local function child(po, name)
        local c = po and po:call("get_Child")
        while c do
            if tostring(c:call("get_Name")) == name then return c end
            c = c:call("get_Next")
        end
    end
    local po = gui and gui:call("get_View")
    for _, n in ipairs({ "c_all", "c_direction", "c_StyleChange" }) do po = child(po, n) end
    if not po then return end
    for letter, v in pairs(VANILLA) do
        local pnl = child(po, "c_" .. letter)
        if pnl then
            local p = pnl:call("get_Position")
            pnl:call("set_Position", Vector3f.new(v[1], v[2], p.z))
        end
    end
    hudRestored = true
end

---------------------------------------------------------------------------------------------------
-- Chord indicator: recolour the HUD style letters while the chord layer is on.
-- The letters are via.gui.Mesh (ui1015GUI c_StyleChange/c_X/SC_X/mesh_SC_X). Meshes aren't Controls (no
-- ColorOffset); their colour lives in material parameters: getMaterialParam(i) -> MaterialName,
-- VariableName, Type, ValueF; setMaterialValueF(material, variable, Float4). Colour parameters are the
-- Float4 ones that read red or are named like a colour. Originals are kept and restored.
local MPtd = sdk.find_type_definition("via.render.MaterialParam")
local MESHtd = sdk.find_type_definition("via.gui.Mesh")
local function findMethod(td, name, ret, param3)
    for _, m in ipairs(td:get_methods()) do
        if m:get_name() == name then
            local rt = m:get_return_type()
            local ps = m:get_param_types()
            if (not ret or (rt and rt:get_full_name() == ret)) and (not param3 or (ps[3] and ps[3]:get_full_name() == param3)) then
                return m
            end
        end
    end
end
local function methodList(td, name)
    local out = {}
    if not td then return out end
    for _, m in ipairs(td:get_methods()) do
        if m:get_name() == name then
            local ps, rt = {}, m:get_return_type()
            for _, p in ipairs(m:get_param_types() or {}) do ps[#ps + 1] = p:get_full_name() end
            out[#out + 1] = string.format("%s(%s)->%s", name, table.concat(ps, ","), rt and rt:get_full_name() or "?")
        end
    end
    return out
end
local mGetF4, mSetF4 = nil, nil
pcall(function() mGetF4 = MPtd and findMethod(MPtd, "get_ValueF", "via.Float4") end)
pcall(function() mSetF4 = MESHtd and findMethod(MESHtd, "setMaterialValueF", nil, "via.Float4") end)

local glow = { meshes = nil, params = nil, on = false, warned = false, colorKey = "" }
local function letterMeshes()
    local scene = sdk.call_native_func(sdk.get_native_singleton("via.SceneManager"),
        sdk.find_type_definition("via.SceneManager"), "get_CurrentScene")
    local found = scene and scene:call("findComponents(System.Type)", sdk.typeof("app.ui1015GUI"))
    if not found or found:get_size() == 0 then return nil end
    local gui = found:get_element(0):call("get_GameObject"):call("getComponent(System.Type)", sdk.typeof("via.gui.GUI"))
    local function child(po, name)
        local c = po and po:call("get_Child")
        while c do
            if tostring(c:call("get_Name")) == name then return c end
            c = c:call("get_Next")
        end
    end
    local po = gui and gui:call("get_View")
    for _, n in ipairs({ "c_all", "c_direction", "c_StyleChange" }) do po = child(po, n) end
    if not po then return nil end
    local meshes = {}
    for _, letter in ipairs({ "T", "S", "G", "R" }) do
        local m = child(child(child(po, "c_" .. letter), "SC_" .. letter), "mesh_SC_" .. letter)
        if m then meshes[#meshes + 1] = { letter = letter, mesh = m } end
    end
    return #meshes > 0 and meshes or nil
end

-- every material parameter of the letter meshes: { mesh, letter, mat, var, type, value(Vector4f|nil) }
local function letterParams(meshes)
    local out = {}
    for _, e in ipairs(meshes) do
        local n = e.mesh:call("get_MaterialParamCount") or 0
        for i = 0, n - 1 do
            local p = e.mesh:call("getMaterialParam", i)
            if p then
                local v = nil
                pcall(function() v = mGetF4:call(p) end)
                out[#out + 1] = { mesh = e.mesh, letter = e.letter, mat = p:call("get_MaterialName"),
                                  var = p:call("get_VariableName"), type = p:call("get_Type"), value = v }
            end
        end
    end
    return out
end

local function isColourParam(p)
    if not p.value then return false end
    local nm = tostring(p.var):lower()
    local v = p.value
    if nm:find("colo") then return true end
    return v.x > 0.3 and v.x > v.y + 0.25 and v.x > v.z + 0.25      -- reads red
end

local function logLetterMaterials()
    L("letter materials: MaterialParam type " .. tostring(MPtd ~= nil) .. ", Mesh type " .. tostring(MESHtd ~= nil))
    L("letter materials: get_ValueF overloads: " .. table.concat(methodList(MPtd, "get_ValueF"), " | "))
    L("letter materials: setMaterialValueF overloads: " .. table.concat(methodList(MESHtd, "setMaterialValueF"), " | "))
    L("letter materials: chosen get=" .. tostring(mGetF4 ~= nil) .. " set=" .. tostring(mSetF4 ~= nil))
    local meshes = letterMeshes()
    if not meshes then L("letter materials: HUD not found"); return end
    for _, e in ipairs(meshes) do
        L(string.format("letter materials: mesh_SC_%s params=%s", e.letter, tostring(e.mesh:call("get_MaterialParamCount"))))
    end
    for _, p in ipairs(letterParams(meshes)) do
        local v = p.value
        L(string.format("letter %s  mat=%s var=%s type=%s value=%s%s", p.letter, tostring(p.mat), tostring(p.var),
            tostring(p.type), v and string.format("(%.2f,%.2f,%.2f,%.2f)", v.x, v.y, v.z, v.w) or "-",
            isColourParam(p) and "  <- recoloured" or ""))
    end
end

local function setLetters(useChord)
    local c = cfg.letterColor
    for _, p in ipairs(glow.params) do
        local v = useChord and Vector4f.new(c[1], c[2], c[3], p.orig.w) or Vector4f.new(p.orig.x, p.orig.y, p.orig.z, p.orig.w)
        mSetF4:call(p.mesh, p.mat, p.var, v)
    end
end

updateGlow = function()
    local want = cfg.enabled and cfg.chordGlow and chordOn
    if not want and not glow.on then return end
    if not (mGetF4 and mSetF4) then
        if not glow.warned then glow.warned = true; L("letter recolour unavailable: material methods not found") end
        return
    end
    if glow.meshes and not pcall(function() glow.meshes[1].mesh:call("get_Name") end) then glow.meshes = nil end
    if not glow.meshes then
        if frameId % 30 ~= 0 then return end
        local ok, meshes = pcall(letterMeshes)
        if not ok or not meshes then return end
        glow.meshes = meshes
        glow.params = {}
        for _, p in ipairs(letterParams(meshes)) do
            if isColourParam(p) then p.orig = p.value; glow.params[#glow.params + 1] = p end
        end
        if #glow.params == 0 and not glow.warned then
            glow.warned = true
            L("letter recolour: no colour parameters found (use Debug > Log letter materials)")
        end
    end
    local key = string.format("%s%.3f%.3f%.3f", tostring(want), cfg.letterColor[1], cfg.letterColor[2], cfg.letterColor[3])
    if key == glow.colorKey and frameId % 30 ~= 0 then return end     -- re-apply periodically, or on change
    glow.colorKey = key
    local ok, e = pcall(setLetters, want)
    glow.on = want and ok
    if not ok and not glow.warned then glow.warned = true; L("letter recolour failed: " .. tostring(e)) end
end

local BUTTON_OPTS = {
    { "LB", 256 }, { "RB", 1024 }, { "LT", 512 }, { "RT", 2048 },
    { "D-pad Up", 1 }, { "D-pad Down", 2 }, { "D-pad Left", 4 }, { "D-pad Right", 8 },
    { "L3", 4096 }, { "R3", 8192 }, { "View / Back", 16384 },
}
local ROLE_ORDER = { { "chord", "Stylish Chord" }, { "home", "Home Style" }, { "dt", "Devil Trigger" },
                     { "sword", "Next Sword" }, { "swordPrev", "Previous Sword" },
                     { "gun", "Next Gun" }, { "gunPrev", "Previous Gun" } }

local VERSION = "0.35"
local function buttonCombo(label, key)
    local idx = 1
    for i, o in ipairs(BUTTON_OPTS) do if o[2] == cfg.roles[key] then idx = i end end
    local names = {}
    for i, o in ipairs(BUTTON_OPTS) do names[i] = o[1] end
    local changed, ni = imgui.combo(label, idx, names)
    if changed then cfg.roles[key] = BUTTON_OPTS[ni][2] end
    return changed
end

re.on_draw_ui(function()
    if not imgui.tree_node("DMC5 Power Chord v" .. VERSION) then return end
    local ch, c = false, false
    c, cfg.enabled = imgui.checkbox("Enabled", cfg.enabled); ch = ch or c

    if imgui.tree_node("Buttons") then
        imgui.text("Melee, Gun, Jump and Style follow the game's key config.")
        for _, role in ipairs(ROLE_ORDER) do
            if buttonCombo(role[2], role[1]) then ch = true end
        end
        imgui.tree_pop()
    end

    if imgui.tree_node("Options") then
        c, cfg.chordToggle = imgui.checkbox("Toggle chord (tap Stylish Chord to turn the style layer on/off)", cfg.chordToggle); ch = ch or c
        c, cfg.chordGlow = imgui.checkbox("Recolour the style letters while the chord is on", cfg.chordGlow); ch = ch or c
        if cfg.chordGlow then
            local cc, col = imgui.color_edit3("Chord letter colour", Vector3f.new(cfg.letterColor[1], cfg.letterColor[2], cfg.letterColor[3]))
            if cc and col then cfg.letterColor = { col.x, col.y, col.z }; ch = true end
        end
        c, cfg.twosomeChord = imgui.checkbox("Ebony & Ivory: Gunslinger Style Action = Twosome Time", cfg.twosomeChord); ch = ch or c
        c, cfg.chordLocksOn = imgui.checkbox("Chord also locks on (moving the stick gives directional moves)", cfg.chordLocksOn); ch = ch or c
        local cl, lv = imgui.slider_int("Settle frames after a style switch", cfg.settleFrames, 0, 3)
        if cl then cfg.settleFrames = lv; ch = true end
        local cr, rv = imgui.slider_int("Return to Home Style delay (frames)", cfg.returnDelay, 0, 60)
        if cr then cfg.returnDelay = rv; ch = true end
        imgui.tree_pop()
    end

    if imgui.tree_node("Debug") then
        c, cfg.debug    = imgui.checkbox("Live readout", cfg.debug); ch = ch or c
        c, cfg.debugLog = imgui.checkbox("Debug log (re2_framework_log.txt)", cfg.debugLog); ch = ch or c
        if imgui.button("Log letter materials") then
            local ok, e = pcall(logLetterMaterials)
            if not ok then L("letter materials error: " .. tostring(e)) end
        end
        if cfg.debug then
            local d = getDante()
            if d then
                local cur = d:get_field("<currentStyle>k__BackingField")
                imgui.text("Home style: " .. (STYLE_NAME[homeStyle] or "?") ..
                           "   Dante's style: " .. (STYLE_NAME[cur] or tostring(cur)) ..
                           "   Chord: " .. (chordOn and "on" or "off"))
                imgui.text(string.format("Raw 0x%X  ->  scheme 0x%X", dbg.raw, dbg.synth))
            else
                imgui.text("Manual player is not Dante.")
            end
        end
        imgui.tree_pop()
    end

    if ch then json.dump_file(CFG_FILE, cfg) end
    imgui.tree_pop()
end)
