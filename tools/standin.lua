-- Stand-in for the game, for the tests. The game's side does what the exe does (docs/NATIVE_NOTES.md): the save's lists, the pad that follows them, keys as pad buttons, weapons.
LOG, HOOK, FRAME, ENTRY, BLOCK, SDT, RAW, HELD, FILES, UPDATES, CLOCK, WHEEL = {}, {}, nil, {}, {}, false, 0, {}, FILES or {}, 0, 0, 0
local BF = "k__BackingField"
STATIC = { ["app.PadInput"] = { AttackS=1, AttackL=2, Jump=4, LockOn=0x10, ChangeLockOn=0x20, ChgStyleTS=0x100, ChgStyleRG=0x200, ChgStyleGS=0x400, ChgStyleSM=0x800, Style=0x1000, ChangeWeaponS=0x2000,
  ChangeWeaponL=0x4000, DevilTrigger=0x10000 }, ["app.PlayerDante"] = { SlotChangeMinimum=2 }, ["app.ui1018GUI.Watcher"] = {}, ["app.ui3105GUI"] = {}, ["app.ui8001GUI"] = {} }
local function td(n) return { get_full_name=function() return n end, get_method=function(_,m)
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
imgui = { tree_node=function() return true end, tree_pop=function() end, text=function() end, button=function() return false end, checkbox=function(l,v) if CLICK==l then return true, not v end return false, v end,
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
