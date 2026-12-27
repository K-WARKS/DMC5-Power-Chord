-- FREE RIDE, DMC3's: he lands on a lying demon with Jump held, pushes off with his left foot and rides it about; at the end he leaps off backwards and the leap sends the body off. build.py puts this file into moves.lua as one function (T: what it takes from there); only in the private build.
-- Rules, frames and speeds: docs/DMC3_NOTES.md, "Free Ride"; what K decided: docs/HANDOFF.md, step 7. Motions, one set for each shape of body (tools/ride_fit.py): 20 (lands), 21 (pushes off, rides) and 25 (the spin with shots), 26 (the spin with Coyote-A), 27 to 29 (landing, ride and spin with Kalina Ann on his shoulder), 226 (the spin with Dr Faust), 227 to 229 (with both Kalina Anns), 22 and 23 as 20 and 21 without Ebony & Ivory in his hands (tools/build_moves.py); 24 the flip off, for all.
-- He is in the same borrowed state as for the stomp and is moved from here, the body with him. For the hits it is like the one under the boot (moves.lua, held): nothing takes it from there, nothing kills it; the leap is the kick.
local T = ...
local guarded, b, num, node, wrap, yawOf, turn, joint, each = T.guarded, T.b, T.num, T.node, T.wrap, T.yawOf, T.turn, T.joint, T.each
local SPINS, LAST = 5, 326                                -- the spin, from the first motion of the set on; LAST: the newest motion of all, to see whether the game has them
local SIDE, ABOVE = 1.0, 0.5                             -- metres: how far beside the body he may come down, and how high over the floor he is taken over
local DOWN, SNAP, STANDS = 4.0, 3.0, 30.0                 -- frames: until his feet are on it; until the body lies in his line (K: fast); until he pushes off
local PACE = 10.0 / 8.5                                  -- DMC3's metres felt slow (K): he runs 10.0 cm a frame in DMC5, 8.5 there. So the ride is as many times as fast as his run as it was
local FASTER, FASTEST, TURNS, LASTS = 0.01 * PACE, 0.215 * PACE, 6.0, 110.0      -- metres a frame, more in every frame, and at most; degrees a frame; frames
local REACHES = 0.25                                     -- the middle of what the body meets, so far before him
-- The spin, once a ride, with Ebony & Ivory: from so many frames into the ride on, a press before counts then. For 60 frames he shoots, then pushes once more and turns on until he looks ahead again; he turns to his right, a round in 28 frames, and the body on his toe with him, while the way goes on. The ride's clock runs on, as in DMC3: the spin is finished, then he leaps off if the time is up. In Devil Trigger it stands still in the spin
local READY, SHOOTS, WHOLE, ROUND = 29.0, 60.0, 84.0, 28.0
-- a round's shots (DMC3's script of 8-55): frame, left gun?, where the barrel points then, seen from him (out of motion 25; all level within 5 degrees)
local SHOTS = { { 0.0, false, 1.0 }, { 6.0, true, 169.0 }, { 13.0, false, 85.0 }, { 20.0, true, -102.0 } }
local BANG = "SND_DF_WP_GUN_SHOT"                         -- the sound of a plain shot, the same for both guns. The bullets' own is Twosome Time's: Ebony's a heavy one of 2.5 s, over which Ivory's isn't heard (K)
local WORTH, CONE, STEEP, SEES = 50.0, 45.0, 60.0, 30.0    -- damage of each; it takes the nearest demon within so many degrees beside its barrel, over or under it, metres
-- The same spin with the other guns, once a ride whichever it is (K). Their motions hold all of it, the last push, too: the gun's own move over the spin's legs (tools/gun_pose.py)
-- by currentWeaponL. holds: he lands and rides with it in his hands (else they are empty), and frames until it is up when he changes to it on the ride; spin: its motion; starts: what the gun does at the beginning; shots: the spin's frame, where the barrel points then, seen from him; fires: one of them; marks: frame, sound, his voice? (or the gun whose sound it is); waits: not now
-- Coyote-A: Fireworks from its frame 3 on. Capcom's three blasts and two more on the same beat (12, 14, 12, 14 frames), where the twirl brings the barrel level: over the shoulder to the back, then ahead. Pellets, spread, damage, sound and flash are the gun's
local FIREWORKS, ROOM = 64, 1.0                          -- app.ShellID.CA_Fireworks; it leaves so far before his chest, as with Capcom
local GUNS = { [1] = { name = "Fireworks", spin = 6, shots = { { 6.0, 2.0 }, { 19.0, -54.0 }, { 33.0, 27.0 }, { 44.0, -170.0 }, { 58.0, 4.0 } }, rumble = 6,
    marks = { { 12.0, "SND_AUTO_PL0100_V_SP_ATK_FIREWORKS", true }, { 41.0, "SND_MOT_PL0100_MVMT_GUN_PUTAWAY03" }, { 51.0, "SND_MOT_PL0100_MVMT_WP01_003_TURN_COYOTE1" }, { 61.0, "SND_MOT_PL0100_MVMT_WP01_003_TURN_COYOTE2" }, { 76.0, "SND_MOT_PL0100_MVMT_WP01_003_PUTAWAY_COYOTE" } },
    starts = function(d) T.gunOf(d, "app.WeaponCoyoteA"):call(T.FULL:gsub("setActionFullName", "setAction"), sdk.create_managed_string("FireWorks"), 0, 0.0, 0.0, 2, 0, true, true, false, 0) end,      -- the twirl is the gun's own motion
    follows = function(d, f) local l = T.gunOf(d, "app.WeaponCoyoteA"):call("get_cachedMotion"):call("getLayer", 0); if l:call("get_MotionID") == 5000 and l:call("get_Frame") < f + 2.5 then l:call("set_Frame", f + 3.0) end end,      -- it begins at 0 whatever setAction is told (log: 3 behind his arms, the barrel of the last blast pointed back)
    fires = function(d, x, y, z, at, through) T.fire(d, FIREWORKS, x, y, z, at, through, ROOM) end } }
local WITH_THEM, EMPTY = { 0, 1 }, { 2, 3 }              -- landing and ride: with Ebony & Ivory; with nothing in his hands
local function holding(gun) return gun == 0 and WITH_THEM or GUNS[gun] and GUNS[gun].holds or EMPTY end
local FEELS, HIGH, DEEP = 1.2, 0.9, 5.0                   -- a wall so far ahead ends it, looked for at that height; a fall so deep, too
local FALLS = 0.0054                                     -- metres a frame, more in every frame (DMC3)
local HELD, MISSES = 0.4, 4                              -- something else holds him up: he gets less than that part of his way, for so many frames
local BLOW, TRIES = 80.0, 8                              -- the leap's damage; frames in which its hit may find the body
local BACK, FLIP, FROM = "BaseMove.Jump.JumpBack.Normal", 24, 5.0      -- the game's own jump backwards; in it DMC3's flip instead of the game's motion (0/1200), its way and its cancels are the game's; the frame before he leaves the ground
-- Whom he can ride, lying on its back and on its front:
-- lies: degrees from its root to the way from hip to chest (motions 601, 501). From the files, not measured in the game: its joints are a frame late there, and moved by that the body shook more and more (K's first test)
-- rises: until which frame of its getting up (602, 502) it is still flat enough to land on: its trunk's upper side is up to 0.65 m high then, lying 0.3
-- ahead: its hip lies so far before the middle of him (tools/ride_fit.py has the same number); set: his motions on it; head: always its head first, else whichever is nearer; feet: ahead, when its feet are; high: his boots are so much higher than on the others when he lands; over: which side is up shows in his chest's other axis (Y: 0.5 to 1 up on his front, -0.9 on his back; his Z is level both ways)
local KINDS = {
    ["app.Em0000"] = { { lies = 171.5, rises = 12.0, ahead = 0.25, set = 20 }, { lies = 4.0, rises = 18.0, ahead = 0.25, set = 20 } },      -- Hell Caina: his right boot is over its stomach, the left one over its thighs
    ["app.Em0001"] = { { lies = 171.6, rises = 12.0, ahead = 0.12, set = 30 }, { lies = 4.0, rises = 40.0, ahead = -0.05, set = 40, head = true, high = 0.47 } },      -- Hell Antenora: on her front the right boot is on her hump, the left one on her hips (K's pick)
    ["app.Em0600"] = { nil, { lies = 7.6, rises = 51.0, ahead = -0.10, feet = 0.27, set = 50, high = 0.15 } },      -- Scudo and Proto Angelo never lie on their backs, they roll over as they land; both boots are over his waist, or over his shoulder blades with his feet ahead
    ["app.Em0002"] = { nil, { lies = 1.3, rises = 18.0, ahead = -0.15, set = 100, head = true, high = 0.18, further = true } },      -- Hell Judecca, she never lies on her back either: over her shoulders (K's picks, here and below)
    ["app.Em0100"] = { { lies = 163.2, rises = 39.0, ahead = -0.50, set = 60, head = true }, { lies = 0.8, rises = 60.0, ahead = -0.40, set = 70, head = true, high = 0.09 } },      -- Empusa: over her chest, before the sac; so always her head first
    ["app.Em0102"] = { { lies = 163.2, rises = 39.0, ahead = -0.35, set = 80, head = true, high = 0.06 }, { lies = 0.8, rises = 60.0, ahead = -0.40, set = 90, head = true, high = 0.12 } },      -- Red Empusa: the same skeleton and motions, another body
    ["app.Em0300"] = { { lies = 190.8, rises = 13.0, ahead = -0.45, set = 110, head = true, high = 0.34, over = true }, { lies = 5.2, rises = 9.0, ahead = -0.35, set = 120, head = true, high = 0.50, over = true } },      -- Baphomet: on his belly, or the right boot on the slope of his hump, the left one on the small of his back (K's pick)
}
KINDS["app.Em0601"] = KINDS["app.Em0600"]
local function shape(e, up) local x = KINDS[T.kindOf(e)]; return up and x[1] or x[2] end
local NOFALL, GUNS_ON, FLY = 0x1000000000, 0x800, 0x2                     -- PlayerStatusTmp.NoAutoFall: the game doesn't start his fall; GunAttack: nor changes his gun (updateWeaponChange); TempStatus.Fly: nor the body's

local r = nil                                            -- the ride: { d, e, at, hc, phase = ask, land, ride, kick; ... }
local flip = nil                                         -- { d, t }: the leap has begun, its motion has not
local last, before = nil, nil                            -- his height a frame ago, his place
local function say(fmt, ...) T.log(string.format("ride: " .. fmt, ...)) end
local function smooth(k) k = math.max(0.0, math.min(1.0, k)); return k * k * (3.0 - 2.0 * k) end
local function round(a, x, z) a = math.rad(a); return x * math.cos(a) + z * math.sin(a), -x * math.sin(a) + z * math.cos(a) end      -- out of what one who looks that way has to his left and ahead, into the world

local CS, filters = "app.Collision.CollisionSystem", {}
local function hits(ax, ay, az, cx, cy, cz)
    local cs = sdk.get_managed_singleton(CS); filters[1] = filters[1] or sdk.find_type_definition(CS .. ".Filter"):get_field("TerrainCheckPlayer"):get_data(nil) or error("no filter")
    return cs:call("castRay(via.vec3, via.vec3, via.physics.FilterInfo)", Vector3f.new(ax, ay, az), Vector3f.new(cx, cy, cz), filters[1]) == true
end
-- the floor between two heights, or nil
local function floor(x, z, top, low)
    if not hits(x, top, z, x, low, z) then return nil end
    for _ = 1, 9 do local m = (top + low) / 2.0; if hits(x, top, z, x, m, z) then low = m else top = m end end return low
end

local function flag(c, field, bits) local t = c:get_field(b(field)); t:write_qword(0x10, t:read_qword(0x10) | bits) end
local function still(c) c:call("set_speedY", 0.0) end
-- both flags are for one frame only
local function status() guarded("ride: no fall", flag, r.d, "playerStatusTmp", (r.spin and r.spin.gun or r.phase ~= "ride" and r.hold.up) and NOFALL | GUNS_ON or NOFALL); guarded("ride: fly", flag, r.e, "tempStatus", FLY) end
local function layer(c) return c:call("get_cachedMotion"):call("getLayer", 0) end

-- where its hip is as seen from its root: off it as long as the physics has a say. Out of the joints' own numbers, which don't know where the body is and so are never late
local function hipOf(e)
    local tr = e:call("get_GameObject"):call("get_Transform"); local a, h = tr:call("getJointByName", "root"), tr:call("getJointByName", "Hip"); local p, q, v = a:call("get_LocalPosition"), a:call("get_LocalRotation"), h:call("get_LocalPosition")
    local yaw = math.deg(2.0 * math.atan(q.y, q.w)); local x, z = round(yaw, v.x, v.z); return p.x + x, p.z + z, wrap(yaw)
end
-- A lying demon is a ragdoll (app.EnemyRagdoll: the track of its lying motions gives its physics all the weight), which stays where it is and is pulled along by its hip, up to 1.5 m behind (K: "a ragdoll that's being dragged around"). DMC3's is a body in a motion, fixed to his boot.
-- So under him its trunk is one, too: those bodies only follow the motion ("keyframed"), and the pose there is the motion's. Its arms, its legs from the knees on, neck and head stay limp and are dragged along (K's pick; all stiff looks bad, its weapon most of all).
-- DynamicStates: as the state it lies in, but without the demon itself being pulled to where its body is
local FOLLOWS, FALLS_FREE = 2, 3                         -- via.dynamics.RigidBodyState.KeyFramed, .Dynamic
local LIMP = {}; for _, n in ipairs({ "Neck", "Head", "L_UpperArm", "L_Forearm", "L_Hand", "R_UpperArm", "R_Forearm", "R_WeaponHand", "L_Shin", "L_Foot", "R_Shin", "R_Foot", "Neck_Middle", "L_WeaponHand", "L_WUpperArm", "L_WForearm", "R_WUpperArm", "R_WForearm", "Neck2", "Tail_00", "Tail_02", "Tail_04", "Tail_06" }) do LIMP[n] = true end
local hashes = {}
local function hash(n) hashes[n] = hashes[n] or sdk.find_type_definition("via.murmur_hash"):get_method("calc32(System.String)"):call(nil, n) & 0xFFFFFFFF; return hashes[n] end
sdk.hook(sdk.find_type_definition("app.EnemyRagdoll"):get_method("updateRagdollSequence"), function(args)
    local store = thread.get_hook_storage(); store.rag = nil; if not r or r.sent then return end
    guarded("ride: ragdoll", function()
        local g = sdk.to_managed_object(args[2]); local e = g:call("get_cachedEnemy"); if not e or e:get_address() ~= r.at then return end
        g:call("get_track"):set_field("BlendWeight", 1.0); g:set_field("setStates", hash("DynamicStates")); store.rag = g      -- for this one frame, the game takes it back
    end)
end, function(x)
    local g = thread.get_hook_storage().rag; if not g or not r then return x end
    guarded("ride: limbs", function()
        local weight = math.max(0.0, 1.0 - r.f / SNAP); g = g:call("get_cachedRagdoll")      -- in the trunk the physics fades out while it snaps into his line
        for i = 0, g:call("get_NumRigidBodies") - 1 do local n = g:call("getJointName", i); if (i > 0 or n == "Hip") and n ~= "Null_Offset" then local free = LIMP[n] == true; g:call("setStates", i, free and FALLS_FREE or FOLLOWS); g:call("setBlendWeights", i, free and 1.0 or weight) end end      -- 0 is the box round the standing demon (Null_Offset), but Hell Antenora has none: there it is her hip, as on Baphomet, whose box is the last one
    end)
    return x
end)
-- Dust: Capcom's own (they choose dust, splashes or nothing by the floor), by container and number in the lists of effects: what Dante's Stinger does along the floor, 0-6 as it starts, then 0-3 every 4 frames (K's pick).
-- Sparks: the demon's own effect for metal dragged along the floor (K: for whatever metal touches the ground during a ride): Hell Caina's scythe before its hard blow, 2-10 every 5 frames
local PUSHES, START, DUST = 10.0, { 0, 6 }, { 0, 3, 4 }     -- PUSHES: the frame of the ride's motion in which his left foot pushes off
-- For the others the same file in a copy of an entry of theirs (like), laid where the tip of each blade is, its sparks flying back along the way. blades: joint, the tip as seen from there (the weapons' meshes, which hang on it), the copy's number.
-- Not Antenora's own (0-7): its layers hang on her joint "root" by themselves, wherever the entry is laid (K saw them at her hands twice), and it cuts a short straight gash into the floor each time (K: out)
local SCRATCH = "VFX/EffectEditer/EFD_Enemy/EFD_em0000/efd_03_em0000_005_00.efx"
local function edges(x, z) return { { "L_WeaponHand", x, z, 916 }, { "R_WeaponHand", -x, z, 917 } } end
local SPARKS, BACKWARDS, LIFTED = { ["app.Em0000"] = { 2, 10, 5 }, ["app.Em0001"] = { 0, 7, 4, blades = edges(0.0, 1.33) }, ["app.Em0002"] = { 0, 4, 4, blades = edges(0.63, 2.38) },
    ["app.Em0600"] = { 0, 2, 3, blades = { { "R_WeaponHand", 0.16, 1.82, 916 } } }, ["app.Em0601"] = { 0, 1, 3, blades = { { "R_WeaponHand", 0.0, 2.79, 916 } } } }, 90.0, 0.6      -- the file's way is to its left; LIFTED: a tip that is higher over the floor makes none
-- On top (K's picks): copies of the game's own elements with a size and a place of ours: { container, number, size, to his left, ahead, turned by, the copy's number }. At the push what a sword does to the floor, under his left foot and turned round, so that it flies out behind him; at the leap the ring of an enemy step, in Devil Trigger what Balrog's dive kick does to the floor
local PUSH, RING, DIVE = { 1, 1, 1.0, 0.2, -0.35, 180.0, 911 }, { 0, 11, 2.0, 0.0, 0.2, 0.0, 912 }, { 4, 56, 1.0, 0.0, 0.2, 0.0, 913 }
local JUMP = { 0, 2 }                                    -- the dust of every jump of his
local function effect(c, k, n) return c:call("get_cachedEffect"):call("requestEffectFromFsm(System.UInt32, System.UInt32, System.Int32)", k, n, -1) end
local files = {}
local function file(path)
    if not files[path] then local f = sdk.create_resource("via.effect.EffectResource", path); if not f then error("file not found: " .. path) end; files[path] = f:add_ref():create_holder("via.effect.EffectResourceHolder"):add_ref() end return files[path]
end
local function own(d, x, turned)                         -- false: he has no such effects, Balrog isn't with him
    local data, id = d:call("get_cachedEffect"):call("getStandardData", x[1], -1), x[7]; if not data then return false end; local el = data:call("getElementFromID", id)
    if not el then
        local like = data:call("getElementFromID", x[2]) or error("no effect " .. x[1] .. "-" .. x[2])
        el = sdk.create_instance("via.effect.script.EPVStandardData.Element"):add_ref(); el:call(".ctor"); like:call("CopyTo", el)
        if x.file then
            el:call("setResourcesCount", 1); el:call("setResources", 0, file(x.file)); for k, v in pairs({ IsLanding = true, IsUseTerrainNormal = true, SearchTerrainDistance = 1.0, EndType = 1, ActionOnProviderDestroy = 1, RelationType = 0, JointName = "" }) do el:set_field(k, v) end      -- as in the entry the file is from, but for the joint
        else local n = like:call("getResourcesCount"); el:call("setResourcesCount", n); for i = 0, n - 1 do el:call("setResources", i, like:call("getResources", i)) end end      -- CopyTo leaves the files out
        if not el:call("get_Valid") then error("the copy of " .. x[1] .. "-" .. x[2] .. " has no file") end
        el:set_field("ID", id); data:get_field("Elements"):call("Add", el)
    end
    el:set_field("Offset", Vector3f.new(x[4], 0.0, x[5])); el:set_field("Rotation", Vector3f.new(0.0, turned or x[6], 0.0)); el:set_field("Scale", Vector3f.new(x[3], x[3], x[3]))
    return effect(d, x[1], id)
end
-- Dust belongs to his way, not to where he looks: in the spin a copy turned back by as much
local COPIES = { [DUST[2]] = { DUST[1], DUST[2], 1.0, 0.0, 0.0, 0.0, 914 }, [START[2]] = { START[1], START[2], 1.0, 0.0, 0.0, 0.0, 915 } }
local function dust(x) local off = wrap(r.yaw - r.face); if math.abs(off) < 1.0 then effect(r.d, x[1], x[2]) else own(r.d, COPIES[x[2]], off) end end
-- Sounds, by the names of the game's own events (their hash is the request); his voice goes through his face
local CONTAINER, FACE = "via.wwise.WwiseContainer", "app.WwiseFacialController"
local THUD, WHOOSH, STEP = { "SND_MOT_HELL_DOWN_BIG", ["app.Em0600"] = "SND_MOT_EM0600_EM0601_MT_DOWN_COM", ["app.Em0601"] = "SND_MOT_EM0600_EM0601_MT_DOWN_COM", ["app.Em0002"] = "SND_MOT_EM0002_MT_DOWN", ["app.Em0100"] = "SND_MOT_EM0100_MT_DOWN_COM", ["app.Em0102"] = "SND_MOT_EM0100_MT_DOWN_COM", ["app.Em0300"] = "SND_MOT_EM0300_MVMT_DOWN_HEAD" }, "SND_MOT_PL_CMN_STINGER_JUMP", "SND_AUTO_PL_CMN_ENEMYSTEP"      -- the jump itself is in the motion of the flip, at 7
local FLOOR, AGAIN = "SND_COL_PL_MT_SLIDE_L", 18         -- his soles skidding, by the floor's material, 0.8 to 1 s long and some 10 dB below the scythe: too quiet alone (K), so two at once every so many frames
local SCRAPE = { ["app.Em0000"] = { "SND_MOT_EM0000_FX_BIGSCRAPE" }, ["app.Em0001"] = { "SND_MOT_EM0001_FX_COUNTER_SCRAPE1", "SND_MOT_EM0001_FX_COUNTER_SCRAPE3" } }      -- its scythe along the floor, 1.7 s: as long as the ride; Antenora's as in that dash of hers, the second is the same recording
-- Judecca and the Angelos have no sound of a blade along the floor, nor has Dante, and the Hells' can't be lent to them (NATIVE_NOTES.md)
local SHOUT, JOY = "SND_AUTO_PL0100_V_ATK_M", "SND_AUTO_PL0100_V_ATK_JOY"      -- at the push "Ha!", "Yeah!"; at the leap "Alright!", "Haha, yeah!", "Woo-hoo!" (K's picks)
local function container(c, kind) return c:call("get_GameObject"):call("getComponent(System.Type)", sdk.typeof(kind or CONTAINER)) or error("no " .. (kind or CONTAINER)) end
local function sound(c, name, kind) guarded("ride: " .. name, function() container(c, kind):call("trigger(System.UInt32)", hash(name)) end) end
local function sparks(x)
    if not x.blades then effect(r.e, x[1], x[2]); return end
    local p, yaw, tr = r.e:call("get_position"), yawOf(r.e), r.e:call("get_GameObject"):call("get_Transform")
    for _, k in ipairs(x.blades) do
        local j = tr:call("getJointByName", k[1]) or error("no joint " .. k[1]); local q, ax, az = j:call("get_Position"), j:call("get_AxisX"), j:call("get_AxisZ"); local tx, ty, tz = q.x + ax.x * k[2] + az.x * k[3], q.y + ax.y * k[2] + az.y * k[3], q.z + ax.z * k[2] + az.z * k[3]
        if ty - r.y < LIFTED then local lx, lz = round(-yaw, tx - p.x, tz - p.z); own(r.e, { x[1], x[2], 1.0, lx, lz, wrap(r.yaw + BACKWARDS - yaw), k[4], file = SCRATCH }) end
    end
end
local function trail(before)                             -- along the floor, as time goes by
    if r.time < PUSHES then return end
    if before < PUSHES then
        dust(START)
        sound(r.d, WHOOSH); sound(r.d, SHOUT, FACE); guarded("ride: on top", own, r.d, PUSH)
        if SCRAPE[r.kind] then r.scrapes = SCRAPE[r.kind]; for _, n in ipairs(r.scrapes) do sound(r.e, n) end end
    end
    if r.air then return end
    local function every(n) return math.floor((r.time - PUSHES) / n) > math.floor((before - PUSHES) / n) end
    if every(DUST[3]) then guarded("ride: dust", dust, DUST) end
    local x = SPARKS[r.kind]; if x and every(x[3]) then guarded("ride: sparks", sparks, x) end
    if every(AGAIN) then sound(r.d, FLOOR); sound(r.d, FLOOR) end
end
local function off()                                     -- at the leap
    sound(r.d, STEP); sound(r.d, JOY, FACE); if not r.air then effect(r.d, JUMP[1], JUMP[2]); if not (T.devil(r.d) and guarded("ride: on top in Devil Trigger", own, r.d, DIVE)) then guarded("ride: on top", own, r.d, RING) end end
end

-- On its back? While it still rolls out of its landing its chest says so (its Z points up then, in 601 as in the landings)
local function faces(e)
    if T.lies(e) then return T.onBack(e) end
    local id = layer(e):call("get_MotionID"); if id == 602 or id == 502 then return id == 602 end      -- getting up
    local tr = e:call("get_GameObject"):call("get_Transform"); local r = (tr:call("getJointByName", "Chest") or tr:call("getJointByName", "Chest1")):call("get_Rotation")
    if KINDS[T.kindOf(e)][2].over then return r.x * r.x + r.z * r.z > 0.5 end return r.y * r.z - r.w * r.x > 0.0      -- Judecca has two
end

local function finish(why)
    local x = r; r = nil; if not x then return end
    if x.scrapes then guarded("ride: silence", function() for _, n in ipairs(x.scrapes) do container(x.e):call("stopTriggered(System.UInt32, System.Single)", hash(n), 0.15) end end) end
    for _, m in ipairs(x.missiles or {}) do guarded("ride: missile", m[1].call, m[1], "removeIgnoreHitObject(via.GameObject)", m[2]) end      -- those still on their way may hit it now (they flew right through it, K)
    x.rammed = (x.rammed or 0) + T.unram()
    T.putBack(); if x.before then guarded("ride: war", T.war, x.d, x.e, x.before) end
    say("over in '%s' (%s): %.0f frames of ride, %.1f m, fastest %.3f a frame, fell %.1f m, held up %d frames, rammed %d; its states: %s", x.phase, why, x.time, x.way, x.most, x.deep, x.stuck, x.rammed, table.concat(x.nodes, " > "))
end

-- at the very start of getting up
local function rises(e)
    local x = KINDS[T.kindOf(e)]; if not x or not node(e):find("GetUpFace", 1, true) then return false end
    local l = e:call("get_cachedMotion"):call("getLayer", 0); local id = l:call("get_MotionID"); x = id == 602 and x[1] or id == 502 and x[2]; return x and l:call("get_Frame") <= x.rises or false
end
-- the lying demon he is about to come down on
local function under(d)
    local p = d:call("get_position"); local best, near, why = nil, SIDE, nil
    each(function(e)
        if not KINDS[T.kindOf(e)] or T.down(e) ~= true and not rises(e) then return end
        local up = p.y - e:call("get_position").y; if up < -0.2 or up > 1.7 then return end
        local far = T.place(e, p); if far <= near then best, near = e, far elseif far < 2.0 then why = far end
    end)
    return best, near, why
end

local function begin(d, e, far, fall)
    e:add_ref(); d:add_ref(); T.land(); local up = faces(e) and KINDS[T.kindOf(e)][1] ~= nil; local kind, lay = shape(e, up), T.lies(e) and "lies" or T.lands(e) and "lands" or "gets up"; local p, q = d:call("get_position"), e:call("get_position")
    r = { d = d, e = e, kind = T.kindOf(e), at = e:get_address(), hc = e:call("get_cachedHitController"):get_address(), phase = "ask", t = 0, f = 0.0, time = 0.0, spent = 0.0, v = 0.0, way = 0.0, most = 0.0, deep = 0.0, fall = 0.0, stuck = 0, held = 0, nodes = {},
          x = p.x, y = q.y, z = p.z, from = p.y, yaw = yawOf(d), lies = kind.lies, ahead = kind.ahead, set = kind.set, high = kind.high or 0.0, further = kind.further, was = { q.x, q.z, yawOf(e) } }
    r.face = r.yaw; r.hold, r.up, r.cues = holding(num(d:get_field(b("currentWeaponL")))), 0.0, {}
    r.flip = not kind.head and math.abs(wrap(r.yaw - r.was[3] - r.lies)) > 90.0 and 180.0 or 0.0      -- its feet ahead, if they are nearer to his way than its head
    if r.flip ~= 0.0 then r.ahead = kind.feet or r.ahead end
    r.before = T.truce(d, e); guarded("ride: ram", T.ram, d, e); if SPARKS[r.kind] and SPARKS[r.kind].blades then guarded("ride: file", file, SCRATCH) end      -- half a second before it is needed: it takes a while to load
    e:call(T.FULL, sdk.create_managed_string(node(e):match("^(.*%.)") .. "DamageDownFace" .. (up and "Up" or "Down")), 0, 0.0, 3.0, 2, 0, true, true, false, 0)      -- its own answer to a shot (K's pick)
    d:call(T.FULL, sdk.create_managed_string(T.STATE), 0, 0.0, 3.0, 2, 0, true, true, false, 0)
    say("on %s, %.2f m beside it, %.2f m over its floor, falling %.2f a frame, it %s on its %s, %s ahead, out of %s", T.kindOf(e), far, p.y - q.y, fall, lay, up and "back" or "front", r.flip == 0.0 and "head" or "feet", node(d))
end

local function play(l, which, blend, from) r.which = r.set + which; l:call("changeMotion", T.BANK, r.which, from or 0.0, blend or 3.0, 2, 1) end
local function clanks(pace) r.cues = {}; for i, x in ipairs(r.hold.sounds or {}) do r.cues[i] = { r.f + x[1] * pace, x[2] } end end
local function lands(l) play(l, r.hold[1]); clanks(1.0) end
local function rides(l, blend, from) play(l, r.hold[2], blend, from) end

-- The gun he has chosen (the slot changes at the press) is in his hands at once, as long as he doesn't spin (K: more control). The game would wait until its own states allow it
local function gunIn(d) return num(d:get_field(b("currentWeaponL"))) end
local function takes(d, l)
    local want, has = num(d:call("get_nextWeaponL")), gunIn(d); if want ~= has then d:call("changeWeaponL", want, 0x7FFFFFFF); say("gun %d instead of %d at %.0f", want, has, r.time); has = gunIn(d) end
    local hold = holding(has); if hold == r.hold then return end
    local was = r.hold; r.hold = hold; clanks(0.5); rides(l, hold.up or was.up and 8.0 or 4.0, l:call("get_Frame")); if hold.up then r.up = r.time + hold.up end
end
local function clank(gun, name) guarded("ride: " .. name, function() T.gunOf(r.d, gun):call("soundTrigger(System.String)", sdk.create_managed_string(name)) end) end
local function cues() for i = #r.cues, 1, -1 do local x = r.cues[i]; if r.f >= x[1] then table.remove(r.cues, i); clank(r.hold.gun, x[2]) end end end

-- the body under him: its hip where his boots are, its length along his line
local function drag(k)
    local lx, lz, turned = hipOf(r.e); local yaw = r.face + r.flip - r.lies - turned; local x, z = round(r.face, 0.0, r.ahead); local hx, hz = round(yaw, lx, lz); x, z = r.x + x - hx, r.z + z - hz
    if k < 1.0 then x, z, yaw = r.was[1] + (x - r.was[1]) * k, r.was[2] + (z - r.was[2]) * k, r.was[3] + wrap(yaw - r.was[3]) * k end
    turn(r.e, yaw); r.e:call("set_position", Vector3f.new(x, r.y, z)); guarded("ride: its fall", still, r.e)
end

-- the leap: the stomp's kick with less damage, asked for from here, and the game's jump backwards
local function leap(why)
    r.phase, r.why, r.tries = "kick", why, 0; r.rammed = T.unram(); if r.spun then r.spin, r.face = nil, r.yaw; turn(r.d, r.yaw); r.d:call("set_position", Vector3f.new(r.x, r.y, r.z)); drag(1.0) end; T.arm(r.d, r.e, BLOW, r.further)
    for _, k in ipairs({ "inertiaVector", "inertiaVectorNew", "inertiaVectorReserved", "inertiaTmp" }) do guarded("ride: " .. k, function() r.d:call("set_" .. k, Vector3f.new(0.0, 0.0, 0.0)) end) end      -- else he takes the ride's way with him
    guarded("ride: jumps", function() r.d:call("clearJumpStatus", true) end)
    r.d:call(T.FULL, sdk.create_managed_string(BACK), 0, 0.0, 3.0, 2, 0, true, true, false, 0); flip = { d = r.d, t = 0 }; guarded("ride: off", off)
end
local function flips()
    flip.t = flip.t + 1; local l = layer(flip.d)
    if node(flip.d) == BACK and l:call("get_MotionBankID") == 0 and l:call("get_MotionID") == 1200 then l:call("changeMotion", T.BANK, FLIP, FROM, 3.0, 2, 1); flip = nil
    elseif flip.t > 6 then say("no flip: %s, motion %d/%d", node(flip.d), l:call("get_MotionBankID"), l:call("get_MotionID")); flip = nil end
end

-- whom a shot goes at: the nearest one within its cone, never the one under him; nobody there: straight on
local function nearest(p, way)
    local best, near, bx, by, bz = nil, SEES, nil, nil, nil
    each(function(e)
        if e:get_address() == r.at or e:call("get_hp") <= 0 then return end
        local q = T.chestOf(e); local x, y, z = q.x - p.x, q.y - p.y, q.z - p.z; local flat = math.sqrt(x * x + z * z); local far = math.sqrt(flat * flat + y * y)
        if far >= near or math.abs(wrap(math.deg(math.atan(x, z)) - way)) > CONE or math.abs(math.deg(math.atan(y, flat))) > STEEP or T.hidden(e) then return end
        best, near, bx, by, bz = e, far, x, y, z
    end)
    if not best then bx, bz = round(way, 0.0, 1.0); by = 0.0 end return best, bx, by, bz
end
local function shot(d, left, way)
    local best, bx, by, bz = nearest(joint(d, left and "L_WeaponHand" or "R_WeaponHand"), way)
    r.spin.shots = r.spin.shots + 1; if best then r.spin.aimed = r.spin.aimed + 1 end
    T.shoot(d, left, bx, by, bz, best, r.e, WORTH, BANG)
end
-- The shots, once the motions have set his joints: before that they are where they were a frame ago, and the flash hangs a quarter of a metre behind the gun
local function blasts(d, s, g)                             -- the other guns: by the frame of the motion itself
    local l = layer(d); if l:call("get_MotionID") ~= r.which then return end
    local f = l:call("get_Frame"); while s.shots < #g.shots and f >= g.shots[s.shots + 1][1] do
        local n = s.shots; s.shots = n + 1; guarded("ride: blast", function()
            local x = g.shots[n + 1]; if g.rumble then d:call("requestPadShake(System.UInt32)", g.rumble) end; if g.homes then g.fires(d, r.e, n) return end
            local way = r.yaw - 360.0 / ROUND * x[1] + x[2]; local best, bx, by, bz = nearest(joint(d, "Chest"), way); if best then s.aimed = s.aimed + 1 end
            g.fires(d, bx, by, bz, best, r.e)
        end)
    end
end
local function shots()
    local d, s = r.d, r.spin; if s.gun then blasts(d, s, s.gun) return end
    while true do                                        -- which way the barrel points is in the table
        local x = SHOTS[s.shots % #SHOTS + 1]; local at = math.floor(s.shots / #SHOTS) * ROUND + x[1]; if at >= SHOOTS or s.t < at + 1.0 then break end
        local n = s.shots; if not guarded("ride: shot", function() shot(d, x[2], r.yaw - 360.0 / ROUND * at + x[3]); return true end) then s.shots = n + 1 end
    end
end
-- Kalina Ann's missiles go for the targets in a list of his, one after the other (setupMultipleLockOn makes it of those the camera sees): here everyone round him, the nearest first (K), never the one under him. Nobody there: straight on
local MULTIPLE, TWINS, KALINA = 74, 77, "app.WeaponKalinaAnn"      -- app.ShellID.KA_Multiple, DK_Multiple
local function kalinas(d, f) for _, k in ipairs({ "weaponL_00", "weaponL_01" }) do local w = d:get_field(b(k)); w = w and w:get_field("Obj"); if w and w:get_type_definition():get_full_name() == KALINA then f(w) end end end
local function targets(d, s)
    local p, l = joint(d, "Chest"), {}
    each(function(e) if e:get_address() == r.at or e:call("get_hp") <= 0 then return end; local q = T.chestOf(e); local far = math.sqrt((q.x - p.x) ^ 2 + (q.y - p.y) ^ 2 + (q.z - p.z) ^ 2); if far < SEES and not T.hidden(e) then l[#l + 1] = { far, e } end end)
    table.sort(l, function(x, y) return x[1] < y[1] end); local w = T.gunOf(d, KALINA); kalinas(d, function(w) w:set_field(b("isMultipleDispersion"), true) end)
    local list = d:call("get_multipleLockOnList"); if not list then d:call("setupMultipleLockOn", w); list = d:call("get_multipleLockOnList") end
    list:call("Clear"); for _, x in ipairs(l) do local k = T.workOf(x[2]); if k then list:call("Add", k); s.aimed = s.aimed + 1 end end
end
-- the n-th (from 0): each gun counts its own, so both get the number, else the two would send theirs at the same ones
local function missile(d, through, n, id, sub) kalinas(d, function(w) w:set_field(b("multipleCount"), n) end); local x, z = round(r.face, 0.0, 1.0); T.fire(d, id, x, 0.0, z, nil, through, 0.0, sub) end
GUNS[2] = { name = "Multiple", spin = 9, holds = { 7, 8, up = 14.0, gun = KALINA, sounds = { { 2.0, "SND_MOT_WP01_008_FORLY_WSH3" }, { 5.0, "SND_MOT_WP01_008_FORLY_HYS2" }, { 19.0, "SND_MOT_WP01_008_FORLY_FIRE_READY" } } }, homes = true, rumble = 5,
    shots = { { 5.0 }, { 13.0 }, { 21.0 }, { 29.0 }, { 37.0 }, { 45.0 } }, marks = { { 2.0, "SND_AUTO_PL0100_V_SP_ATK_MULTIPLE", true } }, starts = targets,
    fires = function(d, through, n) missile(d, through, n, MULTIPLE, 0) end }
GUNS[3] = GUNS[2]                                        -- the second Kalina Ann alone
-- Both: nine missiles, Capcom's times, the left and the right one in turn (SubID 1, 0)
GUNS[4] = { name = "Multiple Twins", spin = 209, holds = { 207, 208, up = 14.0, gun = KALINA, sounds = { { 1.0, "SND_MOT_WP01_008_FORLY_WSH4_01" }, { 5.0, "SND_MOT_WP01_008_FORLY_CATCH2" }, { 16.0, "SND_MOT_WP01_008_FORLY_READY_KAMAE2" } } }, homes = true, rumble = 5,
    shots = { { 4.0 }, { 10.0 }, { 16.0 }, { 22.0 }, { 28.0 }, { 34.0 }, { 40.0 }, { 46.0 }, { 52.0 } }, marks = { { 2.0, "SND_AUTO_PL0100_V_SP_ATK_MULTIPLE", true } }, starts = targets,
    fires = function(d, through, n) missile(d, through, n, TWINS, 1 - n % 2) end }
-- Dr Faust: Mad Hatter from its frame 2 on. He leaves the demon in it, off the boot behind and back onto the one ahead, while it turns under him (tools/gun_pose.py: hatter). The hat, its damage and its 45 frames are the game's (app.fsm2...HatsizerMoveAction); while its shell is there the game draws none on him, then it is on his head.
-- Its circle stays behind with Capcom, 20 frames after the throw: here its middle is always his chest, also when the ride ends before (K), and it begins where the hand has let go of it
local HATSIZER, HAT, hat = 84, "app.WeaponFaustHat", nil      -- app.ShellID.FH_HatSizer; hat: { d, w, at = its shell, t, begun }
local FLIES, NEARS, CATCHES, OUTS, FARS = 40.0, 0.103, 1.0, 6.0, 0.8      -- so many frames until it is near him, by so many metres a frame (the game's is 0.09); 5 more pass until the game has done away with it (log: 50 with 45) and it is on his head, when his hand is there. So many frames it goes out, by so many metres each
local function out(w) local s = w:call("get_cachedHatShell"); return s and s:read_qword(0x10) ~= 0 and s or nil end      -- 0: the game has done away with it
GUNS[5] = { name = "Mad Hatter", spin = 206, homes = true, shots = { { 33.0 } }, waits = function(d) return out(T.gunOf(d, HAT)) end, starts = function() end,
    marks = { { 0.5, "SND_MOT_WP01_010_HAT_ON", HAT }, { 2.0, "SND_MOT_WP01_010_HAT_SIZER_THROW", HAT }, { 4.0, "SND_AUTO_PL0100_V_ATK_JOY", true }, { 12.0, "SND_MOT_PL_CMN_DODGE_CLOTH" }, { 39.0, STEP }, { 78.0, "SND_MOT_WP01_010_HAT_CATCH", HAT }, { 82.0, "SND_MOT_WP01_010_HAT_ON2", HAT } },
    fires = function(d, through)
        local w = T.gunOf(d, HAT); w:call("set_remoteShell", 1); local x, z = round(r.face, 0.0, 1.0); T.fire(d, HATSIZER, x, 0.0, z, nil, through, 0.0)
        local s = out(w) or error("no hat"); hat = { d = d, w = w, at = s:get_address(), t = 0 }
    end }
sdk.hook(sdk.find_type_definition("app.fsm2.player.pl0100.shell.HatsizerMoveAction"):get_method("update"), function(args)
    if hat then guarded("ride: hat", function()
        local m = sdk.to_managed_object(args[2]); local s = m:get_field("hatShell"); if not s or s:get_address() ~= hat.at then return end
        local c, y = joint(hat.d, "Chest"), m:call("get_centerPos").y
        if not hat.begun then local h = joint(hat.d, "R_WeaponHand"); local x, z = h.x - c.x, h.z - c.z; hat.begun = true; y = h.y; m:set_field("rot", math.deg(math.atan(z, x))); m:call("set_nowRadius", math.sqrt(x * x + z * z))
        else
            local wide = m:call("get_spreadFlag"); if wide and hat.t > OUTS then wide = false; m:call("set_spreadFlag", false) end
            m:call("set_nowRadius", math.min(m:call("get_nowRadius"), math.max(0.0, CATCHES + NEARS * (FLIES - hat.t)) - (wide and FARS or 0.0)))
        end
        m:call("set_centerPos", Vector3f.new(c.x, y, c.z)); m:call("set_nowActionTimer", 100.0)      -- above 20 the game leaves the middle alone
    end) end
end, function(x) return x end)
local function hats() hat.t = hat.t + (hat.d:call("get_deltaSec") or 0.0) * 60.0; if not out(hat.w) then say("the hat is back after %.0f frames", hat.t); hat = nil elseif hat.t > 300.0 then hat = nil end end
local function spins(d, l, dt)
    local s, g = r.spin, r.spin.gun; local was = s.t; s.t = s.t + dt
    if not s.pushes and s.t >= SHOOTS then s.pushes = true; if not g then rides(l, 5.0) end end      -- blended over 5 frames, as in DMC3
    r.face = wrap(r.yaw - 360.0 / ROUND * s.t)
    if s.pushes and not s.pushed and s.t >= SHOOTS + PUSHES then s.pushed = true; sound(d, WHOOSH); if not r.air then guarded("ride: dust", dust, START) end end
    if g and g.follows and l:call("get_MotionID") == r.which then guarded("ride: twirl", g.follows, d, l:call("get_Frame")) end
    if g then for _, m in ipairs(g.marks) do if was < m[1] and s.t >= m[1] then if type(m[3]) == "string" then clank(m[3], m[2]) else sound(d, m[2], m[3] and FACE or nil) end end end end
    if s.t >= WHOLE then
        if g then rides(l, 8.0, WHOLE - SHOOTS) end      -- on where the push has got to
        say("spin over%s: %d shots, %d of them at demons, %d hits", g and " with " .. g.name or "", s.shots, s.aimed, T.hits()); r.spin, r.face = nil, r.yaw; if T.forever() then r.spun, r.pressed = nil, false end
    end
end

local AGES, YOUNG = 130.0, 70.0                          -- the ride's pose hardly moves between these frames of its motion
local function ride(d, l, dt)
    local pad = d:get_field(b("padInput"))
    if pad:get_field(b("buttonTriggerFlags")) & T.jump() ~= 0 then leap("Jump"); return end
    if pad:get_field(b("buttonTriggerFlags")) & T.gun() ~= 0 then r.pressed = true end
    if not r.spin then guarded("ride: gun", takes, d, l) end
    if r.pressed and not r.spun and r.time >= READY then
        local has = gunIn(d); local g = GUNS[has]; if g and g.waits and g.waits(d) then r.pressed = false elseif (has == 0 or g) and r.time >= r.up then r.spun, r.spin = true, { t = 0.0, shots = 0, aimed = 0, gun = g }; T.hits(true); play(l, g and g.spin or SPINS, g and (g.holds and 7.0 or 4.0)); if g then guarded("ride: " .. g.name, g.starts, d, r.spin) end end
    end
    if r.spin then spins(d, l, dt); if T.devil(d) then r.spent = r.spent + dt end
    elseif not pad:call("isNoLeverInputL", 5.0) then local most = TURNS * dt; r.yaw = wrap(r.yaw + math.max(-most, math.min(most, wrap(math.deg(d:get_field(b("inputAngle"))) - r.yaw)))) end
    if not r.spin then r.face = r.yaw end
    r.v = math.min(FASTEST, r.v + FASTER * dt); r.time = r.time + dt; r.most = math.max(r.most, r.v)
    local p, way = d:call("get_position"), r.v * dt; local sx, sz = round(r.yaw, 0.0, 1.0)
    if r.asked then                                      -- did he get where he was put?
        local got = (p.x - r.asked[1]) * r.asked[3] + (p.z - r.asked[2]) * r.asked[4]
        if got < r.asked[5] * HELD and r.asked[5] > 0.05 then r.held = r.held + 1; r.stuck = r.stuck + 1 else r.held = 0 end
        if r.held >= MISSES then leap("held up"); return end
        r.x, r.z = p.x, p.z
    end
    if hits(r.x, r.y + HIGH, r.z, r.x + sx * (way + FEELS), r.y + HIGH, r.z + sz * (way + FEELS)) then leap("a wall"); return end
    local ox, oz = r.x, r.z; r.x, r.z, r.way = r.x + sx * way, r.z + sz * way, r.way + way; r.asked = { ox, oz, sx, sz, way }
    r.fall = r.fall + FALLS * dt; local step = r.fall * dt
    local y = floor(r.x, r.z, r.y + HIGH, r.y - math.max(r.air and step or 0.35, 0.05))      -- on the ground he follows it down over steps and slopes
    if y then if r.air then say("came down again after %.1f m", r.air - y) end; r.y, r.fall, r.air = y, 0.0, nil
    else r.air = r.air or r.y; r.y = r.y - step; r.deep = math.max(r.deep, r.air - r.y); if r.air - r.y > DEEP then leap("too deep"); return end end
    guarded("ride: trail", trail, r.time - dt)
    if r.time >= PUSHES then local mx, mz = round(r.face, 0.0, REACHES); local stands = guarded("ride: rams", T.knocks, Vector3f.new(r.x + mx, r.y, r.z + mz), sx * way, sz * way); if stands then leap(stands .. " stands it"); return end end
    if T.forever() then if not r.spin and l:call("get_MotionID") == r.which and l:call("get_Frame") >= AGES then rides(l, 12.0, YOUNG) end      -- before the motion is over, and his state with it
    elseif r.time - r.spent >= LASTS and not r.spin and not (r.pressed and not r.spun and r.hold.up) then leap("the time is up") end
end

local function step()
    local d = T.dante(); if not d or d:get_address() ~= r.d:get_address() then finish("no Dante"); return end
    local n = node(r.e); if n ~= r.last then r.last = n; if #r.nodes < 30 then r.nodes[#r.nodes + 1] = string.format("%s@%d", n:match("[^%.]*$"), r.t) end end
    r.t = r.t + 1
    if r.phase == "kick" then
        if r.sent then finish(r.why .. ", the leap sent it off") return end
        r.tries = r.tries + 1; if r.tries > TRIES then finish(r.why .. ", the leap missed it") return end
        d:call("get_cachedHitController"):call("requestCollider", T.SET, nil); drag(1.0); return
    end
    local l = layer(d); local bank, id, f = l:call("get_MotionBankID"), l:call("get_MotionID"), l:call("get_Frame")
    if r.phase == "ask" then
        if bank == T.POSE_BANK and id == T.POSE then lands(l); r.phase = "land" elseif r.t > 12 then finish("the state never came: " .. node(d)); return end
    elseif bank ~= T.BANK or id ~= r.which then finish("he was taken off: " .. node(d)); return end
    local dt = math.max(0.0, math.min(4.0, (d:call("get_deltaSec") or 0.0) * 60.0)); r.f = r.f + dt
    if r.t > 4 and not (T.lies(r.e) or T.lands(r.e)) then finish("it lies no more: " .. n); return end
    if r.phase == "land" and not r.down and r.f >= DOWN then r.down = true; sound(r.e, THUD[r.kind] or THUD[1]) end
    if r.phase == "land" and id == r.which and f >= STANDS then rides(l); r.phase = "ride" end
    cues()
    if r.phase == "ride" and dt > 0.0 then ride(d, l, dt); if r.phase == "kick" then d:call("get_cachedHitController"):call("requestCollider", T.SET, nil); return end end
    local y = r.phase == "ride" and r.y or r.y + (r.from - r.y - r.high * math.min(1.0, r.f / 3.0)) * (1.0 - smooth(r.f / DOWN))      -- his boots come up by "high" with the blend into the landing
    turn(d, r.face); d:call("set_position", Vector3f.new(r.x, y, r.z)); guarded("ride: his fall", still, d); status()
    drag(math.min(1.0, r.f / SNAP))
end

-- In Devil Trigger Jump held is his glide, which begins once it has been held for a while (devilGlidePressTimer, updateDevilGlideCancel) and carries him over the demon. As long as he is over one he can ride, or on his way down to one, that time doesn't begin
local HEADS, OVER, AROUND = 30.0, 6.0, 1.5               -- frames of his way that are looked ahead, metres over it at most, metres beside his way
local function noGlide(d, p, vx, vz)
    if not T.devil(d) or d:call("isGround") or d:get_field(b("padInput")):get_field(b("buttonOnFlags")) & T.jump() == 0 then return end
    vx, vz = vx * HEADS, vz * HEADS; local n = vx * vx + vz * vz; local over = false
    each(function(e)
        if over or not KINDS[T.kindOf(e)] or T.down(e) == nil and not rises(e) then return end
        local q = e:call("get_position"); local x, z = q.x - p.x, q.z - p.z; if p.y - q.y < -0.2 or p.y - q.y > OVER then return end
        local k = n > 0.0001 and math.max(0.0, math.min(1.0, (x * vx + z * vz) / n)) or 0.0; over = (x - vx * k) ^ 2 + (z - vz * k) ^ 2 < AROUND * AROUND
    end)
    if over then d:call("set_devilGlidePressTimer", 0.0) end
end
local function look()
    local d = T.dante(); if not d then last, before = nil, nil; return end
    local p = d:call("get_position"); if before then guarded("ride: glide", noGlide, d, p, p.x - before[1], p.z - before[2]) end; before = { p.x, p.z }
    local fall = last and last - p.y or 0.0; last = p.y
    if fall < 0.005 or fall > 1.0 or d:call("isGround") or num(d:get_field(b("_currentDevilTrigger"))) == 2 then return end
    if d:get_field(b("padInput")):get_field(b("buttonOnFlags")) & T.jump() == 0 then return end
    local e, far = under(d); if not e or p.y - e:call("get_position").y > ABOVE + fall + (shape(e, faces(e)).high or 0.0) then return end
    if T.ready(d) then
        if not d:call("get_cachedMotion"):call("hasMotion(System.UInt32, System.UInt32)", T.BANK, LAST) then error("the game has the older motions still: restart it") end
        begin(d, e, far, fall)
    end
end

return {
    -- a missile that spares the one he rides, for as long as he rides it
    missile = function(hc, go) if r and r.spin and r.spin.gun and r.spin.gun.homes then r.missiles = r.missiles or {}; r.missiles[#r.missiles + 1] = { hc:add_ref(), go:add_ref() } end end,
    on = function() return r ~= nil end, holds = function() return r end,
    -- before the motions, once a frame; true: the ride is on
    update = function(may)
        if not r and may then guarded("ride: look", look) end
        if flip and not guarded("ride: flip", function() flips(); return true end) then flip = nil end
        if hat and not guarded("ride: hat back", function() hats(); return true end) then hat = nil end
        if r then last, before = nil, nil; local ok, e = pcall(step); if not ok then say("error: %s", tostring(e)); finish("error") end end
        return r ~= nil
    end,
    -- after the motions
    late = function() if r and r.spin and r.phase == "ride" then guarded("ride: shots", shots) end end,
    -- the game's own steps ask for the flags, too
    status = function() if r and r.phase ~= "kick" then status() end end,
    finish = finish }
