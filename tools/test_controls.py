"""Dante's Controls screen and the scheme that runs on it, against the stand-in game.   usage: python3 tools/test_controls.py dist/dante_power_chord.lua"""
import os, sys
from lupa import LuaRuntime
src = open(sys.argv[1], encoding='utf8').read(); stand = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'standin.lua'), encoding='utf8').read(); bad = []
def expect(what, got, want):
    print('ok  ' if got == want else 'FAIL', what, got, '' if got == want else f'(want {want})')
    if got != want: bad.append(what)
def game(before='', files=''):
    global L, ev
    L = LuaRuntime(unpack_returned_tuples=True); ev = L.eval
    L.execute('FILES = {' + files + '}'); L.execute(stand); L.execute(before); L.execute(src); L.execute('run(90)')
pad = lambda: dict(map(int, x.split(':')) for x in ev('rows(P,"Button")').split())
keys = lambda: dict(map(int, x.split(':')) for x in ev('rows(K,"Key")').split())
order = lambda who='P', f='Button': [int(x.split(':')[0]) for x in ev(f'rows({who},"{f}")').split()]
errors = lambda: expect('no errors', [x for x in ev('LOG').values() if 'error' in x], [])
ORDER = [0, 1, 2, 12, 8, 9, 16, 4, 5, 13, 10, 14, 11, 15]
VANILLA = [0, 1, 2, 12, 16, 5, 4, 13, 14, 8, 9, 10, 11, 15]
PAD = {0: 16, 1: 64, 2: 32, 12: 128, 8: 512, 9: 1024, 16: 256, 4: 2048, 5: 4096, 13: 8, 10: 4, 14: 1, 11: 2, 15: 8192}
MOVE = {3: 82, 18: 87, 19: 83, 20: 65, 21: 68, 22: 38, 23: 40, 24: 37, 25: 39}
KEYS = {0: 1, 1: 2, 2: 32, 12: 4, 16: 70, 4: 160, 8: 162, 9: 164, 11: 81, 14: 69, 10: 49, 13: 50, 5: 86, 15: 67, **MOVE}

print('--- a save with the game\'s defaults'); game()
expect('pad: order', order(), ORDER); expect('pad: buttons', pad(), PAD)
expect('keys: order, then Taunt, movement, camera', order('K', 'Key'), ORDER + [3, *range(18, 26)]); expect('keys', keys(), KEYS)
expect('the pad is told once', ev('UPDATES'), 1)
expect('IDs and Defaults as the game has them', (ev('sums(P) == sums(assign("app.config.KeyAssign", 0))'), ev('sums(K) == sums(assign("app.config.KeyboardAssign", 0))')), (True, True))
expect("others' lists untouched", (order('OTHERP'), order('OTHERK', 'Key')[:14]), (VANILLA, VANILLA))
OPEN, CLOSE = 'hooked("app.ui4000GUI:doOnOpen", {})', 'hooked("app.ui4000GUI:doOnClose", {})'
L.execute('MENUUI = obj("app.ui4000GUI", { KeyAssignList=list({ OTHERP, P }), KeyboardAssignList=list({ OTHERK, K }) }, {})')
def name(row, guid='{0x371287ae, 0x5a3e, 0x4aec}'):
    return ev('(function() local said; BOX=nil; local t=obj("via.gui.Text", {}, { set_Message=function(x) said=x end, set_RegionSize=function(z) BOX=z.w.."x"..z.h end }); local a=hooked("app.MenuBase:setMessageId(via.gui.Text, System.Guid, System.Int32)", {0,MENUUI,t,%s,%d}); return said or a[5] end)()' % (guid, row))
expect('names only while the options are open', name(4), 4); L.execute(OPEN)
expect('row names (a number: the game\'s own text)', [name(i) for i in range(23)], [0, 1, 2, 'HOME STYLE ACTION', 'POWER CHORD', 'SET HOME STYLE', 4, 6, 5, 'NEXT SWORD', 'PREVIOUS SWORD', 'NEXT GUN', 'PREVIOUS GUN', 13, 14, *range(15, 23)])
DESC = '{0x38048882, 0x88ac, 0x4902}'; d = [name(i, DESC) for i in range(23)]
expect('descriptions: the game\'s where the action is the game\'s', [x for x in d if isinstance(x, int)], [0, 1, 2, 4, 6, 5, 13, 14, *range(15, 23)])
expect('and ours', (d[3], d[9], d[12]), ("Use your Home Style's action.", 'Change to the next close-range weapon.', 'Change to the previous long-range weapon.'))
lines = lambda row: name(row, DESC).split('\r\n')
expect('Power Chord: the bound buttons as icons', lines(4), ['Hold, and press a button for its Style Action:', '<ICON CFG_BtnU>  Swordmaster', '<ICON CFG_BtnL>  Gunslinger', '<ICON CFG_BtnD>  Trickster', '<ICON CFG_BtnR>  Royalguard'])
expect('room for five lines, only where they are needed', (ev('BOX'), name(9, DESC) and ev('BOX')), ('1000.0x160.0', None))
L.execute('P.t[1].f.Button, P.t[2].f.Button = 0x40, 0x10'); expect('they follow the bindings', (lines(4)[1:3], lines(5)[1:3]), (['<ICON CFG_BtnL>  Swordmaster', '<ICON CFG_BtnU>  Gunslinger'],) * 2); L.execute('P.t[1].f.Button, P.t[2].f.Button = 0x10, 0x40')
L.execute('CLICK, PICK = "Chord: Trickster", 7; MENU(); CLICK = nil'); expect('a chord button of its own; Home Style keeps Jump', (lines(4)[3], lines(5)[3]), ('<ICON CFG_RB>  Trickster', '<ICON CFG_BtnD>  Trickster'))
L.execute('hooked("app.ui4000GUI:setupKeyboardConfigList", { 0, MENUUI })'); expect('keyboard: keys; RB is Set Home Style, left Alt', (lines(4)[1:], lines(5)[0]), (['<ICON MOUSE_1>  Swordmaster', '<ICON MOUSE_2>  Gunslinger', '<ICON KEY_164>  Trickster', '<ICON MOUSE_4>  Royalguard'], 'Hold, and press a button to set your Home Style:'))
L.execute('K.t[1].f.Key = 0'); expect('no key: a dash', lines(4)[1], '-  Swordmaster'); L.execute('K.t[1].f.Key = 1; hooked("app.ui4000GUI:setupKeyConfigList", { 0, MENUUI }); CLICK, PICK = "Chord: Trickster", 1; MENU(); CLICK = nil')
expect("V's texts left alone", name(4, '{0x2defb578, 0x0fb9, 0x4906}'), 4)
L.execute('C1, C2 = assign("app.config.KeyAssign", 1), assign("app.config.KeyAssign", 0); UI = obj("app.ui4000GUI", { KeyAssignList=list({ C2, C1 }), KeyboardAssignList=list({}) }, {}); P.t[1].f.Button = 0x4000; hooked("app.ui4000GUI:setupKeyConfigList", { 0, UI })')
expect("the screen's own copies: ours with the player's buttons, others' not", (order('C1'), ev('C1.t[1].f.Button'), order('C2')), (ORDER, 0x4000, VANILLA))
L.execute('P.t[5].f.Button, P.t[7].f.Button = 0x100, 0x200; follow(); ' + CLOSE + '; run(90)'); expect('the player\'s own changes stay, and are kept', (pad()[8], pad()[16], ev('FILES["dante_power_chord_controls.json"].ours.pad["8"]')), (256, 512, 256))
L.execute('P:call("init"); K:call("init"); follow()'); expect("the menu's default button: the mod's layout", (order(), pad(), keys()), (ORDER, PAD, KEYS))
L.execute('TEXTS = {}; for i=0,13 do TEXTS[i+1] = obj("via.gui.Text", { say="game" }, {}); local t=TEXTS[i+1]; t.call=function(_,k,x) assert(k=="set_Message"); t.f.say=x end end; hooked("app.ui3105GUI:updateControllerInfo", { 0, obj("app.ui3105GUI", { playerID=1, padInfoText=list(TEXTS) }, {}) })')
expect('pause overview: ours named, the rest the game\'s', [ev(f'TEXTS[{i}].f.say') for i in range(1, 15)], ['game'] * 3 + ['HOME STYLE ACTION', 'game', 'SET HOME STYLE', 'POWER CHORD', 'game', 'NEXT GUN', 'PREVIOUS GUN', 'PREVIOUS SWORD', 'NEXT SWORD', 'game', 'game'])
errors()

print('--- a player with buttons of his own'); game('P.t[1].f.Button, P.t[2].f.Button, P.t[3].f.Button = 0x40, 0x10, 0x400; P.t[7].f.Button = 0x20; K.t[8].f.Key = 0x47; K.t[1].f.Key = 0x43; follow()')
expect('melee X, guns Y stay; Jump was on RB, now Home Style: empty', (pad()[0], pad()[1], pad()[2], pad()[9]), (64, 16, 0, 1024))
expect('keys: his G for swords and C for melee stay; Reset Camera finds C taken', (keys()[13], keys()[0], keys()[15], keys()[14], keys()[11]), (0x47, 0x43, 0, 69, 81))
def click(what, pick=1): L.execute(f'CLICK, PICK = "{what}", {pick}; MENU(); CLICK = nil; run(3)')
mine = pad(); L.execute('SEEN = 0'); click('Power Chord controls')
expect('switched off: his vanilla layout, at once', (order(), pad()[0], pad()[2], pad()[8], keys()[13], keys()[8], order('K', 'Key')[:14]), (VANILLA, 64, 0x400, 1, 0x47, 90, VANILLA))
L.execute('SEEN = 0; tap(1)'); expect('and D-pad Up is Trickster again', ev('SEEN'), 0x100)
L.execute(OPEN); expect('the game\'s own row names', [name(i) for i in (4, 9)], [4, 9]); L.execute(CLOSE)
L.execute('P.t[10].f.Button = 0x4000; run(90)'); click('Power Chord controls'); expect('on again: the mod\'s, as it was', (order(), pad()), (ORDER, mine))
click('Power Chord controls'); expect('off: what he changed there meanwhile', pad()[8], 0x4000)
errors()

print('--- v1.0 with settings of its own'); game(files='["dante_power_chord.json"] = { enabled=true, roles={ chord=256, home=512, dt=1024, lockOn=0, sword=8, swordPrev=4, gun=1, gunPrev=2 }, kbm={ chord=9, home=16, scrollTarget=false }, indColor={ 1, 0, 0 } }')
expect('buttons as they were; Lock-On, left to the game, was under Devil Trigger', {k: pad()[k] for k in (8, 9, 16, 4)}, {8: 256, 9: 512, 16: 1024, 4: 0})
expect('Tab isn\'t a key of the game\'s screen: Ctrl; Shift: left Shift; Lock-On empty', (keys()[8], keys()[9], keys()[4]), (162, 160, 0)); errors()

print('--- the lists before the save is read, then the save with the mod\'s layout'); game(files='["dante_power_chord_controls.json"] = { vanilla={ pad={ ["0"]=64 } }, ours={} }')
expect('plain defaults don\'t replace the vanilla layout put away earlier', ev('FILES["dante_power_chord_controls.json"].vanilla.pad["0"]'), 64)

print('--- the scheme'); game(); STY = 'DANTE.f["<currentStyle>k__BackingField"]'
def hold(chord, face): L.execute(f'STYLED = {{}}; SEEN = 0; RAW = {chord}; run(3); tap({face}); RAW = {chord}; run(1)'); r = (list(ev('STYLED').values()), ev('SEEN')); return r
for face, style, what in ((16, 1, 'Melee: Swordmaster'), (64, 2, 'Gun: Gunslinger'), (32, 0, 'Jump: Trickster'), (128, 3, 'Style: Royal Guard')): expect('chord + ' + what, hold(512, face)[0], [style])
L.execute('RAW = 0; run(20)'); expect('let go: back to the Home Style', ev(STY), 1)
expect('Style alone: Home Style', hold(0, 128)[0], [1])
L.execute('RAW = 1024; run(3); tap(32); RAW = 0; run(5)'); expect('Home Style + Jump: Trickster', ev(STY), 0)
expect('the chord button alone does nothing of the game\'s', (L.execute('SEEN = 0; tap(512); tap(1024)'), ev('SEEN'))[1], 0)
L.execute('SEEN = 0; tap(256); tap(2048); tap(4096)'); expect('Devil Trigger, Lock-On, Change Target', ev('SEEN'), 0x10000 | 0x10 | 0x20)
print('--- jump of its own'); click('Chord: Trickster', 7); expect('Trickster on RB', ev('FILES["dante_power_chord.json"].chordButtons.trick'), 1024)
s, seen = hold(512, 32); expect('chord + Jump jumps, no style action', (s, seen & 4), ([], 4))
s, seen = hold(512, 1024); expect('chord + RB: Trickster, nothing else', (s, seen & ~0xF00), ([0], 0x1000))
L.execute('RAW = 1024; run(3); tap(16); RAW = 0; run(9)'); expect('Home Style + Melee still picks', ev(STY), 1)
click('Chord: Royal Guard', 6); s, seen = hold(512, 256); expect('Royal Guard on LB: no Devil Trigger with it', (s, seen & 0x10000), ([3], 0))
L.execute('DANTE.f["<currentStyle>k__BackingField"] = 0'); s, _ = hold(512, 128); expect('Style, now free, is the Home Style\'s action while the chord is held', s, [1])
click('Chord: Royal Guard'); click('Chord: Trickster'); expect('back on the four', hold(512, 32)[0], [0])
print('--- keyboard'); L.execute('RAW = 0; run(20); STYLED = {}; HELD[162] = true; run(3); key(32); HELD[162] = nil; run(20)'); expect('Ctrl + Space: Trickster, then home', (list(ev('STYLED').values()), ev(STY)), ([0], 1))
W = lambda w: ev(f'DANTE.f["<currentWeapon{w}>k__BackingField"]')
L.execute('loadout({0,2,3,4}, {0,1,2,5}); run(3); key(69)'); a = W('L'); L.execute('key(81); key(81)'); b = W('L'); L.execute('key(50)'); c = W('S'); L.execute('key(49); key(49)'); expect('E, Q Q, 2, 1 1', (a, b, c, W('S')), (1, 5, 2, 4))
L.execute('SEEN = 0; WHEEL = 1; run(1); WHEEL = 0; run(5)'); expect('wheel: Change Target', ev('SEEN'), 0x20); L.execute('SEEN = 0; key(86); key(67)'); expect('V, C: Change Target, Reset Camera', ev('SEEN'), 0x8020)
errors()
sys.exit(1 if bad else 0)
