-- moves 1
-- DMC3's moves for Dante, only in the private build: build.py puts this file into dante_power_chord.lua as one function, which gives back { wants, menu }. It uses getDante, L and A from there.
-- Needs pl0100_pc_moves.motlist / .motbank (tools/build_moves.py): bank 390.
--
-- WILD STOMP. Ebony & Ivory in hand, locked on to a demon that lies within reach: the Gunslinger action puts his right foot on it (motion 1), he shoots it with the left gun once per press (2), and kicks it away when the presses stop (3).
-- Numbers: DMC3's (docs/DMC3_NOTES.md). He is in a state of the game's own, his pose after a change to Gunslinger (StyleGunSlinger.Pose: plays one motion, goes back to standing when it ends), and our motions take the place of that one.
-- Dash, guard and jump are open in our motions' tracks and get him out; then this script only cleans up.
local BANK, PATH = 390, "Animation/Player/pl0100/pl0100_PC_Moves.motbank"
local STATE, POSE_BANK, POSE = "StyleGunSlinger.Pose", 2, 700
local FULL = "setActionFullName(System.String, System.UInt32, System.Single, System.Single, via.motion.InterpolationMode, via.motion.InterpolationCurve, System.Boolean, System.Boolean, System.Boolean, app.GameModel.ActionPriority)"
local FOOT, SHOT, KICK, HIGHER = 1, 2, 3, 10             -- HIGHER: the same three with the boot on top of a Hell Caina's body, 5.5 cm higher
local DEMONS = { ["app.Em0000"] = true }                 -- Hell Caina; the others one by one
local HEIGHT, ANGLE, REACH = 0.3, 45.0, 1.1              -- where he may begin
local SOLE = { -0.102, 0.347 }                           -- the sole of his boot as seen from his root: right, ahead
local BLEND, THERE = 6.0, 12.0                           -- frames into each motion; frames of the first one in which he gets to his place
local PLANTED, FIRES, HEARS, SOONEST, LAST = 20.0, 3.0, 4.0, 9.0, 16.0      -- foot on; in a shot: the bullet, a press counts from, the next shot at the soonest, none came: the kick
local SLIPS = 0.26                                       -- metres: the demon has got away from under the boot
local IVORY = 59                                         -- app.ShellID.EI_TwosomeTime_Ivory: the left gun's shot in Twosome Time
-- The kick: the right leg's shapes out of one of Balrog's combos (470) with the numbers of his heavy kick (555), but thrown back (Blown, 4) and with a reaction no small demon stands (his last of thirteen kicks, 540)
local SET, KICKED, HEAVY = 470, 22.0, { DamageValue = 120.0, GuardDmgValue = 180.0, DmgReactionValue = 300.0, DamageTypeLean = 4, DamageTypeBlown = 4, HitEffType = 8, HitSeType = 5, HitStopTime = 5.0, StylishPoint = 250.0, DevilTriggerAdd = 96.0 }

local FILE = "dante_power_chord_moves.json"
local tune = { stomp = true, higher = true, reach = REACH }
do local c = json.load_file(FILE); if c then for k, v in pairs(tune) do if type(c[k]) == type(v) then tune[k] = c[k] end end end end

local failed = {}
local function say(fmt, ...) L(string.format("stomp: " .. fmt, ...)) end
local function guarded(what, f, ...) local ok, e = pcall(f, ...); if not ok and not failed[what] then failed[what] = true; say("%s error (reported once): %s", what, tostring(e)) end return ok and e end
local function b(k) return "<" .. k .. ">k__BackingField" end
local function num(x) return type(x) == "number" and x or x and x:get_field("value__") end
local function node(c) local f = c:get_field(b("cachedMotionFSM2")); return f and tostring(f:call("getCurrentNodeName", 0)) or "" end
local function wrap(a) return (a + 180.0) % 360.0 - 180.0 end
local function yawOf(c) local z = c:call("get_GameObject"):call("get_Transform"):call("get_AxisZ"); return math.deg(math.atan(z.x, z.z)) end
local function turn(c, yaw) local a = math.rad(yaw) / 2.0; c:call("set_rotation", Quaternion.new(math.cos(a), 0.0, math.sin(a), 0.0)) end
local function joint(c, n) local j = c:call("get_GameObject"):call("get_Transform"):call("getJointByName", n); return j and j:call("get_Position") or error("no joint " .. n) end
local function lies(e) local n = node(e); return n:find("DownLoopFace", 1, true) ~= nil or n:find("DamageDownFace", 1, true) ~= nil end

local s = nil                                            -- the stomp: { d, e, phase, ... }

---------------------------------------------------------------------------------------------------
-- the demon he is locked on to, if it lies there for him; else why not (only for a demon that lies)
local function foe(d)
    if not tune.stomp or not d:call("get_isLockOn") or d:get_field(b("currentWeaponL")) ~= 0 or num(d:get_field(b("_currentDevilTrigger"))) == 2 then return nil end
    local lock = d:get_field(b("lockOnTarget")); local work = lock and lock:get_field(b("_target")); local e = work and work:get_field(b("cachedCharacter")); if not e or not lies(e) then return nil end
    local kind = e:get_type_definition():get_full_name(); if not DEMONS[kind] then return nil, kind .. " isn't one of its demons yet" end
    if not d:call("isGround") then return nil, "he is in the air" end
    local p, q = d:call("get_position"), e:call("get_position"); if math.abs(p.y - q.y) > HEIGHT then return nil, string.format("%.2f m higher or lower", p.y - q.y) end
    -- to its body, not to its root: the nearest place between hip and chest
    local h, c = joint(e, "Hip"), joint(e, "Chest"); local x, z = c.x - h.x, c.z - h.z; local k = math.max(0.0, math.min(1.0, ((p.x - h.x) * x + (p.z - h.z) * z) / math.max(x * x + z * z, 0.0001)))
    local far = math.sqrt((h.x + x * k - p.x) ^ 2 + (h.z + z * k - p.z) ^ 2); if far > tune.reach then return nil, string.format("%.2f m away", far) end
    local m = joint(e, "Stomach"); local mx, mz = (c.x + m.x) / 2.0 - p.x, (c.z + m.z) / 2.0 - p.z; local off = wrap(math.deg(math.atan(mx, mz)) - yawOf(d))
    if far > 0.3 and math.abs(off) > ANGLE then return nil, string.format("%.0f degrees to the side", off) end
    return e, far, off
end

-- The bank sits behind the one slot the game uses for shared motions
local bank
local function ready(d)
    local m = d:call("get_cachedMotion"); if not m then return false end
    if not bank then
        local r = sdk.create_resource("via.motion.MotionBankResource", PATH); if not r then error("file not found: " .. PATH) end
        local h = r:add_ref():create_holder("via.motion.MotionBankResourceHolder"):add_ref()
        bank = sdk.create_instance("via.motion.DynamicMotionBank"):add_ref(); bank:call("set_MotionBank", h)
    end
    if m:call("hasMotion(System.UInt32, System.UInt32)", BANK, FOOT) then return true end
    local n = m:call("getDynamicMotionBankCount")
    for i = 0, n - 1 do local x = m:call("getDynamicMotionBank", i); if x and x:get_address() == bank:get_address() then return false end end
    local slot = math.max(n, 1); m:call("setDynamicMotionBankCount", slot + 1); m:call("setDynamicMotionBank", slot, bank); return false
end

---------------------------------------------------------------------------------------------------
-- They don't push each other away: each HitController has a list of whom it leaves alone, one entry each (1 hits, 2 being hit, 4 pushing); a new entry takes the old one's place, so what was in there goes back afterwards
local function pairOf(d, e) return { { d, e }, { e, d } } end
local function truce(d, e)
    s.before = {}
    for i, x in ipairs(pairOf(d, e)) do
        local hc, go, was = x[1]:call("get_cachedHitController"), x[2]:call("get_GameObject"), 0; for _, k in ipairs({ 1, 2, 4 }) do if hc:call("isIgnoreHitObject", go, k) then was = was | k end end
        s.before[i] = was; hc:call("addIgnoreHitObject", go, was | 4)
    end
end
local function war(d, e, before)
    for i, x in ipairs(pairOf(d, e)) do
        local hc, go = x[1]:call("get_cachedHitController"), x[2]:call("get_GameObject"); hc:call("removeIgnoreHitObject(via.GameObject)", go); if before[i] ~= 0 then hc:call("addIgnoreHitObject", go, before[i]) end
    end
end
local changed = {}                                       -- Balrog's own numbers, put back after the kick
local function putBack() for i = #changed, 1, -1 do local c = changed[i]; pcall(c[1].set_field, c[1], c[2], c[3]) end; changed = {} end
local function heavy(d)
    putBack(); local u = d:call("get_cachedRequestSetCollider"):call("getRequestSetUserData(System.UInt32)", SET); if not u then error("no hit " .. SET) end; u:add_ref()
    for k, x in pairs(HEAVY) do local old = num(u:get_field(k)); if old == nil then error("no field " .. k) end; changed[#changed + 1] = { u, k, old }; u:set_field(k, x) end
end

local function finish(why)
    local x = s; s = nil; if not x then return end
    putBack(); if x.before then guarded("war", war, x.d, x.e, x.before) end
    local hp = guarded("hp", function() return x.e:call("get_hp") end)
    say("over in '%s' (%s): %d shots, hp %.0f to %s, slid %.2f m; its states: %s", x.phase, why, x.shots, x.hp, type(hp) == "number" and string.format("%.0f", hp) or "?", x.slid, table.concat(x.nodes, " > "))
end

local function start(d, e, far, off)
    e:add_ref(); d:add_ref()
    local p, q, c, m = d:call("get_position"), e:call("get_position"), joint(e, "Chest"), joint(e, "Stomach"); local mx, mz = (c.x + m.x) / 2.0, (c.z + m.z) / 2.0
    local yaw, now = math.deg(math.atan(mx - p.x, mz - p.z)), yawOf(d); if (mx - p.x) ^ 2 + (mz - p.z) ^ 2 < 0.0025 then yaw = now end
    local a = math.rad(yaw); local x, z = SOLE[1] * math.cos(a) + SOLE[2] * math.sin(a), -SOLE[1] * math.sin(a) + SOLE[2] * math.cos(a)
    s = { d = d, e = e, at = e:get_address(), phase = "ask", t = 0, shots = 0, slid = 0.0, hp = e:call("get_hp"), nodes = {}, add = tune.higher and HIGHER or 0,
          from = { p.x, p.z, now }, to = { mx - x - q.x, mz - z - q.z, wrap(yaw - now) }, root = { q.x, q.z } }      -- to: as seen from the demon's root; the turn
    truce(d, e)
    d:call(FULL, sdk.create_managed_string(STATE), 0, 0.0, BLEND, 2, 0, true, true, false, 0)
    say("on %s, %.2f m away, %.0f degrees, hp %.0f, out of %s", e:get_type_definition():get_full_name(), far, off, s.hp, node(d))
end

local function play(l, which) l:call("changeMotion", BANK, which + s.add, 0.0, BLEND, 2, 1); s.phase = which == FOOT and "foot" or which == SHOT and "shot" or "kick"; s.f, s.fired, s.pressed = 0.0, false, false end

-- The real shot of the game: as its state machine does it when a motion's track names one, with the track's own default values. No direction given: at what he is locked on to
local track
local function fire()
    if not track then track = sdk.create_instance("app.ShellTrack"); if not track then error("no ShellTrack") end; track = track:add_ref(); track:call("updateInitialize"); track:set_field("ShellID", IVORY) end
    s.d:call("createShell(app.ShellTrack)", track); s.shots = s.shots + 1
end

local function place(f)
    if s.phase == "kick" and s.stay == nil then local p = s.d:call("get_position"); s.stay = { p.x, p.z } end
    local q, p = s.e:call("get_position"), s.d:call("get_position"); local x, z = q.x + s.to[1], q.z + s.to[2]
    local k = s.phase == "foot" and math.min(1.0, f / THERE) or 1.0; k = k * k * (3.0 - 2.0 * k)
    if s.stay then x, z = s.stay[1], s.stay[2] else x, z = s.from[1] + (x - s.from[1]) * k, s.from[2] + (z - s.from[2]) * k end
    s.d:call("set_position", Vector3f.new(x, p.y, z)); if s.phase == "foot" then turn(s.d, s.from[3] + s.to[3] * k) end
end

local function step()
    local d = getDante(); if not d or d:get_address() ~= s.d:get_address() then finish("no Dante"); return end
    local l = d:call("get_cachedMotion"):call("getLayer", 0); local bk, id, f = l:call("get_MotionBankID"), l:call("get_MotionID"), l:call("get_Frame"); s.t = s.t + 1
    local n = node(s.e); if n ~= s.last then s.last = n; if #s.nodes < 40 then s.nodes[#s.nodes + 1] = string.format("%s@%d", n:match("[^%.]*$"), s.t) end end
    if bk == POSE_BANK and id == POSE and s.t <= 12 then play(l, FOOT); return end      -- the state has begun, with its own motion
    if s.phase == "ask" then if s.t > 12 then finish("the state never came: " .. node(d)) end return end
    if bk ~= BANK then finish("he went on: " .. node(d)); return end
    if id ~= (s.phase == "foot" and FOOT or s.phase == "shot" and SHOT or KICK) + s.add then finish("motion " .. id); return end
    local q = s.e:call("get_position"); s.slid = math.max(s.slid, math.sqrt((q.x - s.root[1]) ^ 2 + (q.z - s.root[2]) ^ 2))
    if s.phase ~= "kick" then
        local pad = d:get_field(b("padInput"))
        if d:get_field(b("currentStyle")) == 2 and pad:get_field(b("buttonTriggerFlags")) & A.Style ~= 0 and s.phase == "shot" and f >= HEARS then s.pressed = true end
        local gone = not lies(s.e) and "it lies no more: " .. n or s.slid > SLIPS and "it slid away"
        if gone and (s.phase == "shot" or f >= THERE) then say("kick at once, %s", gone); heavy(d); play(l, KICK)
        elseif s.phase == "foot" then if f >= PLANTED then play(l, SHOT) end
        else
            if not s.fired and f >= FIRES then s.fired = true; guarded("shot", fire) end
            if s.fired and s.pressed and f >= SOONEST then play(l, SHOT) elseif f >= LAST then heavy(d); play(l, KICK) end
        end
    elseif f >= KICKED and #changed > 0 then putBack() end
    place(f)
end

re.on_pre_application_entry("UpdateMotion", function()
    if s then local ok, e = pcall(step); if not ok then say("error: %s", tostring(e)); finish("error") end return end
    if tune.stomp then guarded("bank", function() local d = getDante(); if d then ready(d) end end) end
end)

-- The Gunslinger action without a direction (PlayerDante.checkSpecial0; it has asked for the buttons and the cancel windows already). While he stomps, a press is a shot and nothing else
sdk.hook(sdk.find_type_definition("app.PlayerDante"):get_method("checkSpecial0"), function(args)
    local store = thread.get_hook_storage(); store.answer = nil
    guarded("press", function()
        if not s and not tune.stomp then return end
        local d = getDante(); local me = sdk.to_managed_object(args[2]); if not d or not me or me:get_address() ~= d:get_address() or d:get_field(b("currentStyle")) ~= 2 then return end
        if s then if s.phase ~= "kick" then store.answer = 0 end return end
        local e, far, off = foe(d)
        if e then if ready(d) then start(d, e, far, off); store.answer = 1 else say("the motions aren't there yet") end elseif far then say("no: %s", far) end
    end)
    if store.answer then return sdk.PreHookResult.SKIP_ORIGINAL end
end, function(r) local a = thread.get_hook_storage().answer; if a then return sdk.to_ptr(a) end return r end)

-- It stays down as long as he stands on it: the time it lies there (app.fsm2.enemy.DownLoop) doesn't run out
sdk.hook(sdk.find_type_definition("app.fsm2.enemy.DownLoop"):get_method("update"), function(args)
    if s then guarded("hold", function() local x = sdk.to_managed_object(args[2]); if s.phase ~= "kick" and x:read_qword(0x40) == s.at then x:set_field("Timer", 60.0) end end) end
end, function(r) return r end)

re.on_script_reset(function() if s then finish("script reset") end; putBack() end)

return {
    -- a press now is the stomp's: the scheme leaves out the Gun button, which would make it Twosome Time
    wants = function() if s then return s.phase ~= "kick" end return guarded("wants", function() local d = getDante(); return d ~= nil and (foe(d)) ~= nil end) == true end,
    menu = function()
        if not imgui.tree_node("DMC3 moves") then return end
        local ch, c = false, false
        c, tune.stomp = imgui.checkbox("Wild Stomp: locked on to a Hell Caina that lies near him, Gunslinger action with Ebony & Ivory", tune.stomp); ch = ch or c
        c, tune.higher = imgui.checkbox("  Boot on top of the body, as in the film (off: DMC3's height, 5.5 cm lower)", tune.higher); ch = ch or c
        c, tune.reach = imgui.slider_float("  Reach in metres (DMC3: 1.1)", tune.reach, 0.8, 3.0, "%.1f"); ch = ch or c
        if ch then json.dump_file(FILE, tune) end
        imgui.tree_pop()
    end }
