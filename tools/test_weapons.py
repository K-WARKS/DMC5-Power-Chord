"""Stand-in game for next / previous weapon.   usage: python3 tools/test_weapons.py src/dante_power_chord.lua
The game's side is what PlayerDante.updateWeaponChange does in the exe: a press moves the slot index at once; the weapon follows when Dante is free to change, maybe much later."""
import sys
from lupa import LuaRuntime
L = LuaRuntime(unpack_returned_tuples=True); src = open(sys.argv[1], encoding='utf8').read()
L.execute(r'''
LOG, HOOK, FRAME, ENTRY, BLOCK, AUTO, SDT, RAW, KEYB = {}, {}, nil, {}, {}, false, false, 0, 0
local BF = "k__BackingField"
local function td(n) return { get_full_name=function() return n end, get_method=function(_,m) return n..":"..m end,
  get_methods=function() return { { get_name=function() return "checkButton" end, key=n..":checkButton" } } end,
  get_field=function(_,f) local v = STATIC[f]; if v == nil then return nil end return { get_data=function() return v end } end } end
function obj(kind, f, m) local o; o = { f=f, kind=kind, get_type_definition=function() return td(kind) end, get_address=function() return o end, get_size=function() return m.size end,
  get_element=function(_,i) return f[i] end, get_field=function(_,k) local x=f[k]; assert(x~=nil, kind.." has no field "..tostring(k)); return x end,
  set_field=function(_,k,v) assert(f[k]~=nil, kind.." has no field "..k); f[k]=v end,
  call=function(_,k,...) k=k:gsub("%(.*",""); local x=m[k]; assert(x~=nil, kind.." has no method "..k); if type(x)=="function" then return x(...) end return x end }; return o end
local function list(t) return obj("List", {}, { get_Count=function() return #t end, get_Item=function(i) return t[i+1] end }) end
STATIC = { AttackS=1, AttackL=2, Jump=4, LockOn=0x10, ChangeLockOn=0x20, ChgStyleTS=0x100, ChgStyleRG=0x200, ChgStyleGS=0x400, ChgStyleSM=0x800, Style=0x1000, ChangeWeaponS=0x2000,
  ChangeWeaponL=0x4000, DevilTrigger=0x10000, SlotChangeMinimum=2 }
SLIDE = { [0]="SLIDE_IN", "SLIDE_OUT", "SLIDE_IN", "SLIDE_OUT" }
STATIC.SlideState = obj("Array", SLIDE, { size=4, SetValue=function(v,i) SLIDE[i]=v end })
local KEYS = { [0]=0x10, 0x40, 0x20, 0x4000, 0x400, 0x1000, 0, 0, 1, 2, 4, 8, 0x80, 0x800, 0x200, 0x2000, 0x100 }
PAD = obj("app.PadInput", { ["<keyAssignArray>"..BF]=obj("Array", KEYS, { size=17 }), ["<padButton>"..BF]=0, ["<padButtonDown>"..BF]=0, ["<padButtonUp>"..BF]=0, ["<buttonTriggerFlags>"..BF]=0, ["<isEnable>"..BF]=true }, {})
DANTE = obj("app.PlayerDante", { ["<padInput>"..BF]=PAD, ["<currentStyle>"..BF]=1 }, { get_padInput=function() return PAD end })
function loadout(s, l) local f=DANTE.f; GAME = { S=s, L=l }; f["<slotWeaponS>"..BF], f["<slotWeaponL>"..BF] = list(s), list(l)
  f["<currentWeaponS>"..BF], f["<currentWeaponL>"..BF], f["<currentSlotWSID>"..BF], f["<currentSlotWLID>"..BF], f["<slotChangeWS>"..BF], f["<slotChangeWL>"..BF] = s[1], l[1], 0, 0, 0, 0 end
sdk = { find_type_definition=td, to_managed_object=function(x) return x end, to_int64=function(x) return x end, to_ptr=function(x) return x end, PreHookResult={ SKIP_ORIGINAL=1 }, typeof=function() end,
  hook=function(m,a,b) HOOK[type(m)=="table" and m.key or m]={a,b} end, get_native_singleton=function(n) return n end,
  get_managed_singleton=function(n) if n=="app.PlayerManager" then return obj(n, {}, { get_manualPlayer=function() return DANTE end }) end end,
  call_native_func=function(s,t,m) if m=="getMergedDevice" then return { call=function() return RAW end } end return { call=function(_,k) if k=="get_WheelDelta" then return 0 end return false end } end }
thread = { get_hook_storage=function() return {} end }
re = { on_frame=function(f) FRAME=f end, on_draw_ui=function() end, on_pre_application_entry=function() end, on_application_entry=function() end }
log = { info=function(x) LOG[#LOG+1]=x end }; json = { load_file=function() return nil end, dump_file=function() end }; imgui = {}
Vector3f, Vector4f = { new=function() end }, { new=function() end }
local function hooked(name, args, f) local h=HOOK[name]; if h then h[1](args) end; f(args); if h then h[2](0) end end
local function change(which, wp) hooked("app.PlayerDante:changeWeapon"..which, { 0, DANTE, wp, -1 }, function(a)
  local f=DANTE.f; if a[3] == f["<currentWeapon"..which..">"..BF] then return end
  f["<currentWeapon"..which..">"..BF] = a[3]; for i, w in ipairs(GAME[which]) do if w == a[3] then f["<currentSlotW"..which.."ID>"..BF] = i-1 end end end) end
function frame()                                          -- one frame of the game: pad, Dante's weapon change, HUD
  FRAME(); local p, f = PAD.f, DANTE.f; local now = RAW | KEYB
  p["<padButtonDown>"..BF], p["<padButtonUp>"..BF], p["<padButton>"..BF] = now & ~(OLD or 0), (OLD or 0) & ~now, now; OLD = now
  p["<buttonTriggerFlags>"..BF] = 0
  for i = 0, 16 do hooked("app.PadInput:checkButton", { 0, PAD, KEYS[i], 1<<i }, function(a) if p["<padButtonDown>"..BF] & a[3] ~= 0 then p["<buttonTriggerFlags>"..BF] = p["<buttonTriggerFlags>"..BF] | a[4] end end) end
  hooked("app.PlayerDante:updateWeaponChange", { 0, DANTE }, function()
    for which, flag in pairs({ S=0x2000, L=0x4000 }) do local n, id, sc = #GAME[which], "<currentSlotW"..which.."ID>"..BF, "<slotChangeW"..which..">"..BF
      f[sc] = 0
      if not SDT and p["<isEnable>"..BF] and p["<buttonTriggerFlags>"..BF] & flag ~= 0 and n >= 2 then f[sc] = 2; f[id] = (f[id]+1) % n end
      assert(f[id] >= 0 and f[id] < n, "slot index out of range"); local nxt = GAME[which][f[id]+1]
      if not SDT and not BLOCK[which] and nxt ~= f["<currentWeapon"..which..">"..BF] then change(which, nxt) end end end)
  for which, t in pairs({ S=1, L=0 }) do local c = f["<slotChangeW"..which..">"..BF]
    hooked("app.ui1018GUI.Watcher:update", { 0, obj("Watcher", { slotType=t }, {}), c, 0 }, function() if c == 2 then HUD = SLIDE[2] end end) end
end
function run(n) for _ = 1, n do frame() end end
function tap(b) RAW = b; run(3); RAW = 0; run(3) end
''')
ev = L.eval; bad = []
def expect(what, got, want):
    print('ok  ' if got == want else 'FAIL', what, got, '' if got == want else f'(want {want})')
    if got != want: bad.append(what)
L.execute(src)
L.execute('loadout({0,2,3,4}, {0,1,2,5}); run(3)')
cur = lambda w: ev(f'DANTE.f["<currentWeapon{w}>k__BackingField"]')
U, D, LE, R = 1, 2, 4, 8                                  # default: Up / Down = next / previous gun, Right / Left = next / previous sword
def tap(b): L.execute(f'HUD = nil; tap({b})'); return ev('HUD')
expect('next gun', (tap(U), cur('L')), ('SLIDE_IN', 1))
expect('previous gun', (tap(D), cur('L')), ('SLIDE_OUT', 0))
expect('previous gun over the end of the list', (tap(D), cur('L')), ('SLIDE_OUT', 5))
expect('next gun over the end', (tap(U), cur('L')), ('SLIDE_IN', 0))
expect('previous sword, twice', (tap(LE), tap(LE), cur('S')), ('SLIDE_OUT', 'SLIDE_OUT', 3))
expect('next sword', (tap(R), cur('S')), ('SLIDE_IN', 4))
expect('the HUD table is as it was', ev('SLIDE[2]'), 'SLIDE_IN')
# busy: the slot has moved, the weapon follows when Dante is free
def busy(frames, *taps, which='L'):
    L.execute(f'BLOCK.{which} = true')
    for t in taps: tap(t)
    L.execute(f'run({frames}); BLOCK.{which} = nil; run(5)'); return cur(which)
expect('previous gun during a short shot (10 frames)', busy(10, D), 5)
expect('previous gun during a long one (200 frames)', busy(200, D), 2)
expect('previous sword during a long move (200 frames)', busy(200, LE, which='S'), 3)
expect('previous gun pressed twice while busy: two back', busy(20, D, D), 0)
expect('previous, then next while busy: the same gun', busy(20, D, U), 0)
expect('next, then previous twice while busy: one back', busy(20, U, D, D), 5)
L.execute('SDT = true'); tap(D); L.execute('SDT = false; run(5)'); expect('nothing pressed through in Sin Devil Trigger', cur('L'), 5)
L.execute('RAW = 2; run(1); RAW = 0; run(3); KEYB = 0x200; run(3); KEYB = 0; run(3)'); expect('previous on the pad, then the keyboard\'s Change Gun: back where it was', cur('L'), 5)
L.execute('loadout({0,2}, {0,1}); run(3)'); tap(D); expect('two guns', cur('L'), 1); tap(D); expect('and back', cur('L'), 0)
L.execute('loadout({0}, {0}); run(3)'); tap(D); tap(LE); expect('one weapon each: nothing', (cur('L'), cur('S')), (0, 0))
expect('errors', [x for x in ev('LOG').values() if 'error' in x], [])
sys.exit(1 if bad else 0)
