-- DMC5 Power Chord: unified Dante control scheme (REFramework script)
-- v1.1.4
--
-- Controls. All buttons and keys are in the game's Controls screen for Dante (src/controls.lua): the four
-- style-change rows, which the scheme doesn't need, are Power Chord, Set Home Style, Previous Sword and Previous
-- Gun there. Defaults in brackets:
--   Power Chord  [LT]   Home Style [RB]   Devil Trigger [LB]   Lock-On [RT]
--   Next / Previous Sword [D-pad Right / Left]   Next / Previous Gun [D-pad Up / Down]
--   Chord + Melee / Gun / Jump / Style = Swordmaster / Gunslinger / Trickster / Royal Guard action
--           (other buttons for these in the mod menu; a button the chord doesn't use keeps its normal job)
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
--           the scheme's button state, built in the player's own bindings. Style changes have no button of their
--           own any more: their checks are given bits no pad on a PC has (VIRTUAL).
--   Weapons: a press moves the game's slot index one forward at once, and the weapon follows when Dante is
--           free to change (PlayerDante.updateWeaponChange). For a previous-weapon press the index goes one back.

local CFG_FILE = "dante_power_chord.json"
local cfg = { enabled = true, debug = false, debugLog = false, chordToggle = false,
              settleFrames = 0, returnDelay = 0, mashWindow = 14,
              indicator = true, indColor = { 0.427, 0.082, 0.082 }, indBright = 1.0, indGlass = true,
              kbm = { scrollTarget = true },
              twosomeChord = true, chordLocksOn = false,
              -- buttons for the four style actions while the chord is held (via.hid.GamePadButton); 0 = Melee, Gun, Jump, Style
              chordButtons = { sword = 0, gun = 0, trick = 0, guard = 0 } }
-- v1.0's own button settings, read once for the first layout in the game's Controls screen.
-- Pad: LB 256, LT 512, RB 1024, RT 2048, D-pad U/D/L/R 1/2/4/8. Keys: Windows virtual-key codes (17 = Ctrl, 18 = Alt)
local OLD = { roles = { chord = 512, home = 1024, dt = 256, lockOn = 2048, sword = 8, swordPrev = 4, gun = 1, gunPrev = 2 }, kbm = { chord = 17, home = 18 } }
do
    local c = json.load_file(CFG_FILE)
    if c then
        for k, v in pairs(c) do
            if type(v) ~= "table" and cfg[k] ~= nil and type(v) == type(cfg[k]) then cfg[k] = v end
        end
        if type(c.indColor) == "table" and #c.indColor == 3 then cfg.indColor = c.indColor end
        if type(c.kbm) == "table" then
            if type(c.kbm.scrollTarget) == "boolean" then cfg.kbm.scrollTarget = c.kbm.scrollTarget end
            for k in pairs(OLD.kbm) do if type(c.kbm[k]) == "number" then OLD.kbm[k] = c.kbm[k] end end
        end
        if type(c.chordButtons) == "table" then for k in pairs(cfg.chordButtons) do if type(c.chordButtons[k]) == "number" then cfg.chordButtons[k] = c.chordButtons[k] end end end
        if type(c.roles) == "table" then
            for k in pairs(OLD.roles) do if type(c.roles[k]) == "number" then OLD.roles[k] = c.roles[k] end end
            -- configs from before reverse cycling: Change Gun defaulted to D-pad Left (now Previous Sword)
            if c.roles.swordPrev == nil and c.roles.gun == 4 then OLD.roles.gun = 1 end
            -- configs from before the Lock-On role: keep their layout; Lock-On stays where the game has it
            if c.roles.lockOn == nil then OLD.roles.lockOn = 0 end
        end
    end
    -- kept in the file: a save that was never written after the first start gets the same layout again
    cfg.roles, cfg.kbm.chord, cfg.kbm.home = OLD.roles, OLD.kbm.chord, OLD.kbm.home
end

local function L(msg) log.info("[PowerChord] " .. msg) end
local CNT = {}
local function C(k) CNT[k] = (CNT[k] or 0) + 1 end

local PI  = sdk.find_type_definition("app.PadInput")
local PD  = sdk.find_type_definition("app.PlayerDante")
local HID = sdk.find_type_definition("via.hid.GamePad")

-- GameActions (app.PadInput.GameAction). On the four style changes (8 to 11) the scheme has its own actions
local GA = { chord = 8, home = 9, swordPrev = 10, gunPrev = 11, sword = 13, gun = 14, dt = 16, style = 12, lockOn = 4, target = 5, camera = 15 }
-- Style changes are fired through bits that no pad on a PC sets (three JoyCon buttons, the Home button): action flag -> bit
local VIRTUAL = { [1 << 8] = 0x10000000, [1 << 9] = 0x20000000, [1 << 10] = 0x40000000, [1 << 11] = 0x80000 }
local VIRTUAL_ALL = 0x70080000

local GP = { DU = 1, DD = 2, DL = 4, DR = 8, Y = 16, A = 32, X = 64, B = 128, LB = 256, LT = 512, RB = 1024, RT = 2048, L3 = 4096 }
local STYLE_NAME = { [0] = "Trickster", "Swordmaster", "Gunslinger", "Royal Guard" }

---------------------------------------------------------------------------------------------------
-- Action flags (static fields of app.PadInput; flag = 1 << GameAction)
local A, FACES
local function resolve()
    if A then return true end
    local t = {}
    for _, n in ipairs({ "AttackS", "AttackL", "Jump", "Style", "DevilTrigger", "ChangeWeaponS",
                         "ChangeWeaponL", "ChgStyleTS", "ChgStyleSM", "ChgStyleGS", "ChgStyleRG", "LockOn", "ChangeLockOn" }) do
        local ok, v = pcall(function() return PI:get_field(n):get_data(nil) end)
        if not ok or v == nil then return false end
        t[n] = v
    end
    A = t
    FACES = {
        { flag = A.AttackS, chord = "sword", def = GP.Y, style = 1, chg = A.ChgStyleSM },
        { flag = A.AttackL, chord = "gun",   def = GP.X, style = 2, chg = A.ChgStyleGS },
        { flag = A.Jump,    chord = "trick", def = GP.A, style = 0, chg = A.ChgStyleTS },
        { flag = A.Style,   chord = "guard", def = GP.B, style = 3, chg = A.ChgStyleRG },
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
-- The game's Controls screen for Dante
local makeControls = --@@CONTROLS@@
local controls
do
    local PAD_DEFAULTS = { [GA.chord] = 512, [GA.home] = 1024, [GA.dt] = 256, [GA.lockOn] = 2048,
                           [GA.sword] = 8, [GA.swordPrev] = 4, [GA.gun] = 1, [GA.gunPrev] = 2 }
    local KEY_DEFAULTS = { [GA.chord] = 162, [GA.home] = 164, [GA.swordPrev] = 49, [GA.sword] = 50,        -- left Ctrl, left Alt, 1, 2
                           [GA.gunPrev] = 81, [GA.gun] = 69, [GA.target] = 86, [GA.camera] = 67 }          -- Q, E, V, C
    -- gives out buttons, first come first served; one that is taken leaves the row empty
    local function giver() local out, taken = {}, {}
        return out, function(ga, b) if b and b ~= 0 and taken[b] then b = 0 end; out[ga] = b or 0; taken[out[ga]] = true end end
    local function firstLayout(kind, now, default)
        local out, give = giver()
        if kind == "pad" then                             -- as v1.0 played: the mod's buttons, then the player's own where they are free
            local r = OLD.roles
            for _, k in ipairs({ "chord", "home", "dt", "sword", "swordPrev", "gun", "gunPrev" }) do give(GA[k], r[k]) end
            give(GA.lockOn, r.lockOn ~= 0 and r.lockOn or now[GA.lockOn])
        else                                              -- keys the player has changed stay; the game's defaults make room for the new layout
            local LEFT = { [16] = 160, [17] = 162, [18] = 164 }          -- v1.0 had either side; the game's screen has left and right
            local function old(k, d) local key = LEFT[OLD.kbm[k]] or OLD.kbm[k]; if key == 9 or key == 20 then key = d end; return key end   -- it doesn't take Tab and Caps Lock
            give(GA.chord, old("chord", 162)); give(GA.home, old("home", 164))
            local moves = { GA.gun, GA.sword, GA.gunPrev, GA.swordPrev, GA.target, GA.camera }
            for _, ga in ipairs({ GA.gun, GA.sword, GA.target, GA.camera }) do if now[ga] ~= default[ga] then give(ga, now[ga]) end end
            local moving = {}; for _, ga in ipairs(moves) do if out[ga] == nil then moving[ga] = true end end
            for ga = 0, 25 do if now[ga] and out[ga] == nil and not moving[ga] then give(ga, now[ga]) end end
            for _, ga in ipairs(moves) do if moving[ga] then give(ga, KEY_DEFAULTS[ga]) end end
        end
        for ga = 0, 25 do if now[ga] and out[ga] == nil then give(ga, now[ga]) end end
        return out
    end
    local function styleList(head, sword, gun, trick, guard)
        return head .. "\r\n" .. sword .. "  Swordmaster\r\n" .. gun .. "  Gunslinger\r\n" .. trick .. "  Trickster\r\n" .. guard .. "  Royalguard"
    end
    controls = makeControls({
        tag = "PowerChord", player = 1, file = "dante_power_chord_controls.json",
        wanted = function() return cfg.enabled end,
        first = { 0x371287ae, 0x5a3e, 0x4aec },           -- Options_menu_5000, MELEE ATTACK
        text = { [0] = 0, [1] = 1, [2] = 2, [12] = 3, [16] = 4, [5] = 5, [4] = 6, [13] = 7, [14] = 8, [15] = 13, [3] = 14,
                 [18] = 15, [19] = 16, [20] = 17, [21] = 18, [22] = 19, [23] = 20, [24] = 21, [25] = 22 },
        first_desc = { 0x38048882, 0x88ac, 0x4902 },      -- Options_txt_5000, "Close-range attacks."
        names = { [GA.style] = "HOME STYLE ACTION", [GA.chord] = "POWER CHORD", [GA.home] = "SET HOME STYLE", [GA.sword] = "NEXT SWORD", [GA.swordPrev] = "PREVIOUS SWORD",
                  [GA.gun] = "NEXT GUN", [GA.gunPrev] = "PREVIOUS GUN" },
        descs = { [GA.style] = "Use your Home Style's action.",
                  [GA.chord] = function(icon, iconOf)
                      local function of(k, ga) local b = cfg.chordButtons[k]; return b ~= 0 and iconOf(b) or icon(ga) end
                      return styleList("Hold and press a button for its Style Action:", of("sword", 0), of("gun", 1), of("trick", 2), of("guard", GA.style))
                  end,
                  [GA.home] = function(icon) return styleList("Hold and press a button to set your Home Style:", icon(0), icon(1), icon(2), icon(GA.style)) end,
                  [GA.sword] = "Change to the next close-range weapon.", [GA.swordPrev] = "Change to the previous close-range weapon.",
                  [GA.gun] = "Change to the next long-range weapon.", [GA.gunPrev] = "Change to the previous long-range weapon." },
        order = { 0, 1, 2, 12, GA.chord, GA.home, GA.dt, GA.lockOn, GA.target, GA.sword, GA.swordPrev, GA.gun, GA.gunPrev, GA.camera },
        defaults = { pad = PAD_DEFAULTS, keys = KEY_DEFAULTS }, first_layout = firstLayout })
end
local function own(name) return bind[1 << GA[name]] or 0 end        -- the button of one of the scheme's own actions
-- the button of a style action while the chord is held
local function chordButton(f) local b = cfg.chordButtons[f.chord]; if b ~= 0 and b ~= own("chord") then return b end return B(f.flag, f.def) end

---------------------------------------------------------------------------------------------------
-- Latches. A face press while the chord (or home) button is held latches that face until released.
--   chord: tap the style-change input for that style, then Style Action (held while the face is held)
--   home:  Home Style = that style; tap its style-change input now
--   plain Style press while Dante isn't in the Home Style: tap the Home Style's style-change input too
local latch = {}            -- face index -> { kind, button, start, target, landed = frame the style landed }
local plainStyleTap = -1    -- frame of a plain Style press that needs a switch back to Home Style
local homeStyle = nil       -- the mod's Home Style (initialised from Dante's style)
local actualStyle = nil
local currentGun = nil      -- app.PlayerDante.WeaponL (Ebony_Ivory = 0)
local moves = nil           -- more moves for Dante (src/moves.lua), only in the private build
local frameNo = 0
local prevRaw = 0
local chordOn = false        -- the chord layer is active (held, or toggled on)
local chordToggled = false   -- toggle mode state
local lastChordFrame = -100000   -- last frame the chord button was held or a chord latch was live
local returnTapFrame = -100000   -- last auto-return tap
local plainLanded = nil   -- frame the Home Style landed after a plain Style press

-- Twosome Time Streamline (E&I in Gunslinger, plain Style): a single tap stays Power Shot; a second press
-- within cfg.mashWindow frames (mashing) adds Gun, which makes it Twosome Time.
local ts = { lastDown = -1000, mash = false, prevHeld = false }
local function twosomeGun(styleHeld)
    if styleHeld and not ts.prevHeld then
        ts.mash = (frameNo - ts.lastDown) <= cfg.mashWindow
        ts.lastDown = frameNo
    end
    ts.prevHeld = styleHeld
    return styleHeld and ts.mash and cfg.twosomeChord and currentGun == 0 and actualStyle == 2 and not (moves and moves.wants())
end

local prevChordHeld = false
local function updateLatches(raw, chordHeld, homeHeld)
    frameNo = frameNo + 1
    local down = raw & ~prevRaw
    prevRaw = raw
    if cfg.chordToggle then
        if chordHeld and not prevChordHeld then chordToggled = not chordToggled end
    else
        chordToggled = false
    end
    prevChordHeld = chordHeld
    chordOn = chordToggled or (not cfg.chordToggle and chordHeld)
    local claimed = 0                                     -- buttons that mean a style action or a Home Style this time
    for i, f in ipairs(FACES) do
        if latch[i] and raw & latch[i].button == 0 then latch[i] = nil end
        local button = chordOn and chordButton(f) or B(f.flag, f.def)
        if down & button & ~claimed ~= 0 then
            if chordOn then
                claimed = claimed | button
                latch[i] = { kind = "chord", button = button, start = frameNo, target = f.style,
                             landed = (actualStyle == f.style) and (frameNo - 1000) or nil }
            elseif homeHeld then
                claimed = claimed | button
                latch[i] = { kind = "home", button = button, start = frameNo }
                homeStyle = f.style
            end
        end
    end
    if down & B(A.Style, GP.B) & ~claimed ~= 0 and homeStyle ~= nil and actualStyle ~= homeStyle then
        plainStyleTap = frameNo
        plainLanded = nil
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

-- Direction of the last weapon-change press per type (S = sword, L = gun), read when the game takes the press
local wpDir = { S = "next", L = "next" }
local prevForSynth = 0

local SLOT_OF = {}   -- style -> the bit that fires its style change
local function slotButton(style)
    if not SLOT_OF[0] then
        SLOT_OF[0], SLOT_OF[1], SLOT_OF[2], SLOT_OF[3] = VIRTUAL[A.ChgStyleTS], VIRTUAL[A.ChgStyleSM], VIRTUAL[A.ChgStyleGS], VIRTUAL[A.ChgStyleRG]
    end
    return SLOT_OF[style]
end

-- The button state the scheme means. R: controller and keyboard as the game has merged them (a key counts as the pad
-- button of its action). The game's own actions pass through; the scheme's own buttons are taken out and turned into
-- what they stand for.
local function buildSynth(R, scrollTap)
    for i = 1, 4 do if latch[i] then R = R & ~latch[i].button end end      -- a button in use by the chord does nothing else
    local gWS, gWL, styleB = B(A.ChangeWeaponS, 0), B(A.ChangeWeaponL, 0), B(A.Style, GP.B)
    local prevS, prevL = own("swordPrev"), own("gunPrev")
    local S = R & ~(own("chord") | own("home") | prevS | prevL | VIRTUAL_ALL)
    if cfg.chordLocksOn and chordOn then S = S | B(A.LockOn or 0, GP.RB) end
    -- previous weapon: the normal change input; the slot index then goes back instead of forward
    if R & prevS ~= 0 then S = S | gWS end
    if R & prevL ~= 0 then S = S | gWL end
    local down = R & ~prevForSynth
    prevForSynth = R
    if down & prevS ~= 0 then wpDir.S = "prev" end
    if down & prevL ~= 0 then wpDir.L = "prev" end
    if down & gWS ~= 0 then wpDir.S = "next" end
    if down & gWL ~= 0 then wpDir.L = "next" end
    if scrollTap then S = S | B(A.ChangeLockOn, GP.L3) end     -- KBM: scroll wheel = Change Target
    for i, f in ipairs(FACES) do
        local Lt = latch[i]
        if Lt then
            local age = frameNo - Lt.start
            if Lt.kind == "chord" then
                if Lt.landed == nil then
                    if age % 3 == 0 and age < 9 then S = S | slotButton(f.style) end   -- switch (re-tap if it didn't land)
                    if age >= 8 then S = S | styleB end                                 -- give up waiting
                elseif frameNo - Lt.landed >= cfg.settleFrames or Lt.landed < Lt.start then
                    S = S | styleB                                                      -- the action, held with the face
                    if cfg.twosomeChord and f.flag == A.AttackL and currentGun == 0 and not (moves and moves.wants()) then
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
    -- Twosome Time Streamline for plain Style: Gun joins Style when mashing
    if not latch[4] and twosomeGun(R & styleB ~= 0 and S & styleB ~= 0) then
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

--@@MOVES@@

-- Keyboard & mouse. The game turns each keyboard key into the pad button bound to the same action
-- (HIDManager.applySimulatePadFromKeyboard, app.config.KeyLink) and ORs those bits into padButton right before the
-- binding checks, so keys need nothing of their own here. Only the scroll wheel, which the game's screen can't bind.
local MOUSEtd = sdk.find_type_definition("via.hid.Mouse")
local lastScroll = -1000
local function wheelDelta()
    local s = sdk.get_native_singleton("via.hid.Mouse")
    if not (s and MOUSEtd) then return 0 end
    local ok, r = pcall(function()
        local dev = sdk.call_native_func(s, MOUSEtd, "get_MergedDevice")
        return dev and dev:call("get_WheelDelta")
    end)
    return (ok and type(r) == "number") and r or 0
end
local function wheelTap()
    if not cfg.kbm.scrollTarget or frameNo - lastScroll < 4 or wheelDelta() == 0 then return false end
    lastScroll = frameNo
    return true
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
local active = false          -- the scheme is on and Dante's list in the save is the scheme's
local dbg = { raw = 0, synth = 0, lastEv = -1 }

local function refreshDantePad()
    dantePadAddr = nil
    if not (cfg.enabled or cfg.twosomeChord) or not resolve() then return end
    local d = getDante()
    local p = d and d:call("get_padInput")
    if p then dantePadAddr = p:get_address() else chordToggled = false; chordOn = false end
end

local function newFrame(pad)
    lastFrame = frameId
    pcall(readBinds, pad)
    active = cfg.enabled and controls.ready()
    local d = getDante()
    if d then
        actualStyle = d:get_field("<currentStyle>k__BackingField")
        currentGun = d:get_field("<currentWeaponL>k__BackingField")
        if homeStyle == nil then homeStyle = actualStyle end
    end
    local merged = pad:get_field(PB) or 0           -- controller + keyboard, as the game built it
    prevSynth = synth or merged
    if active then
        updateLatches(merged, merged & own("chord") ~= 0, merged & own("home") ~= 0)
        synth = buildSynth(merged, wheelTap())
    else
        -- Power Chord controls off: leave input alone, except the Twosome Time Streamline
        latch = {}; chordOn = false; chordToggled = false
        frameNo = frameNo + 1
        local styleB = B(A.Style, GP.B)
        if twosomeGun(merged & styleB ~= 0) then
            synth = merged | B(A.AttackL, GP.X)
        else
            synth = nil                                   -- nothing to change: don't touch the pad
        end
    end
    dbg.raw, dbg.synth = merged, synth or merged
    local tracing = false
    for i = 1, 4 do if latch[i] and frameNo - latch[i].start <= 6 then tracing = true end end
    if cfg.debugLog and (merged ~= dbg.lastEv or tracing) then
        dbg.lastEv = merged
        local d = getDante()
        local function k(x) return x and x.kind or "-" end
        L(string.format("EV f=%d raw=0x%X synth=0x%X style=%s home=%s latch=%s,%s,%s,%s", frameNo, merged, synth or merged,
            tostring(actualStyle), tostring(homeStyle), k(latch[1]), k(latch[2]), k(latch[3]), k(latch[4])))
    end
end

local checkWarned = false
local function onCheck(args, style)
    if not dantePadAddr then return end
    if (sdk.to_int64(args[2]) or 0) ~= dantePadAddr then return end
    local ok, e = pcall(function()
        local pad = sdk.to_managed_object(args[2])
        if frameId ~= lastFrame then newFrame(pad) end
        if synth ~= nil and pad:get_field(PB) ~= synth then
            pad:set_field(PB, synth)
            pad:set_field(PBD, synth & ~prevSynth)
            pad:set_field(PBU, prevSynth & ~synth)
            C("synthWrite")
        end
        -- the style changes' checks look for the scheme's bits: their buttons mean something else now
        if active and style then
            local bit = VIRTUAL[sdk.to_int64(args[4]) & 0xFFFFFFFF]
            if bit then args[3] = sdk.to_ptr(bit) end
        end
    end)
    if not ok then
        C("check_error")
        synth = nil; latch = {}                -- on any error, the game gets its own input this frame
        if not checkWarned then checkWarned = true; L("input error (reported once): " .. tostring(e)) end
    end
end
for _, m in ipairs(PI:get_methods()) do
    local n = m:get_name()
    if n == "checkButton" then sdk.hook(m, function(args) onCheck(args, true) end, function(r) return r end)
    elseif n == "checkButtonDelay" then sdk.hook(m, function(args) onCheck(args, false) end, function(r) return r end) end
end

---------------------------------------------------------------------------------------------------
-- Previous weapon. PlayerDante.updateWeaponChange moves the slot index forward in the frame of the press
-- (slot = (slot + 1) % count, slotChange = Next); the change itself comes when Dante is free, for guns often
-- much later, and always goes to the weapon in that slot. So for a previous-weapon press the index is put two
-- back before the game adds its one: however late the change comes, and whoever asks for it, it's the right one.
local WP = { S = { flag = "ChangeWeaponS", list = "<slotWeaponS>k__BackingField", slot = "<currentSlotWSID>k__BackingField", change = "<slotChangeWS>k__BackingField" },
             L = { flag = "ChangeWeaponL", list = "<slotWeaponL>k__BackingField", slot = "<currentSlotWLID>k__BackingField", change = "<slotChangeWL>k__BackingField" } }
local hudDir = { S = "next", L = "next" }   -- direction of the change the HUD is about to show
do
    local minimum = 2                        -- fewer weapons than this: the game doesn't move the index
    pcall(function() minimum = math.max(PD:get_field("SlotChangeMinimum"):get_data(nil), 1) end)
    local me, moved = nil, {}
    local warned = false
    sdk.hook(PD:get_method("updateWeaponChange"), function(args)
        me, moved = nil, {}
        if not active then return end
        local ok, e = pcall(function()
            local d, p = getDante(), sdk.to_managed_object(args[2])
            if not (d and p and p:get_address() == d:get_address()) then return end
            me = d
            local pad = d:get_field("<padInput>k__BackingField")
            if not pad or not pad:get_field("<isEnable>k__BackingField") then return end
            local pressed = pad:get_field("<buttonTriggerFlags>k__BackingField")
            for which, w in pairs(WP) do
                if pressed & A[w.flag] ~= 0 then
                    hudDir[which] = wpDir[which]
                    local list = d:get_field(w.list)
                    local n = list and list:call("get_Count") or 0
                    if wpDir[which] == "prev" and n >= minimum then
                        moved[which] = d:get_field(w.slot)
                        d:set_field(w.slot, (moved[which] - 2) % n)
                    end
                end
            end
        end)
        if not ok and not warned then warned = true; L("weapon change error (reported once): " .. tostring(e)) end
    end, function(r)
        for which, slot in pairs(moved) do   -- the game didn't take the press (Sin Devil Trigger): as it was
            if me:get_field(WP[which].change) ~= 2 then me:set_field(WP[which].slot, slot) end
        end
        me, moved = nil, {}
        return r
    end)
end

-- Weapon HUD (app.ui1018GUI.Watcher.update(SlotChange change, int index)): the slide animation and
-- switch sound are picked from static tables indexed by the change type: SlideState = [SLIDE_IN,
-- SLIDE_OUT, SLIDE_IN, SLIDE_OUT], 3 = reverse. But Dante's HUD sound container doesn't play the
-- reverse sounds (ReverseChangeSE), so for a previous-weapon change keep Next (2), with its working
-- sound, and point SlideState[2] at SLIDE_OUT for that one call.
do
    local WT = sdk.find_type_definition("app.ui1018GUI.Watcher")
    if WT then
        local slideArr, swapped = nil, nil
        pcall(function() slideArr = WT:get_field("SlideState"):get_data(nil) end)
        local m = WT:get_method("update")
        sdk.hook(m, function(args)
            swapped = nil
            if not active then return end
            local change = sdk.to_int64(args[3]) & 0xFFFFFFFF
            local w = sdk.to_managed_object(args[2])
            local t = w and w:get_field("slotType")            -- WL = 0, WS = 1
            local which = (t == 1) and "S" or "L"
            if change == 2 and hudDir[which] == "prev" and slideArr then
                pcall(function()
                    local inState, outState = slideArr:get_element(2), slideArr:get_element(3)
                    slideArr:call("SetValue(System.Object, System.Int32)", outState, 2)
                    swapped = inState
                end)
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
L("v1.1.4 loaded")


---------------------------------------------------------------------------------------------------
local restoreHudOnce   -- defined below
re.on_frame(function()
    frameId = frameId + 1
    refreshDantePad()
    if not hudRestored then pcall(restoreHudOnce) end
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
-- Chord indicator: while the chord is on, the style letters turn yellow.
-- The letter colour is the ColorScale of the letter control SC_X (the letter texture is white; the
-- game's red is that ColorScale). It has to be set after the game has updated the HUD for the frame
-- (LateUpdateBehavior), or the game puts its own colour back. Optionally the glass panels too: their
-- material colour (mesh_T_Glass, material "phong1", GlassColor_Surface).
-- Technique learned from SheriffSnake82's "Dante Style HUD Colors".
local IND = { letters = nil, glass = nil, t = -100, orig = {}, glassOrig = {}, painted = false }
local function indFind()
    IND.letters, IND.glass = nil, nil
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
    local letters, glass = {}, {}
    for _, x in ipairs({ "T", "S", "G", "R" }) do
        local pnl = child(po, "c_" .. x)
        local sc = child(pnl, "SC_" .. x)
        if sc then sc:add_ref(); letters[x] = sc end
        local g = child(child(child(pnl, x .. "glass"), "c_glass"), "mesh_T_Glass")
        if g then g:add_ref(); glass[x] = g end
    end
    if next(letters) then IND.letters, IND.glass = letters, glass end
    L("indicator: letters " .. (IND.letters and "found" or "not found"))
end
local function indPaint(on)
    for x, ctl in pairs(IND.letters) do
        pcall(function()
            if on then
                if not IND.orig[x] then local c = ctl:call("get_ColorScale"); IND.orig[x] = { c.x, c.y, c.z, c.w } end
                local k, col = cfg.indBright, cfg.indColor
                ctl:call("set_ColorScale", Vector4f.new(col[1] * k, col[2] * k, col[3] * k, IND.orig[x][4]))
            elseif IND.orig[x] then
                local o = IND.orig[x]
                ctl:call("set_ColorScale", Vector4f.new(o[1], o[2], o[3], o[4]))
                IND.orig[x] = nil
            end
        end)
    end
    for x, mesh in pairs(IND.glass or {}) do
        pcall(function()
            if on and cfg.indGlass then
                if not IND.glassOrig[x] then
                    local v = mesh:call("getMaterialValueF4", "phong1", "GlassColor_Surface")
                    IND.glassOrig[x] = { v.x, v.y, v.z, v.w }
                end
                local col = cfg.indColor
                mesh:call("setMaterialValueF4", "phong1", "GlassColor_Surface", Vector4f.new(col[1] * 3, col[2] * 3, col[3] * 3, 1.0))
            elseif IND.glassOrig[x] then
                local o = IND.glassOrig[x]
                mesh:call("setMaterialValueF4", "phong1", "GlassColor_Surface", Vector4f.new(o[1], o[2], o[3], o[4]))
                IND.glassOrig[x] = nil
            end
        end)
    end
end
re.on_pre_application_entry("LateUpdateBehavior", function()
    pcall(function()
        if not getDante() then IND.letters, IND.glass, IND.orig, IND.glassOrig, IND.painted = nil, nil, {}, {}, false; return end
        if not IND.letters then
            if os.clock() - IND.t < 2 then return end
            IND.t = os.clock()
            indFind()
            if not IND.letters then return end
        end
        local on = active and cfg.indicator and chordOn
        if on or IND.painted then indPaint(on) end
        IND.painted = on
    end)
end)

local BUTTON_OPTS = {
    { "Y / Triangle", 16 }, { "X / Square", 64 }, { "A / Cross", 32 }, { "B / Circle", 128 },
    { "LB / L1", 256 }, { "RB / R1", 1024 }, { "LT / L2", 512 }, { "RT / R2", 2048 },
    { "D-pad Up", 1 }, { "D-pad Down", 2 }, { "D-pad Left", 4 }, { "D-pad Right", 8 }, { "L3", 4096 }, { "R3", 8192 },
}
local CHORD_ROWS = { { "sword", "Swordmaster", "Melee" }, { "gun", "Gunslinger", "Gun" }, { "trick", "Trickster", "Jump" }, { "guard", "Royal Guard", "Style" } }

local VERSION = "1.1.4"
local function chordCombo(row)
    local names, idx = { "same as " .. row[3] }, 1
    for i, o in ipairs(BUTTON_OPTS) do names[i + 1] = o[1]; if o[2] == cfg.chordButtons[row[1]] then idx = i + 1 end end
    local changed, ni = imgui.combo("Chord: " .. row[2], idx, names)
    if changed then cfg.chordButtons[row[1]] = ni > 1 and BUTTON_OPTS[ni - 1][2] or 0 end
    return changed
end

re.on_draw_ui(function()
    if not imgui.tree_node("DMC5 Power Chord v" .. VERSION) then return end
    local ch, c = false, false
    c, cfg.enabled = imgui.checkbox("Power Chord controls", cfg.enabled); ch = ch or c
    if c then controls.sync() end
    imgui.text("  Off: your own vanilla buttons are back. Turn it off before uninstalling the mod.")
    c, cfg.twosomeChord = imgui.checkbox("Twosome Time Streamline", cfg.twosomeChord); ch = ch or c
    if cfg.twosomeChord then
        imgui.text("  Ebony & Ivory in Gunslinger: tap Style = Power Shot, mash Style = Twosome Time")
        local cm, mv = imgui.slider_int("  Mash window (frames)", cfg.mashWindow, 5, 40)
        if cm then cfg.mashWindow = mv; ch = true end
    end

    if imgui.tree_node("Buttons") then
        imgui.text("All buttons and keys: the game's own Controls screen, on Dante's page.")
        imgui.text("While Power Chord is held (a button not used here keeps its normal job):")
        for _, row in ipairs(CHORD_ROWS) do if chordCombo(row) then ch = true end end
        c, cfg.kbm.scrollTarget = imgui.checkbox("Scroll wheel = Change Target", cfg.kbm.scrollTarget); ch = ch or c
        imgui.tree_pop()
    end

    if imgui.tree_node("Options") then
        c, cfg.chordToggle = imgui.checkbox("Toggle chord (tap Power Chord to turn the style layer on/off)", cfg.chordToggle); ch = ch or c
        c, cfg.chordLocksOn = imgui.checkbox("Chord also locks on (moving the stick gives directional moves)", cfg.chordLocksOn); ch = ch or c
        c, cfg.indicator = imgui.checkbox("Chord indicator: style letters change colour while the chord is on", cfg.indicator); ch = ch or c
        if cfg.indicator then
            local cc, nc = imgui.color_edit3("  Letter colour", Vector3f.new(cfg.indColor[1], cfg.indColor[2], cfg.indColor[3]))
            if cc then cfg.indColor = { nc.x, nc.y, nc.z }; ch = true end
            local cb, nb = imgui.slider_float("  Brightness (above 1 glows)", cfg.indBright, 0.5, 4.0, "%.2f")
            if cb then cfg.indBright = nb; ch = true end
            c, cfg.indGlass = imgui.checkbox("  Also colour the glass", cfg.indGlass); ch = ch or c
        end
        local cl, lv = imgui.slider_int("Settle frames after a style switch", cfg.settleFrames, 0, 3)
        if cl then cfg.settleFrames = lv; ch = true end
        local cr, rv = imgui.slider_int("Return to Home Style delay (frames)", cfg.returnDelay, 0, 60)
        if cr then cfg.returnDelay = rv; ch = true end
        imgui.tree_pop()
    end

    if moves then moves.menu() end

    if imgui.tree_node("Debug") then
        c, cfg.debug    = imgui.checkbox("Live readout", cfg.debug); ch = ch or c
        c, cfg.debugLog = imgui.checkbox("Debug log (re2_framework_log.txt)", cfg.debugLog); ch = ch or c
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
