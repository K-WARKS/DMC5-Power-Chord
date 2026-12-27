-- moves 62
-- DMC3's moves for Dante, only in the private build: build.py puts this file into dante_power_chord.lua as one function, which gives back { wants, menu }. It uses getDante, L and A from there.
-- Needs pl0100_pc_moves.motlist / .motbank (tools/build_moves.py): bank 390.
--
-- WILD STOMP. Ebony & Ivory in hand, a demon lies within reach before him (locked on: only that one): the Gunslinger action puts his right foot on it (motion 1), he shoots it with the left gun once per press (2), and kicks it away when the presses stop (3).
-- The body flies where he looks. While the leg goes back he turns to the demon he is locked on to by then, or to the nearest one, if it is within 45 degrees; "Straight Shot" leaves that out. Shots don't kill: the last bit is the kick's, so that the body always flies.
-- Numbers: DMC3's (docs/DMC3_NOTES.md). He is in a state of the game's own, his pose after a change to Gunslinger (StyleGunSlinger.Pose: plays one motion, goes back to standing when it ends), and our motions take the place of that one.
-- Devil Sword Dante's summoned swords go on hitting the demon, but don't throw it: not off the boot, and not out of its flight from the kick. In Devil Trigger the kick throws harder.
-- The kicked body is a projectile: every demon that it meets gets a hit of Dante's, once; it goes through them, and stops at big ones.
-- TWOSOME STOMP. With another demon about, the right gun shoots that one with every shot of the left (motions 10 to 17, one for every 45 degrees; the arm does the rest up to the demon by itself). Whom: the one where the stick points, and with nobody there into the air that way; else the one he is locked on to, else the same as before, else the nearest.
-- It comes with Gunslinger's level 4 (Customize names it there); the Wild Stomp is part of the style from the start, as in DMC3.
-- He kicks when the presses stop, or when his time is up: the higher the style rank, the more he has.
-- Dash, guard and jump are open in our motions' tracks and get him out; then this script only cleans up.
local BANK, PATH = 390, "Animation/Player/pl0100/pl0100_PC_Moves.motbank"
local STATE, POSE_BANK, POSE = "StyleGunSlinger.Pose", 2, 700
local FULL = "setActionFullName(System.String, System.UInt32, System.Single, System.Single, via.motion.InterpolationMode, via.motion.InterpolationCurve, System.Boolean, System.Boolean, System.Boolean, app.GameModel.ActionPriority)"
local FOOT, SHOT, KICK = 1, 2, 3
local TWOSOME, LEAD = 10, 4.0                              -- the motions of the Twosome Stomp: 10 for a demon ahead, one more for every 45 degrees to the left; frames before the shot for the arm to get there (LEAD in tools/build_moves.py)
local FIRST, BURST, ROUND = 2.0, { 16.0 / 3.0, 26.0 / 3.0, 12.0 }, 20.0      -- Capcom's Twosome Time (its motions' tracks, at their speed of 1.5): the left gun once, the right one three times, a pause; mashing doesn't make it faster
local HEIGHT, ANGLE, REACH = 0.3, 90.0, 1.5              -- where he may begin; DMC3: 45 degrees, 1.1 m (K kept being refused at 1.15 to 1.45)
local AIM, FLIES = 45.0, 10.0                            -- the kick: degrees to either side, metres
local SOLE = { -0.102, 0.347 }                           -- the sole of his boot as seen from his root: right, ahead
local BLEND, THERE = 6.0, 12.0                           -- frames into each motion; frames of the first one in which he gets to his place
local SINKS = 10.0                                       -- frames in which a demon that still bounces goes flat; less than THERE
local PLANTED, FIRES, SOONEST, LAST = 20.0, 3.0, 9.0, 26.0     -- foot on; in a shot: the bullet, the next shot at the soonest, no press came: the kick. DMC3 kicks at 16 and hears a press only from 4 on: too easily lost (K); here every press counts, also while the foot goes up
local SLIPS = 0.26                                       -- metres in one frame: something else has thrown the demon from under the boot
local EBONY = 58                                         -- app.ShellID.EI_TwosomeTime_Ebony: the left gun is Ebony (its prefab has the model of his left hand)
-- The kick: the right leg's shapes out of one of Balrog's combos (470) with the numbers of his heavy kick (555), but thrown (Blown, 4) where he looks (HitBackDir 4; the set's own 7 is "away from him", from root to root, and a body lies up to half a metre beside its root) and with a reaction no small demon stands (his last of thirteen kicks, 540)
local SET, HITS, KICKED, HEAVY = 470, 17.0, 22.0, { HitBackDir = 4, DamageValue = 120.0, GuardDmgValue = 180.0, DmgReactionValue = 300.0, DamageTypeLean = 4, DamageTypeBlown = 4, HitEffType = 8, HitSeType = 5, HitStopTime = 5.0, StylishPoint = 250.0, DevilTriggerAdd = 96.0 }
-- How hard a hit throws is its BlownTransType: which of four flights the demon takes (Animation/Enemy/CommonDamage: 0 S, 1 M, 2 L, 3 LL). The kick has S (12 m/s, down after 4.5 m), in Devil Trigger L (23 m/s, 9 m; K's pick)
local DT_THROW = 2
-- The heavy ones (K): Capcom's own weight class, CharacterParameter.BaseParameter.DefaultWeight Heavy0 to 3. The kick throws them as far as DMC3's threw a demon, 2.4 m to the ground and 2.5 m of sliding; in Devil Trigger like the light ones without it (S). air: the part of S that is (4.5 m; Judecca and Nobody have a list of their own, 3.05 m); by number the length of the slide in their landings
local HEAVIES = {
    ["app.Em0200"] = { air = 0.53, [202] = 7.02, [205] = 4.56 }, ["app.Em0201"] = { air = 0.53, [202] = 7.02, [205] = 4.56 }, ["app.Em0202"] = { air = 0.53, [202] = 7.02, [205] = 4.56 },      -- Riot, Chaos, Fury
    ["app.Em0601"] = { air = 0.79, [202] = 4.84, [205] = 3.93 },      -- Proto Angelo: Middle3, the top of the middle ones, but K wants it with the heavy ones
    ["app.Em0002"] = { air = 0.79, leap = 0.83, [202] = 4.90, [205] = 5.62 }, ["app.Em0500"] = { air = 0.79, [205] = 3.85 },      -- Hell Judecca, Nobody
}
local SLIDES = 2.5
-- leap: a Judecca kicked off the ride. A throw's motion begins standing, she is 2.6 m tall, and in 2.4 m she only stood up and staggered (K). So she gets the flight of the next size, M (5.4 m in 25 frames), and that part of it: 4.5 m, as far as the light ones, but she slides like a heavy one. In Devil Trigger M as it is, where the light ones have L
-- The lightest (K): half the way between the two throws further, without Devil Trigger and in it. S 4.5 m to the ground, L 9.0
local LIGHTEST = { ["app.Em0800"] = true, ["app.Em0101"] = true }      -- Pyrobat, Green Empusa
local function air(e, dt) local h = HEAVIES[e]; if h and not dt then return h.air end; return LIGHTEST[e] and (dt and 11.25 / 9.0 or 6.75 / 4.5) or nil end
-- What the body does to a demon that it meets: the kick's numbers with these. A small one is thrown (Blown), one that stands that is staggered (NormalL); away from Dante (HitBackDir 7), who may have turned by then. No hit stop for him, he is far off
local STRIKE = { DamageValue = 150.0, DamageTypeLean = 2, DamageTypeBlown = 4, HitBackDir = 7, HitStopTime = 0.0, AddDamageHitStopTime = 5.0, BlownTransType = 0 }
local MEETS, SLOW = 1.2, 0.07                             -- metres between the two; metres a frame: slower than that the body only slides out
-- What the game makes of the hit (DamageActType) when the demon it meets stays on its feet: nothing, a flinch, wind. That one is a wall to the body (K); a guard, armour or a dodge give no answer at all, which is the same
local STANDS, ANSWER = { [-1] = true, [0] = true, [1] = true, [2] = true, [3] = true, [17] = true, [18] = true, [21] = true, [22] = true, [23] = true }, 3      -- frames to wait for the answer
local TIME = { [0] = 120, 120, 120, 120, 180, 180, 240, 240 }      -- frames to shoot by style rank (0 none, D, C, B, A, S, SS, SSS); DMC3: 80, 160, 200 (K)

-- The kick's sounds (K's pick), by frame of its motion (it hits at 17): a plain whoosh, SND_MOT_PL_CMN_DODGE_WSH, and Dante's long karate shout, SND_AUTO_PL0100_V_ATK_KALATE_L. The ids are murmur3 of the names
local WHOOSH, SHOUT = { 0x82FA4CFC, 10.0, "via.wwise.WwiseContainer" }, { 0x689EFD48, 9.0, "app.WwiseFacialController" }

local FILE = "dante_power_chord_moves.json"
local tune = { stomp = true, straight = false, time = true, ride = true, longStomp = false, longRide = false }      -- the last two: K's cheats, no end to the stomp and the ride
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
local spotOf                                              -- below
local OTHER = { Chest = "Chest1" }                          -- Hell Judecca's chest has two joints and other names
local function joint(c, n) local tr = c:call("get_GameObject"):call("get_Transform"); local j = tr:call("getJointByName", n) or OTHER[n] and tr:call("getJointByName", OTHER[n]); return j and j:call("get_Position") or error("no joint " .. n) end
spotOf = function(e) local ok, j = pcall(joint, e, "Chest"); if ok then return j end; local q = e:call("get_position"); return Vector3f.new(q.x, q.y + 1.0, q.z) end
-- The bats lie still for a moment only (the Hellbat for a frame), then they writhe on the ground for more than two seconds in the state of getting up: motions 502 and 602, up into the air from frame 160 on
local BAT_KIND, RISES = { ["app.Em0800"] = true, ["app.Em0801"] = true }, 150
local function writhes(e)
    if not BAT_KIND[e:get_type_definition():get_full_name()] or not node(e):find("GetUpFace", 1, true) then return false end
    local l = e:call("get_cachedMotion"):call("getLayer", 0); local id = l:call("get_MotionID"); return (id == 502 or id == 602) and l:call("get_Frame") < RISES
end
local function lies(e) local n = node(e); return writhes(e) or n:find("DownLoopFace", 1, true) ~= nil or n:find("DamageDownFace", 1, true) ~= nil end
-- Before that state it lands: thrown, slammed or felled it bounces, rolls out and then lies flat for a while in the same motion. By demon and motion: from which frame on the boot can take it (near the ground and slow), and from which on it is flat for good (tools/landing_frames.py). In between the boot presses it down
local LANDS = { "FaceDownLand", "FaceUpLand", "UpperLand", "SpinBlownLand", "CollapseFace", "DamageSlam", "DamageWall", "DamageStraightBlown" }
local EMPUSA = { [202] = { 35, 73 }, [205] = { 34, 86 }, [212] = { 34, 55 }, [215] = { 30, 71 }, [232] = { 8, 41 }, [251] = { 34, 86 }, [252] = { 75, 85 }, [303] = { 0, 19 }, [402] = { 34, 86 }, [403] = { 35, 73 }, [500] = { 110, 138 }, [600] = { 105, 105 } }
local ANGELO = { [202] = { 32, 54 }, [205] = { 39, 52 }, [212] = { 40, 53 }, [251] = { 39, 52 }, [252] = { 39, 52 }, [303] = { 1, 13 }, [402] = { 4, 34 }, [403] = { 4, 34 }, [500] = { 51, 58 } }
local RIOT = { [202] = { 68, 85 }, [205] = { 22, 70 }, [212] = { 34, 47 }, [215] = { 22, 70 }, [232] = { 34, 47 }, [251] = { 22, 70 }, [252] = { 22, 70 }, [303] = { 0, 17 }, [402] = { 22, 70 }, [403] = { 68, 85 }, [500] = { 134, 134 }, [600] = { 109, 128 } }
local BAT = { [202] = { 19, 26 }, [205] = { 36, 36 }, [212] = { 5, 5 }, [251] = { 35, 35 }, [252] = { 84, 92 }, [303] = { 3, 3 }, [403] = { 13, 13 } }
-- Which demons he can stomp on
local DEMONS = {
    ["app.Em0000"] = { [202] = { 20, 59 }, [205] = { 30, 50 }, [212] = { 0, 67 }, [215] = { 32, 35 }, [232] = { 5, 27 }, [251] = { 30, 50 }, [252] = { 57, 57 }, [303] = { 0, 22 }, [402] = { 5, 19 }, [403] = { 5, 34 }, [500] = { 53, 57 }, [600] = { 83, 89 } },      -- Hell Caina
    ["app.Em0001"] = { [205] = { 32, 44 }, [212] = { 121, 126 }, [215] = { 35, 35 }, [232] = { 32, 44 }, [252] = { 32, 44 }, [303] = { 1, 1 }, [500] = { 53, 58 }, [600] = { 71, 77 } },      -- Hell Antenora
    ["app.Em0002"] = { [202] = { 46, 55 }, [205] = { 41, 56 }, [212] = { 46, 62 }, [215] = { 41, 70 }, [232] = { 49, 59 }, [251] = { 43, 61 }, [252] = { 99, 112 }, [303] = { 1, 23 }, [402] = { 35, 50 }, [403] = { 0, 3 }, [500] = { 163, 167 } },      -- Hell Judecca
    ["app.Em0100"] = EMPUSA, ["app.Em0101"] = EMPUSA, ["app.Em0102"] = EMPUSA,      -- Empusa, Green Empusa, Red Empusa
    ["app.Em0600"] = ANGELO, ["app.Em0601"] = ANGELO,                              -- Scudo Angelo, Proto Angelo
    ["app.Em0200"] = RIOT, ["app.Em0201"] = RIOT, ["app.Em0202"] = RIOT, ["app.Em0300"] = RIOT,      -- Riot, Chaos, Fury, Baphomet
    ["app.Em0500"] = { [202] = { 23, 32 }, [205] = { 32, 49 }, [212] = { 36, 58 }, [215] = { 16, 18 }, [251] = { 32, 49 }, [252] = { 32, 49 }, [303] = { 0, 18 }, [403] = { 23, 32 }, [500] = { 87, 109 } },      -- Nobody
    ["app.Em0800"] = BAT, ["app.Em0801"] = BAT,                                    -- Pyrobat, Hellbat
}
-- The thick ones: the boot stops where it meets the body, so far from the middle (metres), by where he comes from: every 30 degrees from the head on (tools/boot_distance.py); on its front, on its back.
-- He never turns or walks round for it (K): he looks at the middle like on Hell Caina, and is never pushed back; where it doesn't fit, the boot is in the body
local OUT = {
    ["app.Em0001"] = { { 0.70, 0.60, 0.46, 0.46, 0.46, 0.46, 0.67, 0.49, 0.39, 0.42, 0.46, 0.63 } },      -- Antenora: on her back like the others, on the middle
    ["app.Em0200"] = { { 0.98, 0.67, 0.49, 0.39, 0.46, 0.56, 1.09, 0.81, 0.49, 0.42, 0.60, 0.98 }, { 0.88, 0.88, 0.49, 0.49, 0.49, 0.63, 0.77, 0.56, 0.53, 0.46, 0.88, 0.91 } },      -- Riot
    ["app.Em0201"] = { { 1.12, 0.91, 0.70, 0.67, 0.70, 0.98, 0.95, 1.09, 0.84, 0.74, 0.91, 1.05 }, { 0.53, 0.77, 0.53, 0.49, 0.53, 0.67, 0.53, 0.67, 0.84, 0.77, 0.95, 0.77 } },      -- Chaos
    ["app.Em0202"] = { { 1.05, 0.70, 0.60, 0.46, 0.49, 0.63, 1.09, 0.63, 0.46, 0.53, 0.77, 1.05 }, { 0.95, 0.91, 0.53, 0.46, 0.46, 0.60, 0.84, 0.67, 0.53, 0.56, 0.91, 0.91 } },      -- Fury
    ["app.Em0300"] = { { 1.02, 0.67, 0.49, 0.32, 0.35, 0.49, 1.02, 0.42, 0.32, 0.32, 0.53, 0.95 }, { 0.67, 0.84, 0.39, 0.35, 0.35, 0.42, 0.56, 0.35, 0.39, 0.39, 0.49, 0.91 } },      -- Baphomet
    ["app.Em0500"] = { { 0.77, 0.63, 0.46, 0.60, 1.02, 0.77, 0.98, 0.63, 0.39, 0.28, 0.56, 0.74 }, { 0.77, 0.63, 0.46, 0.60, 1.02, 0.77, 0.98, 0.63, 0.39, 0.28, 0.56, 0.74 } },      -- Nobody
}
local function kindOf(e) return e:get_type_definition():get_full_name() end
local function onBack(e) local n = node(e); return (n:find("DownLoopFaceUp", 1, true) or n:find("DamageDownFaceUp", 1, true) or n:find("CollapseFaceUp", 1, true)) ~= nil end      -- not by "BlownFaceUpLand": all but Hell Caina end on their front there
-- x, z: from the middle of the body to him; ax, az: along the body, hip to chest
local function outOf(e, x, z, ax, az)
    local k, up = kindOf(e), onBack(e); local o = OUT[k] and OUT[k][up and 2 or 1]; if not o then return 0.0 end
    local key, w = k .. (up and " back" or " front"), math.deg(math.atan(x * az - z * ax, x * ax + z * az)) % 360.0 / 30.0; local i = math.floor(w); local a, b = o[i % 12 + 1], o[(i + 1) % 12 + 1]
    return math.max(0.0, math.min(a + (b - a) * (w - i), math.sqrt(x * x + z * z) - SOLE[2])), key
end
-- The ones with a long neck: he can step on their heads, too (K). Their head lies more than a metre before the middle of the body, nobody gets near that from there
local NECK = { ["app.Em0200"] = true, ["app.Em0201"] = true, ["app.Em0202"] = true, ["app.Em0300"] = true, ["app.Em0500"] = true, ["app.Em0800"] = true, ["app.Em0801"] = true }
local function flatOf(e, id) local d = DEMONS[kindOf(e)]; return d and d[id] end
local function lands(e) local n = node(e); for _, k in ipairs(LANDS) do if n:find(k, 1, true) then return true end end return false end
-- true: the boot can take it; false: not yet, and how far it is; nil: neither
local function down(e)
    if lies(e) then return true end
    if not lands(e) then return nil end
    local l = e:call("get_cachedMotion"):call("getLayer", 0); local id, f = l:call("get_MotionID"), l:call("get_Frame"); local flat = flatOf(e, id); return flat ~= nil and f >= flat[1], string.format("motion %d at %.0f", id, f)
end
-- still bouncing: over into the flat part of its landing while the foot comes down
local function sink(e)
    if lies(e) then return false end
    local l = e:call("get_cachedMotion"):call("getLayer", 0); local id = l:call("get_MotionID"); local flat = flatOf(e, id); if not flat or l:call("get_Frame") >= flat[2] then return false end
    l:call("changeMotion", l:call("get_MotionBankID"), id, flat[2] + 0.0, SINKS, 2, 1); return true
end

local s = nil                                            -- the stomp: { d, e, phase, ... }
local fly = nil                                          -- the demon on its way from the kick: { e, d, hc, hit, t, seen, down, ... }
local function devil(d) return num(d:get_field(b("_currentDevilTrigger"))) == 1 end
-- Is it one of Devil Sword Dante's summoned swords that hits?
local function sword(info) local hc = info:call("get_AttackHitController"); local go = hc and hc:call("get_GameObject"); return go ~= nil and go:call("getComponent(System.Type)", sdk.typeof("app.WeaponDevilSwordSheath")) ~= nil end

---------------------------------------------------------------------------------------------------
-- the demon he is locked on to
local function locked(d)
    if not d:call("get_isLockOn") then return nil end
    local lock = d:get_field(b("lockOnTarget")); local work = lock and lock:get_field(b("_target")); return work and work:get_field(b("cachedCharacter"))
end
local function each(f) local l = sdk.get_managed_singleton("app.EnemyManager"):call("getAliveEnemyList"); for i = 0, (l and l:call("get_Count") or 0) - 1 do local e = l:call("get_Item", i); if e then f(e) end end end

-- The middle of the body, between chest and stomach. The bats writhe, there it is the average of the whole motion (501), as seen from the root; so is their head
local MIDDLE, HEAD = { 0.12, 0.40 }, { 0.40, 1.01 }
local function from(e, at) local q, a = e:call("get_position"), math.rad(yawOf(e)); return q.x + at[1] * math.cos(a) + at[2] * math.sin(a), q.z - at[1] * math.sin(a) + at[2] * math.cos(a) end
local function middle(e) if BAT_KIND[kindOf(e)] then return from(e, MIDDLE) end local c, m = joint(e, "Chest"), joint(e, "Stomach"); return (c.x + m.x) / 2.0, (c.z + m.z) / 2.0 end
-- How far it is to its body (not to its root: to the nearest place between hip and chest, or on to the head of one with a neck), and what he steps on: the middle between chest and stomach, or the head. The last three: is it the head, hip, chest
local function place(e, p)
    local h, c = joint(e, "Hip"), joint(e, "Chest"); local mx, mz = middle(e)
    local function to(a, b) local x, z = b.x - a.x, b.z - a.z; local k = math.max(0.0, math.min(1.0, ((p.x - a.x) * x + (p.z - a.z) * z) / math.max(x * x + z * z, 0.0001))); return math.sqrt((a.x + x * k - p.x) ^ 2 + (a.z + z * k - p.z) ^ 2), k end
    local far = to(h, c)
    if NECK[kindOf(e)] then local n = joint(e, "Head"); local near, k = to(c, n); if near < far then far = near; if k > 0.5 then if BAT_KIND[kindOf(e)] then local x, z = from(e, HEAD); return far, x, z, true, h, c end return far, n.x, n.z, true, h, c end end end
    return far, mx, mz, false, h, c
end

local settling = false                                    -- one within reach is about to lie: a mashed button isn't Twosome Time then
-- Does it lie there for him? how far, how many degrees off; else nil, why not, how far
local function near(d, e)
    local kind = kindOf(e); local p, q, flat, how = d:call("get_position"), e:call("get_position"), down(e)
    if flat == nil then return nil end
    local far, x, z = place(e, p); if far > REACH then return nil, string.format("%.2f m away", far), far end
    if not DEMONS[kind] then return nil, kind .. " isn't one of its demons yet", far end
    if not flat then settling = true; return nil, "not down yet, " .. how, far end
    if math.abs(p.y - q.y) > HEIGHT then return nil, string.format("%.2f m higher or lower", p.y - q.y), far end
    local off = wrap(math.deg(math.atan(x - p.x, z - p.z)) - yawOf(d))
    if far > 0.3 and math.abs(off) > ANGLE then return nil, string.format("%.0f degrees to the side", off), far end
    return far, off
end
-- the demon for the stomp, how far, how many degrees off; else nil and why not
local function foe(d)
    if not tune.stomp or d:get_field(b("currentWeaponL")) ~= 0 or num(d:get_field(b("_currentDevilTrigger"))) == 2 or not d:call("isGround") then return nil end
    local best, far, off, why, whyFar = nil, 99.0, nil, nil, 3.0; settling = false
    local function look(e) local f, o, w = near(d, e); if f then if f < far then best, far, off = e, f, o end elseif o and w < whyFar then why, whyFar = o, w end end
    if d:call("get_isLockOn") then local e = locked(d); if e then look(e) end else each(look) end
    if best then return best, far, off end
    return nil, why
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
    local before = {}
    for i, x in ipairs(pairOf(d, e)) do
        local hc, go, was = x[1]:call("get_cachedHitController"), x[2]:call("get_GameObject"), 0; for _, k in ipairs({ 1, 2, 4 }) do if hc:call("isIgnoreHitObject", go, k) then was = was | k end end
        before[i] = was; hc:call("addIgnoreHitObject", go, was | 4)
    end
    return before
end
local function war(d, e, before)
    for i, x in ipairs(pairOf(d, e)) do
        local hc, go = x[1]:call("get_cachedHitController"), x[2]:call("get_GameObject"); hc:call("removeIgnoreHitObject(via.GameObject)", go); if before[i] ~= 0 then hc:call("addIgnoreHitObject", go, before[i]) end
    end
end
local changed, kickId = {}, nil                          -- Balrog's own numbers, put back after the kick; the number by which its hit is known
-- The kick and the leap are for the one under him alone: set 470 reaches a good way before him and hit whoever stood there, too (K). So until the numbers go back Dante's hits leave all the others alone (his ignore list, 2; his guns and swords have lists of their own); the body still hits them, that hit goes past the lists
local function alone(d, e)
    local hc, at, list = d:call("get_cachedHitController"), e:get_address(), { d = d }; changed.others = list
    each(function(o)
        if o:get_address() == at then return end
        local go, was = o:call("get_GameObject"), 0; for _, k in ipairs({ 1, 2, 4 }) do if hc:call("isIgnoreHitObject", go, k) then was = was | k end end
        o:add_ref(); list[#list + 1] = { o, was }; hc:call("addIgnoreHitObject", go, was | 2)
    end)
end
local function putBack()
    for i = #changed, 1, -1 do local c = changed[i]; pcall(c[1].set_field, c[1], c[2], c[3]) end
    local list = changed.others; changed = {}
    for _, x in ipairs(list or {}) do guarded("others", function() local hc, go = list.d:call("get_cachedHitController"), x[1]:call("get_GameObject"); hc:call("removeIgnoreHitObject(via.GameObject)", go); if x[2] ~= 0 then hc:call("addIgnoreHitObject", go, x[2]) end end) end
end
-- Balrog in hand (K): the kick is one of his strikes, with his fists and in kick mode: it counts for the flames (strike), hits a quarter harder, and while they burn it is the burning one of Capcom's two versions (set 471 against 470: 80 to 110 damage, 250 to 450 on a guard, 64 to 88 for the Devil Trigger, fire)
local BALROG, GLOVES, BURNS = 3, 1.25, { DamageValue = 110.0 / 80.0, GuardDmgValue = 450.0 / 250.0, DevilTriggerAdd = 88.0 / 64.0 }
local gloves                                             -- app.WeaponBalrog, from the hook below
local TEN, HEAT = 10, 1                                  -- so many strikes light him; WeaponBalrog.BurningMode
local function balrog(d) return gloves ~= nil and num(d:get_field(b("currentWeaponS"))) == BALROG and gloves or nil end
-- The game doesn't count our kick (log). So it is given to the very function that counts his: one more, his voice says the number, the ten seconds until he forgets begin anew, and while he burns it makes that last longer. Kicks one after the other count each (log, 0 to 10)
-- At ten his fists light him by themselves; in kick mode nobody looks at the count, so it is done here
local function strike()
    local g = balrog(s.d); if not g then return end
    g:call("addPouchCount", kickId)
    if num(s.d:get_field(b("weaponBalrog"))) == 1 and g:get_field(b("punchCount")) >= TEN and g:call("get_isBurningMode") ~= true then g:call("setBurningMode", HEAT, 0.0) end
end
-- The fire of the kick while he burns, all Capcom's, as more entries in Dante's effects of Balrog (container 4). On the foot: what his burning straight kicks have on theirs (4-153), a copy that hangs on the right foot instead of the left (tools/build_fire.py).
-- Along the way of the foot: the arc of flames of his Capoeira (4-45; K's pick, before Whirlwind Kick and Flaming Kick), turned and sized so that our foot goes through it as theirs does (tools/arc_fit.py; at: the frame at which it has to begin for that)
local PLACE = "VFX/EffectEditer/EFD_Player/EFD_pl0100/efd_03_pl0100_"
local FOOT_FIRE = { at = 10.0, like = 153, id = 390, file = "pc_fire" }
local ARC, TILT = { 0.16, 1.01, -0.22 }, { 24.2, -19.6, 39.9 }      -- metres from Null_Offset; degrees, turned about z, x, y in this order (RotationOrder 2)
local FLAMES = { at = 10.0, like = 45, id = 393, file = "005_13", size = 0.75 }
-- His own swings, from his own container: its switch BURNING_MODE adds the fire to them by itself while he burns. This one is the first leg of the Whirlwind Kick (K's pick of four), as many frames before the hit as there
local SWING = { 0x8E8D512B, 5.0 }                          -- SND_MOT_WP01_004_KICK_SWING2
local function blaze(d, x)
    local oem = d:call("get_cachedEffect"); local data = oem:call("getStandardData", 4, -1); if not data then error("Balrog's effects aren't there") end
    local el = data:call("getElementFromID", x.id)
    if not el then
        local path = PLACE .. x.file .. ".efx"; local r = sdk.create_resource("via.effect.EffectResource", path); if not r then error("file not found: " .. path) end; r = r:add_ref():create_holder("via.effect.EffectResourceHolder"):add_ref()
        el = sdk.create_instance("via.effect.script.EPVStandardData.Element"):add_ref(); el:call(".ctor"); data:call("getElementFromID", x.like):call("CopyTo", el)
        el:set_field("ID", x.id); el:call("setResourcesCount", 1); el:call("setResources", 0, r); data:get_field("Elements"):call("Add", el)
    end
    if x.size then el:set_field("Offset", Vector3f.new(table.unpack(ARC))); el:set_field("Rotation", Vector3f.new(table.unpack(TILT))); el:set_field("RotationOrder", 2); el:set_field("Scale", Vector3f.new(x.size, x.size, x.size)) end
    if not oem:call("requestEffectFromFsm(System.UInt32, System.UInt32, System.Int32)", 4, x.id, -1) then error("fire " .. x.id .. " did not start") end
end
-- What the kicked or the ridden body does to a demon in Devil Trigger (the hardest modes). Capcom takes 0.3 of a hit's reaction points then (ReactionDevilTriggerDmgRate) and adds them up over hits; once they reach what the demon stands (50 for the small ones, 150 the middle ones, more the heavy ones) it goes down, until then it takes the damage and nothing else.
-- Our 300 points would still throw every small one at once. So for those the hit has what Capcom gives the kick its numbers come from (555, 120 damage, and 470): 100. The one under the boot or under both is thrown all the same, whoever can be stomped can be kicked away (K)
local NATIVE = { DmgReactionValue = 100.0 }
local function raging(e) return e:get_field(b("systemStatus")):read_qword(0x10) & 0x400 ~= 0 end      -- SystemStatus.DevilTrigger
local function heavy(d, e, damage, further)              -- damage: the leap off the ride, which is no strike of Balrog's; further: with the flight of size M
    putBack(); local u = d:call("get_cachedRequestSetCollider"):call("getRequestSetUserData(System.UInt32)", SET); if not u then error("no hit " .. SET) end; u:add_ref(); kickId = num(u:get_field("AttackID"))
    local function put(k, x) local old = num(u:get_field(k)); if old == nil then error("no field " .. k) end; if old == 0xFFFFFFFF then old = -1 end; changed[#changed + 1] = { u, k, old }; u:set_field(k, x) end
    local g = not damage and balrog(d) or nil; local burning = g ~= nil and g:call("get_isBurningMode") == true
    for k, x in pairs(HEAVY) do put(k, x * (g and k == "DamageValue" and GLOVES or 1) * (burning and BURNS[k] or 1)) end
    if burning then put("AttrElement", 0) end
    if damage then put("DamageValue", damage) else s.burning = burning end
    if further then put("BlownTransType", 1) elseif devil(d) and not HEAVIES[kindOf(e)] then put("BlownTransType", DT_THROW) end
    guarded("the kick is for one", alone, d, e)
end

-- The Hellbat. Capcom: a blow that would kill it leaves it at 1 health; it comes down, arms itself (the action Em0801Explode in its states on the ground: health at most 1, weak spot not broken), swells for a second, and goes off after four, on the hard modes after two.
-- Not armed it lies for a single frame: what keeps it down is a variable of its state machine, IsPrepareExplode. K: it swells only on its way from the kick. So under the boot it is kept down by that variable, and arming waits
local FUSE = 1.0
local function hellbat(e) return kindOf(e) == "app.Em0801" end
local function flag(e, on) local v = e:get_field("VariableIsPrepareExplode"); if v then v:call("set_data", on) end end      -- not there in its first frames
local function armed(e) return hellbat(e) and e:get_field("IsPrepareExplode") == true and e:get_field("IsExploded") ~= true and e:call("get_isWeakBroken") ~= true end
local function ripe(e) return hellbat(e) and e:get_field("IsExploded") ~= true and e:call("get_isWeakBroken") ~= true and num(e:call("getRegion", 0):get_field("Hp")) <= 1.0 end
local function calm(e) if hellbat(e) then flag(e, true); if e:get_field("IsPrepareExplode") == true then e:set_field("TimerExplode", 0.0); e:set_field("IsSwelled", false) end end end
local function release(e) if hellbat(e) and e:get_field("IsPrepareExplode") ~= true and not ripe(e) then flag(e, false) end end      -- it may get up again
local function finish(why)
    local x = s; s = nil; if not x then return end
    guarded("release", release, x.e); putBack(); if x.before then guarded("war", war, x.d, x.e, x.before) end
    local hp = guarded("hp", function() return x.e:call("get_hp") end)
    local met = {}; for k, n in pairs(x.met) do met[#met + 1] = n .. " " .. k end; if x.right > 0 then say("the right gun: %d shots at %s, its barrel off by %.0f degrees at most", x.right, table.concat(met, ", "), x.off) end; if x.walls > 0 then say("left out behind walls: %d", x.walls) end
    say("over in '%s' (%s): %d shots, %d presses, hp %.0f to %s, held back %.2f m (at most %.3f a frame), kicked %s; its states: %s", x.phase, why, x.shots, x.presses, x.hp, type(hp) == "number" and string.format("%.0f", hp) or "?", x.pulled, x.most, x.aimed or "not", table.concat(x.nodes, " > "))
end

local land
local function start(d, e, far, off)
    e:add_ref(); d:add_ref(); land()
    local p, q, c = d:call("get_position"), e:call("get_position"), joint(e, "Chest"); local mx, mz = middle(e)
    local _, tx, tz, head, h = place(e, p); local nx, nz = p.x - tx, p.z - tz; local n = math.sqrt(nx * nx + nz * nz)      -- what he steps on; from there to him
    local yaw, now = math.deg(math.atan(-nx, -nz)), yawOf(d); if n < 0.05 then yaw = now end
    local out, key; if head then out, key = math.min(0.0, n - SOLE[2]), nil else out, key = outOf(e, nx, nz, c.x - h.x, c.z - h.z) end;
    n = out / math.max(n, 0.001); nx, nz = tx - mx + nx * n, tz - mz + nz * n              -- from the middle of the body to the place of the boot
    local a = math.rad(yaw); local x, z = SOLE[1] * math.cos(a) + SOLE[2] * math.sin(a), -SOLE[1] * math.sin(a) + SOLE[2] * math.cos(a); x, z = x - nx, z - nz; local how = select(2, down(e)) or "lies"
    calm(e); if writhes(e) then e:call(FULL, sdk.create_managed_string((node(e):gsub("GetUp", "DownLoop"))), 0, 0.0, BLEND, 2, 0, true, true, false, 0) end      -- back into lying
    s = { d = d, e = e, at = e:get_address(), hc = e:call("get_cachedHitController"):get_address(), phase = "ask", lead = 0.0, right = 0, walls = 0, off = 0.0, met = {}, t = 0, shots = 0, presses = 0, pulled = 0.0, most = 0.0, hp = e:call("get_hp"), nodes = {},
          from = { p.x, p.z, now }, to = { mx - x - q.x, mz - z - q.z, wrap(yaw - now) }, sole = { x, z }, root = { q.x, q.z } }      -- to: as seen from the demon's root; the turn
    s.before = truce(d, e); s.sinks = guarded("sink", sink, e)
    d:call(FULL, sdk.create_managed_string(STATE), 0, 0.0, BLEND, 2, 0, true, true, false, 0)
    say("on %s, %.2f m away, %.0f degrees, hp %.0f, out of %s; it: %s; boot %.2f m out (%s)", kindOf(e), far, off, s.hp, node(d), how, out, head and "on its head" or key or "on the middle")
end

local function play(l, which, from) l:call("changeMotion", BANK, which, from or 0.0, BLEND, 2, 1); s.which = which; s.lead = which >= TWOSOME and LEAD or 0.0; s.phase = which == FOOT and "foot" or which == KICK and "kick" or "shot"; s.fired, s.burst = false, 0 end

-- The other demon for the right gun. Capcom's Twosome Time takes any within 30 m and 80 degrees up or down (WeaponEbonyIvoryParameter.TwosomeTimeParameter). Its guns have four directions and hit what is up to 50 degrees beside them, which is what this doesn't do
local SIDE, DOWN, SOFT = 32.0, -25.0, 0.35               -- how far the arm turns at most, sideways and down; how much of what is missing it does in a frame
local UPS = { [0] = 30.0, 20.0, 35.0, 35.0, 45.0, 60.0, 60.0, 60.0 }      -- and up, by motion: from ahead to behind on the left it would go through his face above that (tools/arm_limits.py)
local CONE = 35.0                                        -- so far beside the stick's direction he still takes a demon
local BEYOND = 25.0                                      -- a demon so many degrees above or below that he still shoots, the arm stays where it looks right
local SEES, STAYS = 30.0, 30.0                           -- STAYS: so many degrees round its direction the arm stays in it
local function chestOf(e) return guarded("lock-on place", function() return e:call("getLockOnPos") end) or spotOf(e) end
-- the game's own entry for it among all that one can lock on to; a wall between is known there (its own ray to every one)
local function workOf(e)
    local at = e:get_address(); local t = e:call("get_GameObject"):call("getComponent(System.Type)", sdk.typeof("app.LockOnTarget")); local w = t and t:call("get_work"); if w then return w end
    local l = sdk.get_managed_singleton("app.LockOnTargetManager"):call("get_lockOnTargetList"); for i = 0, (l and l:call("get_Count") or 0) - 1 do w = l:call("get_Item", i); local c = w and w:call("get_cachedCharacter"); if c and c:get_address() == at then return w end end
end
local function hidden(e) return guarded("wall", function() local w = workOf(e); return w ~= nil and w:call("get_isWallPL") == true end) end
local function other(d)
    local p, yaw = d:call("get_position"), yawOf(d); local lock, stick = locked(d), nil
    if not d:get_field(b("padInput")):call("isNoLeverInputL", 5.0) then stick = math.deg(d:get_field(b("inputAngle"))) end
    local best, least, way, any = nil, nil, 0.0, false
    each(function(e)
        local at = e:get_address(); if at == s.at or e:call("get_hp") <= 0 then return end
        local q = chestOf(e); local x, y, z = q.x - p.x, q.y - p.y - 1.4, q.z - p.z; local flat = math.sqrt(x * x + z * z); if flat * flat + y * y > SEES * SEES then return end; local steep = math.deg(math.atan(y, flat)); if steep > UPS[math.floor(wrap(math.deg(math.atan(x, z)) - yaw) / 45.0 + 0.5) % 8] + BEYOND or steep < DOWN - BEYOND then return end; if hidden(e) then s.walls = s.walls + 1; return end
        any = true; local dir, same = math.deg(math.atan(x, z)), s.other ~= nil and s.other:get_address() == at
        if stick and math.abs(wrap(dir - stick)) > CONE then return end
        local cost = stick and math.abs(wrap(dir - stick)) + flat * 0.1 - (same and 5.0 or 0.0) or flat - (lock and lock:get_address() == at and 2000.0 or same and 1000.0 or 0.0)
        if not least or cost < least then best, least, way = e, cost, wrap(dir - yaw) end
    end)
    if not best and any and stick then return nil, wrap(stick - yaw), stick end return best, way
end
-- where it is; once it is dead, where it was
local function aim(p)
    if not s.other then local a = math.rad(s.air); return Vector3f.new(p.x + math.sin(a) * 10.0, p.y, p.z + math.cos(a) * 10.0) end
    local ok, hp = pcall(s.other.call, s.other, "get_hp"); if not s.point or ok and hp > 0 then s.point = chestOf(s.other) end return s.point
end
-- Gunslinger's level: 0 to 3 for 1 to 4 (app.player.DanteData.StyleData.StyleLevel)
local function master(d) return num(d:get_field(b("saveData")):get_field("GunSlinger"):get_field("Level")) >= 3 end
-- the next shot
local function shoot(d, l)
    local got = guarded("other demon", function() if not master(d) then return {} end; if not d:call("get_cachedMotion"):call("hasMotion(System.UInt32, System.UInt32)", BANK, TWOSOME) then error("the game has the older motions still: restart it") end; return { other(d) } end) or {}
    local e, way = got[1], got[2]; s.air = got[3]
    if not e and not s.air then s.other, s.way = nil, nil; play(l, SHOT); return end
    if e and (not s.other or s.other:get_address() ~= e:get_address()) then e:add_ref(); s.met[kindOf(e)] = (s.met[kindOf(e)] or 0) + 1 end
    local k = s.way; if not k or math.abs(wrap(way - 45.0 * k)) > STAYS then k = math.floor(way / 45.0 + 0.5) % 8 end
    local same = s.way == k; s.other, s.way, s.fine, s.point = e, k, s.fine or { 0.0, 0.0 }, nil
    play(l, TWOSOME + k, same and LEAD or 0.0)
end

-- The real shot of the game: as its state machine does it when a motion's track names one, with the track's own default values. It leaves from his left hand and goes into the body under his boot, whatever he is locked on to; the direction is as seen from him
local gun, whom, leave, worth                            -- which gun is about to shoot, at whom, whom its bullet goes through, { its damage, how many times its points for a stagger }: for the hooks on getLockOnRangeInTarget and createShell
local IVORY = 59                                         -- app.ShellID.EI_TwosomeTime_Ivory: the right gun
local track
local function gunOf(d, id) for _, k in ipairs({ "weaponL_00", "weaponL_01" }) do local w = d:get_field(b(k)):get_field("Obj"); if w and w:get_type_definition():get_full_name() == (id == EBONY and "app.WeaponEbony" or "app.WeaponIvory") then return w end end end
-- bang: another sound than the bullet's own, by the name of the game's event
-- before: so many metres further on it begins; half: which of the two Kalina Anns
local function bullet(d, id, from, x, y, z, at, through, damage, bang, stuns, before, half)
    if not track then track = sdk.create_instance("app.ShellTrack"); if not track then error("no ShellTrack") end; track = track:add_ref(); track:call("updateInitialize") end
    local w = bang and guarded("gun", gunOf, d, id); track:set_field("CallSE", w == nil or w == false); track:set_field("ShellID", id); track:set_field("SubID", half or 0); track:set_field("StartJointName", sdk.create_managed_string(from)); local n, a = math.sqrt(x * x + y * y + z * z), math.rad(yawOf(d))
    local lx, ly, lz = (x * math.cos(a) - z * math.sin(a)) / n, y / n, (x * math.sin(a) + z * math.cos(a)) / n; local far = before or 0.0
    track:set_field("Direction", Vector3f.new(lx, ly, lz)); track:set_field("StartOffsetPosition", Vector3f.new(lx * far, ly * far, lz * far)); gun, whom, leave, worth = id, at, through, (damage or stuns) and { damage, stuns }; local ok, e = pcall(d.call, d, "createShell(app.ShellTrack)", track); gun, whom, leave, worth = nil, nil, nil, nil; if not ok then error(e) end
    if w then w:call("soundTrigger(System.String)", sdk.create_managed_string(bang)) end
end
local function fire()
    local h, c, m = joint(s.d, "L_WeaponHand"), joint(s.e, "Chest"), joint(s.e, "Stomach"); bullet(s.d, EBONY, "L_WeaponHand", (c.x + m.x) / 2.0 - h.x, (c.y + m.y) / 2.0 - h.y, (c.z + m.z) / 2.0 - h.z, s.e); s.shots = s.shots + 1
end
-- The right gun at the other demon
local function barrel(d)
    local g = d:call("get_GameObject"):call("get_Transform"):call("getJointByName", "R_WeaponHand"); local q = g:call("get_Rotation")      -- the barrel is its -x
    return g:call("get_Position"), -(1.0 - 2.0 * (q.y * q.y + q.z * q.z)), -2.0 * (q.x * q.y + q.w * q.z), -2.0 * (q.x * q.z - q.w * q.y)
end
-- A stagger takes 50 points of a small demon, 150 of a middle one. In Twosome Time the gun ahead is worth 20 a round (one bullet), the free one 12 (three of 4), and in the stomp the 20 go into the one under the boot: the other demon took twice as long (K). So the right gun's are worth 7.2 here, 21.6 a round
local function fireRight()
    local p, bx, by, bz = barrel(s.d); local q = aim(p); local x, y, z = q.x - p.x, q.y - p.y, q.z - p.z; local n = math.sqrt(x * x + y * y + z * z)
    s.right = s.right + 1; s.off = math.max(s.off, math.deg(math.acos(math.max(-1.0, math.min(1.0, (bx * x + by * y + bz * z) / n))))); bullet(s.d, IVORY, "R_WeaponHand", x, y, z, s.other, s.e, nil, nil, 1.8)
end
-- The motions point every 45 degrees and level: the arm turns by what is missing up to the demon, while it moves, too. After the motion has set the joints; a frame in which it hasn't (a pause) is left alone, or the turns would add up
local function times(a, b) return { a[1]*b[1]-a[2]*b[2]-a[3]*b[3]-a[4]*b[4], a[1]*b[2]+a[2]*b[1]+a[3]*b[4]-a[4]*b[3], a[1]*b[3]-a[2]*b[4]+a[3]*b[1]+a[4]*b[2], a[1]*b[4]+a[2]*b[3]-a[3]*b[2]+a[4]*b[1] } end      -- w, x, y, z
local function fine()
    local d = s.d; local tr = d:call("get_GameObject"):call("get_Transform"); local u = tr:call("getJointByName", "R_UpperArm"); local r = u:call("get_Rotation")
    if s.wrote and math.abs(r.w * s.wrote[1] + r.x * s.wrote[2] + r.y * s.wrote[3] + r.z * s.wrote[4]) > 0.999999 then return end
    if s.phase == "shot" and s.way then s.base, s.up = 45.0 * s.way, UPS[s.way] end
    local yaw, side, up = yawOf(d) + s.base, 0.0, 0.0      -- without a demon (the plain shot, the kick) back to the motion, not at once
    if s.phase == "shot" and s.way then local p = joint(d, "R_WeaponHand"); local q = aim(p); local x, y, z = q.x - p.x, q.y - p.y, q.z - p.z; side, up = wrap(math.deg(math.atan(x, z)) - yaw), math.deg(math.atan(y, math.sqrt(x * x + z * z))) end
    s.fine[1] = s.fine[1] + (math.max(-SIDE, math.min(SIDE, side)) - s.fine[1]) * SOFT; s.fine[2] = s.fine[2] + (math.max(DOWN, math.min(s.up, up)) - s.fine[2]) * SOFT
    local a, c, w = math.rad(s.fine[1]) / 2.0, -math.rad(s.fine[2]) / 2.0, math.rad(yaw + s.fine[1])      -- about y; then about the level axis across the arm
    local n = times(times({ math.cos(c), math.cos(w) * math.sin(c), 0.0, -math.sin(w) * math.sin(c) }, { math.cos(a), 0.0, math.sin(a), 0.0 }), { r.w, r.x, r.y, r.z }); s.wrote = n; u:call("set_Rotation", Quaternion.new(n[1], n[2], n[3], n[4]))
end

-- Dante's own Twosome Time (src/twosome_time.lua)
local time = (function(...)
--@@TWOSOME_TIME@@
end)({ guarded = guarded, b = b, num = num, node = node, yawOf = yawOf, joint = joint, wrap = wrap, each = each, locked = locked, chestOf = chestOf, workOf = workOf, hidden = hidden, times = times, dante = getDante, on = function() return tune.time end, gun = function() return gun end })

local function sound(d, x) (d:call("get_GameObject"):call("getComponent(System.Type)", sdk.typeof(x[3])) or error("no " .. x[3])):call("trigger(System.UInt32)", x[1]) end
-- What he says as the foot hits, where DMC3 has its line, too (its motion 8-39, frame 62; tools/dmc3mot.py sounds); K's pick: "Go back to hell!", "Sweet dreams!", "Adios!". A request of his voice list (snd_pl0100_v.wel) that plays one of four at random; the fourth, "Yes! Out of the ballpark!", is too slow (K).
-- Which one it is the game hears at once, from the mark at the beginning of each recording, by which it moves his face: that one is marked dialog_s, the three dialog_l, in Devil Trigger, too. So when it comes it is stopped and asked for again; the game never takes the same one twice in a row
local line = (function()
    local SAYS, SLOW_ONE, WAITS = 0x5C8DB572, "dialog_s", 2      -- WAITS: frames; asked for in the frame of the stop the new one is silent, too (K's test)
    local said, slow = nil, nil                          -- his line, for as long as it may still turn out the slow one: { d, t = frames, tries, slow }
    local x = { SAYS, HITS, SHOUT[3] }
    sdk.hook(sdk.find_type_definition("app.WwiseFacialController"):get_method("callbackMarkerInfo"), function(args)
        if said then guarded("mark", function()
            local m = sdk.to_managed_object(args[3]); if num(m:call("get_TriggerId")) & 0xFFFFFFFF ~= SAYS then return end
            slow = slow or sdk.find_type_definition("via.murmur_hash"):get_method("calc32(System.String)"):call(nil, SLOW_ONE) & 0xFFFFFFFF
            said.slow = num(m:call("get_MarkerHash")) & 0xFFFFFFFF == slow
        end) end
    end, function(r) return r end)
    local function listens()
        said.t = said.t + 1
        if said.slow and said.tries < 3 then
            said.slow, said.tries, said.again = nil, said.tries + 1, said.t + WAITS; local go = said.d:call("get_GameObject"); go:call("getComponent(System.Type)", sdk.typeof("app.WwiseContainerApp")):call("stopTriggered(System.UInt32, System.Single)", SAYS, 0.0)
        elseif said.again == said.t then sound(said.d, x)
        elseif said.t > 60 then said = nil end
    end
    return { x = x, said = function(d) said = { d = d, t = 0, tries = 0 } end, update = function() if said and not guarded("line", function() listens(); return true end) then said = nil end end }
end)()
local function sounds(d, f)
    if s.burning then
        for _, x in ipairs({ FOOT_FIRE, FLAMES }) do if f >= x.at and not s.heard[x] then s.heard[x] = true; guarded("fire", blaze, d, x) end end
        local x = SWING; if f >= x[2] and not s.heard[x] then s.heard[x] = true; guarded("swing", function() gloves:call("triggerSE(System.UInt32)", x[1]) end) end
    end
    -- with Balrog his voice says the number of the strike as it hits, so there it stays the shout
    if not s.voice then s.voice = balrog(d) and SHOUT or line.x end
    for _, x in ipairs(s.burning and { s.voice } or { WHOOSH, s.voice }) do if f >= x[2] and not s.heard[x] then s.heard[x] = true; sound(d, x); if x == line.x then line.said(d) end end end
end
-- The kick: where to, in degrees from where he looks now
local function kick(d, l)
    heavy(d, s.e); play(l, KICK); s.heard = {}; s.kickYaw, s.kickTurn = yawOf(d), 0.0; if tune.straight then s.aimed = "straight on"; return end
    local p = d:call("get_position"); local best, way = FLIES, nil
    local function look(e, any)
        if e:get_address() == s.at then return end
        local q = e:call("get_position"); local x, z = q.x - p.x, q.z - p.z; local far, off = math.sqrt(x * x + z * z), wrap(math.deg(math.atan(x, z)) - s.kickYaw); if math.abs(off) <= AIM and (any or far < best) then best, way = far, off end
    end
    local e = locked(d); if e then look(e, true) end; if not way then each(look) end
    s.kickTurn = way or 0.0; s.aimed = way and string.format("%.0f degrees at a demon %.1f m away", way, best) or "straight on, nobody there"
end

local function smooth(k) k = math.max(0.0, math.min(1.0, k)); return k * k * (3.0 - 2.0 * k) end
local function stands(f)
    local p = s.d:call("get_position")
    if s.phase == "kick" then s.stay = s.stay or { p.x, p.z }; s.d:call("set_position", Vector3f.new(s.stay[1], p.y, s.stay[2])); if f <= HITS + 2.0 then turn(s.d, s.kickYaw + s.kickTurn * smooth(f / HITS)) end return end
    if s.sinks and s.phase == "foot" and f <= THERE then local x, z = middle(s.e); local q = s.e:call("get_position"); s.to[1], s.to[2] = x - s.sole[1] - q.x, z - s.sole[2] - q.z end      -- the body moves while it goes flat
    local k = s.phase == "foot" and smooth(f / THERE) or 1.0; local x, z = s.root[1] + s.to[1], s.root[2] + s.to[2]
    s.d:call("set_position", Vector3f.new(s.from[1] + (x - s.from[1]) * k, p.y, s.from[2] + (z - s.from[2]) * k)); if s.phase == "foot" then turn(s.d, s.from[3] + s.to[3] * k) end
end
-- The boot holds it where it lay: his shots and whatever else push it along the floor
local function hold()
    local q = s.e:call("get_position"); local x, z = q.x - s.root[1], q.z - s.root[2]; local far = math.sqrt(x * x + z * z); if far > SLIPS then return false end
    s.pulled = s.pulled + far; s.most = math.max(s.most, far); if far > 0.0005 then s.e:call("set_position", Vector3f.new(s.root[1], q.y, s.root[2])) end return true
end

local function step()
    local d = getDante(); if not d or d:get_address() ~= s.d:get_address() then finish("no Dante"); return end
    if not s.sent then calm(s.e) end
    local l = d:call("get_cachedMotion"):call("getLayer", 0); local bk, id, f = l:call("get_MotionBankID"), l:call("get_MotionID"), l:call("get_Frame"); s.t = s.t + 1
    local n = node(s.e); if n ~= s.last then s.last = n; if #s.nodes < 40 then s.nodes[#s.nodes + 1] = string.format("%s@%d", n:match("[^%.]*$"), s.t) end end
    if bk == POSE_BANK and id == POSE and s.t <= 12 then play(l, FOOT); return end      -- the state has begun, with its own motion
    if s.phase == "ask" then if s.t > 12 then finish("the state never came: " .. node(d)) end return end
    if bk ~= BANK then finish("he went on: " .. node(d)); return end
    if id ~= s.which then finish("motion " .. id); return end
    local down = lies(s.e) or s.phase ~= "kick" and lands(s.e)      -- from the end of the landing it goes over into lying by itself
    f = f - s.lead
    if s.phase ~= "kick" then
        if d:get_field(b("currentStyle")) == 2 and d:get_field(b("padInput")):get_field(b("buttonTriggerFlags")) & A.Style ~= 0 then s.pressed = true; s.presses = s.presses + 1 end
        local gone = not down and "it lies no more: " .. n or not hold() and "thrown away" or s.phase == "shot" and not tune.longStomp and s.e:call("get_hp") <= 1.5 and "the rest is the kick's"
        if gone and (s.phase == "shot" or f >= THERE) then say("kick at once, %s", gone); kick(d, l)
        elseif s.phase == "foot" then if f >= PLANTED then shoot(d, l) end
        else
            if not s.fired and f >= (s.lead > 0 and FIRST or FIRES) then s.fired = true; guarded("shot", fire) end
            if s.lead > 0 and BURST[s.burst + 1] and f >= BURST[s.burst + 1] then s.burst = s.burst + 1; guarded("right gun", fireRight) end
            s.on = (s.on or 0) + 1
            if s.fired and s.pressed and f >= (s.lead > 0 and ROUND or SOONEST) then
                local rank = guarded("rank", function() return num(sdk.get_managed_singleton("app.StylishManager"):call("get_stylishRank")) end) or 0
                if s.on >= (TIME[rank] or TIME[0]) and not tune.longStomp then kick(d, l) else s.pressed = false; shoot(d, l) end
            elseif f >= LAST then kick(d, l) end
        end
    else
        guarded("sound", sounds, d, f)
        if down and f < KICKED then hold() elseif down and not s.missed then s.missed = true; say("the kick went by") end
        if f >= KICKED and #changed > 0 then putBack() end
    end
    stands(f)
end

---------------------------------------------------------------------------------------------------
-- The kicked body. The game makes a HitInfo of what its colliders find, HitController.makeDamageInfo makes a DamageInfo of that, and HitManager works off its DamageList once a frame. So a hit of ours is a copy of the kick's own HitInfo with another demon in it: damage, reaction, style, effect and sound are the game's work
local blow                                               -- our own AttackUserData, new for every kick: it points to things of the kick's, and those go with the mission. Two of them, true: for a demon in Devil Trigger
local function copyOf(u, damage)
    local function one(more)
        local n = sdk.create_instance("app.AttackUserData"):add_ref(); n:call(".ctor"); local t = u:get_type_definition()
        while t and t:get_full_name():sub(1, 4) == "app." do for _, f in ipairs(t:get_fields()) do if not f:is_static() then local k = f:get_name(); local x = u:get_field(k); if x ~= nil then n:set_field(k, x) end end end; t = t:get_parent_type() end
        for _, t in ipairs({ STRIKE, { DmgReactionValue = HEAVY.DmgReactionValue }, more, { DamageValue = damage } }) do for k, x in pairs(t) do n:set_field(k, x) end end return n
    end
    return { [false] = one({}), [true] = one(NATIVE) }
end
local function newHit(from) local h = sdk.create_instance("app.HitInfo"):add_ref(); h:call(".ctor"); h:call("copy(app.HitInfo)", from); return h end
local slide                                              -- { e, last, short, t }: a heavy one on the floor, below
-- the kick has hit it, or the leap off the ride (h: which of the two)
local function away(h, info)
    land(); h.sent = true; slide = nil
    fly = { e = h.e, d = h.d, hc = h.hc, t = 0, at = h.at, met = {}, passed = {}, from = h.e:call("get_position"), short = not devil(h.d) and HEAVIES[kindOf(h.e)] or nil, air = air(kindOf(h.e), devil(h.d)) }
    if h.further then fly.air = fly.short and fly.short.leap or nil end
    guarded("copy of the kick", function() blow = copyOf(info:call("get_AttackUserData")); fly.hit = newHit(info) end)
    if h == s then guarded("strike", strike) end
end
-- A heavy one doesn't slide on as far as its landing would have it: of each frame's way it keeps a part
local function slides()
    local x = slide; x.t = x.t + 1; if x.t > 150 or not lands(x.e) then slide = nil; return end
    local q, long = x.e:call("get_position"), x.short[x.e:call("get_cachedMotion"):call("getLayer", 0):call("get_MotionID")]; local k = long and SLIDES / long or 1.0
    x.last = Vector3f.new(x.last.x + (q.x - x.last.x) * k, q.y, x.last.z + (q.z - x.last.z) * k); if k < 1.0 then x.e:call("set_position", x.last) end
end
land = function() local f = fly; fly = nil; if f then for _, x in ipairs(f.passed) do guarded("war", war, f.e, x[1], x[2]) end end end

local BODY, LIMBS = { "Hip", "Chest", "Head" }, { "Hip", "Chest", "Head", "L_Hand", "R_Hand", "L_Foot", "R_Foot" }
local function spots(c, names) local tr, r = c:call("get_GameObject"):call("get_Transform"), {}; for _, n in ipairs(names) do local j = tr:call("getJointByName", n); if j then r[#r + 1] = j:call("get_Position") end end; if #r == 0 then local p = c:call("get_position"); r[1] = Vector3f.new(p.x, p.y + 1.0, p.z) end return r end
-- how near the body (its joints a) is to a demon (its joints z, its feet at y), and where between: a sliding body meets the legs of one that stands, too
local function between(a, z, y)
    local top, best, at = y, 99.0, nil; for _, q in ipairs(z) do top = math.max(top, q.y) end
    for _, p in ipairs(a) do local h = math.max(y, math.min(top, p.y)); for _, q in ipairs(z) do local m = math.sqrt((p.x - q.x) ^ 2 + (p.y - h) ^ 2 + (p.z - q.z) ^ 2); if m < best then best, at = m, Vector3f.new((p.x + q.x) / 2.0, h, (p.z + q.z) / 2.0) end end end
    return best, at
end
-- where a demon can be hit: its set of hurt shapes with the lowest number, the body's shape (the second one; the first is the head). Not "the one that is on": they are asked for anew every frame, and when this runs none is
local HURT = {}                                          -- by type of demon
local function hurt(o)
    local rsc, kind = o:call("get_cachedRequestSetCollider"), kindOf(o)
    local function set(i) local ok, u = pcall(rsc.call, rsc, "getRequestSetUserData(System.UInt32)", i); return ok and u and u:get_type_definition():get_full_name() == "app.DamageUserData" and num(u:get_field("DamageType")) ~= 1 and u or nil end      -- 1: no damage there, isHitSkip
    if not HURT[kind] then for i = 0, 200 do if set(i) then HURT[kind] = i; say("%s is hurt by set %d, %s shapes", kind, i, tostring(rsc:call("getNumCollidables(System.UInt32)", i))); break end end end
    local i = HURT[kind]; if not i then error("no hurt shapes on " .. kind) end
    local shape = rsc:call("getCollidable(System.UInt32, System.UInt32)", i, math.min(1, rsc:call("getNumCollidables(System.UInt32)", i) - 1)); if not shape then error("no shape in set " .. i .. " of " .. kind) end
    return set(i), shape
end
local function meet(f, o, at)
    local u, shape = hurt(o)
    local hc, go, h = o:call("get_cachedHitController"), o:call("get_GameObject"), newHit(f.hit); local tr = go:call("get_Transform"); local j = tr:call("getJointByName", "Chest") or tr:call("getJointByName", "Hip")
    local p, q = f.d:call("get_position"), o:call("get_position"); local x, z = q.x - p.x, q.z - p.z; local n = math.max(math.sqrt(x * x + z * z), 0.001)
    for k, v in pairs({ AttackUserData = blow[raging(o)], DamageHitController = hc, DamageOwnerHitController = hc, DamageGameObject = go, DamageUserData = u, DamageCollidable = shape, DamageJointA = j, DamageJointB = j, Position = at, Normal = Vector3f.new(-x / n, 0.0, -z / n), Direction = Vector3f.new(x / n, 0.0, z / n) }) do h:call("set_" .. k, v) end
    local info = f.d:call("get_cachedHitController"):call("makeDamageInfo", h); if not info then error("no DamageInfo") end
    sdk.get_managed_singleton("app.HitManager"):get_field("DamageList"):call("Add", info)
end
-- Into one that stands like a wall. Capcom's way (DamageBlownBase.setWallDamage): say whether it hits with its front or its back (the way out of the wall against the way it looks), then the state DamageWall, which every demon has next to DamageBlown
local splat                                              -- { e, x, z, nx, nz, t }: it doesn't get nearer to the wall again
local function splats()
    local w = splat; w.t = w.t + 1; if w.t > 90 or not node(w.e):find("DamageWall", 1, true) then splat = nil; return end
    local q = w.e:call("get_position"); local into = (q.x - w.x) * w.nx + (q.z - w.z) * w.nz; if into < 0.0 then w.e:call("set_position", Vector3f.new(q.x - w.nx * into, q.y, q.z - w.nz * into)) end
end
local function radius(c) local x = c:call("get_cachedCharacterController"); return math.max(0.3, math.min(2.5, x and num(x:call("get_Radius")) or 0.5)) end
-- Does the body touch it, on its way towards it? The place where it does, and the way out
local function touches(f, o, q, vx, vz)
    local room, best, nx, nz, at = radius(o) + f.r, 99.0, 0.0, 0.0, nil; local a = spots(o, BODY); a[#a + 1] = o:call("get_position")
    for i, p in ipairs(a) do if i == #a or math.abs(p.y - q.y) < 2.0 then local x, z = q.x - p.x, q.z - p.z; local n = math.sqrt(x * x + z * z); if n < best and n > 0.01 then best, nx, nz, at = n, x / n, z / n, p end end end
    local v = math.sqrt(vx * vx + vz * vz); if not at or best > room + v * 0.5 or vx * nx + vz * nz > -0.2 * v then return nil end
    return Vector3f.new(at.x + nx * room, q.y, at.z + nz * room), nx, nz
end
local function hitsWall(f, m, p, nx, nz)
    local e, n = f.e, node(f.e); say("%s hits %s (%s) like a wall, %.1f m from where it was kicked, %.2f m high", kindOf(e), kindOf(m.o), m.act and "act " .. m.act or m.boss and "boss" or "no answer", math.sqrt((p.x - f.from.x) ^ 2 + (p.z - f.from.z) ^ 2), p.y - f.from.y)
    e:call("set_position", p); if f.down then f.stop, slide = p, nil; return end          -- sliding on the floor it just stops there
    local z = e:call("get_GameObject"):call("get_Transform"):call("get_AxisZ"); e:call("set_isDamageWallLandTypeFaceUp", z.x * nx + z.z * nz < 0.0)
    e:call(FULL, sdk.create_managed_string((n:gsub("DamageBlown$", "DamageWall"))), 0, 0.0, 2.0, 2, 0, true, true, false, 0)
    splat = { e = e, x = p.x, z = p.z, nx = nx, nz = nz, t = 0 }; land()
end
-- Kicked it goes off at the first demon or wall, else where it comes down (K). As the player's explosion, like after a Buster of Nero's: it hits the demons (1200, 6.5 m) and not Dante
local function boom(f, why)
    if not armed(f.e) then return false end
    f.e:call("requestExplodeFromPlayer", false); say("the Hellbat goes off: %s", why); land(); return true
end
-- In the air it is armed the way Capcom does it and swells twice as fast, the flight is short; then the fuse stands still
local function swell(f)
    if f.seen and not f.down and not armed(f.e) and ripe(f.e) then f.e:call("startExplode") end
    if armed(f.e) then local x = num(f.e:get_field("TimerExplode")); f.e:set_field("TimerExplode", math.min(FUSE, x < FUSE and x + 1.0 / 60.0 or x)) end
end
local function follow()
    local f = fly; f.t = f.t + 1; local up = node(f.e):find("%.DamageBlown$") ~= nil; local q = f.e:call("get_position"); local vx, vz = f.last and q.x - f.last.x or 0.0, f.last and q.z - f.last.z or 0.0; local moved = math.sqrt(vx * vx + vz * vz); f.last = q
    if up then f.seen = true elseif f.seen then if not f.down and f.short and not f.stop and lands(f.e) then slide = { e = f.e, last = q, short = f.short, t = 0 } end; f.down = true end                             -- down: it has touched the ground and slides
    swell(f); if f.down and boom(f, node(f.e):find("DamageWall", 1, true) and "a wall" or "on the ground") then slide = nil; return end
    if not f.seen and f.t > 12 then say("%s was kicked and doesn't fly: %s", kindOf(f.e), node(f.e)); land(); return end
    if f.t > 240 or f.down and moved < SLOW then land(); return end
    if f.stop then f.last = Vector3f.new(f.stop.x, q.y, f.stop.z); f.e:call("set_position", f.last); return end
    if not f.seen or not f.hit then return end
    f.r = f.r or radius(f.e); local mine = spots(f.e, LIMBS)
    each(function(o)
        local id = o:get_address(); if fly ~= f or f.stop or id == f.e:get_address() then return end
        local m = f.met[id]
        if not m then
            local far, at = between(mine, spots(o, BODY), o:call("get_position").y); local near = math.max(MEETS, radius(o) + f.r + 0.4); if far > near + 1.8 then return end
            if not f.passed[id] then f.passed[id] = true; f.passed[#f.passed + 1] = { o, truce(f.e, o) } end      -- it goes through them
            if far > near or boom(f, "at " .. kindOf(o)) then return end
            m = { o = o, hc = o:call("get_cachedHitController"):get_address(), t = f.t, boss = o:call("get_isBoss") == true }; f.met[id] = m; guarded("meet", meet, f, o, at)
        end
        if m.boss or m.act and STANDS[m.act] or not m.act and f.t - m.t >= ANSWER then local p, nx, nz = touches(f, o, q, vx, vz); if p then hitsWall(f, m, p, nx, nz) end end
    end)
end

-- FOR TESTS: a demon at the press of a button (menu), beside the way he looks; the numbers are app.EnemyID
local tests = (function()
    local ZOO = { { "Hell Caina", 0, "app.Em0000" }, { "Hell Antenora", 1, "app.Em0001" }, { "Hell Judecca", 2, "app.Em0002" }, { "Empusa", 3, "app.Em0100" }, { "Green Empusa", 4, "app.Em0101" }, { "Red Empusa", 5, "app.Em0102" }, { "Scudo Angelo", 14, "app.Em0600" }, { "Proto Angelo", 15, "app.Em0601" }, { "Riot", 7, "app.Em0200" }, { "Chaos", 8, "app.Em0201" }, { "Fury", 9, "app.Em0202" }, { "Baphomet", 10, "app.Em0300" }, { "Nobody", 13, "app.Em0500" }, { "Pyrobat", 17, "app.Em0800" }, { "Behemoth (as a wall)", 12, "app.Em0400" }, { "Empusa Queen (as a wall)", 6, "app.Em0103" }, { "Hellbat", 18, "app.Em0801" } }
    local names, pick = {}, 1; for i, x in ipairs(ZOO) do names[i] = x[1] end
    local ordered, waited, side = {}, 0, 1
    -- and one that knocks the nearest one down (Capcom's own action for it, DamageCollapse)
    local weakening = false
    local STAYS, stays = 1800, {}                         -- whom it fells stays down for so many frames (K, for recording): by itself it gets up almost at once; by address, how many are left
    local felling, kept = false, nil                       -- kept: a Hellbat, whose way up hangs on something else
    local function fell()
        local back = felling == "back"; felling = false; local d = getDante(); if not d then return end
        local p = d:call("get_position"); local best, far = nil, 10.0; each(function(e) local q = e:call("get_position"); local f = math.sqrt((q.x - p.x) ^ 2 + (q.z - p.z) ^ 2); if f < far then best, far = e, f end end)
        if best then stays[best:get_address()] = STAYS end
        if best and back then if best:call("get_cachedMotion"):call("hasMotion(System.UInt32, System.UInt32)", 2, 600) then best:call(FULL, sdk.create_managed_string("Damages.CollapseFaceUp"), 0, 0.0, 3.0, 2, 0, true, true, false, 0) else say("%s never falls on its back", kindOf(best)) end
        elseif best then best:call("setAction(app.Enemy.ActionEnum, System.UInt32, System.Single, System.Single, via.motion.InterpolationMode, via.motion.InterpolationCurve, System.Boolean)", 3010, 0, 0.0, 10.0, 1, 0, false); if hellbat(best) then best:add_ref(); kept = { best, STAYS } end end
    end
    local function keep() local e = kept[1]; kept[2] = kept[2] - 1; if kept[2] <= 0 or s and s.at == e:get_address() or fly then if not s and not fly then release(e) end; kept = nil else flag(e, true) end end
    -- and one that leaves the nearest one with next to no health
    local function weaken()
        weakening = false; local d = getDante(); if not d then return end
        local p = d:call("get_position"); local best, far = nil, 10.0; each(function(e) local q = e:call("get_position"); local f = math.sqrt((q.x - p.x) ^ 2 + (q.z - p.z) ^ 2); if f < far then best, far = e, f end end)
        if best then best:call("set_hp", 20.0) end
    end
    -- and one that puts the nearest one into Devil Trigger, on easier modes, too: there the game would end it at once (Character.checkEnemyDevilTrigger)
    local enraging, enraged = false, nil
    local function enrage()
        enraging = false; local d = getDante(); if not d then return end
        local p = d:call("get_position"); local best, far = nil, 10.0; each(function(e) local q = e:call("get_position"); local f = math.sqrt((q.x - p.x) ^ 2 + (q.z - p.z) ^ 2); if f < far and not raging(e) then best, far = e, f end end)
        if best then enraged = enraged or {}; enraged[best:get_address()] = true; best:call("startEnemyDT") end
    end
    sdk.hook(sdk.find_type_definition("app.character.Character"):get_method("checkEnemyDevilTrigger"), function(args) if enraged and enraged[sdk.to_int64(args[2])] then return sdk.PreHookResult.SKIP_ORIGINAL end end, function(x) return x end)
    local function deliver()
        local d, id = getDante(), ordered[1][2]; if not d then return end
        local m = sdk.get_managed_singleton("app.EnemyManager"):get_field("PrefabManager"); local p = m:call("getPrefab", id)
        if not p or not p:call("get_Ready") then if waited == 0 then m:call("requestLoad", id, false) end; waited = waited + 1; if waited > 600 then say("no %s: its prefab didn't load", ordered[1][1]); ordered, waited = {}, 0 end return end
        local a, q = math.rad(yawOf(d) + 20.0 * side), d:call("get_position"); side = -side; waited = 0
        if not p:call("instantiate(via.vec3)", Vector3f.new(q.x + math.sin(a) * 5.0, q.y, q.z + math.cos(a) * 5.0)) then say("no %s: not made", ordered[1][1]) end
        table.remove(ordered, 1)
    end
    local key = false                                    -- F9: the nearest one down, for recording
    return { update = function()
        local now = reframework:is_key_down(0x78); if now and not key then felling = true end; key = now
        for at, n in pairs(stays) do stays[at] = n > 1 and n - 1 or nil end
        if felling then guarded("fell", fell) end
        if weakening then guarded("weaken", weaken) end
        if enraging then guarded("enrage", enrage) end
        if kept and not guarded("keep", function() keep(); return true end) then kept = nil end
        if #ordered > 0 and not guarded("spawn", function() deliver(); return true end) then ordered, waited = {}, 0 end
    end, stays = function(at) return at == nil and next(stays) ~= nil or stays[at] ~= nil end, menu = function()
        local c; c, pick = imgui.combo("##demon", pick, names); imgui.same_line(); if imgui.button("For tests: put it before me") then ordered[#ordered + 1] = ZOO[pick] end
        imgui.same_line(); if imgui.button("knock the nearest one down (F9)") then felling = true end
        imgui.same_line(); if imgui.button("onto its back") then felling = "back" end
        imgui.same_line(); if imgui.button("20 health for it") then weakening = true end
        imgui.same_line(); if imgui.button("Devil Trigger for it") then enraging = true end
    end }
end)()

-- The ridden body rams whom it meets on its way (K: 50 damage, else as the kicked body does): the same made-up hit, but no kick has been there to copy it from, so Dante's half of it is made here, too
local riding = (function()                                -- parts of their own again: 200 locals
    local RAM, AGAIN = 50.0, 120
    local rams                                           -- { d, e, hit, met, passed, r, t, n }
    local function unram() local f = rams; rams = nil; if f then for _, x in ipairs(f.passed) do guarded("war", war, x[1], x[2], x[3]) end end return f and f.n or 0 end
    local function ram(d, e)
        unram(); heavy(d, e, RAM); local rsc, hc, go = d:call("get_cachedRequestSetCollider"), d:call("get_cachedHitController"), d:call("get_GameObject")
        local ok, why = pcall(function() blow = copyOf(rsc:call("getRequestSetUserData(System.UInt32)", SET), RAM) end); putBack(); if not ok then error(why) end
        local h, j = sdk.create_instance("app.HitInfo"):add_ref(), go:call("get_Transform"):call("getJointByName", "R_Foot"); h:call(".ctor")
        for k, v in pairs({ AttackUserData = blow[false], AttackHitController = hc, AttackOwnerHitController = hc, AttackGameObject = go, AttackOwnerObject = go, AttackCollidable = rsc:call("getCollidable(System.UInt32, System.UInt32)", SET, 0), AttackJointA = j, AttackJointB = j }) do h:call("set_" .. k, v) end
        rams = { d = d, e = e, hit = h, met = {}, passed = {}, r = radius(e), t = 0, n = 0 }
    end
    -- once a frame of the ride; q: the middle of the body, vx, vz: its way in this frame. Gives back who stands it, like a wall
    local function knocks(q, vx, vz)
        local f = rams; if not f then return nil end
        f.t = f.t + 1; local mine, wall = spots(f.e, LIMBS), nil; mine[#mine + 1] = Vector3f.new(q.x, q.y + 0.5, q.z)
        each(function(o)
            local id = o:get_address(); if wall or id == f.e:get_address() then return end
            local m = f.met[id]; if m and tune.longRide and f.t - m.t > AGAIN then f.met[id], m = nil, nil end      -- a ride without an end meets them more than once
            if not m then
                local far, at = between(mine, spots(o, BODY), o:call("get_position").y); local near = math.max(MEETS, radius(o) + f.r + 0.4); if far > near + 1.8 then return end
                if not f.passed[id] then f.passed[id] = true; o:add_ref(); f.passed[#f.passed + 1] = { f.e, o, truce(f.e, o) }; f.passed[#f.passed + 1] = { f.d, o, truce(f.d, o) } end
                if far > near then return end
                m = { o = o, hc = o:call("get_cachedHitController"):get_address(), t = f.t, boss = o:call("get_isBoss") == true }; f.met[id] = m; f.n = f.n + 1; guarded("ram", meet, f, o, at)
            end
            if not lies(o) and (m.boss or m.act and STANDS[m.act] or not m.act and f.t - m.t >= ANSWER) and touches(f, o, q, vx, vz) then wall = kindOf(o) .. (m.boss and ", a boss," or m.act and ", act " .. m.act .. "," or ", no answer,") end
        end)
        return wall
    end
    return { ram = ram, knocks = knocks, unram = unram, now = function() return rams end }
end)()
local worths, struck = {}, 0                              -- bullets with a damage of our own, by their HitController; how many of them hit
-- Free Ride (src/free_ride.lua)
local free = (function(...)
--@@FREE_RIDE@@
end)({ log = L, guarded = guarded, b = b, num = num, node = node, wrap = wrap, yawOf = yawOf, turn = turn, joint = joint, each = each, dante = getDante, jump = function() return A.Jump end, gun = function() return A.AttackL end, devil = devil, chestOf = chestOf, hidden = hidden, hits = function(from) if from then struck = 0 end return struck end, forever = function() return tune.longRide end,
    shoot = function(d, left, x, y, z, at, through, damage, bang) bullet(d, left and EBONY or IVORY, left and "L_WeaponHand" or "R_WeaponHand", x, y, z, at, through, damage, bang) end,
    fire = function(d, id, x, y, z, at, through, before, half) bullet(d, id, "Chest", x, y, z, at, through, nil, nil, 1.0, before, half) end,      -- 1.0: nothing changed, but its hits are counted
    workOf = workOf, gunOf = function(d, type) for _, k in ipairs({ "weaponL_00", "weaponL_01" }) do local w = d:get_field(b(k)); w = w and w:get_field("Obj"); if w and w:get_type_definition():get_full_name() == type then return w end end error("no " .. type) end,
    kindOf = kindOf, down = down, lies = lies, lands = lands, onBack = onBack, place = place, ready = ready,
    ram = riding.ram, knocks = riding.knocks, unram = riding.unram, truce = truce, war = war, putBack = putBack, arm = heavy, land = function() land() end, FULL = FULL, STATE = STATE, POSE_BANK = POSE_BANK, POSE = POSE, BANK = BANK, SET = SET })
-- the demon under his boot or under both
local function held() return s or free.holds() end
re.on_pre_application_entry("UpdateBehavior", function() free.status() end)

re.on_pre_application_entry("UpdateMotion", function()
    line.update()
    if fly and not guarded("flight", function() follow(); return true end) then land() end
    if splat and not guarded("splat", function() splats(); return true end) then splat = nil end
    if slide and not guarded("slide", function() slides(); return true end) then slide = nil end
    tests.update()
    if s then local ok, e = pcall(step); if not ok then say("error: %s", tostring(e)); finish("error") end return end
    if free.update(tune.ride) then return end
    if tune.stomp then guarded("bank", function() local d = getDante(); if d then ready(d) end end) end
end)

re.on_pre_application_entry("LateUpdateBehavior", function() free.late(); if s and s.fine and (s.phase == "shot" and s.way or math.abs(s.fine[1]) + math.abs(s.fine[2]) > 0.5) then guarded("arm", fine) end end)

-- The Gunslinger action without a direction (PlayerDante.checkSpecial0; it has asked for the buttons and the cancel windows already). While he stomps, a press is a shot and nothing else
sdk.hook(sdk.find_type_definition("app.PlayerDante"):get_method("checkSpecial0"), function(args)
    local store = thread.get_hook_storage(); store.answer = nil
    guarded("press", function()
        if free.on() then store.answer = 0; return end
        if not s and not tune.stomp then return end
        local d = getDante(); local me = sdk.to_managed_object(args[2]); if not d or not me or me:get_address() ~= d:get_address() then return end
        if d:get_field(b("currentStyle")) ~= 2 then return end
        if s then if s.phase ~= "kick" then store.answer = 0 end return end
        local e, far, off = foe(d)
        if e then if ready(d) then start(d, e, far, off); store.answer = 1 else say("the motions aren't there yet") end elseif far then say("no: %s", far) end
    end)
    if store.answer then return sdk.PreHookResult.SKIP_ORIGINAL end
end, function(r) local a = thread.get_hook_storage().answer; if a then return sdk.to_ptr(a) end return r end)

-- What a hit may do to the demon under his boot or on its way from the kick: nothing that takes it from there
local function flying(hc) return fly ~= nil and hc == fly.hc and not fly.down end
local function under(hc) local h = held(); return h ~= nil and hc == h.hc and not h.sent end

-- A shot of Twosome Time goes at the first demon in the game's list within 50 degrees of its direction and 80 up or down, else straight on. Ours goes at the one we say
sdk.hook(sdk.find_type_definition("app.WeaponEbonyIvory"):get_method("getLockOnRangeInTarget"), function(args) local arm = time.arm(); if gun or arm and (arm.e or arm.air) then return sdk.PreHookResult.SKIP_ORIGINAL end end, function(r)
    if gun then local w = whom and guarded("whom", workOf, whom); return sdk.to_ptr(w and w:get_address() or 0) end
    local arm = time.arm(); if arm and (arm.e or arm.air) then local w = arm.e and guarded("whom", workOf, arm.e); return sdk.to_ptr(w and w:get_address() or 0) end return r
end)

-- The ignore list's number names what the other one does: 1 its attacks, 2 its being hit, 4 its pushing (HitController.onOverlapping, 0x1423766b0).
-- The right gun's bullets went into the one under the boot (log: 265 of 422), though they were sent at the other one: a bullet is a ball of a quarter of a metre, 10 m a frame, and touched it on the way. They leave it alone: an entry in the bullet's own HitController, before its first frame
do local made = sdk.find_type_definition("app.ShellManager"):get_method("createShell(via.Prefab, via.vec3, via.Quaternion, app.GameModel, System.Int32, System.Int32, app.ShellManager.DelayParameter)")
if not made then say("error: no createShell to hook") else sdk.hook(made, function(args) end, function(r)
    if gun and (leave or worth) and sdk.to_int64(r) ~= 0 then guarded("bullet", function()
        local hc = sdk.to_managed_object(r):call("get_GameObject"):call("getComponent(System.Type)", sdk.typeof("app.HitController")); if leave then local go = leave:call("get_GameObject"); hc:call("addIgnoreHitObject", go, 2); free.missile(hc, go) end
        if worth then worths[#worths + 1] = { hc:get_address(), worth[1], os.clock(), worth[2] } end
    end) end return r
end) end end
-- A missile of Kalina Ann's does nothing itself, its explosion does, a shell of its own: that spares the one he rides, too
;(function() local bursts = false; local def = sdk.find_type_definition("app.KalinaShell"):get_method("createShell()"); local made = sdk.find_type_definition("app.ShellManager"):get_method("createShell(via.Prefab, via.vec3, app.GameModel, System.Int32, System.Int32, app.ShellManager.DelayParameter)")
if not def or not made then say("error: no explosions to hook") else
    sdk.hook(def, function(args) bursts = true end, function(x) bursts = false; return x end)
    sdk.hook(made, function(args) end, function(x)
        if bursts and sdk.to_int64(x) ~= 0 then guarded("burst", function()
            local hc = sdk.to_managed_object(x):call("get_GameObject"):call("getComponent(System.Type)", sdk.typeof("app.HitController")); worths[#worths + 1] = { hc:get_address(), nil, os.clock() }      -- its hits are counted
            local h = free.holds(); if h then hc:call("addIgnoreHitObject", h.e:call("get_GameObject"), 2) end
        end) end return x
    end)
end end)()
-- The spin's shots do what DMC3's do. Before the game works out the damage of a hit (HitController.calcDamageValue: difficulty, Devil Trigger, the place that was hit), its own number of the bullet is exchanged for ours
sdk.hook(sdk.find_type_definition("app.HitController"):get_method("calcDamageValue"), function(args)
    while worths[1] and os.clock() - worths[1][3] > 2.0 do table.remove(worths, 1) end      -- it is long gone, something else may lie there
    if #worths == 0 then return end
    guarded("worth", function() local info = sdk.to_managed_object(args[3]); local hc = info:call("get_AttackHitController"); if not hc then return end
        local at = hc:get_address(); for _, x in ipairs(worths) do if x[1] == at then struck = struck + 1; if x[2] then info:set_field("Damage", x[2]) end return end end end)
end, function(r) return r end)
-- The same for the points of a stagger: calcDamageReaction multiplies the bullet's own by the hit's DamageRateReaction
sdk.hook(sdk.find_type_definition("app.HitController"):get_method("calcDamageReaction"), function(args)
    if #worths == 0 then return end
    guarded("stagger", function() local info = sdk.to_managed_object(args[3]); local hc = info:call("get_AttackHitController"); if not hc then return end
        local at = hc:get_address(); for _, x in ipairs(worths) do if x[1] == at then if x[4] then info:set_field("DamageRateReaction", info:get_field("DamageRateReaction") * x[4]) end return end end end)
end, function(r) return r end)

-- HitController.getReactionDamageType decides what a hit does to its target (AttackUserData.DamageTypeEnum). Under the boot one that would throw it does what his shots do to a demon that lies (0 Minimum): that goes for the swords, and until the kick begins for every hit that would throw it (above 2), in Devil Trigger for everything.
-- On its way from the kick a sword's hit does nothing (-1 None), it would end the flight; until it has lifted no hit does, his last bullets come in with the kick. The damage stays, always.
-- The kick throws the demon under the boot, however tough (K). The type goes through a table of the demon's (CharCommonParam.DamageTypeConvert), which can make something else of it: so the answer of that is set, too (setDamageType: DamageActType, 11 is Blown; its flag 3 is "no reaction")
local thrown                                             -- the DamageInfo of the kick on the demon under the boot
sdk.hook(sdk.find_type_definition("app.HitController"):get_method("getReactionDamageType"), function(args)
    local store = thread.get_hook_storage(); store.info = nil; if not held() and not fly then return end
    guarded("reaction", function()
        local hc = sdk.to_int64(args[2]); if flying(hc) or under(hc) then store.hc, store.info = hc, sdk.to_managed_object(args[3]) end
    end)
end, function(r)
    local store = thread.get_hook_storage(); local info = store.info; if not info then return r end
    local give = guarded("reaction", function()
        local h = held(); local kind, by, give = sdk.to_int64(r) & 0xFFFFFFFF, sword(info), nil; if kind > 0x7FFFFFFF then kind = -1 end
        if flying(store.hc) then if by or not fly.seen then give = -1 end
        elseif kind > 0 and (by or h.phase ~= "kick" and (kind > 2 or devil(h.d))) then give = 0
        elseif not by and h.phase == "kick" and #changed > 0 and (kind == HEAVY.DamageTypeBlown or num(info:call("get_AttackUserData"):get_field("AttackID")) == kickId) then
            if kind ~= HEAVY.DamageTypeBlown then say("%s would answer the kick with %d", kindOf(h.e), kind) end
            thrown = info:get_address(); give = HEAVY.DamageTypeBlown; away(h, info)
        end
        return give or false
    end)
    if give then return sdk.to_ptr(give & 0xFFFFFFFF) end return r
end)

sdk.hook(sdk.find_type_definition("app.HitController"):get_method("setDamageType"), function(args) local store = thread.get_hook_storage(); local on = held() or fly; store.info, store.hc = on and args[3] or nil, on and args[2] or nil end, function(r)
    local store = thread.get_hook_storage(); local a = store.info
    local f = fly or riding.now()
    if a and f and next(f.met) then guarded("answer", function()                          -- what the body did to the one it met
        local hc = sdk.to_int64(store.hc); for _, m in pairs(f.met) do if m.hc == hc and not m.act then
            local info = sdk.to_managed_object(a); local u = info:call("get_AttackUserData"); if u and (u:get_address() == blow[false]:get_address() or u:get_address() == blow[true]:get_address()) then m.act = num(info:get_field("DamageActType")); if m.act > 0x7FFFFFFF then m.act = -1 end end
        end end
    end) end
    if a and thrown then guarded("throw", function()
        if sdk.to_int64(a) ~= thrown then return end
        thrown = nil; local info = sdk.to_managed_object(a); local was = num(info:get_field("DamageActType")); if was == 11 then return end
        say("its table made %d of the throw", was); info:set_field("DamageActType", 11); info:call("offFlag", 3)
    end) end
    return r
end)

-- The flight of a heavy one is shorter, of the lightest longer: updateMotionTransScaling writes TransScaleXZ into the character every frame, setMotionTransScaling has set it at the start of the flight
sdk.hook(sdk.find_type_definition("app.fsm2.character.TransScalingDamage"):get_method("updateMotionTransScaling"), function(args)
    if fly and fly.air and not fly.scaled then guarded("flight's length", function()
        local x = sdk.to_managed_object(args[2]); local c = x:call("get_cachedCharacter"); if not c or c:get_address() ~= fly.e:get_address() then return end
        fly.scaled = true; x:call("set_transScaleXZ", x:call("get_transScaleXZ") * fly.air)
    end) end
end, function(r) return r end)

-- Until the kick has thrown it, nothing but the kick may kill it (HitController.checkNoDieAttack, asked for every hit on the one that is hit); on its way the swords may not. Killed under the boot it bursts there and doesn't fly (K), and his last bullets still come in while the kick has begun. Killed by the kick it flies first, that is the game's own way
sdk.hook(sdk.find_type_definition("app.HitController"):get_method("checkNoDieAttack"), function(args)
    local store = thread.get_hook_storage(); store.spare = nil
    local h = held(); if h or fly then guarded("spare", function()
        local hc, info = sdk.to_int64(args[2]), sdk.to_managed_object(args[3])
        if under(hc) or flying(hc) and not fly.seen then store.spare = h == nil or h.phase ~= "kick" or num(info:call("get_AttackUserData"):get_field("AttackID")) ~= kickId
        elseif flying(hc) then store.spare = sword(info) end
    end) end
end, function(r) if thread.get_hook_storage().spare then return sdk.to_ptr(1) end return r end)

-- Balrog's greave comes onto the kicking foot, and with it the fire while he burns: Capcom's moves say so in a track of the motion (BalrogTrack.ConstParts, 4 the right foot), which is read here once a frame
local RIGHT_FOOT = 4
sdk.hook(sdk.find_type_definition("app.WeaponBalrog"):get_method("updateConstParts"), function(args)
    local store = thread.get_hook_storage(); store.track = nil
    guarded("greave", function()
        local g = sdk.to_managed_object(args[2]); if gloves == nil or gloves:get_address() ~= g:get_address() then g:add_ref(); gloves = g end
        if s and s.phase == "kick" and balrog(s.d) then local track = g:call("get_uniqueTrack"); if track then local old = track:get_field("ConstParts"); track:set_field("ConstParts", old | RIGHT_FOOT); store.track, store.old = track, old end end
    end)
end, function(r) local store = thread.get_hook_storage(); if store.track then store.track:set_field("ConstParts", store.old) end return r end)

-- The Hellbat doesn't arm itself under the boot, and at its last health it isn't taken off it (3010 DamageCollapse: every shot would do that, Capcom makes it out of "no reaction" there; 3103 is the flinch lying on its front). On its way from the kick nothing happens instead (-1): a summoned sword took it down at Dante's feet, and it went off there
sdk.hook(sdk.find_type_definition("app.fsm2.enemy.em0801.Em0801Explode"):get_method("update"), function(args)
    if s and not s.sent and sdk.to_managed_object(args[2]):read_qword(0x40) == s.at then return sdk.PreHookResult.SKIP_ORIGINAL end
end, function(r) return r end)
sdk.hook(sdk.find_type_definition("app.Em0801"):get_method("getDamageAction"), function(args) local at = sdk.to_int64(args[2]); thread.get_hook_storage().mine = s ~= nil and not s.sent and at == s.at and 3103 or fly ~= nil and not fly.down and at == fly.at and -1 or nil end, function(r)
    local mine = thread.get_hook_storage().mine; if mine and sdk.to_int64(r) & 0xFFFFFFFF == 3010 then return sdk.to_ptr(mine & 0xFFFFFFFF) end
    return r
end)

-- It stays down as long as he stands on it: the time it lies there (app.fsm2.enemy.DownLoop) doesn't run out
sdk.hook(sdk.find_type_definition("app.fsm2.enemy.DownLoop"):get_method("update"), function(args)
    local h = held(); if h or tests.stays() then guarded("hold", function() local x = sdk.to_managed_object(args[2]); local at = x:read_qword(0x40); if h and h.phase ~= "kick" and at == h.at or tests.stays(at) then x:set_field("Timer", 60.0) end end) end
end, function(r) return r end)

-- Customize, Gunslinger level 4: the game puts the text together weapon by weapon; under Ebony & Ivory's Honeycomb Fire (ReportSkillD_text_8200) comes a line like it with our name
sdk.hook(sdk.find_type_definition("app.ui2027GUI"):get_method("updateMemo"), function(args) thread.get_hook_storage().ui = args[2] end, function(r)
    guarded("level 4", function()
        local function words(id) local g = ValueType.new(sdk.find_type_definition("System.Guid")); g:call(".ctor(System.String)", id); return sdk.find_type_definition("via.gui.message"):get_method("get(System.Guid)"):call(nil, g) or "" end
        local text = words("4feea54a-69d6-4b05-9262-9f34dc6d344a")
        local ui = sdk.to_managed_object(thread.get_hook_storage().ui); if text == "" then error("no text") end
        local line = text:match("[^\r\n]+$"); local mine = line:gsub("<skill[^>]*>", "TWOSOME STOMP"); if mine == line then local i, j = line:find(words("a9cd7862-35da-42b3-be39-50fc5cd6489d"), 1, true); if i then mine = line:sub(1, i - 1) .. "TWOSOME STOMP" .. line:sub(j + 1) end end; if mine == line then error("another line than expected: " .. line) end
        local four, seen, done = words("4b066dbb-d41f-45a1-9178-8f0f1d6e305f"), nil, false
        local function walk(c) while c do local t = c:get_type_definition()
            if t:is_a("via.gui.Text") then local m = c:call("get_Message") or ""; if m:find(four, 1, true) then seen = m end; local i, j = m:find(text, 1, true); if i then done = true end; if i and not m:find(mine, 1, true) then c:call("set_Message", sdk.create_managed_string(m:sub(1, j) .. (text:find("\r\n", 1, true) and "\r\n" or "\n") .. mine .. m:sub(j + 1))) end end
            if t:is_a("via.gui.TransformObject") then walk(c:call("get_Child")) end; c = c:call("get_Next") end end
        for _, k in ipairs({ "memoPanel", "descPanel" }) do local panel = ui:get_field(k); if panel then walk(panel:call("get_Child")) end end
        if seen and not done then error("Honeycomb Fire isn't in it: " .. seen) end
    end) return r
end)

;(function(...)
--@@SKILL_LIST@@
end)({ guarded = guarded, on = function(k) return tune[k] end })

re.on_script_reset(function() if s then finish("script reset") end; free.finish("script reset"); putBack(); land(); slide, splat = nil, nil end)

return {
    -- a press now is the stomp's: the scheme leaves out the Gun button, which would make it Twosome Time
    wants = function() if free.on() then return true end; if s then return s.phase ~= "kick" end return guarded("wants", function() local d = getDante(); return d ~= nil and ((foe(d)) ~= nil or settling) end) == true end,
    menu = function()
        if not imgui.tree_node("DMC3 moves") then return end
        local ch, c = false, false
        c, tune.stomp = imgui.checkbox("Wild Stomp: Gunslinger action with Ebony & Ivory next to a demon that lies (locked on: only that one)", tune.stomp); ch = ch or c
        c, tune.straight = imgui.checkbox("  Straight Shot: the kick goes exactly where he looks, without turning to a demon within 45 degrees", tune.straight); ch = ch or c
        c, tune.ride = imgui.checkbox("Free Ride: land with Jump held on a downed Hell Caina, Antenora or Judecca, Empusa, Red Empusa, Scudo or Proto Angelo, or Baphomet (Shoot: the spin; Jump again: off)", tune.ride); ch = ch or c
        c, tune.time = imgui.checkbox("Twosome Time: both guns lean towards the demons they hit, all round", tune.time); ch = ch or c
        imgui.text("Cheats:")
        c, tune.longStomp = imgui.checkbox("  Infinite Wild Stomp: no time limit as long as you keep tapping; stop, and he kicks", tune.longStomp); ch = ch or c
        c, tune.longRide = imgui.checkbox("  Infinite Free Ride: no time limit, spin as often as you like; Jump, a wall or a long drop ends it", tune.longRide); ch = ch or c
        tests.menu()
        if ch then json.dump_file(FILE, tune) end
        imgui.tree_pop()
    end }
