-- Stand-in for the game, for the tests. The game's side does what the exe does (docs/NATIVE_NOTES.md): the save's lists, the pad that follows them, keys as pad buttons, weapons.
LOG, HOOK, FRAME, ENTRY, BLOCK, SDT, RAW, HELD, FILES, UPDATES, CLOCK, WHEEL = {}, {}, nil, {}, {}, false, 0, {}, FILES or {}, 0, 0, 0
local BF = "k__BackingField"
STATIC = { ["app.PadInput"] = { AttackS=1, AttackL=2, Jump=4, LockOn=0x10, ChangeLockOn=0x20, ChgStyleTS=0x100, ChgStyleRG=0x200, ChgStyleGS=0x400, ChgStyleSM=0x800, Style=0x1000, ChangeWeaponS=0x2000,
  ChangeWeaponL=0x4000, DevilTrigger=0x10000 }, ["app.PlayerDante"] = { SlotChangeMinimum=2 }, ["app.ui1018GUI.Watcher"] = {}, ["app.ui3105GUI"] = {}, ["app.ui8001GUI"] = {} }
local function td(n) return { get_full_name=function() return n end, get_method=function(_,m)
    if n == "via.murmur_hash" then assert(m=="calc32(System.String)"); return { call=function(_,none,s) assert(none==nil); return #s*256 + s:byte(-1) end } end
    if m == "getKeyboardIconTag" then return { call=function(_,none,k,bind) assert(none==nil and bind==true); return k < 7 and "MOUSE_"..k or "KEY_"..k end } end return n..":"..m end,
  get_methods=function() return { { get_name=function() return "checkButton" end, key=n..":checkButton" } } end,
  get_field=function(_,f) local v = STATIC[n] and STATIC[n][f]; if v == nil then return nil end return { get_data=function() return v end } end } end
function obj(kind, f, m) local o; o = { f=f, kind=kind, get_type_definition=function() return td(kind) end, get_address=function() return o end, get_size=function() return m.size end,
  get_element=function(_,i) return f[i] end, get_field=function(_,k) local x=f[k]; assert(x~=nil, kind.." has no field "..tostring(k)); return x end,
  set_field=function(_,k,v) assert(f[k]~=nil, kind.." has no field "..k); assert(v~=nil, "nil into "..k); f[k]=v end,
  call=function(_,k,...) k=k:gsub("%(.*",""); local x=m[k]; assert(x~=nil, kind.." has no method "..k); if type(x)=="function" then return x(...) end return x end }; return o end
function list(t) local o = obj("List", {}, { get_Count=function() return #t end, get_Item=function(i) return t[i+1] end, Add=function(x) t[#t+1]=x end, Clear=function() for i=#t,1,-1 do t[i]=nil end end }); o.t=t; return o end
SLIDE = { [0]="SLIDE_IN", "SLIDE_OUT", "SLIDE_IN", "SLIDE_OUT" }
STATIC["app.ui1018GUI.Watcher"].SlideState = obj("Array", SLIDE, { size=4, SetValue=function(v,i) SLIDE[i]=v end })
OVERVIEW = { [0]=0x10, 0x20, 0x40, 0x80, 0x100, 0x400, 0x200, 0x800, 1, 2, 4, 8, 0x1000, 0x2000 }
for _, n in ipairs({ "app.ui3105GUI", "app.ui8001GUI" }) do STATIC[n].ActionButtonList = obj("Array", OVERVIEW, { size=14 }) end
KEYASSIGN = { [0]=0x10, 0x40, 0x20, 0x4000, 0x400, 0x1000, 0, 0, 1, 2, 4, 8, 0x80, 0x800, 0x200, 0x2000, 0x100 }
PAD = obj("app.PadInput", { ["<keyAssignArray>"..BF]=obj("Array", KEYASSIGN, { size=17 }), ["<padButton>"..BF]=0, ["<padButtonDown>"..BF]=0, ["<padButtonUp>"..BF]=0, ["<buttonTriggerFlags>"..BF]=0,
  ["<buttonOnFlags>"..BF]=0, ["<isEnable>"..BF]=true }, {})
DANTE = obj("app.PlayerDante", { ["<padInput>"..BF]=PAD, ["<currentStyle>"..BF]=1 }, { get_padInput=function() return PAD end })
function loadout(s, l) local f=DANTE.f; GAME = { S=s, L=l }; f["<slotWeaponS>"..BF], f["<slotWeaponL>"..BF] = list(s), list(l)
  f["<currentWeaponS>"..BF], f["<currentWeaponL>"..BF], f["<currentSlotWSID>"..BF], f["<currentSlotWLID>"..BF], f["<slotChangeWS>"..BF], f["<slotChangeWL>"..BF] = s[1], l[1], 0, 0, 0, 0 end
function hooked(name, args, f) S = {}; local st, h = S, HOOK[name]; for _, x in ipairs(h or {}) do S = st; x[1](args) end; local r = f and f(args); for _, x in ipairs(h or {}) do S = st; x[2](r or 0) end; return args end
-- the save's lists: the game's defaults for Dante in its order (KeyAssign.init, KeyboardAssign.init): ID, GameAction, button / key
local PADS = { {0,0,0x10},{1,1,0x40},{2,2,0x20},{9,12,0x80},{3,16,0x100},{7,5,0x1000},{4,4,0x400},{17,13,0x800},{16,14,0x200},{18,8,1},{19,9,2},{20,10,4},{21,11,8},{8,15,0x2000} }
local KEYS = { {0,0,1},{1,1,2},{2,2,32},{9,12,4},{3,16,70},{7,5,162},{4,4,160},{17,13,69},{16,14,81},{18,8,90},{19,9,67},{20,10,86},{21,11,88},{8,15,164},{6,3,82},{29,18,87},{30,19,83},{31,20,65},{32,21,68},{33,22,38},{34,23,40},{35,24,37},{36,25,39} }
function assign(kind, id) local pad = kind == "app.config.KeyAssign"; local t = {}; local o
  local function fill() for i=#t,1,-1 do t[i]=nil end; for i, x in ipairs(pad and PADS or KEYS) do t[i] = obj("Link", { ID=x[1], GameAction=x[2], Default=x[3], [pad and "Button" or "Key"]=x[3] }, {}) end end
  o = obj(kind, { TargetID=id, LinkList=list(t) }, { init=function() hooked(kind..":init", { 0, o }, fill) end }); fill(); o.t = t; return o end
function follow() UPDATES = UPDATES+1; for i=0,16 do KEYASSIGN[i]=0 end; KEYASSIGN[3]=0x4000; for _, l in ipairs(P.t) do KEYASSIGN[l.f.GameAction]=l.f.Button end end      -- GameManager.updatePlayerPadInput
P, K, OTHERP, OTHERK = assign("app.config.KeyAssign", 1), assign("app.config.KeyboardAssign", 1), assign("app.config.KeyAssign", 0), assign("app.config.KeyboardAssign", 0)
local SAVE = obj("app.SaveDataManager", {}, { getKeyAssignArray=function(i) assert(i==1) return P end, getKeyBoardAssignArray=function(i) assert(i==1) return K end })
local GM = obj("app.GameManager", {}, { updatePlayerPadInput=function() follow() end })
sdk = { find_type_definition=td, to_managed_object=function(x) return x end, to_int64=function(x) return x end, to_ptr=function(x) return x end, typeof=function() end,
  to_valuetype=function(g) return obj("Guid", { mData1=g[1], mData2=g[2], mData3=g[3] }, {}) end,
  hook=function(m,a,b) m = type(m)=="table" and m.key or m; HOOK[m] = HOOK[m] or {}; table.insert(HOOK[m], {a,b}) end, get_native_singleton=function(n) return n end,
  get_managed_singleton=function(n) if n=="app.PlayerManager" then return obj(n, {}, { get_manualPlayer=function() return DANTE end }) end; if n=="app.SaveDataManager" then return SAVE end; if n=="app.GameManager" then return GM end end,
  call_native_func=function(s,t,m) if s == "via.SceneManager" then return nil end return { call=function(_,k) assert(k=="get_WheelDelta", k) return WHEEL end } end }
ValueType = { new=function(t) return { type=t.get_full_name(), set_field=function(o,k,v) assert(k=="w" or k=="h"); o[k]=v end } end }
thread = { get_hook_storage=function() return S end }
re = { on_frame=function(f) FRAME=f end, on_draw_ui=function(f) MENU=f end, on_pre_application_entry=function() end, on_application_entry=function(n,f) ENTRY[n]=f end }
log = { info=function(x) LOG[#LOG+1]=x end }; Vector3f, Vector4f = { new=function() end }, { new=function() end }
local function copy(x) if type(x)~="table" then return x end local r={}; for k,v in pairs(x) do assert(type(k)=="string" or #x>0, "a json table with number keys"); r[k]=copy(v) end return r end
json = { load_file=function(n) return copy(FILES[n]) end, dump_file=function(n,t) FILES[n]=copy(t) end }
imgui = { tree_node=function() return true end, tree_pop=function() end, text=function() end, button=function(l) return CLICK==l end, checkbox=function(l,v) if CLICK==l then return true, not v end return false, v end,
  combo=function(l,i) if CLICK==l then return true, PICK end return false, i end, slider_int=function(_,v) return false, v end, slider_float=function(_,v) return false, v end, color_edit3=function() return false end }
os.clock = function() return CLOCK end
local function change(which, wp) hooked("app.PlayerDante:changeWeapon"..which, { 0, DANTE, wp, -1 }, function(a)
  local f=DANTE.f; if a[3] == f["<currentWeapon"..which..">"..BF] then return end
  f["<currentWeapon"..which..">"..BF] = a[3]; for i, w in ipairs(GAME[which]) do if w == a[3] then f["<currentSlotW"..which.."ID>"..BF] = i-1 end end end) end
STYLED = {}                                              -- style actions: the style Dante had when the game saw Style go down
function frame()                                         -- one frame of the game: pad and keys, style, weapon change, HUD
  CLOCK = CLOCK + 1/60; ENTRY.UpdateBehavior(); FRAME(); local p, f = PAD.f, DANTE.f; local now = RAW
  for _, l in ipairs(K.t) do local ga = l.f.GameAction; if HELD[l.f.Key] and ga < 18 and KEYASSIGN[ga] then now = now | KEYASSIGN[ga] end end
  p["<padButtonDown>"..BF], p["<padButtonUp>"..BF], p["<padButton>"..BF] = now & ~(OLDNOW or 0), (OLDNOW or 0) & ~now, now; OLDNOW = now
  p["<buttonTriggerFlags>"..BF], p["<buttonOnFlags>"..BF] = 0, 0
  for i = 0, 16 do hooked("app.PadInput:checkButton", { 0, PAD, KEYASSIGN[i], 1<<i }, function(a) if p["<padButton>"..BF] & a[3] ~= 0 then p["<buttonOnFlags>"..BF] = p["<buttonOnFlags>"..BF] | a[4] end
    if p["<padButtonDown>"..BF] & a[3] ~= 0 then p["<buttonTriggerFlags>"..BF] = p["<buttonTriggerFlags>"..BF] | a[4] end end) end
  local trig = p["<buttonTriggerFlags>"..BF]; SEEN = (SEEN or 0) | trig
  if trig & 0x1000 ~= 0 then STYLED[#STYLED+1] = f["<currentStyle>"..BF] end
  for flag, st in pairs({ [0x100]=0, [0x800]=1, [0x400]=2, [0x200]=3 }) do if trig & flag ~= 0 then f["<currentStyle>"..BF] = st end end
  hooked("app.PlayerDante:updateWeaponChange", { 0, DANTE }, function()
    for which, flag in pairs({ S=0x2000, L=0x4000 }) do local n, id, sc = #GAME[which], "<currentSlotW"..which.."ID>"..BF, "<slotChangeW"..which..">"..BF
      f[sc] = 0
      if not SDT and p["<isEnable>"..BF] and trig & flag ~= 0 and n >= 2 then f[sc] = 2; f[id] = (f[id]+1) % n end
      assert(f[id] >= 0 and f[id] < n, "slot index out of range"); local nxt = GAME[which][f[id]+1]
      if not SDT and not BLOCK[which] and nxt ~= f["<currentWeapon"..which..">"..BF] then change(which, nxt) end end end)
  for which, t in pairs({ S=1, L=0 }) do local c = f["<slotChangeW"..which..">"..BF]
    hooked("app.ui1018GUI.Watcher:update", { 0, obj("Watcher", { slotType=t }, {}), c, 0 }, function() if c == 2 then HUD = SLIDE[2] end end) end
end
function run(n) for _ = 1, n do frame() end end
function tap(b) RAW = RAW | b; run(3); RAW = RAW & ~b; run(3) end
function key(k) HELD[k] = true; run(3); HELD[k] = nil; run(3) end
loadout({0,2,3,4}, {0,1,2,5}); follow(); UPDATES = 0
function rows(a, field) local r={}; for i, l in ipairs(a.t) do r[i]=l.f.GameAction..":"..l.f[field] end return table.concat(r," ") end
function sums(a) local r={}; for i, l in ipairs(a.t) do r[l.f.GameAction]=l.f.ID.."/"..l.f.Default end; local s={}; for g=0,25 do s[#s+1]=r[g] or "-" end return table.concat(s," ") end
-- For the moves (src/moves.lua, private build): Dante's place, motion layer and state machine, one demon with its own
MOVES = { b=0, i=0, f=0, node="BaseMove.Wait", slots={}, count=1, shells={}, ignore={}, foe=nil, ground=true, lock=true, len={ [2]={ [700]=221 }, [390]={ 34, 29, 60, [10]=33, [11]=33, [12]=33, [13]=33, [14]=33, [15]=33, [16]=33, [17]=33, [20]=45, [21]=156, [22]=45, [23]=156, [24]=66, [25]=74 }, [0]={ [1200]=66 } }, all={}, set={ HitBackDir=7, DamageValue=80, GuardDmgValue=1, DmgReactionValue=100,
  DamageTypeLean=1, DamageTypeBlown=-1, HitEffType=7, HitSeType=4, HitStopTime=3, StylishPoint=120, DevilTriggerAdd=64, BlownTransType=0, AddDamageHitStopTime=0, AttackID=1052, AttrElement=-1 }, struck={}, spawned={}, rank=0, loaded=true }
do
  local M = MOVES; local function P(x,y,z) return { x=x, y=y, z=z } end; Vector3f.new = P; Quaternion = { new=function(w,x,y,z) return { w=w, x=x, y=y, z=z } end }; managed = 0
  sdk.PreHookResult = { SKIP_ORIGINAL="skip" }; sdk.create_managed_string = function(x) return x end; re.on_script_reset = function(f) RESET=f end; imgui.slider_float = function(_,v) return false, v end; imgui.same_line = function() end
  re.on_pre_application_entry = function(n,f) local k = n=="UpdateMotion" and "update" or n=="LateUpdateBehavior" and "late"; if k then local was = M[k]; M[k] = was and function() was(); f() end or f end end
  local function ref(o) o.add_ref=function() return o end; return o end
  sdk.create_resource = function(k,p) assert(p=="Animation/Player/pl0100/pl0100_PC_Moves.motbank", p); return ref({ create_holder=function() return ref({}) end }) end
  local single = sdk.get_managed_singleton; sdk.get_managed_singleton = function(n) if n=="app.EnemyManager" then return obj(n, { PrefabManager=obj("PrefabManager", {}, { requestLoad=function(id, p) assert(p==false); M.asked=(M.asked or 0)+1 end,
      getPrefab=function(id) M.wanted=id; return M.loaded and obj("Prefab", {}, { get_Ready=true, instantiate=function(p) M.spawned[#M.spawned+1]=p; return {} end }) or nil end }) }, { getAliveEnemyList=obj("List", {}, { get_Count=function() return #M.all end, get_Item=function(i) return M.all[i+1].e end }) }) end
    if n=="app.LockOnTargetManager" then return obj(n, {}, { get_lockOnTargetList=list({}) }) end; if n=="app.HitManager" then return obj(n, { DamageList=obj("List", {}, { Add=function(x) M.struck[#M.struck+1]=x; if M.answer then M.answer(x) end end }) }, {}) end; if n=="app.StylishManager" then return obj(n, {}, { get_stylishRank=function() return M.rank end }) end return single(n) end
  do local get = sdk.get_managed_singleton; M.solid = function(x, z) return 0.0 end; M.walls = function(x, z) return false end      -- the floor's height (nil: none) and where a wall is, for the ray
    STATIC["app.Collision.CollisionSystem.Filter"] = { TerrainCheckPlayer="terrain" }; sdk.get_managed_singleton = function(n) if n ~= "app.Collision.CollisionSystem" then return get(n) end
      return obj(n, {}, { castRay=function(a, z, how) assert(how=="terrain"); for k=0,20 do local t=k/20; local x, y, w = a.x+(z.x-a.x)*t, a.y+(z.y-a.y)*t, a.z+(z.z-a.z)*t; local g=M.solid(x, w); if M.walls(x, w) or g and y <= g then return true end end return false end }) end end
  local PARTS = {}; for _, n in ipairs({ "AttackHitController", "AttackOwnerHitController", "AttackGameObject", "AttackOwnerObject", "AttackCollidable", "AttackJointA", "AttackJointB", "AttackUserData", "DamageHitController", "DamageOwnerHitController", "DamageGameObject", "DamageUserData", "DamageCollidable", "DamageJointA", "DamageJointB", "Position", "Normal", "Direction" }) do PARTS[n] = true end
  sdk.typeof = function(n) return n end; M.sounds = {}
  M.component = function(n) if n=="app.WeaponDevilSwordSheath" or n=="app.LockOnTarget" then return nil end; assert(n=="via.wwise.WwiseContainer" or n=="app.WwiseFacialController" or n=="app.WwiseContainerApp", n); return M.container[n] end; M.container = {}
  for _, n in ipairs({ "via.wwise.WwiseContainer", "app.WwiseFacialController" }) do local c; c = obj(n, {}, { stopTriggered=function(id, t) assert(t==0.15); M.hushed=named(id) end, trigger=function(id) M.sounds[#M.sounds+1] = { id=id, f=M.f, voice=n=="app.WwiseFacialController" }; if id==0x5C8DB572 and M.says then assert(M.hush~=M.t, "asked for in the frame of the stop"); M.says() end end }); M.container[n]=c end
  M.container["app.WwiseContainerApp"] = obj("app.WwiseContainerApp", {}, { stopTriggered=function(id, t) assert(id==0x5C8DB572 and t==0.0); M.hush=M.t; M.stopped=(M.stopped or 0)+1 end })
  function named(id) for _, n in ipairs({ "SND_MOT_HELL_DOWN_BIG", "SND_MOT_PL_CMN_STINGER_JUMP", "SND_AUTO_PL_CMN_ENEMYSTEP", "SND_COL_PL_MT_SLIDE_L", "SND_MOT_EM0000_FX_BIGSCRAPE", "SND_AUTO_PL0100_V_ATK_M", "SND_AUTO_PL0100_V_ATK_JOY" }) do if #n*256+n:byte(-1)==id then return (n:gsub("SND_%u+_", "")) end end return tostring(id) end
  function mark(label, id) HOOK["app.WwiseFacialController:callbackMarkerInfo"][1][1]({ 0, 0, obj("Marker", {}, { get_TriggerId=id or 0x5C8DB572, get_MarkerHash=#label*256 + label:byte(-1) }) }) end      -- the stand-in's hash of a label is its length and last letter
  local function hitof(k) local h; h = ref(obj(k, {}, { [".ctor"]=function() end, copy=function(o) for a, x in pairs(o.f) do h.f[a]=x end end })); local call = h.call
    h.call = function(o,k2,...) local n = k2:match("^set_(%a+)$"); if n then assert(PARTS[n], n); assert((...)~=nil, n); h.f[n]=(...) return end return call(o,k2,...) end; return h end
  sdk.create_instance = function(k) if k=="app.HitInfo" then return hitof(k) end; if k=="app.AttackUserData" then local f={}; for a in pairs(M.set) do f[a]=0 end; return ref(obj(k, f, { [".ctor"]=function() end })) end; if k=="app.ShellTrack" then return ref(obj(k, { CallSE=true, ShellID=0, StartJointName="", Direction=P(0,0,0) }, { updateInitialize=function() end })) end; return ref(obj(k, {}, { set_MotionBank=function() end })) end
  local layer = obj("Layer", {}, { get_MotionBankID=function() return M.b end, get_MotionID=function() return M.i end, get_Frame=function() return M.f end,
    changeMotion=function(b,i,f,blend) assert(M.len[b] and M.len[b][i], "no motion "..b.."/"..i); M.b, M.i, M.f = b, i, f; M.played = (M.played or "").." "..b.."/"..i end })
  local motion = obj("Motion", {}, { getLayer=layer, hasMotion=function(b,i) return M.slots[1]~=nil end, getDynamicMotionBankCount=function() return M.count end, setDynamicMotionBankCount=function(n) M.count=n end,
    getDynamicMotionBank=function(i) return M.slots[i] end, setDynamicMotionBank=function(i,x) assert(i<M.count); M.slots[i]=x end })
  local function body(who, at) local tr = obj("Transform", {}, { get_AxisZ=function() return P(math.sin(at.yaw),0,math.cos(at.yaw)) end, getJointByName=function(n) local j=at.joints and at.joints[n]; local rest=at.rest or { 0, 0, 0 }; if n=="root" then j = rest elseif n=="Hip" and at==M.d then j = { 0, 1, 0 } end      -- rest: what the game leaves of a motion's way in the root joint
      return j and obj("Joint", {}, { get_LocalPosition=function() if n=="root" then return P(rest[1],rest[2],rest[3]) end; assert(n=="Hip"); return P(j[1]-rest[1],j[2]-rest[2],j[3]-rest[3]) end, get_LocalRotation=function() assert(n=="root"); return { w=1, x=0, y=0, z=0 } end, get_Position=function() local at = at.late or at; if at~=M.d and at.yaw~=0 then local c, n = math.cos(at.yaw), math.sin(at.yaw); return P(at.x+j[1]*c+j[3]*n,at.y+j[2],at.z-j[1]*n+j[3]*c) end return P(at.x+j[1],at.y+j[2],at.z+j[3]) end, get_Rotation=function() if at==M.foe then assert(n=="Chest"); return at.chest end; assert(at==M.d); if M.arms then return M.arms[n:sub(1,1)] end; assert(n:sub(1,2)=="R_"); return M.arm end, set_Rotation=function(q) assert(n:sub(2)=="_UpperArm"); if M.arms then M.arms[n:sub(1,1)]=q return end; assert(n=="R_UpperArm"); M.arm=q; M.turned=(M.turned or 0)+1 end }) end })
    local go = obj("GameObject", {}, { get_Transform=tr, getComponent=function(n) if n=="app.LockOnTarget" and at.e and not at.nowork then at.work = at.work or obj("Work", {}, { get_isWallPL=function() return at.wall == true end, get_cachedCharacter=function() return at.e end }); return obj(n, {}, { get_work=at.work }) end; return M.component(n) end }); go.who=who; M.ignore[who]={}
    local hc = obj("HitController", {}, { requestCollider=function(id, whom) assert(who=="dante" and id==470 and whom==nil); M.leaps=(M.leaps or 0)+1; if M.onleap then M.onleap() end end, isIgnoreHitObject=function(g,k) return (M.ignore[who][g.who] or 0) & k ~= 0 end, addIgnoreHitObject=function(g,k) M.ignore[who][g.who]=k end, removeIgnoreHitObject=function(g) M.ignore[who][g.who]=nil end })
    return go, hc end
  M.d = { x=0, y=0, z=0, yaw=0, joints={ R_Foot={0,.3,.4}, L_WeaponHand={.2,.8,.5}, R_WeaponHand={0,1.4,0}, R_UpperArm={0,1.4,0}, L_UpperArm={.2,1.4,0} } }; M.arm={ w=1, x=0, y=0, z=0 }; M.rights={}
  -- whom his summoned swords have just stabbed: the game takes one off the list when its time is up
  M.logs = {}; DANTE.f["<cachedMirageCtrl>"..BF] = obj("DevilSwordSheathController", {}, { get_interceptionAttackLogs=list(M.logs) })
  do local make = sdk.create_instance; sdk.create_instance = function(k) if k ~= "app.DevilSwordSheathController.InterceptionAttackLog" then return make(k) end; local o; o = ref(obj(k, {}, { [".ctor"]=function(go, t) o.go, o.t = go, t end, get_target=function() return o.go end, set_timer=function(t) o.t = t end })); return o end end
  -- a shot asks for its demon (getLockOnRangeInTarget): the game's answer is M.nearest, without the hook
  local function whom() local h, st = HOOK["app.WeaponEbonyIvory:getLockOnRangeInTarget"][1], {}; S = st; local v = M.d.yaw; local skip = h[1]({ 0, 0, 0, 0, M.world }) == "skip"; S = st; return h[2](skip and 0 or M.nearest or 0) end
  do local was = sdk.to_valuetype; sdk.to_valuetype = function(x, t) if t == "via.vec3" then return x end return was(x, t) end end
  function stick(deg) M.lever = deg; DANTE.f["<inputAngle>"..BF] = math.rad(deg or 0) end; local go, hc = body("dante", M.d); do local call = hc.call; hc.call = function(o,k,...) if k=="makeDamageInfo" then return (...) end return call(o,k,...) end end; local fsm = obj("Fsm", {}, { getCurrentNodeName=function() return M.node end })
  local UD = ref(obj("AttackUserData", M.set, {})); UD.get_type_definition = function() return { get_full_name=function() return "app.AttackUserData" end, get_parent_type=function() return { get_full_name=function() return "via.physics.RequestSetColliderUserData" end } end,
    get_fields=function() local r={ { is_static=function() return true end, get_name=function() error("a static one") end } }; for a in pairs(M.set) do r[#r+1]={ is_static=function() return false end, get_name=function() return a end } end return r end } end; M.UD = UD; local get = DANTE.call; DANTE.add_ref = function() return DANTE end
  local m = { get_cachedMotion=motion, get_isLockOn=function() return M.lock end, isGround=function() return M.ground end, get_position=function() return P(M.d.x,M.d.y,M.d.z) end, set_position=function(p) M.d.x,M.d.y,M.d.z=p.x,p.y,p.z end,
    set_rotation=function(q) M.d.yaw=2*math.atan(q.y,q.w) end, get_GameObject=go, get_cachedHitController=hc, get_cachedRequestSetCollider=obj("Rsc", {}, { getRequestSetUserData=function(i) assert(i==470); return UD end, getCollidable=function(i,c) assert(i==470 and c==0); return "his leg" end }),
    setActionFullName=function(n) assert(n=="StyleGunSlinger.Pose" or n=="BaseMove.Jump.JumpBack.Normal", n); M.node = n; if n=="StyleGunSlinger.Pose" then M.soon = 1 else M.b, M.i, M.f = 0, 1200, 0 end end,
    get_deltaSec=function() return M.dt or 1/60 end, set_speedY=function(v) M.d.fall = v end, clearJumpStatus=function(x) assert(x==true); M.fresh=true end, set_inertiaVector=function() end, set_inertiaVectorNew=function() end, set_inertiaVectorReserved=function() end, set_inertiaTmp=function() end, createShell=function(t) do local d, c, n = t.f.Direction, math.cos(M.d.yaw), math.sin(M.d.yaw); M.world = P(d.x*c+d.z*n, d.y, d.z*c-d.x*n) end
      if M.i==25 or M.i==21 then      -- the spin of the ride: whom each bullet goes at, whom it leaves alone; its HitController for the hit
        assert(t.f.StartJointName==(t.f.ShellID==58 and "L_WeaponHand" or "R_WeaponHand")); local x = { t=M.t, left=t.f.ShellID==58, way=math.deg(math.atan(M.world.x, M.world.z)), y=M.world.y, whom=whom() }; x.hc = obj("app.HitController", {}, { addIgnoreHitObject=function(g, k) assert(k==2); x.spares=g.who end }); x.se = t.f.CallSE
        local h = HOOK["app.ShellManager:createShell(via.Prefab, via.vec3, via.Quaternion, app.GameModel, System.Int32, System.Int32, app.ShellManager.DelayParameter)"][1]; h[1]({}); h[2](obj("Shell", {}, { get_GameObject=obj("GameObject", {}, { getComponent=x.hc }) })); M.spun = M.spun or {}; M.spun[#M.spun+1] = x; return end
      if t.f.ShellID==59 then assert(t.f.StartJointName=="R_WeaponHand"); local a=M.arm; local spares; do local h = HOOK["app.ShellManager:createShell(via.Prefab, via.vec3, via.Quaternion, app.GameModel, System.Int32, System.Int32, app.ShellManager.DelayParameter)"][1]; local hit = {}; local sh = obj("Shell", {}, { get_GameObject=obj("GameObject", {}, { getComponent=function(n) assert(n=="app.HitController"); return obj(n, {}, { addIgnoreHitObject=function(g, k) assert(k==2); hit[g.who]=true end, isIgnoreHitObject=function(g) return hit[g.who] end }) end }) }); h[1]({}); h[2](sh); spares = hit.demon == true end; M.rights[#M.rights+1]={ spares=spares, t=M.t, x=t.f.Direction.x, y=t.f.Direction.y, z=t.f.Direction.z, f=M.f, i=M.i, whom=whom(), bx=-(1-2*(a.y*a.y+a.z*a.z)), by=-2*(a.x*a.y+a.w*a.z), bz=-2*(a.x*a.z-a.w*a.y) }; return end
      assert(t.f.ShellID==58 and t.f.StartJointName=="L_WeaponHand"); M.left=whom(); M.shells[#M.shells+1]=M.f; M.lefts=M.lefts or {}; M.lefts[#M.lefts+1]=M.t; M.shot=t.f.Direction; if M.onshell then M.onshell() end end }
  DANTE.call = function(o,k,...) local n=k:gsub("%(.*",""); local x=m[n]; if x==nil then return get(o,k,...) end; if type(x)=="function" then return x(...) end return x end
  local f = DANTE.f; f["<cachedMotionFSM2>"..BF], f["<_currentDevilTrigger>"..BF] = fsm, 0
  f["<saveData>"..BF] = obj("DanteData", { GunSlinger=obj("StyleData", { Level=3 }, {}) }, {}); f["<uvPadVecter>"..BF] = obj("UserDataHolderI", {}, { set_data=function(v) M.pad=v end })
  f["<inputAngle>"..BF] = 0; do local ask = PAD.call; PAD.call = function(o,k,...) if k=="isNoLeverInputL" then assert((...)==5.0); return M.lever==nil end return ask(o,k,...) end end
  sdk.to_int64 = function(x) return type(x)=="number" and x or x:get_address() end
  function demon(x, z, kind, other) local at = { x=x, y=0, z=z, yaw=0, joints={ Hip={0,.13,0}, Stomach={0,.11,-.28}, Chest={.08,.12,-.58}, Head={.1,.1,-.9} } }; local e; local go2, hc2 = body(other and "other"..#M.all or "demon", at); hc2.get_address = function() return at end; at.hc = hc2; M.all[#M.all+1] = at; if not other then M.foe = at end; at.node, at.hp = "Damages.DownLoopFaceUp", 1000; if other then at.joints = { Hip={0,1.0,0}, Stomach={0,1.1,0}, Chest={0,1.3,0}, Head={0,1.7,0} } end
    e = ref(obj(kind or "app.Em0000", { IsPrepareExplode=false, IsExploded=false, IsSwelled=false, TimerExplode=0, VariableIsPrepareExplode=obj("UserDataHolderB", {}, { set_data=function(v) at.kept=v end, get_data=function() return at.kept or false end }), ["<cachedMotionFSM2>"..BF]=obj("Fsm", {}, { getCurrentNodeName=function() return at.node end }) }, { get_position=function() return P(at.x,at.y,at.z) end, set_position=function(p) at.x,at.y,at.z=p.x,p.y,p.z end, set_rotation=function(q) at.yaw=2*math.atan(q.y,q.w) end, get_cachedEnemyRagdoll=function() return at.rag end, set_speedY=function(v) assert(v==0.0) end, setActionFullName=function(n) at.told=n; at.soon=n end, get_GameObject=go2, get_cachedHitController=hc2, get_isBoss=function() return at.boss or false end, setAction=function(n) M.felled=n end, getRegion=function(n) assert(n==0); return obj("RegionStatus", { Hp=at.hp or 1000 }, {}) end, set_hp=function(v) M.weak=v end, startExplode=function() at.e.f.IsPrepareExplode=true; at.kept=true; at.armed=at.z end, get_isWeakBroken=function() return at.broken or false end, requestExplodeFromPlayer=function(b) assert(b==false); at.boom=at.z; at.e.f.IsExploded=true end, get_cachedCharacterController=obj("CC", {}, { get_Radius=function() return at.r or 0.4 end }), set_isDamageWallLandTypeFaceUp=function(x) at.front=x end, setActionFullName=function(n) if n:find("DamageDownFace", 1, true) then at.soon=n else at.node=n end end,
      get_cachedRequestSetCollider=obj("Rsc", {}, { getRequestSetUserData=function(i) return (i==3 or i==5 or i==6) and obj("app.DamageUserData", { DamageType=i==3 and 1 or 0 }, {}) or i==11 and obj("app.PressUserData", {}, {}) or nil end,
        getNumCollidables=function(i) assert(i==5); return 3 end, getCollidable=function(i,c) assert(i==5 and c==1); return "shape of "..tostring(at) end }), get_hp=function() return at.hp end, get_cachedMotion=obj("Motion", {}, { getLayer=function() return obj("Layer", {}, { get_MotionID=function() return at.motion or 601 end, get_Frame=function() return at.frame or 0 end, get_MotionBankID=function() return 3 end, changeMotion=function(b,i,f,blend) assert(b==3); at.motion, at.frame, at.blend = i, f, blend; at.joints.Chest, at.joints.Stomach = at.flat or at.joints.Chest, at.flat or at.joints.Stomach end }) end }), getLockOnPos=function() return P(at.x,at.y+(at.h or 1.3),at.z) end }))
    at.e = e; if other then return at end; f["<lockOnTarget>"..BF] = obj("LockOnObject", { ["<_target>"..BF]=obj("Work", { ["<cachedCharacter>"..BF]=e }, {}) }, {}); return at end
  -- the two status words he and a demon have for one frame each
  local function status() local o, v = obj("CharacterStatus", {}, {}), 0; o.read_qword=function(_,at) assert(at==0x10); return v end; o.write_qword=function(_,at,x) assert(at==0x10); v=x end; o.take=function() local x=v; v=0; return x end; return o end
  M.stat = status(); f["<playerStatusTmp>"..BF] = M.stat
  do local make = demon; demon = function(...) local at = make(...); at.stat = status(); at.e.f["<tempStatus>"..BF] = at.stat; local track = obj("RagdollControllerTrack", { BlendWeight=1.0 }, {}); at.rag = obj("EnemyRagdoll", { setStates=0, CurrentState=0, CurrentBlendWeight=1.0 }, { get_cachedEnemy=at.e, get_track=track, get_cachedRagdoll=obj("Ragdoll", {}, { get_NumRigidBodies=function() return #at.parts + 1 end, getJointName=function(i) return at.parts[i].name end, setStates=function(i, v) assert(i>0); at.parts[i].state=v end, setBlendWeights=function(i, v) at.parts[i].weight=v end }) });
    at.parts = {}; for _, n in ipairs({ "Hip", "L_Thigh", "L_Shin", "L_Foot", "Waist", "Chest", "Neck", "Head", "L_Shoulder", "L_UpperArm", "L_Forearm", "L_Hand", "R_Shoulder", "R_UpperArm", "R_Forearm", "R_WeaponHand", "R_Thigh", "R_Shin", "R_Foot" }) do at.parts[#at.parts+1] = { name=n, state=3, weight=1.0 } end
    function at.limp() local t = {}; for _, b in ipairs(at.parts) do assert(b.state==3 and b.weight==1.0 or b.state==2 and b.weight==0.0, b.name.." "..b.state.." "..b.weight); if b.state==3 then t[#t+1]=b.name end end return table.concat(t, " ") end
    at.e.call = (function(was) return function(o,k,...) if k=="get_cachedEffect" then return obj("Effects", {}, { requestEffectFromFsm=function(c, n, x) assert(x==-1); M.sparks=(M.sparks or "")..c.."-"..n.."@"..math.floor(M.f).." " end }) end return was(o,k,...) end end)(at.e.call); at.rag.track = track; at.rag.add_ref = function() return at.rag end; return at end end
  -- Free Ride: he comes down from a height with Jump held; one frame of the game: pad, his fall unless somebody holds him, motions; the ray's floor is under him
  function falls(y, n, held) M.ground = false; M.node = "BaseMove.Fall"; M.d.y = y; if held ~= false then RAW = RAW | 0x20 end; for _ = 1, n do if M.node == "BaseMove.Fall" then M.d.y = M.d.y - 0.09; if M.d.y <= 0 then M.d.y = 0; M.ground = true; M.node = "BaseMove.Wait" end end; both(1) end end
  -- its ragdoll: once a frame the game takes state and weight out of the track of its lying motion, a state forced from outside goes first
  local LAND = 0x5A
  function ragdoll(at) local g = at.rag; g.track.f.BlendWeight = 1.0; local h, st = HOOK["app.EnemyRagdoll:updateRagdollSequence"][1], {}; S = st; h[1]({ 0, g }); local was = g.f.CurrentState; g.f.CurrentState = g.f.setStates ~= 0 and g.f.setStates or LAND; g.f.CurrentBlendWeight = g.track.f.BlendWeight; g.f.setStates = 0; for i, b in ipairs(at.parts) do if g.f.CurrentState ~= was then b.state = 3 end; b.weight = g.f.CurrentBlendWeight end; S = st; h[2](0) end
  function rides(n) for _ = 1, n or 1 do ragdoll(M.foe); M.took = M.stat.take(); M.fly = M.foe.stat.take(); local was = { x=M.foe.x, y=M.foe.y, z=M.foe.z, yaw=M.foe.yaw }; both(1); if M.lags then M.foe.late = was end end end      -- lags: its joints are where they were a frame ago
  demon(50, 50); M.foe.node = "Locomotions.Walk"
  function spared(hc, by) local h = HOOK["app.HitController:checkNoDieAttack"][1]; S = {}; h[1]({ 0, hc, by and hitinfo(by) or M.info }); return h[2](0) == 1 end
  -- a hit on a demon that would do "kind" to it: what does it do? by: a summoned sword or anything else
  function hitinfo(by) local go = obj("GameObject", {}, { getComponent=function() if by=="sword" then return obj("app.WeaponDevilSwordSheath", {}, {}) end end, get_Name=by }); return obj("DamageInfo", { Damage=10.0 }, { get_AttackHitController=obj("HitController", {}, { get_GameObject=go }), get_AttackUserData=function() return by=="kick" and M.UD or obj("app.AttackUserData", { AttackID=7 }, {}) end, get_address=0 }) end
  -- the damage the game starts from when that bullet hits
  function harm(hc, own) local i = obj("DamageInfo", { Damage=own }, { get_AttackHitController=hc }); local h = HOOK["app.HitController:calcDamageValue"][1]; h[1]({ 0, 0, i }); h[2](0); return i.f.Damage end
  function reaction(at, by, kind) local h = HOOK["app.HitController:getReactionDamageType"][1]; S = {}; h[1]({ 0, at.hc, hitinfo(by) }); local x = h[2](kind) & 0xFFFFFFFF; return x == 0xFFFFFFFF and -1 or x end
  M.info = hitinfo("shot")
  -- the game works a hit off: each demon says with "act" what becomes of it (11 thrown); act false: a guard, no answer
  M.answer = function(x) local hc = x.f.DamageHitController; for _, at in ipairs(M.all) do if at.hc == hc and at.act ~= false then
      local i = obj("DamageInfo", { DamageActType=at.act or 11 }, { get_AttackUserData=function() return x.f.AttackUserData end }); i.get_address = function() return i end; local h, st = HOOK["app.HitController:setDamageType"][1], {}; S = st; h[1]({ 0, hc, i }); S = st; h[2](0) end end end
  -- one frame of Capcom's flight: what is TransScaleXZ then?
  function scaled(at, was) local x = obj("TransScalingDamage", {}, { get_cachedCharacter=at.e, get_transScaleXZ=function() return was end, set_transScaleXZ=function(v) was=v end }); local h = HOOK["app.fsm2.character.TransScalingDamage:updateMotionTransScaling"][1]; h[1]({ 0, x }); h[1]({ 0, x }); return was end
  -- the same through setDamageType: "kind" is what the hit's own types give, "table" what the demon's table makes of it (Blown 11), -1 with the flag "no reaction"
  function struck(at, by, kind, table) local i = hitinfo(by); i.f.DamageActType, i.flag = 0, true; local get = i.call; i.get_address = function() return i end; i.call = function(o,k,...) if k=="offFlag" then assert((...)==3); i.flag=false; return end return get(o,k,...) end
    local h, st = HOOK["app.HitController:setDamageType"][1], {}; S = st; h[1]({ 0, at.hc, i }); local g = HOOK["app.HitController:getReactionDamageType"][1]; S = {}; g[1]({ 0, at.hc, i }); g[2](kind); i.f.DamageActType = table; i.flag = table == -1; S = st; h[2](0); return i.f.DamageActType, i.flag end
  function special0() local st = {}; S = st; local h = HOOK["app.PlayerDante:checkSpecial0"]; local skip = h and h[1][1]({ 0, DANTE }) == "skip"; if not skip then M.vanilla = (M.vanilla or 0) + 1 end; S = st; return h and h[1][2](skip and 0 or 1) or 1 end
  -- the Hellbat's arming in its states on the ground, and what it does at a blow; true when it was let through
  function arms() local a = obj("Em0801Explode", {}, {}); a.read_qword = function(_,o) assert(o==0x40); return M.foe.e end; return HOOK["app.fsm2.enemy.em0801.Em0801Explode:update"][1][1]({ 0, a }) ~= "skip" end
  function blow(act) local h, st = HOOK["app.Em0801:getDamageAction"][1], {}; S = st; h[1]({ 0, M.foe.e, 0 }); S = st; return h[2](act) end
  -- Balrog: once a frame he reads from the motion's track which parts are on; gives what he reads, and what the track holds after
  M.burning = false; M.track = obj("BalrogTrack", { ConstParts=1 }, {}); M.gloves = ref(obj("app.WeaponBalrog", { ["<punchCount>"..BF]=3 }, { get_isBurningMode=function() return M.burning end, get_uniqueTrack=function() return M.track end, triggerSE=function(id) M.swung = (M.swung or "")..string.format("%X", id).."@"..M.f.." " end,
    addPouchCount=function(id) if id == M.lastblow then return end; M.lastblow = id; if M.burning then M.longer = true return end; local g = M.gloves.f; g["<punchCount>"..BF] = math.min(10, g["<punchCount>"..BF] + 1); M.said = g["<punchCount>"..BF] end,
    setBurningMode=function(mode, time) assert(mode==1 and time==0.0); M.burning = true end }))
  for i, g in ipairs({ "Ivory", "Ebony" }) do f["<weaponL_0"..(i-1)..">"..BF] = obj("WeaponData", { Obj=obj("app.Weapon"..g, {}, { soundTrigger=function(n) M.bangs = (M.bangs or "")..g:sub(1, 1); assert(n == "SND_DF_WP_GUN_SHOT") end }) }, {}) end; M.glide = 0; m.set_devilGlidePressTimer = function(t) assert(t == 0.0); M.glide = 0 end
  f["<weaponBalrog>"..BF] = 0; local function like(id) return obj("Element", { ID=id }, { CopyTo=function(o) o.copied=id end, getResourcesCount=function() return 1 end, getResources=function(i) assert(i==0); return "file "..id end }) end; local fires = list({ like(153), like(45), like(56) })      -- Dante's effects of Balrog: container 4
  local effects = obj("EPVStandardData", { Elements=fires }, { getElementFromID=function(id) for _, x in ipairs(fires.t) do if x.f.ID == id then return x end end end })
  m.get_cachedEffect = obj("ObjectEffectManager", {}, { getStandardData=function(c, x) assert(x == -1, "getStandardData without its second argument"); if c == 4 then return effects end; M.more = M.more or {}; local own = M.more[c]; if not own then local l = list({}); own = obj("EPVStandardData", { Elements=l }, { getElementFromID=function(id) for _, x in ipairs(l.t) do if x.f.ID == id then return x end end; return id < 100 and like(id) or nil end }); M.more[c] = own end return own end, requestEffectFromFsm=function(c, id) if c ~= 4 then if id >= 900 then assert(M.more[c]:call("getElementFromID", id).files == 1) end; M.dust = (M.dust or "")..c.."-"..id.."@"..math.floor(M.f).." "; return {} end; assert(effects:call("getElementFromID", id)); M.fires = (M.fires or "")..id.."@"..M.f.." "; return {} end })
  do local make, load = sdk.create_instance, sdk.create_resource; sdk.create_instance = function(k) if k ~= "via.effect.script.EPVStandardData.Element" then return make(k) end
      local e; e = ref(obj(k, { ID=0, Offset=0, Rotation=0, RotationOrder=0, Scale=0 }, { [".ctor"]=function() end, get_Valid=function() return e.files == 1 end, setResourcesCount=function() end, setResources=function(i, r) assert(i==0 and e.copied and r); e.files = 1 end })); return e end
    sdk.create_resource = function(k, p) if k ~= "via.effect.EffectResource" then return load(k, p) end; assert(p:find("^VFX/EffectEditer/EFD_Player/EFD_pl0100/efd_03_pl0100_[%w_]+%.efx$"), p); return ref({ create_holder=function() return ref({}) end }) end end
  function greave() local h, st = HOOK["app.WeaponBalrog:updateConstParts"][1], {}; S = st; h[1]({ 0, M.gloves }); local read = M.track.f.ConstParts; S = st; h[2](0); return read, M.track.f.ConstParts end
  function downloop() local a = obj("DownLoop", { Timer=1.0 }, {}); a.read_qword = function(_,o) assert(o==0x40); return M.foe.e end; HOOK["app.fsm2.enemy.DownLoop:update"][1][1]({ 0, a }); return a.f.Timer end
  function motionstep() M.t = (M.t or 0) + 1; for _, at in ipairs(M.all) do if at.soon and at.asked then at.node, at.soon, at.asked = at.soon, nil, nil elseif at.soon then at.asked = true end end; if M.soon then M.soon=M.soon-1; if M.soon<0 then M.soon=nil; M.b, M.i, M.f = 2, 700, 0 end end      -- the state begins with the next motions
    if M.update then M.update() end; if M.b==390 or M.b==2 and M.i==700 then M.f=M.f+1; if M.f>=M.len[M.b][M.i] then M.ended=M.b.."/"..M.i; M.b, M.i, M.f, M.node = 0, 0, 0, "BaseMove.Wait" end end
    if M.b==390 and not M.pause then local t = M.d.yaw + (M.i>=10 and math.rad(45*(M.i-10)) or 0); local a = math.atan(math.cos(t), -math.sin(t))/2; M.arm = { w=math.cos(a), x=0, y=math.sin(a), z=0 } end; if M.late then M.late() end end      -- the motion sets the arm, then the script
end
-- Dante's own Twosome Time, one frame of it: the game picks the pose out of the stick, the script goes over that, the state changes when the motion is at its end; both arms where the pose has them. fire: which gun shoots
do local M, at, POSES = MOVES, 0, { [0]={ "F&F", 0 }, [1]={ "F&B", 180 }, [2]={ "F&L", 90 }, [3]={ "F&R", -90 } }
  function POSE_NOW() return ({ F=0, B=1, L=2, R=3 })[M.node:sub(-1)] end
  function twotime(set, n, fire)
    for _ = 1, n do
      if not M.arms then at = 0; M.pad, M.pose = 0, 0 end; M.arms = M.arms or {}; at = at + 1; M.b, M.i = 300, 9200
      M.node = "EbonyIvory.EI_TwosomeTime.TwosomeTime_" .. set .. "." .. POSES[M.pose][1]; M.update()
      if M.lever then local a = (math.deg(DANTE.f["<inputAngle>"..BF]) - math.deg(M.d.yaw) + 180) % 360 - 180; M.pad = math.abs(a) >= 135 and 1 or math.abs(a) <= 45 and 0 or a > 0 and 2 or 3 end
      local h = HOOK["app.fsm2.player.pl0100.PadInputGunBlend:update"][1]; h[1]({}); h[2](0); if at % 10 == 0 then M.pose = M.pad end
      local function q(deg, k) local y = math.rad(deg) + M.d.yaw; local a = math.atan(-k * math.cos(y), k * math.sin(y)) / 2; return { w=math.cos(a), x=0, y=math.sin(a), z=0 } end
      local free = set == "Left" and "R" or "L"; for _, h in ipairs({ "R", "L" }) do M.arms[h] = q(h == free and POSES[M.pose][2] or 0, h == "L" and 1 or -1) end; M.late()
    end
    if not fire then return end
    local id = fire == "L" and 58 or 59; local track = obj("ShellTrack", { ShellID=id, Direction={ x=9, y=9, z=9 } }, {}); local st, r = {}, {}; S = st; local h = HOOK["app.PlayerDante:createShell(app.ShellTrack)"][1]; h[1]({ 0, 0, track })
    local d = track.f.Direction; r.x, r.y, r.z = d.x, d.y, d.z; local g = HOOK["app.WeaponEbonyIvory:getLockOnRangeInTarget"][1]; local s2 = {}; S = s2; local skip = g[1]({}) == "skip"; r.whom = g[2](skip and 0 or 77); S = st; h[2](0); r.back = track.f.Direction.x == 9
    local a = M.arms[fire]; local k = fire == "L" and 1 or -1; r.bx, r.by, r.bz, r.pose = k*(1-2*(a.y*a.y+a.z*a.z)), k*2*(a.x*a.y+a.w*a.z), k*2*(a.x*a.z-a.w*a.y), M.pose; return r
  end
end
