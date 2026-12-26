-- TWOSOME TIME, Dante's own, as the player sees it: both guns point at the demons they hit, all round. build.py puts this file into moves.lua as one function (T: what it takes from there); only in the private build.
-- Capcom's has four poses for the free gun (ahead, left, behind, right), chosen by the stick, and a bullet goes at the first demon of a list within 50 degrees of its barrel: the gun may be that far off, and of two demons on one side only one is ever shot.
-- Here the stick's real angle chooses the demon (with nobody there he shoots that way), the demon's the pose, and the arm turns by the rest. The gun ahead does the same with what is before him. Beat, bullets and numbers are the game's.
local T = ...
local guarded, b, yawOf, joint, wrap, chestOf, workOf, hidden, times = T.guarded, T.b, T.yawOf, T.joint, T.wrap, T.chestOf, T.workOf, T.hidden, T.times
-- Which pose for which side: degrees to the left of ahead at which each begins (tools/arm_limits.py, pictures). Behind his back on the left is the right arm's; to behind-right it goes over the right, or it would go through him
local SECTORS = { R = { { -60, 0 }, { 50, 90 }, { 150, 180 }, { 195, -90 }, { 300, 0 } }, L = { { -48, 0 }, { 55, 90 }, { 125, 180 }, { 240, -90 }, { 312, 0 } } }
local POSE, PAD = { ["F&F"] = 0, ["F&L"] = 90, ["F&B"] = 180, ["F&R"] = -90 }, { [0] = 0, [90] = 2, [180] = 1, [-90] = 3 }      -- app.PlayerDante.PadVector
local UPS, DOWN = { R = { [0] = 45.0, [90] = 60.0, [180] = 40.0, [-90] = 60.0 }, L = { [0] = 45.0, [90] = 60.0, [180] = 60.0, [-90] = 45.0 } }, -30.0      -- above that an arm goes through his face
local FAR, CONE, AHEAD, STAYS, SOFT = 30.0, 35.0, 45.0, 10.0, 0.35      -- metres, as Capcom; degrees beside the stick; the gun ahead; how far beyond its side a pose stays; how much of the way an arm does in a frame
local HAND = { [58] = "L", [59] = "R" }                  -- app.ShellID.EI_TwosomeTime_Ebony, _Ivory

local t = nil                                            -- { d, free, pose, want, R = arm, L = arm }; an arm: { e, air, point, dir = { yaw, up }, base }
local easing = {}                                        -- what is left of an arm's turn when the move is over
local shooting = nil

local function look(p, q) local x, y, z = q.x - p.x, q.y - p.y, q.z - p.z; local flat = math.sqrt(x * x + z * z); return math.deg(math.atan(x, z)), math.deg(math.atan(y, flat)), math.sqrt(flat * flat + y * y) end
-- the best demon for an arm: least(way in the world, metres, is it the same as before) says how good, nil not at all
local function best(d, arm, least)
    local p = d:call("get_position"); p = Vector3f.new(p.x, p.y + 1.4, p.z); local found, low = nil, nil
    T.each(function(e)
        if e:call("get_hp") <= 0 then return end
        local way, up, far = look(p, chestOf(e)); if far > FAR or math.abs(up) > 80.0 then return end
        local cost = least(way, far, e:get_address(), arm.e ~= nil and arm.e:get_address() == e:get_address()); if cost and (not low or cost < low) and not hidden(e) then found, low = e, cost end
    end)
    if found and (not arm.e or arm.e:get_address() ~= found:get_address()) then found:add_ref() end
    if arm.e ~= found then arm.e, arm.point = found, nil end
end
local function aim(arm, p)
    if arm.e then local ok, hp = pcall(arm.e.call, arm.e, "get_hp"); if not arm.point or ok and hp > 0 then arm.point = chestOf(arm.e) end return arm.point end
    if arm.air then local a = math.rad(arm.air); return Vector3f.new(p.x + math.sin(a) * 10.0, p.y, p.z + math.cos(a) * 10.0) end
end
local function poseFor(hand, way, now)                   -- way: from where he looks, to the left
    local s, a = SECTORS[hand], way; while a < s[1][1] do a = a + 360.0 end; while a >= s[1][1] + 360.0 do a = a - 360.0 end
    for i = 1, 4 do if s[i][2] == now then for _, x in ipairs({ a, a - 360.0, a + 360.0 }) do if x > s[i][1] - STAYS and x < s[i + 1][1] + STAYS then return now end end end end
    for i = 4, 1, -1 do if a >= s[i][1] then return s[i][2] end end return 0
end

local function step()
    local d = T.dante(); local set, pose; if d and T.on() then set, pose = T.node(d):match("EI_TwosomeTime%.TwosomeTime_(%a+)%.(F&%a)$") end
    if not set or t and t.d:get_address() ~= d:get_address() then if t then easing = { d = t.d, R = t.R, L = t.L, n = 0 }; t = nil end return end
    if not t then t = { d = d, R = {}, L = {} }; easing = {} end
    t.free, t.pose = set == "Left" and "R" or "L", POSE[pose]; local yaw = yawOf(d)
    -- the free gun
    local stick = nil; if not d:get_field(b("padInput")):call("isNoLeverInputL", 5.0) then stick = math.deg(d:get_field(b("inputAngle"))); t.want = wrap(stick - yaw) end
    local arm, ahead = t[t.free], t[t.free == "R" and "L" or "R"]; local want = yaw + (t.want or t.pose)
    best(d, arm, function(way, far, _, same)
        if not stick and same then return -1000.0 end      -- without the stick it stays at the one it has
        local off = math.abs(wrap(way - want)); return off <= CONE and off + far * 0.1 - (same and 5.0 or 0.0) or nil end)
    arm.air = not arm.e and want or nil
    local way = want; if arm.e then way = look(d:call("get_position"), chestOf(arm.e)) end
    t.to = poseFor(t.free, wrap(way - yaw), t.pose)
    -- the gun ahead: the one he is locked on to, else the nearest before him, and rather not the free gun's
    local lock, taken = T.locked(d), arm.e and arm.e:get_address()
    best(d, ahead, function(way, far, at, same) return math.abs(wrap(way - yaw)) <= AHEAD and far - (lock and lock:get_address() == at and 1000.0 or 0.0) - (same and 1.0 or 0.0) + (at == taken and 100.0 or 0.0) or nil end)
end
-- The game writes the pose down in PadInputGunBlend.update, out of the stick, and changes to it when the motion allows: ours goes over it
sdk.hook(sdk.find_type_definition("app.fsm2.player.pl0100.PadInputGunBlend"):get_method("update"), function() end, function(r)
    if t and t.to then guarded("pose", function() t.d:get_field(b("uvPadVecter")):call("set_data", PAD[t.to]) end) end return r
end)

-- An arm turns from where the motion has its barrel. Sideways exactly, also while one pose goes over into another; for up and down from the mean of the last frames, so that the recoil (an action on a layer of its own) stays to be seen
local function turned(d, hand, arm, goal, inward)
    local tr = d:call("get_GameObject"):call("get_Transform"); local u, g = tr:call("getJointByName", hand .. "_UpperArm"), tr:call("getJointByName", hand .. "_WeaponHand"); local r, q = u:call("get_Rotation"), g:call("get_Rotation")
    if arm.wrote and math.abs(r.w * arm.wrote[1] + r.x * arm.wrote[2] + r.y * arm.wrote[3] + r.z * arm.wrote[4]) > 0.999999 then return end      -- the motion hasn't set it (a pause)
    local k = hand == "L" and 1.0 or -1.0; local x, y, z = k * (1.0 - 2.0 * (q.y * q.y + q.z * q.z)), k * 2.0 * (q.x * q.y + q.w * q.z), k * 2.0 * (q.x * q.z - q.w * q.y)
    local yaw, up = math.deg(math.atan(x, z)), math.deg(math.asin(math.max(-1.0, math.min(1.0, y)))); arm.base = arm.base and arm.base + (up - arm.base) * 0.1 or up
    arm.side, arm.up = arm.side or 0.0, arm.up or 0.0; local side, rise = 0.0, 0.0
    if goal then
        local way, high = look(g:call("get_Position"), goal); arm.dir = arm.dir or yaw; arm.dir = wrap(arm.dir + wrap(way - arm.dir) * SOFT); side = math.max(-80.0, math.min(80.0, wrap(arm.dir - yaw))); arm.side = side
        local most = UPS[hand][arm.pose] - (arm.pose == 0 and math.max(0.0, (hand == "R" and 1.0 or -1.0) * wrap(arm.dir - yawOf(d))) or 0.0)      -- across his chest it can't go up as far
        rise = math.max(DOWN, math.min(math.max(12.0, most), high)) - arm.base
    else arm.side = arm.side * (1.0 - SOFT); arm.dir = nil end
    arm.up = arm.up + (rise - arm.up) * SOFT
    local a, c, w = math.rad(arm.side) / 2.0, -math.rad(arm.up) / 2.0, math.rad(yaw + arm.side)      -- about y; then about the level axis across the arm
    local n = times(times({ math.cos(c), math.cos(w) * math.sin(c), 0.0, -math.sin(w) * math.sin(c) }, { math.cos(a), 0.0, math.sin(a), 0.0 }), { r.w, r.x, r.y, r.z }); arm.wrote = n; u:call("set_Rotation", Quaternion.new(n[1], n[2], n[3], n[4]))
end
re.on_pre_application_entry("LateUpdateBehavior", function()
    if t then for _, h in ipairs({ "R", "L" }) do guarded("arm", function() local arm = t[h]; arm.pose = h == t.free and t.pose or 0; turned(t.d, h, arm, aim(arm, joint(t.d, h .. "_WeaponHand"))) end) end
    elseif easing.d then
        easing.n = easing.n + 1; for _, h in ipairs({ "R", "L" }) do guarded("arm back", function() local arm = easing[h]; if arm.side then turned(easing.d, h, arm, nil) end end) end; if easing.n > 10 then easing = {} end
    end
end)
re.on_pre_application_entry("UpdateMotion", function() if not guarded("Twosome Time", function() step(); return true end) then t = nil end end)

-- The shot: its direction, and whom it is for
sdk.hook(sdk.find_type_definition("app.PlayerDante"):get_method("createShell(app.ShellTrack)"), function(args)
    local st = thread.get_hook_storage(); st.track = nil; if not t or T.gun() then return end
    guarded("shot", function()
        local track = sdk.to_managed_object(args[3]); local hand = HAND[T.num(track:get_field("ShellID"))]; local arm = hand and t[hand]; if not arm then return end
        local p = joint(t.d, hand .. "_WeaponHand"); local q = aim(arm, p); if not q then return end
        local x, y, z = q.x - p.x, q.y - p.y, q.z - p.z; local n, a = math.sqrt(x * x + y * y + z * z), math.rad(yawOf(t.d)); local was = track:get_field("Direction"); st.track, st.x, st.y, st.z = track, was.x, was.y, was.z
        track:set_field("Direction", Vector3f.new((x * math.cos(a) - z * math.sin(a)) / n, y / n, (x * math.sin(a) + z * math.cos(a)) / n)); shooting = arm
    end)
end, function(r)
    shooting = nil; local st = thread.get_hook_storage(); if st.track then guarded("track", function() st.track:set_field("Direction", Vector3f.new(st.x, st.y, st.z)) end); st.track = nil end return r
end)

return { arm = function() return shooting end }          -- the arm that shoots right now, for the hook on getLockOnRangeInTarget in moves.lua
