"""Stand-in game for DMC3's moves (src/moves.lua, private build).   usage: python3 tools/test_moves.py dist/private/dante_power_chord.lua
It shows that the script does what it means to; whether the game does its part (the state, the shot, the demon staying down, the kick) only the game can show."""
import math, os, re, sys
from lupa import LuaRuntime
src = open(sys.argv[1], encoding='utf8').read(); here = os.path.dirname(os.path.abspath(__file__)); bad = []
def expect(what, got, want):
    print('ok  ' if got == want else 'FAIL', what, got, '' if got == want else f'(want {want})')
    if got != want: bad.append(what)
# Why a move ended the script says to nobody: the tests listen in, the script that ships has nothing of this
def probe(src, *pairs):
    for a, b in pairs: assert src.count(a) == 1, a; src = src.replace(a, a + b)
    return src
probed = probe(src, ('local x = s; s = nil; if not x then return end\n', 'STOMPS[#STOMPS + 1] = _\n'), ('local x = r; r = nil; if not x then return end\n', 'RIDES[#RIDES + 1] = _\n'), ('local function leap(_)\n', 'LEAPS[#LEAPS + 1] = _\n'))
def game(home=2, tune=''):
    L = LuaRuntime(unpack_returned_tuples=True); L.execute(open(os.path.join(here, 'standin.lua'), encoding='utf8').read()); L.execute('STOMPS, RIDES, LEAPS = {}, {}, {}')
    if tune: L.execute('local old = json.load_file; json.load_file = function(n) if n == "dante_power_chord_moves.json" then return {' + tune + '} end return old(n) end')
    L.execute(probed)
    L.execute(f'''DANTE.f["<currentStyle>k__BackingField"] = {home}
      -- one frame: pad and style, then the style action (its window is open until the kick), then motions
      function both(n) for _=1,n or 1 do local before=#STYLED; frame(); if #STYLED>before then ANSWER=special0(); FLAGS=PAD.f["<buttonTriggerFlags>k__BackingField"] end; motionstep() end end
      function press(b, held, gap) RAW = RAW | b; both(held or 3); RAW = RAW & ~b; both(gap or 3) end; both(90)'''); return L
B, X, LT = 0x80, 0x40, 0x200                                # Style, Gun, Power Chord (defaults of the scheme)
def errors(L): return [x for x in L.eval('LOG').values() if 'error' in x]
def outs(L): return list(L.eval('STOMPS').values())

for name, home, down, up, button in (('plain Style, Home Style Gunslinger', 2, '', '', B), ('chord + Gun out of Swordmaster', 1, f'RAW = {LT}; both(2)', 'RAW = 0', X)):
    print('--', name); L = game(home); ev = L.eval; L.execute('demon(0.1, 1.4)'); L.execute(down)
    L.execute(f'press({button}, 3, 0)'); expect('it begins', (ev('MOVES.node'), ev('ANSWER'), ev('MOVES.vanilla')), ('StyleGunSlinger.Pose', 1, None)); expect('without the Gun button (Twosome Time)', ev('FLAGS') & 2, 0)
    expect('neither pushes the other', (ev('MOVES.ignore.dante.demon'), ev('MOVES.ignore.demon.dante')), (4, 4)); expect('it stays down', ev('downloop()'), 60.0)
    L.execute('both(16)'); a = ev('MOVES.d.yaw'); sx, sz = -0.102 * math.cos(a) + 0.347 * math.sin(a), 0.102 * math.sin(a) + 0.347 * math.cos(a)
    expect('the sole is over the middle of the chest', (round(ev('MOVES.d.x') + sx, 2), round(ev('MOVES.d.z') + sz, 2)), (0.14, 0.97))
    L.execute(f'while MOVES.i ~= 2 do both(1) end; for _=1,6 do press({button}, 4, 6) end'); n = ev('#MOVES.shells')
    expect('a press every 10 frames: a shot each', n in (7, 8), True); expect('fired where the recoil begins', set(ev('MOVES.shells').values()), {3}); expect('no Twosome Time in between', ev('MOVES.vanilla'), None)
    expect('shots go down into the body', (ev('MOVES.shot.y') < -0.7, abs(ev('MOVES.shot.x')) < 0.5), (True, True)); expect('and leave it alive', (ev('spared(MOVES.foe.hc)'), ev('spared({ get_address = function() return 1 end })')), (True, False))
    L.execute('while MOVES.i == 2 do both(1) end'); expect('presses stop: the kick, with heavy numbers, where he looks', (ev('MOVES.i'), ev('MOVES.set.DamageTypeBlown'), ev('MOVES.set.DamageValue'), ev('MOVES.set.HitBackDir')), (3, 4, 120.0, 4)); expect('the kick may kill, a bullet that still comes in may not', (ev('spared(MOVES.foe.hc, "kick")'), ev('spared(MOVES.foe.hc, "shot")')), (False, True))
    L.execute('both(30)'); expect('numbers put back', (ev('MOVES.set.DamageTypeBlown'), ev('MOVES.set.DamageValue')), (-1, 80))
    L.execute(up); L.execute('both(60)'); expect('the kick runs to its end', ev('MOVES.ended'), '390/3'); expect('the lists as before', (ev('MOVES.ignore.dante.demon'), ev('MOVES.ignore.demon.dante')), (None, None)); expect('the time runs again', ev('downloop()'), 1.0)
    expect('errors', errors(L), []); expect('nothing in the log but that it is there', [x for x in L.eval('LOG').values() if ('stomp' in x or 'ride' in x) and 'log, ' not in x], [])

print('-- the chord let go in the middle: he stays a Gunslinger as long as he shoots')
STYLE = 'DANTE.f["<currentStyle>k__BackingField"]'; WATCH = f'SHOT = {{}}; local old = both; function both(n) for _=1,n or 1 do local b = #MOVES.shells; old(1); if #MOVES.shells > b then SHOT[#SHOT+1] = {STYLE} end end end'
for what, steps, shots in (('chord and Gun tapped together', f'for _=1,9 do press({LT | X}, 4, 6) end', 7), ('once, then let go', f'RAW = {LT}; both(2); press({X}, 4, 2); RAW = 0; both(60)', 1), ('chord let go, Gun mashed', f'RAW = {LT}; both(2); press({X}, 4, 2); RAW = 0; both(4); for _=1,8 do press({X}, 4, 6) end', 7), ('begun with the chord, gone on with it after a gap', f'press({LT | X}, 4, 20); for _=1,6 do press({LT | X}, 4, 12) end', 6)):
    L = game(1); L.execute(WATCH); L.execute('demon(0.1, 1.4)'); L.execute(steps); got = list(L.eval('SHOT').values()); expect(what, (len(got) >= shots, set(got)), (True, {2})); L.execute('while MOVES.i == 2 do both(1) end; both(6)'); expect('  with the kick back to his Home Style', (L.eval('MOVES.i'), L.eval(STYLE), errors(L)), (3, 1, []))
L = game(1); L.execute('demon(0, 9)'); L.execute(f'press({LT | X}, 4, 4)'); expect('without a stomp: back at once, as ever', L.eval(STYLE), 1)

print('-- the flash of Ebony & Ivory: the big one of Gunslinger, whatever his style')
flashes = lambda L: set(L.eval('MOVES.flashes').values())
for style in (0, 1, 2, 3):
    for level in (0, 3):
        L = game(2); L.execute(f'MOVES.level = {level}; demon(0, 1.4); press({B}); while MOVES.i ~= 2 do both(1) end; {STYLE} = {style}; both(12)'); expect(f'stomp, style {style}, charge {level}', (flashes(L), errors(L)), ({level + 4}, []))
L = game(1); L.execute(f'demon(0.1, 1.4); RAW = {LT}; both(2); press({X}, 4, 2); press({B}, 4, 20)'); expect('chord held, Gun and then Style', flashes(L), {4})
L = game(1); L.execute('x = { 0, 0, 0 }; HOOK["app.WeaponEbonyIvory:effectTrigger"][1][1](x)'); expect("the game's own shots stay as they are", L.eval('x[3]'), 0)

print('-- slow and early presses, without lock-on')
L = game(); L.execute(f'MOVES.lock = false; demon(0, 1.8); press({B}, 3, 1)'); expect('not locked on: it begins all the same, from 1.2 m', (L.eval('MOVES.node'), L.eval('ANSWER')), ('StyleGunSlinger.Pose', 1))
L.execute(f'press({B}, 3, 0); while MOVES.i ~= 2 do both(1) end; both(10)'); expect('a press while the foot goes up is a shot', L.eval('#MOVES.shells') + (1 if L.eval('MOVES.f') < 3 else 0), 2)
L = game(); L.execute(f'demon(0, 1.4); press({B}); while MOVES.i ~= 2 do both(1) end; for _=1,5 do both(18); press({B}, 3, 0) end'); expect('a press every 21 frames keeps him there', (L.eval('MOVES.i'), L.eval('#MOVES.shells') >= 5), (2, True))

print('-- when not'); cases = (('too far', 'demon(0, 2.9)'), ('standing', 'demon(0, 1.4); MOVES.foe.node = "Locomotions.Walk"'), ('still bouncing', 'demon(0, 1.4); MOVES.foe.node, MOVES.foe.motion, MOVES.foe.frame = "Damages.DamageBlownFaceUpLand", 205, 20'), ('locked on to another', 'demon(0, 1.4, nil, true); demon(0, 4); MOVES.foe.node = "Locomotions.Walk"'), ('another gun', 'demon(0, 1.4); loadout({0,2},{1,0})'),
    ('another demon', 'demon(0, 1.4, "app.Em0301")'), ('behind him', 'demon(0, -0.4)'), ('in the air', 'demon(0, 1.4); MOVES.ground = false'), ('Sin Devil Trigger', 'demon(0, 1.4); DANTE.f["<_currentDevilTrigger>k__BackingField"] = 2'))
for what, how in cases:
    L = game(); L.execute(how); L.execute(f'press({B})')
    expect(what + ": the game's own action", (L.eval('MOVES.node'), L.eval('MOVES.vanilla')), ('BaseMove.Wait', 1)); expect('  errors', errors(L), [])

print('-- a demon that has just landed')
L = game(); L.execute(f'demon(0, 1.4); MOVES.foe.node, MOVES.foe.motion, MOVES.foe.frame = "Damages.DamageBlownFaceUpLand", 205, 52; press({B})'); expect('flat already: it begins', (L.eval('MOVES.node'), L.eval('ANSWER'), L.eval('MOVES.vanilla')), ('StyleGunSlinger.Pose', 1, None))
L.execute(f'press({B}); while MOVES.i ~= 2 do both(1) end; MOVES.foe.frame = 2; both(1); MOVES.foe.node = "Damages.DownLoopFaceUp"; both(2)'); expect('and goes on when it goes over into lying', L.eval('MOVES.i'), 2); expect('errors', errors(L), [])
L = game(); L.execute(f'demon(0, 1.4); MOVES.foe.node, MOVES.foe.motion, MOVES.foe.frame = "Damages.DamageBlownFaceUpLand", 205, 20; FLAGS = 0; GUN = 0; for _=1,4 do press({B}, 3, 3); GUN = GUN | FLAGS & 2 end'); expect('mashed too early: no Twosome Time', L.eval('GUN'), 0)
L = game(); L.execute(f'demon(0, 1.4); MOVES.foe.node, MOVES.foe.motion, MOVES.foe.frame, MOVES.foe.flat = "Damages.DamageUpperLand", 212, 5, {{ 0.2, .1, -.5 }}; press({B}, 3, 0)'); expect('bouncing after a launch: it begins, and the demon goes flat', (L.eval('MOVES.node'), L.eval('MOVES.foe.motion'), L.eval('MOVES.foe.frame')), ('StyleGunSlinger.Pose', 212, 67))
L.execute('while MOVES.i ~= 2 do both(1) end'); a = L.eval('MOVES.d.yaw'); expect('the sole is over where the chest is now', (round(L.eval('MOVES.d.x') - 0.102 * math.cos(a) + 0.347 * math.sin(a), 2), round(L.eval('MOVES.d.z') + 0.102 * math.sin(a) + 0.347 * math.cos(a), 2)), (0.2, 0.9)); expect('errors', errors(L), [])
L = game(); L.execute(f'demon(0, 4); FLAGS = 0; GUN = 0; for _=1,4 do press({B}, 3, 3); GUN = GUN | FLAGS & 2 end'); expect('far from any: Twosome Time as ever', L.eval('GUN'), 2)

print('-- the kick\'s way')
def way(*others, lock=None, straight=False):
    """in degrees from where he looked: others = (degrees, metres) of standing demons, lock = which of them he is locked on to when the presses stop"""
    L = game(tune='straight = true' if straight else ''); L.execute(f'demon(0, 1.4); press({B}); while MOVES.i ~= 2 do both(1) end'); y = L.eval('MOVES.d.yaw'); x0, z0 = L.eval('MOVES.d.x'), L.eval('MOVES.d.z')
    for i, (a, m) in enumerate(others): a = y + math.radians(a); L.execute(f'O{i} = demon({x0 + math.sin(a) * m}, {z0 + math.cos(a) * m}, nil, true); O{i}.node = "Locomotions.Walk"')
    if lock is not None: L.execute(f'DANTE.f["<lockOnTarget>k__BackingField"].f["<_target>k__BackingField"].f["<cachedCharacter>k__BackingField"] = O{lock}.e')
    L.execute('while MOVES.i == 2 do both(1) end; both(20)'); assert not errors(L), errors(L); return round(math.degrees(L.eval('MOVES.d.yaw') - y))
expect('nobody there: straight on', way(), 0); expect('the nearest within 45 degrees', way((30, 5), (-20, 3)), -20); expect('one at 60 degrees: straight on', way((60, 3)), 0); expect('too far away: straight on', way((10, 14)), 0)
expect('the one he is locked on to, though another is nearer', way((30, 5), (-20, 3), lock=0), 30); expect('locked on to one behind him: the nearest before him', way((170, 5), (-20, 3), lock=0), -20); expect('Straight Shot: exactly where he looks', way((-20, 3), straight=True), 0)

print('-- ways out')
L = game(); L.execute(f'demon(0, 1.4); press({B}); while MOVES.i ~= 2 do both(1) end; MOVES.foe.hp = 1; both(2)'); expect('only its last bit left: the kick at once', L.eval('MOVES.i'), 3)
L = game(); L.execute(f'demon(0, 1.4); press({B}); while MOVES.i ~= 2 do both(1) end; MOVES.foe.node = "Damages.DamageBlown"; both(2)'); expect('it lies no more: the kick at once', L.eval('MOVES.i'), 3)
L = game(); L.execute(f'demon(0, 1.4); press({B}); both(4); for _=1,30 do MOVES.foe.x = MOVES.foe.x + 0.02; both(1) end'); expect('pushed along the floor: held, no kick', (L.eval('MOVES.i'), abs(L.eval('MOVES.foe.x')) < 0.001), (2, True))
L = game(); L.execute(f'demon(0, 1.4); press({B}); both(8); MOVES.b, MOVES.i, MOVES.node = 500, 1, "Avoid.Dash"; both(1)'); expect('a dash: out, no kick, lists as before', (outs(L), L.eval('MOVES.i'), L.eval('MOVES.ignore.dante.demon'), L.eval('MOVES.set.DamageValue')), (['he went on'], 1, None, 80)); expect('errors', errors(L), [])
L = game(); L.execute(f'demon(0, 1.4); MOVES.ignore.dante.demon = 2; press({B}); both(3)'); expect('an entry that was in the list stays in it', L.eval('MOVES.ignore.dante.demon'), 6); L.execute('RESET()'); expect('and goes back', (L.eval('MOVES.ignore.dante.demon'), L.eval('MOVES.ignore.demon.dante')), (2, None))
L = game(); L.execute(f'MOVES.node, MOVES.b, MOVES.i, MOVES.f = "StyleGunSlinger.Pose", 2, 700, 30; demon(0, 1.4); press({B}); both(10)'); expect('out of that very pose', (L.eval('MOVES.i'), L.eval('MOVES.node')), (1, 'StyleGunSlinger.Pose'))

print("-- Devil Sword Dante's summoned swords, and Devil Trigger")
def stomp(dt, extra=''):
    L = game(tune=extra); L.execute(f'DANTE.f["<_currentDevilTrigger>k__BackingField"] = {dt}; demon(0, 1.4); press({B}, 3, 0)'); return L, lambda by, kind, who='MOVES.foe': L.eval(f'reaction({who}, "{by}", {kind})')
KICKING = 'while MOVES.i == 2 do both(1) end; both(4)'; ON = 'while MOVES.i ~= 2 do both(1) end'
for dt in (0, 1):
    L, hit = stomp(dt); expect(f'Devil Trigger {dt}: a sword that would throw it only shakes it, from the first frame on', (hit('sword', 4), hit('sword', 9)), (0, 0)); expect('  what does no more than his shots stays as it is', (hit('sword', 0), hit('sword', -1), hit('shot', 0), hit('shot', -1)), (0, -1, 0, -1))
    expect('  anything else that throws, too; a stagger only in Devil Trigger', (hit('shot', 4), hit('shot', 2)), (0, 0 if dt else 2)); L.execute(ON); expect('  the same while he shoots', (hit('sword', 4), hit('shot', 4)), (0, 0))
    L.execute('O = demon(3, 3, nil, true)'); expect('  another demon is hit as ever', hit('sword', 4, 'O'), 4); expect('  it goes on', L.eval('MOVES.i'), 2)
    L.execute(KICKING); expect('  the leg goes back: a sword neither throws nor kills it', (hit('sword', 4), L.eval('(function() MOVES.info = hitinfo("sword"); local x = spared(MOVES.foe.hc); MOVES.info = hitinfo("shot"); return x end)()')), (0, True))
    expect('  size of the throw', L.eval('MOVES.set.BlownTransType'), 2 if dt else 0); expect('  the kick throws and may kill', (hit('kick', 4), L.eval('spared(MOVES.foe.hc, "kick")')), (4, False)); expect('  a last bullet may not kill it before it flies, in the air it may', (L.eval('spared(MOVES.foe.hc, "shot")'), L.execute('MOVES.foe.node = "Damages.DamageBlown"; both(3)'), L.eval('spared(MOVES.foe.hc, "shot")')), (True, None, False))
    L.execute('MOVES.foe.node = "Damages.DamageBlown"; both(10)'); expect("  on its way: a sword doesn't stop it, a shot does as ever", (hit('sword', 0), hit('sword', 4), hit('shot', 0)), (-1, -1, 0))
    L.execute('MOVES.foe.node = "Damages.DamageBlownFaceUpLand"; both(1)'); expect('  down again: all as ever', (hit('sword', 4), hit('shot', 4)), (4, 4)); L.execute('both(130)'); expect('  size put back', L.eval('MOVES.set.BlownTransType'), 0); expect('  errors', errors(L), [])
L = game(); expect('no stomp: hits are left alone', L.eval('reaction(MOVES.foe, "sword", 4)'), 4)

print("-- the kicked body as a projectile")
def fly(others, dt=0):
    """kicked straight on along +z out of the stomp, 0.4 m a frame; others = Lua for the demons in the way"""
    L, hit = stomp(dt, 'straight = true'); L.execute(ON); L.execute(others); L.execute(KICKING); L.eval('reaction(MOVES.foe, "kick", 4)')
    L.execute("""MOVES.foe.node = "Damages.DamageBlown"; MOVES.foe.joints = { Hip={0,1,0}, Stomach={0,1,.2}, Chest={0,1,.3}, Head={0,1,.5} }; FAR = 0
      function fly(n, by) for _=1,n do local out = MOVES.foe.node:find('DamageWall') and not by; MOVES.foe.z = MOVES.foe.z + (out and 0 or by or 0.4); both(1); if MOVES.foe.node:find('DamageWall') and not SPLAT then SPLAT = { x = MOVES.foe.x, z = MOVES.foe.z } end; FAR = math.max(FAR, MOVES.foe.z) end end""")
    L.eval('fly')(30); return L
who = lambda L: [L.eval(f'MOVES.struck[{i}].f.DamageHitController.get_address()') for i in range(1, L.eval('#MOVES.struck') + 1)]
same = lambda L, i, name: L.eval(f'MOVES.struck[{i}] ~= nil and MOVES.struck[{i}].f.DamageHitController == {name}.hc')
OVER = 'MOVES.foe.node = "Damages.DamageBlownFaceUpLand"; fly(3, 0.01)'
L = fly('A = demon(0.3, 5, nil, true); B = demon(-0.4, 8, nil, true); C = demon(2.5, 6, nil, true); D = demon(0, 3, nil, true); D.y = 4')
expect('each one in the way is hit once, the others not', (len(who(L)), same(L, 1, 'A'), same(L, 2, 'B')), (2, True, True)); expect('  it goes on through them', (L.eval('MOVES.ignore.demon.other2'), L.eval('FAR') > 11), (4, True))
g = lambda n: L.eval(f'MOVES.struck[1].f.AttackUserData.f.{n}'); expect('  with numbers of our own', tuple(map(g, ('DamageValue', 'DamageTypeBlown', 'DamageTypeLean', 'HitBackDir', 'HitStopTime', 'AddDamageHitStopTime', 'StylishPoint'))), (150.0, 4, 2, 7, 0.0, 5.0, 250.0))
expect("  Balrog's stay as they were", (L.eval('MOVES.set.DamageValue'), L.eval('MOVES.set.HitBackDir')), (80, 7)); expect('  the hit is on it: its shape, away from Dante', (L.eval('MOVES.struck[1].f.DamageCollidable:sub(1, 8)'), round(L.eval('MOVES.struck[1].f.Direction.z')), round(L.eval('MOVES.struck[1].f.Normal.z'))), ('shape of', 1, -1))
L.execute(OVER); expect('  at rest: the lists as before', L.eval('MOVES.ignore.demon.other2'), None); expect('  errors', errors(L), [])
for what, lua in (('a boss', 'A.boss = true'), ('one that only flinches', 'A.act = 2'), ('one that shrugs it off', 'A.act = -1'), ('a guard', 'A.act = false')):
    L = fly(f'A = demon(0.2, 5, nil, true); {lua}; B = demon(0, 9, nil, true)'); expect(f'{what}: hit, and the body splats on it', (len(who(L)), same(L, 1, 'A'), L.eval('MOVES.foe.node'), L.eval('MOVES.foe.z') < 4.6, L.eval('MOVES.ignore.demon.other2'), errors(L)), (1, True, 'Damages.DamageWall', True, None, []))
expect('  in front of it, as far as the two are wide', round(math.hypot(L.eval('SPLAT.x') - .2, L.eval('SPLAT.z') - 5), 2), .8)
expect('  with its front when it looks at the wall, else with its back', [fly(f'MOVES.foe.yaw = {y}; A = demon(0, 5, nil, true); A.act = 2').eval('MOVES.foe.front') for y in (0, 3.14)], [True, False])
L = fly('A = demon(0, 9, nil, true); A.act = 2; A.r = 2'); expect('a wide one stops it further out', 5.8 < L.eval('SPLAT.z') < 6.7, True)
L = fly('A = demon(1.1, 5, nil, true); A.act = 2'); expect('grazed: hit, but no splat', (len(who(L)), L.eval('MOVES.foe.node')), (1, 'Damages.DamageBlown'))
L = fly('A = demon(0, 15.5, nil, true); A.act = 2'); L.execute('MOVES.foe.node = "Damages.DamageBlownFaceUpLand"; MOVES.foe.joints = { Hip={0,.13,0}, Chest={0,.12,.3} }; fly(16, 0.2)'); expect('sliding on the floor: it stops there, no splat', (L.eval('MOVES.foe.z') < 15, L.eval('MOVES.foe.node'), errors(L)), (True, 'Damages.DamageBlownFaceUpLand', []))
L = fly('A = demon(0, 14, nil, true)'); L.execute('MOVES.foe.node = "Damages.DamageBlownFaceUpLand"; MOVES.foe.joints = { Hip={0,.13,0}, Chest={0,.12,.3} }; fly(8, 0.2)'); expect('sliding along the floor: it hits the legs', len(who(L)), 1)
L = fly('A = demon(1.0, 5, nil, true); B = demon(-2.2, 8, nil, true)'); expect('one metre beside its way: hit; two: missed', len(who(L)), 1)
L = fly('A = demon(0, 16, nil, true)'); L.execute(OVER + '; fly(20)'); expect('come to rest: it hits nobody any more', len(who(L)), 0)
L = fly('A = demon(0, 5, nil, true)', 1); expect('in Devil Trigger, too', len(who(L)), 1); expect('  errors', errors(L), [])
L = fly('A = demon(0, 5, nil, true)'); L.execute('RESET()'); expect('script reset in the air: the lists as before', L.eval('MOVES.ignore.demon.other2'), None)

print('-- the bats')
def bat(others='', extra='MOVES.foe.hp = 1', frames=12):
    L = game(tune='straight = true'); L.execute(f'demon(0, 1.4, "app.Em0801"); MOVES.foe.joints.Head = {{0,.1,-1}}; {extra}; press({B}, 3, 0); UNDER = {{ MOVES.foe.kept, arms(), blow(3010), blow(3020), MOVES.foe.e.f.TimerExplode, MOVES.foe.e.f.IsSwelled }}; {ON}; {others}; {KICKING}; reaction(MOVES.foe, "kick", 4)')
    L.execute('''MOVES.foe.node = "Damages.DamageBlown"; MOVES.foe.joints = { Hip={0,1,0}, Stomach={0,1,.2}, Chest={0,1,.3}, Head={0,1,.5} }; for _ = 1, %d do MOVES.foe.z = MOVES.foe.z + 0.4; both(1) end''' % frames); assert not errors(L), errors(L); return L
ONE = 'A = demon(0.3, 5, nil, true)'
L = bat(ONE); expect('Hellbat at its last health: kept down, not armed under the boot, not taken off it by a shot', [L.eval(f'UNDER[{i}]') for i in range(1, 5)], [True, False, 3103, 3020])
expect('  armed in the air, goes off at the first demon, no other hit', (1.4 < L.eval('MOVES.foe.armed') < 3, 3 < L.eval('MOVES.foe.boom') < 5, len(who(L))), (True, True, 0))
def writhe(frame, kind='0801'): L = game(); L.execute(f'demon(0, 1.0, "app.Em{kind}"); MOVES.foe.node, MOVES.foe.motion, MOVES.foe.frame = "Damages.GetUpFaceDown", 502, {frame}; press({B}, 3, 0)'); assert not errors(L), errors(L); return L.eval('MOVES.node') == 'StyleGunSlinger.Pose', L.eval('MOVES.foe.node')
expect('  writhing in the state of getting up: the stomp puts it back; about to fly up: no', (writhe(60), writhe(60, '0800'), writhe(158)), ((True, 'Damages.DownLoopFaceDown'), (True, 'Damages.DownLoopFaceDown'), (False, 'Damages.GetUpFaceDown')))
L = bat(); a = L.eval('MOVES.foe.boom'); x = L.eval('MOVES.foe.e.f.TimerExplode'); L.execute('MOVES.foe.node = "Damages.DamageBlownFaceUpLand"; both(2)'); expect('  nobody there: swells on its way, goes off where it comes down', (a, .1 < x <= 1, L.eval('MOVES.foe.boom') > 5, errors(L)), (None, True, True, []))
L = bat(); L.execute('MOVES.foe.node = "Damages.DamageWall"; both(2)'); expect('  at a wall, too', L.eval('MOVES.foe.boom') > 5, True)
L = bat(extra='MOVES.foe.hp = 1; do local f = MOVES.foe.e.f; f.IsPrepareExplode, f.IsSwelled, f.TimerExplode = true, true, 3.4 end'); expect('  swollen before the stomp: goes down again under the boot', (L.eval('UNDER[5]'), L.eval('UNDER[6]')), (0, False))
for what, x in (('healthy', 'MOVES.foe.hp = 300'), ('weak spot broken', 'MOVES.foe.hp = 1; MOVES.foe.broken = true')):
    L = bat(ONE, x); y = (L.eval('MOVES.foe.boom'), L.eval('MOVES.foe.armed'), len(who(L)), L.eval('UNDER[1]')); L.execute('MOVES.d.node = "BaseMove.Wait"; ORIG = nil; both(3)'); expect(f'  {what}: kept down, a kicked body like any other', y, (None, None, 1, True))
L = game(); L.execute(f'demon(0, 1.4, "app.Em0801"); MOVES.foe.joints.Head = {{0,.1,-1}}; press({B}, 3, 0); both(2)'); L.execute('script_reset()') if L.eval('script_reset ~= nil') else None

L = bat(); expect('  in flight: a sword does not take it down (Capcom makes a collapse of "no reaction" at its last health), being thrown stays', (L.eval('blow(3010) & 0xFFFFFFFF'), L.eval('blow(3020)'), L.eval('MOVES.foe.boom')), (0xFFFFFFFF, 3020, None))
L.execute('MOVES.foe.node = "Damages.DamageBlownFaceUpLand"; both(2)'); expect('  once down it is left alone', L.eval('blow(3010)'), 3010)

print('-- Balrog in hand')
def balrog(weapon, burning, own=80):
    L = game(); L.execute(f'greave(); MOVES.burning = {burning}; loadout({{ {weapon} }}, {{ 0 }}); demon(0, 1.4); press({B}, 3, 0); {ON}; BEFORE = {{ greave() }}; while MOVES.i == 2 do both(1) end; DURING = {{ greave() }}')
    r = tuple(round(L.eval(f'MOVES.set.{k}'), 1) for k in ('DamageValue', 'GuardDmgValue', 'DevilTriggerAdd', 'AttrElement')), L.eval('BEFORE[1]'), L.eval('DURING[1]'), L.eval('DURING[2]')
    L.execute('both(150)'); expect('  put back', (L.eval('MOVES.set.DamageValue'), L.eval('MOVES.set.AttrElement'), L.eval('greave()')[0], errors(L)), (80, -1, 1, [])); return r
expect('another weapon in hand: the plain kick, no greave, burning or not', (balrog(1, 'false'), balrog(1, 'true')), (((120, 180, 96, -1), 1, 1, 1),) * 2)
expect('Balrog: a quarter harder, the greave on the kicking foot only for the kick, the track stays his', balrog(3, 'false'), ((150, 180, 96, -1), 1, 5, 1))
def strikes(count, mode=0, burning='false', weapon=3):
    L = game(); L.execute(f'greave(); MOVES.burning = {burning}; MOVES.gloves.f["<punchCount>k__BackingField"] = {count}; DANTE.f["<weaponBalrog>k__BackingField"] = {mode}; loadout({{ {weapon} }}, {{ 0 }}); demon(0, 1.4); press({B}, 3, 0); {ON}; {KICKING}; both(9)'); L.eval('reaction(MOVES.foe, "kick", 4)'); L.eval('reaction(MOVES.foe, "kick", 4)'); L.execute('both(20)')
    assert not errors(L), errors(L); global swung; swung = L.eval('MOVES.swung'), 0x82FA4CFC in [x[0] for x in [(L.eval(f'MOVES.sounds[{i}].id'),) for i in range(1, L.eval('#MOVES.sounds') + 1)]]
    return L.eval('MOVES.gloves.f["<punchCount>k__BackingField"]'), L.eval('MOVES.said'), L.eval('MOVES.burning'), L.eval('MOVES.fires')
expect('the kick counts as one strike, his voice says it', strikes(8), (9, 9, False, None)); expect('  the tenth: his fists light by themselves (the game)', strikes(9), (10, 10, False, None)); expect('  in kick mode nobody looks: lit here', (strikes(9, 1), strikes(4, 1)), ((10, 10, True, None), (5, 5, False, None)))
expect('  another weapon in hand: nothing', strikes(8, weapon=1), (8, None, False, None)); expect('  not burning: the plain whoosh', (strikes(3), swung)[1], (None, True))
expect('  burning: fire on the foot and along its way, once each; in kick mode, too', (strikes(10, 0, 'true'), strikes(10, 1, 'true')), ((10, None, True, '390@10.0 393@10.0 '),) * 2); expect('  his own swing instead of the whoosh', swung, ('8E8D512B@5.0 ', False))
expect('  burning: as much more as Capcom gives that kick, and fire', balrog(3, 'true'), ((206.2, 324, 132, 0), 1, 5, 1))

print('-- the time he has')
def shooting(rank):
    L = game(); L.execute(f'MOVES.rank = {rank}; demon(0, 1.4); press({B}, 3, 0); while MOVES.i ~= 2 do both(1) end; T = 0; while MOVES.i == 2 and T < 400 do RAW = RAW ~ {B}; both(2); T = T + 2 end; RAW = 0; both(80)'); assert not errors(L), errors(L); return L.eval('T')
for rank, want in ((0, 120), (3, 120), (4, 180), (5, 180), (6, 240), (7, 240)): expect(f'mashing at rank {rank}: about {want} frames, then the kick', 0 <= shooting(rank) - want < 14, True)

print("-- the kick's sounds")
def heard(L): return [(L.eval(f'MOVES.sounds[{i}].f'), L.eval(f'MOVES.sounds[{i}].voice')) for i in range(1, L.eval('#MOVES.sounds') + 1)]
L, hit = stomp(0); L.execute(ON + '; ' + KICKING + '; both(25)'); expect('the whoosh before the hit, the line on it, each once', heard(L), [(10, False), (17, True)]); expect('  errors', errors(L), [])
L = game(); L.execute(f'loadout({{ 3 }}, {{ 0 }}); greave(); demon(0, 1.4); press({B}, 3, 0); {ON}; {KICKING}; both(25)'); expect('  with Balrog his count has the word: the shout before the hit', heard(L), [(9, True), (10, False)])
print("-- what he says at the kick: one of three")
def says(*marks):
    """the game picks one of the four at random and says which by its mark, some frames later; here in this order"""
    L = game(); L.execute('PICKS, N = {' + ','.join(f'"{m}"' for m in marks) + '}, 0; MOVES.says = function() N = N + 1; SAID = PICKS[N]; WHEN = MOVES.t + 2 end')
    L.execute(f'demon(0, 1.4); press({B}, 3, 0); {ON}; {KICKING}; for _=1,60 do both(1); if SAID and MOVES.t >= WHEN then local x = SAID; SAID = nil; mark(x) end end'); assert not errors(L), errors(L); return L.eval('N'), L.eval('MOVES.stopped')
expect('a good one: left alone', says('dialog_l'), (1, None)); expect('the slow one: stopped, another one', says('dialog_s', 'dialog_l'), (2, 1)); expect('  never for ever', says(*['dialog_s'] * 9), (4, 3))
L = game(); L.execute('mark("dialog_s"); both(5)'); expect('  the same mark at another time is none of ours', (L.eval('MOVES.stopped'), errors(L)), (None, []))

print('-- the other demons')
for kind, motion, early, at in (('0001', 205, 20, 40), ('0002', 212, 30, 50), ('0100', 202, 20, 40), ('0101', 205, 20, 40), ('0102', 215, 20, 40), ('0600', 202, 20, 40), ('0601', 500, 40, 52), ('0202', 205, 10, 40), ('0300', 212, 20, 40), ('0500', 202, 10, 30), ('0800', 202, 10, 22), ('0801', 205, 20, 40)):
    J = '; MOVES.foe.joints = { Hip={0,.27,0}, Stomach={0,.25,-.23}, Chest1={0,.22,-.55}, Chest2={0,.2,-.8}, Head={0,.2,-1.2} }' if kind == '0002' else ''
    def begins(frame): L = game(); L.execute(f'demon(0, 1.4, "app.Em{kind}"){J}; MOVES.foe.node, MOVES.foe.motion, MOVES.foe.frame = "Damages.DamageBlownFaceUpLand", {motion}, {frame}; press({B}, 3, 0)'); assert not errors(L), errors(L); return L.eval('MOVES.node') == 'StyleGunSlinger.Pose'
    L = game(); L.execute(f'demon(0, 1.4, "app.Em{kind}"){J}; press({B}); while MOVES.i ~= 3 do both(1) end; both(5)'); expect(f'em{kind}: lying, stomp and kick; landing in frame {early} no, {at} yes', (L.eval('MOVES.i'), begins(early), begins(at), errors(L)), (3, False, True, []))

print('-- the thick ones: the boot on the near flank')
def boot(kind, x, z, node='DownLoopFaceDown', tune=''):
    # the body lies along z, its middle (chest and stomach) 0.45 behind the root in z; gives the boot's place as seen from that middle, and which way he looks
    L = game(tune=tune); L.execute(f'demon(0, 0, "app.Em{kind}"); MOVES.foe.joints = {{ Hip={{0,.3,0}}, Stomach={{0,.3,-.3}}, Chest={{0,.3,-.6}}, Head={{0,.2,-1.7}} }}; MOVES.foe.node = "Damages.{node}"; MOVES.d.x, MOVES.d.z = {x}, {z}; MOVES.d.yaw = {math.atan2(-x, -.45 - z)}; press({B}, 3, 0); while MOVES.i ~= 2 do both(1) end')
    assert not errors(L), errors(L); a = L.eval('MOVES.d.yaw'); return round(L.eval('MOVES.d.x') - 0.102 * math.cos(a) + 0.347 * math.sin(a), 2) + 0, round(L.eval('MOVES.d.z') + 0.102 * math.sin(a) + 0.347 * math.cos(a) + .45, 2) + 0, round(math.degrees(a))
expect('Hell Caina: on the middle', boot('0000', 1.2, -.45), (0, 0, -90)); expect('Antenora on her front, from one side and the other', (boot('0001', 1.2, -.45), boot('0001', -1.2, -.45)), ((0.42, 0, -90), (-0.46, 0, 90))); expect('  on her back: on the middle', boot('0001', 1.2, -.45, 'DownLoopFaceUp'), (0, 0, -90))
_, back, looks = boot('0200', 0, .9)
expect("Riot from the feet's end: he stays where he is and looks along it", (back, looks), (1.0, 180)); expect('  too near for the boot to fit: not pushed back', boot('0200', .6, -.45), (.25, 0, -90))

L = game(); L.execute(f'demon(0, 0, "app.Em0200"); MOVES.foe.joints = {{ Hip={{0,.3,0}}, Stomach={{0,.3,-.3}}, Chest={{0,.3,-.6}}, Head={{0,.2,-1.7}} }}; MOVES.foe.node = "Damages.DownLoopFaceDown"; MOVES.d.x, MOVES.d.z, MOVES.d.yaw = 0, -2.7, 0; press({B}, 3, 0); while MOVES.i ~= 2 do both(1) end')
expect('from the head, 2.1 m from the chest: on the head', (round(L.eval('MOVES.d.z') + .347, 2), round(L.eval('MOVES.d.x') - .102, 2) + 0, errors(L)), (-1.7, 0, []))

print('-- heavy ones fly less far')
def heavy(kind, dt=0):
    L = game(); L.execute(f'DANTE.f["<_currentDevilTrigger>k__BackingField"] = {dt}; demon(0, 1.4, "app.Em{kind}"); MOVES.foe.joints.Head = {{0,.1,-1}}; press({B}, 3, 0); {ON}; {KICKING}'); size = L.eval('MOVES.set.BlownTransType'); L.eval('reaction(MOVES.foe, "kick", 4)'); return L, size, round(L.eval('scaled(MOVES.foe, 1.0)'), 2)
for kind, dt, want in (('0200', 0, (0, .53)), ('0601', 0, (0, .79)), ('0600', 1, (2, 1)), ('0800', 0, (0, 1.5)), ('0800', 1, (2, 1.25)), ('0101', 0, (0, 1.5)), ('0801', 0, (0, 1)), ('0002', 0, (0, .79)), ('0200', 1, (0, 1)), ('0000', 0, (0, 1)), ('0000', 1, (2, 1))): L, size, k = heavy(kind, dt); expect(f'em{kind}{" in Devil Trigger" if dt else ""}: size and part of the flight', (size, k, errors(L)), want + ([],))
L, _, _ = heavy('0200'); L.execute('MOVES.foe.node = "Damages.DamageBlown"; both(3); MOVES.foe.node, MOVES.foe.motion = "Damages.DamageBlownFaceUpLand", 205; both(1); Z = MOVES.foe.z; for _ = 1, 20 do MOVES.foe.z = MOVES.foe.z + 0.1; both(1) end'); expect('it slides on for less', (round(L.eval('MOVES.foe.z - Z'), 2), errors(L)), (round(2 * 2.5 / 4.56, 2), []))
L, _, _ = heavy('0200'); expect('a last bullet with the kick does nothing to it; in the air it does', (L.eval('reaction(MOVES.foe, "shot", 2)'), L.execute('MOVES.foe.node = "Damages.DamageBlown"; both(3)'), L.eval('reaction(MOVES.foe, "shot", 2)')), (-1, None, 2))

print('-- the kick throws whatever he stands on')
def struck(by, kind, table, phase=KICKING): L, hit = stomp(0); L.execute(ON + '; ' + phase); r = L.eval(f'{{struck(MOVES.foe, "{by}", {kind}, {table})}}'); assert not errors(L), errors(L); return r[1], r[2]
expect('a tough one: no reaction by itself, thrown all the same', struck('kick', -1, -1), (11, False)); expect('its table makes a stagger of it: thrown', struck('kick', 4, 2), (11, False)); expect('it flies anyway: left alone', struck('kick', 4, 11), (11, False))
expect('a shot: what it does by itself', struck('shot', -1, -1), (-1, True)); expect('a sword too', struck('sword', 4, 0), (0, False)); expect('before the kick nothing is changed', struck('shot', 0, 2, 'both(1)'), (2, False))

print('-- Twosome Stomp')
def twosome(*others, more='', shots=4):
    """others = (degrees from where he looks, metres, height of the lock-on place); a press every 14 frames"""
    L = game(); L.execute(f'demon(0, 1.4); press({B}); both(14)'); y = L.eval('MOVES.d.yaw'); x0, z0 = L.eval('MOVES.d.x'), L.eval('MOVES.d.z')
    for i, (a, m, h) in enumerate(others): t = y + math.radians(a); L.execute(f'O{i} = demon({x0 + math.sin(t) * m}, {z0 + math.cos(t) * m}, nil, true); O{i}.node = "Locomotions.Walk"; O{i}.h = {h}')
    L.execute(f'{more}; while MOVES.i == 1 do both(1) end; press({B}, 3, 5); for _=1,{shots} do press({B}, 3, 11) end'); return L
def aimed(L, n=-1):
    """the last shot: motion, degrees between barrel and bullet, the bullet's direction from where he looks, up"""
    r = list(L.eval('MOVES.rights').values())[n]; return r.i, math.degrees(math.acos(max(-1, min(1, dot(L, r))))), math.degrees(math.atan2(r.x, r.z)), math.degrees(math.asin(r.y)), r.f, r.whom
def dot(L, r):
    a = L.eval('MOVES.d.yaw'); x, z = r.bx * math.cos(a) - r.bz * math.sin(a), r.bx * math.sin(a) + r.bz * math.cos(a); return x * r.x + r.by * r.y + z * r.z      # the bullet's direction is as seen from him
worst, wrong = 0, []
for a in range(-180, 180, 5):
    L = twosome((a, 4, 1.3)); assert not errors(L), errors(L); i, off, way, up, f, whom = aimed(L); worst = max(worst, off)
    if abs((way - a + 180) % 360 - 180) > 2 or i not in (10 + math.floor(a / 45 + .5) % 8, ) or f not in (10, 13, 16) or not L.eval('MOVES.rights[#MOVES.rights].whom == O0.work'): wrong.append((a, i, way, f, whom))
expect('all round, every 5 degrees: the bullet goes at him, out of the motion for that side', wrong, []); expect('  the barrel points where the bullet goes', (worst < 2, round(worst, 1)), (True, round(worst, 1)))
L = twosome((-90, 6, 5.5)); expect('one high up: barrel and bullet', (round(aimed(L)[1]) <= 2, round(aimed(L)[3])), (True, 34)); L = twosome((50, 6, 5.5)); expect('  on the left the arm stops at 20 degrees, he still shoots it', (round(aimed(L)[1]), round(aimed(L)[3])), (14, 34)); expect('  higher still: not that one', twosome((50, 6, 9)).eval('#MOVES.rights'), 0)
L = twosome((90, 4, 1.3), shots=8); expect('the left one into the body', (L.eval('MOVES.shot.y') < -0.7, abs(L.eval('MOVES.shot.x')) < .5), (True, True))
lefts, rights = list(L.eval('MOVES.lefts').values()), [r.t for r in L.eval('MOVES.rights').values()]; n = len(lefts) - 1; at = [t - lefts[0] for t in sorted(lefts[:n] + rights) if t < lefts[n]]
expect("Capcom's beat: left, three times right, a pause, every 20 frames", at[:12], [0, 4, 7, 10, 20, 24, 27, 30, 40, 44, 47, 50]); expect('  his bullets spare the one under the boot', all(r.spares for r in L.eval('MOVES.rights').values()), True); expect('  three of the right gun take 21.6 points for a stagger (the gun ahead in Twosome Time: 20 a round), their damage is their own', (round(3 * L.eval('points(MOVES.rights[1].hc)'), 1), L.eval('harm(MOVES.rights[1].hc, 6)'), L.eval('points(obj("app.HitController", {}, {}))')), (21.6, 6, 4))
L.execute('while MOVES.i ~= 3 do both(1) end; both(80)'); expect('then the kick as ever', (L.eval('MOVES.ended'), errors(L)), ('390/3', []))
near = lambda L: round((aimed(L)[2] + 360) % 360)
expect('no stick: the nearest', near(twosome((90, 6, 1.3), (180, 3, 1.3))), 180); expect('the stick says which', near(twosome((90, 6, 1.3), (180, 3, 1.3), more='stick(math.deg(MOVES.d.yaw) + 80)')), 90)
expect('two side by side: the one the stick points at', [near(twosome((130, 4, 1.3), (175, 4, 1.3), more=f'stick(math.deg(MOVES.d.yaw) + {a})')) for a in (120, 190)], [130, 175])
L = twosome((90, 3, 1.3), more='stick(math.deg(MOVES.d.yaw) - 100)'); expect('the stick where nobody is: into the air there', (near(L), aimed(L)[0], aimed(L)[5], round(aimed(L)[1]), errors(L)), (260, 16, 0, 0, []))
expect('  nobody but the one under the boot: the plain stomp', twosome(more='stick(90)').eval('#MOVES.rights'), 0)
L = twosome((90, 6, 1.3), (180, 3, 1.3), more='DANTE.f["<lockOnTarget>k__BackingField"].f["<_target>k__BackingField"].f["<cachedCharacter>k__BackingField"] = O0.e'); expect('locked on to another by now: that one', near(L), 90)
L = twosome((90, 3, 1.3), (180, 5, 1.3), shots=2); L.execute(f'O1.x, O1.z = MOVES.d.x, MOVES.d.z - 2; press({B}, 3, 11); press({B}, 3, 11); press({B}, 3, 11)'); expect('it stays at the one it has, though another comes nearer', near(L), 90)
L.execute(f'O0.hp = 0; press({B}, 3, 11); press({B}, 3, 11); press({B}, 3, 11); press({B}, 3, 11)'); expect('  until that one is dead', abs(near(L) - 180) < 5, True)
expect('one behind a wall: the plain stomp', (twosome((90, 3, 1.3), more='O0.wall = true').eval('#MOVES.rights'), twosome((90, 40, 1.3)).eval('#MOVES.rights')), (0, 0))
L = twosome((90, 3, 1.3)); expect('the left gun: the one under the boot, whomever the game would take', L.eval('MOVES.left == MOVES.foe.work'), True); expect('errors', errors(L), [])
L = twosome((90, 3, 1.3), more='O0.nowork = true'); expect('no entry of the game for it: straight on', L.eval('MOVES.rights[1].whom'), 0); expect('errors', errors(L), [])
LONG = 'CLICK = "Free Stomp: No time limit as long as you keep shooting."; MENU(); CLICK = nil; '
L = twosome((90, 3, 1.3), shots=1); L.execute(LONG + f'MOVES.foe.hp = 1; for _=1,60 do press({B}, 3, 7) end'); expect('Free Stomp: goes on as long as he taps, also when only the kick could kill it', (L.eval('MOVES.i'), L.eval('#MOVES.rights') > 30), (12, True))
L.execute('both(40)'); expect('  he stops: the kick', (L.eval('MOVES.i'), errors(L)), (3, []))
L = game(); L.execute(f'demon(0.1, 1.4); press({B}); for _=1,60 do press({B}, 3, 7) end'); expect('  without it the time runs out', L.eval('MOVES.i') == 12, False)
L = twosome((70, 3, 1.3), shots=1); L.execute('both(4); MOVES.pause = true; both(1); Q = MOVES.arm.y; both(30)'); expect('a pause doesn\'t turn the arm on and on', abs(L.eval('Q - MOVES.arm.y')) < 1e-6, True)
L = twosome((90, 3, 1.3), more='DANTE.f["<saveData>k__BackingField"].f.GunSlinger.f.Level = 2'); expect('before Gunslinger level 4: the plain stomp', (L.eval('#MOVES.rights'), errors(L)), (0, []))
print("-- Dante's own Twosome Time")
def time2(set_, *others, stick=None, n=40, fire='R'):
    L = game(); L.execute('MOVES.lock = false; MOVES.foe.hp = 0; MOVES.d.yaw = 0.5; MOVES.joints = nil')
    for i, (a, m, h) in enumerate(others): t = .5 + math.radians(a); L.execute(f'T{i} = demon({L.eval("MOVES.d.x") + math.sin(t) * m}, {L.eval("MOVES.d.z") + math.cos(t) * m}, nil, true); T{i}.node = "Locomotions.Walk"; T{i}.h = {h}')
    if stick is not None: L.execute(f'stick(math.deg(0.5) + {stick})')
    L.execute(f'RR = twotime("{set_}", {n}, "{fire}")'); return L
def shot(L):
    r = L.eval('RR'); c, s = math.cos(.5), math.sin(.5); x, z = r.bx * c - r.bz * s, r.bx * s + r.bz * c; return round(math.degrees(math.atan2(r.x, r.z))), round(math.degrees(math.acos(max(-1, min(1, x * r.x + r.by * r.y + z * r.z))))), r.whom
for set_, gun in (('Left', 'R'), ('Right', 'L')):
    wrong, poses = [], {}
    for a in range(-180, 180, 10):
        L = time2(set_, (a, 6, 1.4), stick=a, fire=gun); w, off, _ = shot(L); poses.setdefault(L.eval('RR').pose, []).append(a)
        if abs((w - a + 180) % 360 - 180) > 6 or off > (32 if gun == 'R' else 43) or not L.eval('T0.work ~= nil') or not L.eval('RR').back or errors(L): wrong.append((a, w, off, L.eval('RR').pose, errors(L)))
    expect(f'the free gun ({gun}): every 10 degrees all round, the bullet at him, the barrel at most 32 (left gun 43) degrees off', wrong, []); print('   ', {('ahead', 'behind', 'left', 'right')[k]: v for k, v in poses.items()})
L = time2('Left', (140, 6, 1.4), (-170, 6, 1.4), stick=175); expect('two behind him: the one where the stick points', (abs(shot(L)[0]) > 160, shot(L)[1] <= 15), (True, True))
L.execute('stick(math.deg(0.5) + 135)'); L.execute('RR = twotime("Left", 40, "R")'); expect('  the stick to the other: that one', shot(L)[0] in range(134, 147), True)
L.execute('stick(nil)'); L.execute('RR = twotime("Left", 40, "R")'); expect('  let go: it stays', shot(L)[0] in range(134, 147), True)
L = time2('Left', (0, 6, 1.4), stick=-120); expect('nobody there: that way, into the air', (shot(L)[0], shot(L)[1] <= 2, shot(L)[2]), (-120, True, 0))
L = time2('Left', (30, 5, 1.4), (150, 5, 1.4), stick=150, fire='L'); expect('the gun ahead: at the one 30 degrees beside', (shot(L)[0] in range(26, 35), shot(L)[1] <= 10), (True, True))
L = time2('Left', (150, 5, 1.4), stick=150, fire='L'); expect('  nobody ahead: as the game does it', (L.eval('RR').x, L.eval('RR').whom), (9, 77))
L = time2('Left', (-90, 6, 6.5), stick=-90); expect('one high up', (shot(L)[1] <= 20, errors(L)), (True, []))
L = time2('Left', (-130, 6, 1.4), stick=-130); L.execute('MOVES.node, MOVES.b, MOVES.i = "BaseMove.Wait", 0, 0; for _=1,30 do MOVES.update(); MOVES.late() end'); expect('over: the arms are left alone again', errors(L), [])
L = game(tune='time = false'); L.execute('stick(100)'); L.execute('RR = twotime("Left", 40, "R")'); expect('switched off: all the game\'s', (L.eval('RR').x, L.eval('RR').whom, errors(L)), (9, 77, []))
L = time2('Left', (-60, 6, 1.4), stick=-60, fire='R'); L.execute("""STEP = 0; local q = MOVES.d; LEANS = {}
  local function lean() local a = MOVES.arms.R; local y = math.deg(math.atan(-(1-2*(a.y*a.y+a.z*a.z)), -2*(a.x*a.z-a.w*a.y))) - math.deg(MOVES.d.yaw); return y end
  stick(math.deg(0.5) + 170); local was = MOVES.pose; for i = 1, 40 do twotime("Left", 1); local base = ({ [0]=0, [1]=180, [2]=90, [3]=-90 })[POSE_NOW()]; LEANS[#LEANS + 1] = string.format("%d:%d", POSE_NOW(), math.floor((lean() - base + 180) % 360 - 180 + 0.5)) end""")
l = [tuple(map(int, x.split(':'))) for x in L.eval('LEANS').values()]; k = next(i for i in range(1, len(l)) if l[i][0] != l[i - 1][0])
expect('the pose changes: first back out of the lean, then into the new one', (abs(l[k - 2][1]) > 20, [abs(x[1]) for x in l[k:k + 5]] == sorted((abs(x[1]) for x in l[k:k + 5]), reverse=True), l[k + 4][1]), (True, True, 0)); print('   ', l[k - 2:k + 12])
print("-- the pause menu's list of skills")
def skills(four=True, tune='ride = false', player=1, step=True):
    L = game(tune=tune); L.execute("""
      local function g(id) return gid(id) end; local G = {}
      local function info(n, id) local o = { name=n }; G[n] = o; o.get_field=function(_, k) return g(id) end; o.read_dword=function(_, a) return n * 1000 + a end; return o end
      local make = sdk.create_instance; sdk.create_instance = function(k) if k == "via.Prefab" then local p; local o = { call=function(_, m, x) if m == "set_Path" then p = x elseif m == "get_Path" then return p end end }; o.add_ref=function() return o end; return o end
        if k ~= "app.SkillInfo" then return make(k) end; local o = { mem={} }; o.add_ref=function() return o end; o.write_dword=function(_, a, x) assert(x >= 0 and a % 4 == 0 and a < 0x50); o.mem[a] = x end; o.get_field=function() return g("new") end; return o end
      local t = { info(1, "b1d06fe8-d79c-49a5-8612-3075408d19dc"), info(2, "2442d35f-e2ce-4ac7-89a4-da4b518b0a89"), info(3, "1c7778a1-ce90-4f7a-9a22-0b130b85d849") }; if FOUR then t[4] = info(4, "a9cd7862-35da-42b3-be39-50fc5cd6489d") end; t[#t + 1] = info(5, "a999c845-24e6-4a22-bc74-a81d2b37f933"); ROWS = t
      local function lst(t) return { call=function(_, m, i, x) if m == "get_Count" then return #t elseif m == "get_Item" then assert(i >= 0 and i < #t); return t[i + 1] elseif m == "Insert" then table.insert(t, i + 1, x) elseif m == "set_Item" then t[i + 1] = x end end } end
      N = { TotalNum=10, PossessNum=#t, DataList=lst(t) }; ABLE = { info(6, "01e45e78-e3f1-401f-8594-d1b2d58380d3"), info(7, "8b63a7a1-fca5-4a85-8f1f-5dad7068d294"), info(8, STEP and "6124fdeb-8038-40a9-8a0d-660e1e1b8b23" or "x"), info(9, "x") }; A = { TotalNum=17, PossessNum=4, DataList=lst(ABLE) }; local other = { get_field=function(_, k) return A[k] end, set_field=function(_, k, x) A[k] = x end }; local page = { get_field=function(_, k) return N[k] end, set_field=function(_, k, x) N[k] = x end }
      TEXTS = {}; local function text(id, nxt) local o; o = { get_type_definition=function() return { is_a=function(_, k) return k == "via.gui.Text" end } end, call=function(_, m, x) if m == "get_MessageId" then return g(id) elseif m == "get_Next" then return nxt elseif m == "set_Message" then TEXTS[#TEXTS + 1] = x end end }; return o end
      local panel = { call=function(_, m) return m == "get_Child" and text("377e78b6-498e-4e4d-b4d6-76d82392b0fb", text("other", text("56831b68-28ab-4807-870f-a7c7882ee244"))) or nil end }
      local ui = { get_field=function(_, k) return ({ playerID=PLAYER, categoryData=lst({ other, page }), descPanel=panel })[k] end }
      local function run(n, ...) S = {}; local h = HOOK[n][1]; h[1]({ 0, ... }); h[2](0) end; run("app.ui3110GUI:setupSkillData", ui); run("app.ui3110GUI:setupSkillInfo", ui, panel); run("app.ui3110GUI:updateMemo", ui)
      local function pre(p) return { call=function(_, m) return p end } end; PRE = { pre("Prefab/Menu/Thumbnail/Dante/SkillMovieHolder_D_Abilities.pfb"), pre("Prefab/Menu/Thumbnail/Dante/SkillMovieHolder_D_Trickster.pfb"), pre("Prefab/Menu/Thumbnail/Dante/SkillMovieHolder_D_Gunslinger.pfb") }; local m = { get_field=function() return lst(PRE) end }; run("app.SkillMovieManager:requestReadyPrefab", m); run("app.SkillMovieManager:requestReadyPrefab", m)
    """.replace('FOUR', str(four).lower()).replace('STEP', str(step).lower()).replace('PLAYER', str(player))); return L
order = lambda L: [x.name or (x.mem[0x10] - 0x10) // 1000 + .5 for x in L.eval('ROWS').values()]
L = skills(); expect('Wild Stomp behind the plain shots, Twosome Stomp behind Honeycomb Fire', (order(L), L.eval('N.PossessNum'), L.eval('N.TotalNum'), errors(L)), ([1, 2, 1.5, 3, 4, 4.5, 5], 7, 12, []))
expect('  the ids as they lie in memory', (hex(L.eval('ROWS[3].mem[0x20]')), hex(L.eval('ROWS[3].mem[0x24]')), hex(L.eval('ROWS[3].mem[0x28]'))), ('0x377e78b6', '0x4e4d498e', '0xd876d6b4'))
expect('  names and texts', [x.split('\r\n')[0] for x in L.eval('TEXTS').values()], ['WILD STOMP', 'With Ebony & Ivory equipped:'] * 2); expect('  the page with the clips', [L.eval(f'PRE[{i}]:call("get_Path")').split('/')[-1] for i in (1, 2, 3)], ['PC_SkillMovieHolder_D_Abilities.pfb', 'SkillMovieHolder_D_Trickster.pfb', 'PC_SkillMovieHolder_D_Gunslinger.pfb'])
L = skills(four=False); expect('below level 4: Wild Stomp alone', (order(L), L.eval('N.PossessNum'), L.eval('N.TotalNum')), ([1, 2, 1.5, 3, 5], 5, 12))
expect('switched off, or not Dante: nothing', (order(skills(tune='stomp = false; ride = false')), order(skills(tune='', player=0))), ([1, 2, 3, 4, 5],) * 2)
L = skills(tune=''); expect('Free Ride is no action of the style: not on this page', (order(L), L.eval('N.TotalNum'), errors(L)), ([1, 2, 1.5, 3, 4, 4.5, 5], 12, []))
ABLE = "(function() local t = {}; for i, x in ipairs(ABLE) do t[i] = x.name or string.format('%x', x.mem[0x20]) end return table.concat(t, ' ')..', '..A.PossessNum..' of '..A.TotalNum end)()"
expect('  among the abilities behind Enemy Step', L.eval(ABLE), '6 7 8 b5d97f75 9, 5 of 18'); expect('  without Enemy Step behind Kick Jump', skills(tune='', step=False).eval(ABLE), '6 7 b5d97f75 8 9, 5 of 18'); expect('  switched off: still his, as with any skill that is taken off', skills().eval(ABLE), '6 7 8 b5d97f75 9, 5 of 18')
print('-- Free Ride')
P = 'StyleGunSlinger.Pose'
def onto(x=0.1, z=0.3, yaw=0, foe='', y=2.0, held='true', n=40, before=''):
    """he comes down at 0, 0; the demon's root is at x, z. The stand-in's Hell Caina lies with its hip over its root and its head towards -z"""
    L = game(); L.execute(f'demon({x}, {z}); {foe}; {before}; MOVES.d.yaw = math.rad({yaw}); falls({y}, {n}, {held})'); return L
def ends(L): return list(L.eval('RIDES').values())
L = onto(n=18); expect('it begins in the air, right over it', (L.eval('MOVES.node'), 0 < L.eval('MOVES.d.y') < .5), (P, True)); expect('  it answers like to a shot, neither pushes the other', (L.eval('MOVES.foe.node'), L.eval('MOVES.ignore.dante.demon'), L.eval('MOVES.ignore.demon.dante')), ('Damages.DamageDownFaceUp', 4, 4))
L.execute('rides(6)'); y = math.degrees(L.eval('MOVES.foe.yaw')); expect('down on it, the landing plays', (round(L.eval('MOVES.d.y'), 3), L.eval('MOVES.b'), L.eval('MOVES.i')), (0, 390, 20))
def lies(L):
    """the body as he sees it: its hip (to his left, ahead), and by how many degrees its line is off his"""
    a = L.eval('MOVES.d.yaw'); b = L.eval('MOVES.foe.yaw'); jx, jz = L.eval('MOVES.foe.joints.Hip[1]'), L.eval('MOVES.foe.joints.Hip[3]'); hx, hz = L.eval('MOVES.foe.x') + jx * math.cos(b) + jz * math.sin(b) - L.eval('MOVES.d.x'), L.eval('MOVES.foe.z') - jx * math.sin(b) + jz * math.cos(b) - L.eval('MOVES.d.z'); return round(hx * math.cos(a) - hz * math.sin(a), 2) + 0, round(hx * math.sin(a) + hz * math.cos(a), 2) + 0, round(math.degrees(b + math.radians(171.5) - a)) % 360
expect('  the body: hip 25 cm ahead, in his line, feet first as they were nearer', lies(L), (0, .25, 180)); expect('  held up by us alone', (L.eval('MOVES.took') & 0x1000000000 != 0, L.eval('MOVES.fly') & 2), (True, 2))
expect('  under him nothing takes it away or kills it', (L.eval('reaction(MOVES.foe, "shot", 11)'), L.eval('reaction(MOVES.foe, "sword", 3)'), L.eval('spared(MOVES.foe.hc, "shot")'), L.eval('downloop()')), (0, 0, True, 60.0))
L.execute('RAW = 0; X0, Z0 = MOVES.d.x, MOVES.d.z; while MOVES.i == 20 do rides() end; T0 = MOVES.t; rides(1)'); expect('the push after the landing, the ride on it', L.eval('MOVES.i'), 21)
L.execute('rides(40)'); z = L.eval('MOVES.d.z'); L.execute('rides(1)'); expect('straight on, at full speed: DMC3\'s, by the pace of his run', (round(L.eval('MOVES.d.x'), 3), round(L.eval('MOVES.d.z') - z, 3)), (0, .253)); expect('  its trunk follows the motion, arms and lower legs are limp', L.eval('MOVES.foe.limp()'), 'L_Shin L_Foot Neck Head L_UpperArm L_Forearm L_Hand R_UpperArm R_Forearm R_WeaponHand R_Shin R_Foot'); expect('  dust as with Stinger, sparks as from its own scythe', (L.eval('MOVES.dust')[:35], L.eval('MOVES.sparks')[:16]), ('0-6@9 1-911@9 0-3@9 0-3@13 0-3@17 0', '2-10@9 2-10@14 2')); expect('  sounds: it takes his weight; at the push his leap, a shout, its scythe; the floor again and again', L.eval('(function() local t = {}; for i, x in ipairs(MOVES.sounds) do t[i] = named(x.id):gsub("PL0100_", "")..(x.voice and " (voice)" or "") end return table.concat(t, ", ") end)()'), 'HELL_DOWN_BIG, PL_CMN_STINGER_JUMP, V_ATK_M (voice), EM0000_FX_BIGSCRAPE, PL_MT_SLIDE_L, PL_MT_SLIDE_L, PL_MT_SLIDE_L, PL_MT_SLIDE_L'); expect('  the body with him', lies(L)[:2], (0, .25))
L.execute('stick(90)'); L.execute('rides(5)'); expect('steering: 6 degrees a frame', round(math.degrees(L.eval('MOVES.d.yaw'))), 30); L.execute('rides(15)'); expect('  until it is the stick\'s way', round(math.degrees(L.eval('MOVES.d.yaw'))), 90); expect('  the body turns with him', lies(L), (0, .25, 180))
L.execute('stick(); while MOVES.node == "StyleGunSlinger.Pose" do rides() end'); expect('110 frames, then the leap backwards', (109 <= L.eval('MOVES.t - T0') <= 113, L.eval('MOVES.node')), (True, 'BaseMove.Jump.JumpBack.Normal')); expect('  its numbers: the stomp\'s kick with 80 damage; the leap may kill', (L.eval('MOVES.set.DamageValue'), L.eval('MOVES.set.DamageTypeBlown'), L.eval('MOVES.set.HitBackDir'), L.eval('spared(MOVES.foe.hc, "kick")')), (80.0, 4, 4, False)); expect('  his jumps are back', L.eval('MOVES.fresh'), True)
expect('  it is hit and thrown', L.eval('reaction(MOVES.foe, "kick", 2)'), 4); L.execute('rides(2)'); expect('  the scythe is silent, the leap has its dust, ring and sound', (L.eval('MOVES.hushed'), L.eval('MOVES.dust')[-14:], L.eval('named(MOVES.sounds[#MOVES.sounds-1].id)'), L.eval('named(MOVES.sounds[#MOVES.sounds].id)')), ('EM0000_FX_BIGSCRAPE', ' 0-2@0 0-912@0 '[-14:], 'PL_CMN_ENEMYSTEP', 'PL0100_V_ATK_JOY')); expect('  a ragdoll again', (L.eval('MOVES.foe.rag.f.CurrentBlendWeight'), L.eval('MOVES.foe.rag.f.setStates')), (1, 0)); expect('  DMC3\'s flip in the game\'s own jump, from where he leaves the ground', (L.eval('MOVES.b'), L.eval('MOVES.i'), 5 <= L.eval('MOVES.f') <= 8), (390, 24, True)); expect('  all put back', (L.eval('MOVES.set.DamageValue'), L.eval('MOVES.set.DamageTypeBlown'), L.eval('MOVES.ignore.dante.demon'), len(ends(L))), (80, -1, None, 1)); expect('  errors', errors(L), [])
def shakes(lags, more=''):
    L = onto(n=17, foe=more, **({'x': -.3, 'z': 1.3} if more else {})); L.execute(f'RAW = 0; MOVES.lags = {lags}; stick(40); rides(6)'); worst = 0
    for _ in range(120): L.execute('MOVES.foe.node = "Damages.DownLoopFaceUp"; rides(1)'); x, z, y = lies(L); worst = max(worst, abs(x), abs(z - .25), min(y % 180, 180 - y % 180) / 100)
    assert not errors(L), errors(L); return round(worst, 2)
expect('the body stays under him, also when its joints are a frame late (it went wild in K\'s test)', (shakes('false'), shakes('true')), (0, 0)); expect('  also when its hip isn\'t over its root', shakes('true', 'MOVES.foe.rest = { .4, 0, -1.1 }; MOVES.foe.joints = { Hip={.4,.13,-1.1}, Stomach={.44,.11,-1.38}, Chest={.48,.12,-1.68}, Head={.5,.1,-2} }'), 0)
L = onto(n=60); L.execute('RAW = 0'); turned = 'MOVES.more[1].f.Elements.t[1].f.Rotation.y'; expect('the push: the floor under a sword, turned round, a little behind him', (L.eval(turned), L.eval('MOVES.more[1].f.Elements.t[1].f.Offset.z') < 0, errors(L)), (180, True, []))
L = onto(n=60, before='DANTE.f["<_currentDevilTrigger>k__BackingField"] = 1'); L.execute('MOVES.fires = nil; RAW = 0; rides(3); RAW = 0x20; rides(1)'); expect('the leap in Devil Trigger: Balrog\'s dive kick', (L.eval('MOVES.fires'), errors(L)), ('913@0 ', []))
L = onto(n=60); L.execute('RAW = 0; MOVES.solid = function(x, z) return z > 2 and -4 or 0 end; rides(26); MOVES.dust = nil; rides(8)'); expect('no dust in the air', (L.eval('MOVES.i'), L.eval('MOVES.dust')), (21, None))
def leaps(how, **k): L = onto(n=60, **k); L.execute('RAW = 0; rides(10); MOVES.onleap = function() reaction(MOVES.foe, "kick", 2) end; ' + how + '; for _=1,200 do if MOVES.node ~= "StyleGunSlinger.Pose" then break end rides() end; rides(3)'); assert not errors(L), errors(L); e = ends(L); return len(e) == 1 and ', '.join([*L.eval('LEAPS').values(), *e]), round(L.eval('MOVES.d.z'), 1)
expect('Jump: off at once', leaps('RAW = 0x20; rides(1); RAW = 0')[0], 'Jump, the leap sent it off'); expect('Jump still held from the landing: he stays on', onto(n=75).eval('MOVES.i'), 21)
why, z = leaps('MOVES.walls = function(x, z) return z > 6 end'); expect('a wall: off before it', (why, 4.4 < z < 5), ('a wall, the leap sent it off', True))
why, z = leaps('MOVES.solid = function(x, z) return z > 4 and -20 or 0 end'); expect('a deep drop: rides on, off after 5 m', (why, 4 < z), ('too deep, the leap sent it off', True))
L = onto(n=60); L.execute('RAW = 0; MOVES.solid = function(x, z) return z > 4 and -2 or 0 end; rides(80)'); expect('off a ledge of 2 m: lands and rides on', (L.eval('MOVES.i'), round(L.eval('MOVES.d.y'), 1), round(L.eval('MOVES.foe.y'), 1), errors(L)), (21, -2.0, -2.0, []))
L = onto(n=60); L.execute('RAW = 0; MOVES.solid = function(x, z) return math.max(0, z) * 0.3 end; rides(40)'); expect('up a slope', (abs(L.eval('MOVES.d.y') - L.eval('MOVES.d.z') * .3) < .05, errors(L)), (True, []))
L = onto(n=60); L.execute('RAW = 0; MOVES.b, MOVES.i, MOVES.node = 1, 2, "Damages.Hit"; rides(2)'); expect('he is hit: over, no leap', ('taken off' in ends(L)[0], L.eval('MOVES.leaps'), L.eval('MOVES.ignore.dante.demon')), (True, None, None))
L = onto(n=60); L.execute('RAW = 0; MOVES.foe.node = "Damages.DamageBlown"; rides(2)'); expect('it is taken from under him: over', 'lies no more' in ends(L)[0], True)
L = onto(n=60); L.execute('RAW = 0; rides(3); RAW = 0x20; rides(1); RAW = 0; rides(20)'); expect('the leap misses it: over all the same, numbers back', ('missed' in ends(L)[0], L.eval('MOVES.set.DamageTypeBlown'), errors(L)), (True, -1, []))
L = onto(n=60, before='loadout({2}, {1,0})'); expect('another gun in hand: the motion without Ebony & Ivory', L.eval('MOVES.i'), 23)
L = onto(yaw=180); expect('from the other side: head first', (lies(L)[2], errors(L)), (0, []))
L = onto(n=60, foe='MOVES.foe.node, MOVES.foe.motion, MOVES.foe.frame, MOVES.foe.chest = "Damages.DamageBlownFaceUpLand", 205, 52, { w=0, x=0, y=.7, z=.7 }'); expect('one that has only just landed, on its back', (L.eval('MOVES.foe.node'), L.eval('MOVES.i'), errors(L)), ('Damages.DamageDownFaceUp', 21, []))
for what, k in (('Jump not held', dict(held='false')), ('too far beside it', dict(x=1.5)), ('it stands', dict(foe='MOVES.foe.node = "Locomotions.Walk"')), ('Sin Devil Trigger', dict(before='DANTE.f["<_currentDevilTrigger>k__BackingField"] = 2')), ('switched off', dict(before='CLICK = "Free Ride: Ability to jump on a downed Hell Caina, Antenora, Judecca, Empusa, Red Empusa, Scudo Angelo, Proto Angelo or Baphomet, ride \'em, and spin\'n\'shoot."; MENU(); CLICK = nil'))):
    L = onto(**k); expect('no ride: ' + what, (L.eval('MOVES.node'), errors(L)), ('BaseMove.Wait', []))
G = 'MOVES.foe.node, MOVES.foe.motion, MOVES.foe.frame, MOVES.foe.chest = "Damages.GetUpFace%s", %d, %d, { w=0, x=0, y=.7, z=%s }'
for what, a, want in (('on its back, 5 frames into getting up', ('Up', 602, 5, '.7'), 'Damages.DamageDownFaceUp'), ('on its front', ('Down', 502, 12, '-.7'), 'Damages.DamageDownFaceDown'), ('too late', ('Up', 602, 30, '.7'), None)):
    L = onto(n=30, foe=G % a); expect('getting up: ' + what, (L.eval('MOVES.foe.node') if want else L.eval('MOVES.node'), ends(L) + errors(L)), (want or 'BaseMove.Wait', []))
print('-- the spin')
print("-- Devil Sword Dante's swords about him")
def trails(rule):                                        # one of them, moved as FollowAction does it; how far behind him it is, frame by frame
    L = onto(n=45); L.execute("""SWORD = { x=MOVES.d.x, y=1, z=MOVES.d.z }; GAPS = {}; local H = HOOK["app.fsm2.player.pl0100.weapon.wp01_006.FollowAction:update"][1]
      local w = { call=function(_, k, v) if k == "get_position" then return SWORD end; assert(k == "set_position"); SWORD = { x=v.x, y=v.y, z=v.z } end }; local act = { get_field=function(_, k) assert(k == "<cachedWeapon>k__BackingField"); return w end }
      for i = 1, 70 do rides(1); if %s then H[1]({ 0, act }) end; local d = MOVES.d; SWORD.x, SWORD.z = SWORD.x + 0.08 * (d.x - SWORD.x), SWORD.z + 0.08 * (d.z - SWORD.z); GAPS[i] = math.sqrt((d.x - SWORD.x)^2 + (d.z - SWORD.z)^2) end""" % rule); return list(L.eval('GAPS').values()), errors(L), L
G, E, L = trails('true'); expect('on the ride they trail as far as in his run (1.15 m)', (round(max(G), 1), round(G[-1], 1), E), (1.1, 1.1, [])); G = trails('false')[0]; expect("  the game's own rule alone lets them fall back", G[-1] > 2.5, True)
L.execute('RAW = 0; rides(3); RAW = 0x20; rides(1); RAW = 0; rides(3); for _, h in ipairs(HOOK["app.fsm2.player.pl0100.weapon.wp01_006.FollowAction:update"]) do h[1]({ 0, { get_field=function() error("touched") end } }) end'); expect('  after the leap they are left to the game', (list(L.eval('LEAPS').values()), errors(L)), (['Jump'], []))

def spin(more='', n=60, **k): L = onto(n=n, **k); L.execute(more + '; RAW = 0; for _=1,99 do if MOVES.i % 2 == 1 then break end rides() end; rides(5); RAW = 0x40; rides(1); RAW = 0; T1 = MOVES.t; Y1 = math.deg(MOVES.d.yaw); while MOVES.i ~= 25 and MOVES.t - T1 < 40 do rides() end; T2 = MOVES.t'); return L
L = spin(); expect('Shoot pressed too early counts: it begins 29 frames into the ride', (L.eval('T2 - T1') > 8, L.eval('MOVES.i')), (True, 25))
L.execute('X = MOVES.d.x; rides(7)'); expect('he turns to his right, 28 frames a round, the body with him, the way goes on', (-103 <= math.degrees(L.eval('MOVES.d.yaw')) <= -89, lies(L), round(L.eval('MOVES.d.x - X'), 3), errors(L)), (True, (0, .25, 180), 0, []))
L.execute('for _=1,99 do if MOVES.i ~= 25 then break end rides() end'); expect('60 frames of shots, then he pushes once more', (59 <= L.eval('MOVES.t - T2') <= 61, L.eval('MOVES.i')), (True, 21)); S = [(x.t - L.eval('T2'), x.left, round(x.way), x.spares, x.whom) for x in L.eval('MOVES.spun').values()]
expect('  nine: right, left, right, left', ([x[0] - S[0][0] for x in S], ''.join('RL'[x[1]] for x in S)), ([0, 6, 13, 20, 28, 34, 41, 48, 56], 'RLRLRLRLR')); expect('  nobody there: straight on, where the barrel points; never into the one under him', ([x[2] for x in S[:4]], {x[3] for x in S}, {x[4] for x in S}), ([1, 92, -82, 1], {'demon'}, {0}))
L.execute('rides(24)'); expect('  84 frames: he looks ahead again', (round(math.degrees(L.eval('MOVES.d.yaw')), 2) + 0, L.eval('MOVES.node'), lies(L)), (0, 'BaseMove.Jump.JumpBack.Normal', (0, .25, 180))); expect('  the sound of a plain shot, one from each gun, not the bullet\'s own', (L.eval('MOVES.bangs'), {x.se for x in L.eval('MOVES.spun').values()}), ('IEIEIEIEI', {False}))
expect('  the clock ran on, as in DMC3: off at once', (L.eval('MOVES.t - T1') <= 100, L.eval('MOVES.node'), errors(L)), (True, 'BaseMove.Jump.JumpBack.Normal', []))
L = spin(before='DANTE.f["<_currentDevilTrigger>k__BackingField"] = 1'); L.execute('rides(85); T3 = MOVES.t; stick(30); rides(8)'); expect('in Devil Trigger the clock stands still in it; then he steers', round(math.degrees(L.eval('MOVES.d.yaw'))), 30); L.execute('RAW = 0x40; rides(3); RAW = 0; for _=1,200 do if MOVES.node ~= "StyleGunSlinger.Pose" then break end rides() end'); expect('  a second one there is not', (74 <= L.eval('MOVES.t - T3') <= 83, L.eval('#MOVES.spun'), errors(L)), (True, 9, []))
def glides(more, y=4.0, vx=0): L = game(); L.execute('demon(0, 0); DANTE.f["<_currentDevilTrigger>k__BackingField"] = 1; ' + more + f'; MOVES.ground = false; MOVES.node = "BaseMove.Fall"; MOVES.d.y = {y}; RAW = 0x20; for _=1,10 do MOVES.glide = MOVES.glide + 1; MOVES.d.y = MOVES.d.y - .05; MOVES.d.x = MOVES.d.x + {vx}; both(1) end'); assert not errors(L), errors(L); return L.eval('MOVES.glide') > 5
expect('Jump held in Devil Trigger: no glide over a demon he can ride, or on the way to it; else the game\'s own', (glides(''), glides('MOVES.d.x = -3', vx=.1), glides('MOVES.d.x = -3'), glides('MOVES.d.x = -3', vx=-.1), glides('MOVES.foe.node = "Locomotions.Walk"')), (False, False, True, True, True))
L = spin(); L.execute('MOVES.flashes = {}; for _=1,40 do DANTE.f["<currentStyle>k__BackingField"] = 1; rides(1) end'); expect('the big flash outside Gunslinger, too', (len(L.eval('MOVES.flashes')) >= 4, flashes(L)), (True, {4}))
L = spin(before='NEAR = demon(5, 12, nil, true); FAR = demon(8, 20, nil, true); BACK = demon(0, -20, nil, true)'); L.execute('rides(4)'); a = L.eval('MOVES.spun[1]'); expect('at the nearest within 45 degrees of the barrel', (L.eval('MOVES.spun[1].whom == MOVES.all[3].work'), 20 < a.way < 90, errors(L)), (True, True, [])); expect('  50 damage, whatever the bullet has; others keep theirs', (L.eval('harm(MOVES.spun[1].hc, 6)'), L.eval('harm(obj("app.HitController", {}, {}), 6)')), (50, 6)); L.execute('CLOCK = CLOCK + 3'); expect('  the bullet is forgotten after two seconds', L.eval('harm(MOVES.spun[1].hc, 6)'), 6)
print('-- the spin with Coyote-A')
def guns(first='1, 0', more='', **k): L = onto(n=60, before=f'loadout({{2}}, {{{first}}}); coyote(); DANTE.f["<currentWeaponL>k__BackingField"] = {first.split(",")[0]}; ' + more, **k); L.execute('RAW = 0; rides(5); RAW = 0x40; rides(1); RAW = 0; while MOVES.i % 10 ~= 6 and MOVES.t < 400 do rides() end; T2 = MOVES.t'); return L
L = guns(); expect('Shoot: Fireworks, the gun twirls from its frame 3 on, too', (L.eval('MOVES.i'), L.eval('MOVES.twirl') is not None, L.eval('MOVES.changed')), (26, True, None))
L.execute('rides(7)'); expect('  in step with his arms, put right once', (L.eval('MOVES.twirl - MOVES.f'), L.eval('MOVES.synced')), (3, 1)); expect('  he turns as with Ebony & Ivory, the body with him', (-103 <= math.degrees(L.eval('MOVES.d.yaw')) <= -89, lies(L)), (True, (0, .25, 180))); expect('  his gun can\'t be changed in it', L.eval('MOVES.took') & 0x800, 0x800)
L.execute('for _=1,99 do if MOVES.i ~= 26 then break end rides() end'); S = [(round(x.f), round((x.way + 180) % 360 - 180), x.spares, round(x.far, 2)) for x in L.eval('MOVES.blasts').values()]
expect('  five blasts on Capcom\'s beat', [x[0] for x in S], [6, 19, 33, 44, 58]); expect('  nobody there: where the barrel points, to both sides of the way and ahead', [x[1] for x in S], [-75, 62, -37, -16, -22]); expect('  every pellet spares the one under him, begins a metre before his chest; the pad shakes', ({x[2] for x in S}, {x[3] for x in S}, L.eval('MOVES.shakes')), ({2}, {1.0}, 5))
expect('  after 84 frames the clock has run out: off, looking ahead', (82 <= L.eval('MOVES.t - T2') <= 86, L.eval('MOVES.node'), round(math.degrees(L.eval('MOVES.d.yaw')), 2) + 0), (True, 'BaseMove.Jump.JumpBack.Normal', 0)); expect('  its voice and sounds (the stand-in\'s hash takes GUN_PUTAWAY03 for that scrape)', [x for x in L.eval('(function() local t = {}; for i, x in ipairs(MOVES.sounds) do t[i] = named(x.id)..(x.voice and "!" or "") end return table.concat(t, " ") end)()').replace('PL0100_', '').split() if 'WP01' in x or 'SCRAPE3' in x or 'FIRE' in x], ['V_SP_ATK_FIREWORKS!', 'EM0001_FX_COUNTER_SCRAPE3', 'MVMT_WP01_003_TURN_COYOTE1', 'MVMT_WP01_003_TURN_COYOTE2', 'MVMT_WP01_003_PUTAWAY_COYOTE']); expect('  errors', errors(L), [])
L = guns(more='DANTE.f["<_currentDevilTrigger>k__BackingField"] = 1'); L.execute('rides(86)'); expect('in Devil Trigger: on where the push has got to, with empty hands', (L.eval('MOVES.i'), 24 <= L.eval('MOVES.f') <= 28), (23, True)); L.execute('RAW = 0x40; rides(3); RAW = 0; choose(0); rides(3); RAW = 0x40; rides(3); RAW = 0'); expect('  no second spin, with another gun neither', (L.eval('MOVES.i'), L.eval('#MOVES.blasts'), errors(L)), (21, 5, []))
L = guns(more='NEAR = demon(-6, 10, nil, true)'); L.execute('rides(60)'); a = [round(x.way) for x in L.eval('MOVES.blasts').values()]; expect('each at the nearest within 45 degrees of its barrel, the others straight on', (a, errors(L)), ([-58, 62, -37, -16, -22], []))
L = guns('0, 1', 'choose(1)'); expect('another gun chosen during the ride: in his hands at once, Shoot is its spin', (L.eval('MOVES.changed'), L.eval('MOVES.i'), errors(L)), ('0>1 ', 26, []))
L = onto(n=60, before='loadout({2}, {1, 0}); coyote(); DANTE.f["<currentWeaponL>k__BackingField"] = 1'); L.execute('RAW = 0; rides(5); F = MOVES.f; choose(0); rides(1)'); expect('  the ride goes on in the same frame', (L.eval('MOVES.i'), abs(L.eval('MOVES.f - F')) <= 1), (21, True)); L.execute('RAW = 0x40; rides(30); RAW = 0'); expect('  and Ebony & Ivory spin as ever', (L.eval('MOVES.i'), errors(L)), (25, []))
L = guns(foe='antenora(true)'); expect('on Hell Antenora her own motion', (L.eval('MOVES.i'), errors(L)), (46, []))
print('-- the spin with Kalina Ann')
def kalina(gun=2, more='', n=60, **k): L = onto(n=n, before=f'loadout({{2}}, {{{gun}, 0, 1}}); DANTE.f["<currentWeaponL>k__BackingField"] = {gun}; coyote(); ' + more, **k); return L
L = kalina(n=40); expect('it is on his shoulder by the time he pushes off: his landing with it, its sounds', (L.eval('MOVES.i'), L.eval('MOVES.clanks')), (27, 'WSH3@1 HYS2@4 READY@18 ')); L.execute('RAW = 0; rides(12)'); expect('  he rides with it', (L.eval('MOVES.i'), errors(L)), (28, []))
fire = 'RAW = 0; rides(5); RAW = 0x40; rides(1); RAW = 0; while MOVES.i % 10 ~= 9 and MOVES.t < 400 do rides() end; T2 = MOVES.t; '
L = kalina(more='A = demon(3, 20, nil, true); B = demon(-4, 14, nil, true); C = demon(0, -40, nil, true); D = demon(1, -9, nil, true); D.wall = true'); L.execute(fire + 'MOVES.sounds = {}; rides(60)'); S = list(L.eval('MOVES.missiles').values())
expect('Shoot: six missiles, every 8 frames, while he turns', (L.eval('MOVES.i'), [round(x.f) for x in S], sorted({round((b.way - a.way + 180) % 360 - 180) for a, b in zip(S, S[1:])})), (29, [5, 13, 21, 29, 37, 45], [-103])); expect('  one after the other at everyone within 30 m, the nearest first; not through a wall, not the one under him', [L.eval('function(w) return w == B.work and "B" or w == A.work and "A" or "?" end')(x.at) for x in S], list('BABABA'))
S[0].burst(); expect('  missile and explosion spare the one under him', list(S[0].spares.values()), ['via.Quaternion, ', '']); expect('  his voice', L.eval('MOVES.shakes'), 6)
L.execute('for _=1,99 do if MOVES.node ~= "StyleGunSlinger.Pose" then break end rides() end; T3 = MOVES.t; rides(12)'); S[1].burst(); expect('  84 frames, then off; missiles on their way and explosions after the ride spare nobody', (82 <= L.eval('T3 - T2') <= 86, len(S[1].spares), all(x.free for x in S), errors(L)), (True, 1, True, []))
L = kalina(more='DANTE.f["<_currentDevilTrigger>k__BackingField"] = 1'); L.execute(fire + 'rides(90)'); expect('nobody there: straight on; in Devil Trigger he rides on with it on his shoulder', (L.eval('#MOVES.missiles'), L.eval('MOVES.missiles[1].at'), L.eval('MOVES.i'), errors(L)), (6, None, 28, []))
L = kalina(4, more='A = demon(3, 20, nil, true); B = demon(-4, 14, nil, true)'); expect('both: landing and ride with one on each shoulder, their sounds', (L.eval('MOVES.i'), L.eval('MOVES.clanks')), (228, '01@0 CATCH2@4 KAMAE2@15 ')); L.execute(fire + 'rides(60)'); S = list(L.eval('MOVES.missiles').values())
expect('  nine missiles, every 6 frames, left and right in turn, one after the other at everyone', (L.eval('MOVES.i'), [round(x.f) for x in S], [x.half for x in S], [L.eval('function(w) return w == B.work and "B" or w == A.work and "A" or "?" end')(x.at) for x in S], {x.id for x in S}, errors(L)), (229, list(range(4, 53, 6)), [1, 0] * 4 + [1], list('BABABABAB'), {77}, []))
L = kalina(3); L.execute(fire); expect('the second one alone, too', (L.eval('MOVES.i'), errors(L)), (29, []))
L = onto(n=60, before='loadout({2}, {0, 2})'); L.execute('RAW = 0; rides(40); MOVES.clanks = nil; choose(2); RAW = 0x40; rides(1); RAW = 0; T1 = MOVES.t; X = MOVES.i; while MOVES.i ~= 29 and MOVES.t - T1 < 60 do rides() end'); expect('changed to on the ride: it goes up, the missiles wait for that', (L.eval('X'), 13 <= L.eval('MOVES.t - T1') <= 16, L.eval('MOVES.clanks'), errors(L)), (28, True, L.eval('MOVES.clanks'), []))
L = onto(n=60, before='loadout({2}, {0, 2})'); L.execute('RAW = 0; for _=1,200 do if MOVES.i == 21 and MOVES.f >= 106 then break end rides() end; choose(2); RAW = 0x40; rides(1); RAW = 0; rides(20)'); expect('  also when the time runs out meanwhile', (L.eval('MOVES.i'), errors(L)), (29, []))
print('-- the spin with Dr Faust')
def faust(more='', n=60, **k): return onto(n=n, before='loadout({2}, {5, 0}); DANTE.f["<currentWeaponL>k__BackingField"] = 5; coyote(); ' + more, **k)
shoot = 'RAW = 0; rides(5); RAW = 0x40; rides(1); RAW = 0; while MOVES.i ~= 226 and MOVES.t < 400 do rides() end; T2 = MOVES.t; '
L = faust(); expect('he rides with empty hands, the hat on his head', L.eval('MOVES.i'), 23); L.execute(shoot); expect('Shoot: Mad Hatter', (L.eval('MOVES.i'), L.eval('MOVES.thrown')), (226, None)); L.execute('rides(36)')
expect('  the hat leaves his hand in frame 33, spares the one under him', (round(L.eval('MOVES.thrown.f')), L.eval('MOVES.thrown.spares')), (33, True)); L.execute('G1 = MOVES.thrown.path[1]; for _=1,99 do if MOVES.i ~= 226 then break end rides() end'); H = [(p.r, math.hypot(p.mx, p.mz)) for p in L.eval('MOVES.thrown.path').values()]
expect('  its circle goes with him, 4.5 m wide, 45 frames as with Capcom', (max(x[1] for x in H) < .3, 4.4 <= max(x[0] for x in H) < 4.8, 44 <= len(H) <= 46), (True, True, True)); expect('  back before the spin is over: 84 frames, then the clock has run out', (L.eval('MOVES.thrown.life'), 82 <= L.eval('MOVES.t - T2') <= 86, L.eval('MOVES.node')), (0, True, 'BaseMove.Jump.JumpBack.Normal'))
expect('  its sounds', L.eval('MOVES.clanks'), 'ON@0 SIZER_THROW@1 CATCH@77 ON2@81 '); expect('  errors', errors(L), [])
L = faust(more='MOVES.hat.shell = obj("Shell", {}, {}); GONE = 1; MOVES.hat.shell.read_qword = function() return GONE end'); L.execute('RAW = 0; rides(40); RAW = 0x40; rides(1); RAW = 0; rides(20)'); expect('the hat is out already: Shoot does nothing', (L.eval('MOVES.i'), L.eval('MOVES.thrown')), (23, None)); L.execute('GONE = 0; rides(5)'); expect('  nor later by itself', L.eval('MOVES.i'), 23); L.execute('MOVES.hat.shell = nil; RAW = 0x40; rides(1); RAW = 0; rides(5)'); expect('  once it is back, he has his spin still', (L.eval('MOVES.i'), errors(L)), (226, []))
L = faust(); L.execute(shoot + 'rides(45); RAW = 0x20; rides(1); RAW = 0; LEAPS = MOVES.leaps; rides(8); MOVES.d.x = MOVES.d.x + 3; rides(2)'); p = list(L.eval('MOVES.thrown.path').values())[-1]; expect('Jump with the hat out: he leaps off, its circle stays with him, it may hit the ridden one now', (L.eval('LEAPS'), round(math.hypot(p.mx, p.mz), 2) < .3, L.eval('MOVES.thrown.spares')), (1, True, False)); L.execute('rides(60)'); expect('  and it comes back', (L.eval('MOVES.thrown.life'), errors(L)), (0, []))
print('-- a ride without an end')
LONG = 'CLICK = "Wild Ride: No time limit, unlimited spins, jump to end it."; MENU(); CLICK = nil; '
L = spin(before=LONG); L.execute('N = 0; M = 0; for _=1,1000 do local i, f = MOVES.i, MOVES.f; if i == 21 then M = math.max(M, f) end; rides() end'); expect('1000 frames on he still rides, his motion never at its end', (L.eval('MOVES.i'), 130 <= L.eval('M') <= 133, L.eval('MOVES.leaps')), (21, True, None))
L.execute('RAW = 0x40; rides(1); RAW = 0; rides(3)'); expect('  a second spin', L.eval('MOVES.i'), 25); L.execute('rides(100); RAW = 0x40; rides(1); RAW = 0; rides(3)'); expect('  and a third', L.eval('MOVES.i'), 25); L.execute('rides(100); RAW = 0x20; rides(1)'); expect('  Jump ends it', (L.eval('MOVES.leaps'), errors(L)), (1, []))
L = spin(before=LONG); L.execute('rides(300); ' + LONG + 'RAW = 0; rides(2)'); expect('  switched off on the way: the time is up', (L.eval('MOVES.leaps') is not None, errors(L)), (True, []))
L = spin(); L.execute('rides(9); MOVES.dust = nil; rides(1); RAW = 0x20; rides(1)'); expect('Jump ends it: the leap looks the way he rode', (round(math.degrees(L.eval('MOVES.d.yaw')), 3), lies(L), L.eval('MOVES.leaps'), errors(L)), (0, (0, .25, 180), 1, []))
def cut(L, n):      # where a copy of the sparks comes out, as seen from the demon's root; which way it flies (its own way is its left) against Dante's: 180 is back
    el = f'MOVES.foe.more[0].f.Elements.t[{n}].f'; t = L.eval(el + '.Rotation.y'); return round(L.eval(el + '.Offset.x'), 2) + 0, round(L.eval(el + '.Offset.z'), 2) + 0, round(math.degrees(L.eval('MOVES.foe.yaw - MOVES.d.yaw')) + t + 90) % 360
def her(L, lies_, a=None): a = L.eval('MOVES.d.yaw'); h = L.eval('MOVES.foe.x') - L.eval('MOVES.d.x'), L.eval('MOVES.foe.z') - L.eval('MOVES.d.z'); return round(h[0] * math.cos(a) - h[1] * math.sin(a), 2) + 0, round(h[0] * math.sin(a) + h[1] * math.cos(a), 2) + 0, round(math.degrees(L.eval('MOVES.foe.yaw') - a) + lies_) % 360
for front, first, hip, line, at in (('false', 30, .12, 171.6, 0), ('false', 30, .12, 171.6, 180), ('true', 40, -.05, 4, 0), ('true', 40, -.05, 4, 180)):
    print('-- Hell Antenora on her', 'front' if front == 'true' else 'back', 'turned by', at); L = onto(n=40, foe=f'antenora({front}); MOVES.foe.yaw = math.rad({at})'); expect('he lands with her own motion', (L.eval('MOVES.node'), L.eval('MOVES.i')), (P, first))
    L.execute('RAW = 0; rides(8)'); want = 0 if front == 'true' or at == 180 else 180; expect('  the way she lies under him: her hip, her line (on her front always head first)', her(L, line), (0, hip, want)); expect('  he is down', abs(L.eval('MOVES.d.y')) < .005, True)
    L.execute(f'for _=1,99 do if MOVES.i ~= {first} then break end rides() end; rides(40)'); expect('  he rides', L.eval('MOVES.i'), first + 1); expect('  limp: her arms with the blades, neck, lower legs; her hip is held, though it is body 0', L.eval('MOVES.foe.limp()'), 'L_Shin L_Foot Neck_Middle L_UpperArm L_Forearm L_WeaponHand R_UpperArm R_Forearm R_WeaponHand R_Shin R_Foot')
    expect('  sparks: one for each blade, every 4 frames', L.eval('MOVES.sparks')[:32], '0-916@9 0-917@9 0-916@13 0-917@1'); k = 1 if front == 'true' else -1
    expect('  at the tips of her blades, flying back', [cut(L, n) for n in (1, 2)], [(.7, round(.8 * k + 1.33, 2), 180), (-.7, round(.4 * k + 1.33, 2), 180)])
    names = L.eval('(function() local t = {}; for i, x in ipairs(MOVES.sounds) do t[i] = named(x.id) end return table.concat(t, " ") end)()').split(); expect('  both scrapes of hers', [x for x in names if 'SCRAPE' in x], ['EM0001_FX_COUNTER_SCRAPE1', 'EM0001_FX_COUNTER_SCRAPE3'])
    L.execute('RAW = 0x40; rides(1); RAW = 0; rides(4)'); expect('  the spin on her', L.eval('MOVES.i'), first + 5); L.execute('for _=1,199 do if MOVES.node ~= "StyleGunSlinger.Pose" then break end rides() end'); expect('  and off', (L.eval('MOVES.node'), errors(L)), ('BaseMove.Jump.JumpBack.Normal', []))
for kind, at, far in (('0600', 0, 1.82), ('0600', 180, 1.82), ('0601', 0, 2.79)):
    print('-- Angelo', kind, 'turned by', at); L = onto(n=40, foe=f'angelo("app.Em{kind}"); MOVES.foe.yaw = math.rad({at})'); expect('he lands with the motion for the Angelos', (L.eval('MOVES.node'), L.eval('MOVES.i')), (P, 50))
    L.execute('RAW = 0; rides(8)'); expect('  over his waist, or his shoulder blades with the feet ahead', her(L, 7.6), (0, .27, 180) if at else (0, -.1, 0)); L.execute('for _=1,99 do if MOVES.i ~= 50 then break end rides() end; rides(40)'); expect('  he rides', L.eval('MOVES.i'), 51)
    expect('  limp', L.eval('MOVES.foe.limp()'), 'L_Shin L_Foot L_UpperArm L_Forearm L_WeaponHand R_UpperArm R_Forearm R_WeaponHand R_Shin R_Foot'); expect('  one blade, its sparks at the tip', (L.eval('MOVES.sparks')[:16], cut(L, 1)), ('0-916@9 0-916@12', (round(-.34 + (.16 if kind == '0600' else 0), 2), round(1.37 + far, 2), 180)))
    names = L.eval('(function() local t = {}; for i, x in ipairs(MOVES.sounds) do t[i] = named(x.id) end return table.concat(t, " ") end)()').split(); expect('  its own fall, no scrapes', [x for x in names if 'SCRAPE' in x or 'DOWN' in x], ['EM0600_EM0601_MT_DOWN_COM'])
    L.execute('for _=1,199 do if MOVES.node ~= "StyleGunSlinger.Pose" then break end rides() end'); expect('  and off', (L.eval('MOVES.node'), errors(L)), ('BaseMove.Jump.JumpBack.Normal', []))
HELL = "(function() local t = {}; for i, x in ipairs(MOVES.sounds) do t[i] = named(x.id) end return table.concat(t, ' ') end)()"
TAIL = 'Neck2 Head L_UpperArm L_Forearm R_UpperArm R_Forearm L_Shin L_Foot R_Shin R_Foot Tail_00 Tail_02 Tail_04 Tail_06'
for kind, front, first, hip, line, limp in (('0002', 'true', 100, -.15, 1.3, 'R_Shin L_Shin Neck Head R_UpperArm R_WeaponHand L_UpperArm L_WeaponHand'), ('0100', 'false', 60, -.5, 163.2, None), ('0100', 'true', 70, -.4, .8, None), ('0102', 'false', 80, -.35, 163.2, None), ('0102', 'true', 90, -.4, .8, None), ('0300', 'false', 110, -.45, 190.8, TAIL), ('0300', 'true', 120, -.35, 5.2, TAIL)):
    for at in (0, 180):
        print('--', {'0002': 'Hell Judecca', '0100': 'Empusa', '0102': 'Red Empusa', '0300': 'Baphomet'}[kind], 'on the', 'front' if front == 'true' else 'back', 'turned by', at); L = onto(n=40, foe=f'hell("app.Em{kind}", {front}); MOVES.foe.yaw = math.rad({at})'); expect('he lands with the motion for her', (L.eval('MOVES.node'), L.eval('MOVES.i')), (P, first))
        L.execute('RAW = 0; rides(8)'); expect('  her hip, her line: always head first', her(L, line), (0, hip, 0)); L.execute(f'for _=1,99 do if MOVES.i ~= {first} then break end rides() end; rides(40)'); expect('  he rides', L.eval('MOVES.i'), first + 1)
        expect('  limp', L.eval('MOVES.foe.limp()'), limp or 'Neck Head L_UpperArm L_Forearm R_UpperArm R_Forearm L_WUpperArm L_WForearm L_Shin L_Foot'); names = L.eval(HELL).split(); jud = kind == '0002'
        expect('  her fall; sparks only from blades', ([x for x in names if 'SCRAPE' in x or 'DOWN' in x], L.eval('MOVES.sparks ~= nil')), ([{'0002': 'EM0002_MT_DOWN', '0300': 'EM0300_MVMT_DOWN_HEAD'}.get(kind, 'EM0100_MT_DOWN_COM')], jud))
        if jud: expect('  at the tips', [cut(L, n) for n in (1, 2)], [(1.41, 3.68, 180), (-1.14, 4.18, 180)])
        L.execute('for _=1,199 do if MOVES.node ~= "StyleGunSlinger.Pose" then break end rides() end'); expect('  and off', (L.eval('MOVES.node'), errors(L)), ('BaseMove.Jump.JumpBack.Normal', []))
for what, node, id, w, want in (('thrown on his back he rolls over: his front', 'DamageBlownFaceUpLand', 205, '{ w=1, x=0, y=0, z=0 }', 121), ('felled backwards: his back', 'CollapseFaceUp', 600, '{ w=0, x=1, y=0, z=0 }', 111)):      # which side is up shows in his chest's Y
    L = onto(n=60, foe=f'hell("app.Em0300", true); MOVES.foe.node, MOVES.foe.motion, MOVES.foe.frame, MOVES.foe.chest = "Damages.{node}", {id}, 130, {w}'); expect('Baphomet, ' + what, (L.eval('MOVES.i'), errors(L)), (want, []))
print('-- the leap off a Judecca')
def off(what, dt=False, kind='app.Em0002', then='', held=0):      # held: Jump stays down after the leap
    L = onto(n=60, foe=f'angelo("{kind}")' if kind == 'app.Em0601' else f'hell("{kind}", true)', before='DANTE.f["<_currentDevilTrigger>k__BackingField"] = 1' if dt else '')
    L.execute('MOVES.onleap = function() ' + what + ' end; RAW = 0; rides(70); RAW = 0x20; rides(1); RAW = ' + ('0x20' if held else '0') + '; ' + then); return L
HIT = 'GAVE = reaction(MOVES.foe, "kick", -1); SIZE = MOVES.set.BlownTransType'
for dt, kind, size, part in ((False, 'app.Em0002', 1, .83), (True, 'app.Em0002', 1, 1), (False, 'app.Em0100', 0, 1), (True, 'app.Em0100', 2, 1), (False, 'app.Em0300', 0, 1), (True, 'app.Em0300', 2, 1), (False, 'app.Em0601', 0, .79), (True, 'app.Em0601', 0, 1)):
    L = off(HIT, dt, kind, 'rides(2); MOVES.foe.node = "Damages.DamageBlown"; rides(3)'); expect('%s%s: thrown, the size of the flight, the part of it' % (kind, ' in Devil Trigger' if dt else ''), (L.eval('GAVE'), L.eval('SIZE'), round(L.eval('scaled(MOVES.foe, 1.0)'), 2), errors(L)), (4, size, part, []))
L = off(HIT, then='rides(2); local at = MOVES.foe; at.node, at.motion = "Damages.DamageBlown", 200; rides(20); at.node, at.motion = "Damages.DamageBlownFaceDownLand", 202; rides(1); Z = at.z; for _ = 1, 49 do at.z = at.z + .1; rides(1) end'); expect('  her landing slides 4.9 m, 2.5 are left', (abs(L.eval('MOVES.foe.z - Z') - 2.5) < .12, errors(L)), (True, []))
L = onto(n=60, foe='hell("app.Em0002", true)'); L.execute('MOVES.onleap = function() ' + HIT + ' end; RAW = 0; rides(70); RAW = 0x20; rides(90)'); expect('Jump held through the leap, she still lies there: no new ride', (len(ends(L)), L.eval('MOVES.node') == P, errors(L)), (1, False, []))
L = onto(n=60, foe='antenora(true); MOVES.foe.blade = { 0, 1, 0 }'); L.execute('rides(60)'); expect('a blade that points up makes no sparks', (L.eval('MOVES.sparks'), errors(L)), (None, []))
L = onto(foe='MOVES.foe.e.get_type_definition = function() return { get_full_name=function() return "app.Em0200" end } end'); expect('no ride: a Riot', L.eval('MOVES.node'), 'BaseMove.Wait')
L = onto(n=60); L.execute('RESET()'); expect('scripts reset: the lists as before', L.eval('MOVES.ignore.dante.demon'), None)

print('-- what the ridden body rams')
def rams(others, n=70, more=''): L = onto(n=60, before=others); L.execute('MOVES.onleap = function() reaction(MOVES.foe, "kick", 2) end; RAW = 0; ' + more + f'; for _=1,{n} do if MOVES.node ~= "StyleGunSlinger.Pose" then break end rides() end; rides(3)'); assert not errors(L), errors(L); return L
L = rams('A = demon(0.4, 6, nil, true); A.node = "Locomotions.Walk"; B = demon(-0.5, 9, nil, true); C = demon(3, 8, nil, true)', 45); expect('each one in the way is hit once, the ride goes on through them', (len(who(L)), same(L, 1, 'A'), same(L, 2, 'B'), L.eval('MOVES.i'), L.eval('MOVES.d.z') > 9), (2, True, True, 21, True))
g = lambda n: L.eval(f'MOVES.struck[1].f.AttackUserData.f.{n}'); expect('  50 damage, else as the kicked body does', tuple(map(g, ('DamageValue', 'DamageTypeBlown', 'DamageTypeLean', 'HitBackDir', 'HitStopTime'))), (50.0, 4, 2, 7, 0.0)); expect("  Balrog's stay as they were", (L.eval('MOVES.set.DamageValue'), L.eval('MOVES.set.HitBackDir')), (80, 7)); expect('  Dante\'s half of the hit', (L.eval('MOVES.struck[1].f.AttackCollidable'), L.eval('MOVES.struck[1].f.AttackHitController == MOVES.struck[1].f.AttackOwnerHitController')), ('his leg', True)); expect('  they don\'t hold him up', (L.eval('MOVES.ignore.dante.other2'), L.eval('MOVES.ignore.demon.other2')), (4, 4))
for what, how in (('a boss', 'A.boss = true'), ('one that only flinches', 'A.act = 2'), ('a guard', 'A.act = false')):
    L = rams('A = demon(0, 9, nil, true); A.node = "Locomotions.Walk"; ' + how); expect(what + ': he leaps off before it', (list(L.eval('LEAPS').values()), 'the leap sent it off' in ends(L)[0], 7 < L.eval('MOVES.d.z') < 9, L.eval('MOVES.ignore.dante.other2')), (['one stands it'], True, True, None))
L = rams('A = demon(0, 9, nil, true); A.act = 1; A.node = "Damages.DownLoopFaceUp"', 45); expect('one that lies is no wall', (len(who(L)), L.eval('MOVES.i')), (1, 21))
L = rams('A = demon(0, 9, nil, true)', 120); expect('over: all as before', (len(who(L)), ends(L), L.eval('MOVES.ignore.dante.other2')), (1, ['the leap sent it off'], None))

print('-- the kick is for the one under him')
OTHER = 'MOVES.ignore.dante.other2'
L, hit = stomp(0, 'straight = true'); L.execute('A = demon(0, 40, nil, true); MOVES.ignore.dante.other2 = 4'); L.execute(ON); L.execute(KICKING); a = L.eval(OTHER); L.eval('reaction(MOVES.foe, "kick", 4)'); L.execute('both(60)'); expect('stomp: whoever stands near is left alone by it until it is over', (a, L.eval(OTHER), errors(L)), (6, 4, []))
L = onto(n=60, before='A = demon(0, -3, nil, true)'); L.execute('MOVES.onleap = function() DURING = MOVES.ignore.dante.other2; reaction(MOVES.foe, "kick", 2) end; RAW = 0; rides(5); RAW = 0x20; rides(1); RAW = 0; rides(3)'); expect('ride: the same with the leap', (L.eval('DURING'), L.eval(OTHER), errors(L)), (2, None, []))
print('-- demons in Devil Trigger')
RAGE = '%s.sys:write_qword(0x10, 0x401)'
L, hit = stomp(0, 'straight = true'); L.execute(ON); L.execute(RAGE % 'MOVES.foe'); L.execute(KICKING); expect('the one under the boot is thrown all the same', (L.eval('MOVES.set.DmgReactionValue'), L.eval('reaction(MOVES.foe, "kick", -1)')), (300, 4))
L = fly('A = demon(0.3, 5, nil, true); B = demon(-0.4, 8, nil, true); ' + RAGE % 'A'); g = lambda i, n: L.eval(f'MOVES.struck[{i}].f.AttackUserData.f.{n}'); expect('the kicked body: one in Devil Trigger gets the points of Capcom\'s own kick, the next one ours', ([g(i, 'DmgReactionValue') for i in (1, 2)], [g(i, 'DamageValue') for i in (1, 2)]), ([100, 300], [150, 150]))
L = fly('A = demon(0, 6, nil, true); A.act = -1; ' + RAGE % 'A'); expect('  one that stands it is a wall to it', L.eval('MOVES.foe.node'), 'Damages.DamageWall')
L = rams('A = demon(0.4, 6, nil, true); B = demon(-0.5, 9, nil, true); ' + RAGE % 'B', 45); g = lambda i, n: L.eval(f'MOVES.struck[{i}].f.AttackUserData.f.{n}'); expect('ramming: each by its own state', ([g(i, 'DmgReactionValue') for i in (1, 2)], [g(i, 'DamageValue') for i in (1, 2)]), ([300, 100], [50, 50]))
L = rams('A = demon(0, 9, nil, true); A.node = "Locomotions.Walk"; A.act = -1; ' + RAGE % 'A'); expect('  one that stands it is a wall', list(L.eval('LEAPS').values()), ['one stands it'])
L = onto(n=60); L.execute(RAGE % 'MOVES.foe' + '; MOVES.onleap = function() LEAPT = reaction(MOVES.foe, "kick", -1) end; RAW = 0; rides(5); RAW = 0x20; rides(1); RAW = 0; rides(3)'); expect('the leap: the ridden one is kicked away', ('the leap sent it off' in ends(L)[0], L.eval('LEAPT'), errors(L)), (True, 4, []))

print('-- Nico\'s reports: the gallery\'s pages')
GAL = """
  local function run(n, more, f) local st, hs = {}, HOOK[n] or {}; for i, h in ipairs(hs) do st[i] = {}; S = st[i]; h[1]({ 0, table.unpack(more) }) end; if f then f() end; for i, h in ipairs(hs) do S = st[i]; h[2](0) end end
  local function lst(t) return { t=t, call=function(_, m, i, x) if m == "get_Count" then return #t elseif m == "get_Item" then assert(i >= 0 and i < #t); return t[i + 1] elseif m == "Insert" then assert(i <= #t); table.insert(t, i + 1, x) elseif m == "RemoveAt" then assert(i < #t); table.remove(t, i + 1) end end } end
  local ids = {}; local make = sdk.create_instance; sdk.create_instance = function(k) if k ~= "app.SkillInfo" and k ~= "app.SkillPriceParameter" then return make(k) end; local o = { mem={}, f={}, kind=k }; o.add_ref=function() return o end; o.write_dword=function(_, a, x) o.mem[a] = x end; o.set_field=function(_, f, v) o.f[f] = v end
    o.get_field=function(_, f) if f == "SkillID" then return o.f.SkillID end; assert(f == "NameID"); local m = o.mem; local b = k == "app.SkillInfo" and 0x20 or 0x30; return { read_dword=function(_, at) return m[b + at] end, call=garbage } end; o.read_dword=function(_, a) return a == 0x18 and k ~= "app.SkillInfo" and o.f.SkillID or o.mem[a] end; return o end
  local function info(n, id, sold) return { name=n, get_field=function(_, k) if k == "SkillID" then return sold end; assert(k == "NameID"); return gid(id) end, read_dword=function(_, a) return n * 1000 + a end } end
  local function names(t) local r = {}; for i, x in ipairs(t) do r[i] = x.name or string.format("%x", x.mem[x.kind == "app.SkillInfo" and 0x20 or 0x30]) end return table.concat(r, " ") end
  function gallery(...) local t = {}; for i, id in ipairs({ ... }) do t[i] = info(i, id) end; local l, seen = lst(t), nil; run("app.ui5010GUI:registerCategoryData", { {}, 0x18, { get_field=function(_, k) assert(k == "DataList"); return l end } }, function() seen = names(t) end); return seen, names(t) end
  function shop(player, times) local t = { info(1, "x", 201), info(2, "y", 203), info(3, "z", 202), info(4, "w", 204) }; local page = { get_field=function(_, k) return k == "Category" and 0 or lst(t) end }; local other = { get_field=function(_, k) return k == "Category" and 6 or error("not that page") end }
    local ui = { get_field=function(_, k) if k == "playerID" then return player end; assert(k == "SellSkillData"); return lst({ {}, { get_field=function() return lst({ page, other }) end }, {}, {} }) end }; for _ = 1, times do run("app.ui2027GUI:updateSkillCategoryList", { ui }) end; GOODS = t; return names(t) end
  function asked(access, id) local st, r = {}, 7; local h = HOOK["app.UserCapabilityManager:isCheckSkillMemory"][1]; S = st; local skip = h[1]({ 0, access, id }) == "skip"; r = h[2](7); return r, skip end
  function put(on, access, id) local h = HOOK["app.UserCapabilityManager:" .. (on and "checkSkillMemory" or "resetSkillMemory")][1]; S = {}; return h[1]({ 0, access, id }) == "skip" end"""
def menus(tune=''): L = game(tune=tune); L.execute(GAL); return L
PAGE = '"b1d06fe8-d79c-49a5-8612-3075408d19dc", "2442d35f-e2ce-4ac7-89a4-da4b518b0a89", "a9cd7862-35da-42b3-be39-50fc5cd6489d", "last"'; ABLES = '"01e45e78-e3f1-401f-8594-d1b2d58380d3", "8b63a7a1-fca5-4a85-8f1f-5dad7068d294", "6124fdeb-8038-40a9-8a0d-660e1e1b8b23", "last"'
L = menus(); expect('Gunslinger\'s page: both stomps while the game makes it, its own list as before', L.eval(f'gallery({PAGE})'), ('1 2 377e78b6 3 3595a726 4', '1 2 3 4')); expect('  the abilities: Free Ride behind Enemy Step', L.eval(f'gallery({ABLES})'), ('1 2 3 b5d97f75 4', '1 2 3 4')); expect('  every other page is left alone', L.eval('gallery("a", "b")'), ('1 2', '1 2')); expect('  errors', errors(L), [])
L = menus('stomp = false, ride = false'); expect('switched off: no stomps, Free Ride still his', (L.eval(f'gallery({PAGE})')[0], L.eval(f'gallery({ABLES})')[0]), ('1 2 3 4', '1 2 3 b5d97f75 4'))
print('-- Customize')
L = menus(); expect('Free Ride behind Enemy Step, once', L.eval('shop(1, 3)'), '1 2 3 b5d97f75 4'); expect('  an id of its own, not to be tried out', (L.eval('GOODS[4].f.SkillID'), L.eval('GOODS[4].f.IsCanTry')), (950, False)); expect('  nothing for the others', L.eval('shop(2, 1)'), '1 2 3 4')
expect('  his from the start, and on', [L.eval(f'asked({a}, 950)') for a in (0, 1, 2, 3)], [(1, True)] * 4); expect('  the game\'s own skills are the game\'s business', (L.eval('asked(2, 202)'), L.eval('put(true, 3, 202)')), ((7, False), False))
a = L.eval('put(false, 3, 950)'); expect('taken off: our switch, kept in our file, still his', (a, L.eval('asked(3, 950)'), L.eval('asked(2, 950)'), L.eval('FILES["dante_power_chord_moves.json"].ride')), (True, (0, True), (1, True), False)); L.execute('demon(0.1, 0.3)')
a = L.eval('put(true, 3, 950)'); expect('  put on again', (a, L.eval('asked(3, 950)'), L.eval('FILES["dante_power_chord_moves.json"].ride')), (True, (1, True), True)); expect('  bought or looked at: nothing to keep', (L.eval('put(true, 2, 950)'), L.eval('put(false, 2, 950)'), L.eval('asked(2, 950)')), (True, True, (1, True))); expect('  errors', errors(L), [])
L = menus(); L.execute("""SAID = {}; local function text(id) local o; o = { get_type_definition=function() return { is_a=function(_, k) return k == "via.gui.Text" end } end, call=function(_, k, v) if k == "get_MessageId" then return gid(id) elseif k == "set_Message" then SAID[#SAID+1] = v elseif k == "set_RegionSize" then BOX = { id, v.w, v.h } elseif k == "get_Next" then return o.nxt end end }; return o end
  ValueType = { new=function() return { set_field=function(o, k, v) o[k] = v end } end }
  local a, b = text("b5d97f75-aae5-4d44-9e1e-dac2742132ac"), text("6124fdeb-8038-40a9-8a0d-660e1e1b8b23"); a.nxt = b; b.nxt = text("bace89c4-07ce-4eca-a827-b8caa8e54b52"); b.nxt.nxt = text("f7630253-2db3-4118-8040-3392db4df925")
  for _, h in ipairs(HOOK["app.ui2027GUI:setupSkillInfo"]) do S = {}; h[1]({ 0, { get_field=function() return 1 end }, { call=function() return a end }, false }); h[2](0) end"""); said = list(L.eval('SAID').values()); expect('its name in the row, whatever Guid.ToString says; the others keep theirs', (said[0], len(said)), ('FREE RIDE', 3))
lines = said[1].split('\r\n'); demons = dict(Em0000='Hell Caina', Em0001='Hell Antenora', Em0002='Hell Judecca', Em0100='Empusa', Em0102='Red Empusa', Em0600='Scudo Angelo', Em0601='Proto Angelo', Em0300='Baphomet')
ride = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'src', 'free_ride.lua'), encoding='utf8').read(); expect('  its description names every demon that can be ridden', sorted(', '.join(lines[lines.index('Works on:') + 1:]).split(', ')), sorted(demons.get(k, k) for k in set(re.findall(r'\["app\.(Em\d+)"\]', ride))))
expect('  in the ten lines that fit, and its box alone gets more room', (len(lines) <= 10, list(L.eval('BOX').values())), (True, ['bace89c4-07ce-4eca-a827-b8caa8e54b52', 500, 360]))
print('-- the mod\'s own menu')
L = game(); L.execute('MENU()'); expect('whatever opens closes', [L.eval(f'OPEN.{k}') for k in ('tree', 'disabled', 'indent')], [0, 0, 0]); expect('  its trees', sorted(k for k in L.eval('GREY').keys()), ['Buttons', 'New Moves', 'Options', 'Power Chord']); expect('  Buttons can be used', L.eval('GREY.Buttons'), False)
L.execute('CLICK = "Power Chord Controls"; MENU(); CLICK = nil; MENU()'); expect('  not with Power Chord Controls off; the rest can', (L.eval('GREY.Buttons'), L.eval('GREY.Options'), L.eval('GREY["New Moves"]'), errors(L)), (True, False, False, []))
print('-- the clips in the pause menu')
FILM = """
  local get, ctl = sdk.get_managed_singleton, function(name, kind, child) local seen = {}; return { seen=seen, get_type_definition=function() return { is_a=function(_, k) return k == kind or k == "via.gui.Control" and kind == "via.gui.Panel" or kind == "via.gui.Panel" and k == "via.gui.TransformObject" end } end, add_ref=function(o) return o end,
    call=function(_, m, x) if m == "get_Name" then return name elseif m == "get_Child" then return child elseif m == "get_Next" then return nil end; seen[m] = x end } end
  SCREEN = ctl("t_movie", "via.gui.Texture"); ROW = ctl("p", "via.gui.Panel", ctl("c_movie", "via.gui.Panel", SCREEN)); ASKED, PLAYING, HOLDERS = {}, false, 1
  local function hooked(n, ...) S = {}; local st, r = S, nil; for _, h in ipairs(HOOK[n] or {}) do S = st; r = h[1]({ 0, ... }) or r end; return r, function() for _, h in ipairs(HOOK[n] or {}) do S = st; h[2](0) end end end
  function ask(id) local _, done = hooked("app.SkillMovieManager:requestMoviePlay"); ASKED[#ASKED + 1] = id; done() end
  local movies = { get_field=function(_, k) if k == "MovieHolderList" then return HOLDERS end; assert(k == "MoviePlayer"); return { call=function(_, m) assert(m == "get_MovieTextureResource"); return "film" end } end, call=function(_, m, x) if m == "isMoviePlay" then return PLAYING end; assert(m == "requestMoviePlay"); ask(x) end }
  sdk.get_managed_singleton = function(n) if n == "app.SkillMovieManager" then return movies end return get(n) end
  UI = { index=0, get_field=function(o, k) return ({ playerID=1, categoryIndex=3, listIndex=o.index, listData={ call=function(_, m, i) if m == "get_Count" then return 2 end; return { get_field=function(_, f) assert(f == "NameID"); return "clip" .. i end } end }, skillList={ call=function(_, m) assert(m == "get_SelectedItem"); return { call=function() return ROW end } end } })[k] end,
    call=function(_, m, c, state) assert(m == "setPlayState" and c:call("get_Name") == "c_movie"); STATE = state end }
  function menu(t, other) CLOCK = CLOCK + t; local _, done = hooked("app.ui3110GUI:doUpdate", UI); if other then ask(other) end; done() end
  function pictures() return (hooked("app.ui3110GUI:setupSkillThumbnail_Texture", UI)) end; function close() local _, done = hooked("app.ui3110GUI:doOnClose", UI); done() end"""
def film(): L = game(); L.execute(FILM); return L
asked = lambda L: list(L.eval('ASKED').values())
L = film(); L.execute('menu(0); menu(.4)'); a = asked(L); L.execute('for _=1,8 do menu(.05) end'); expect('half a second on a row, then its clip, once', (a, asked(L)), ([], ['clip0'])); expect('  the picture stays until it plays', (L.eval('pictures()'), L.eval('STATE')), (None, None))
L.execute('PLAYING = true; menu(.02)'); expect('  on the screen', (L.eval('STATE'), L.eval('SCREEN.seen.setTexture'), L.eval('SCREEN.seen.set_Visible'), L.eval('SCREEN.seen.set_U1'), L.eval('SCREEN.seen.set_V1')), ('MOVIE', 'film', True, 320, 170)); expect('  and the game puts no picture over it', L.eval('pictures()'), 'skip')
L.execute('PLAYING = false; UI.index = 1'); a = L.eval('pictures()'); L.execute('menu(.02)'); expect('another row: its picture, the clip gone', (a, L.eval('SCREEN.seen.set_Visible')), (None, False)); L.execute('for _=1,40 do menu(.02) end'); expect('  then its own clip', asked(L), ['clip0', 'clip1']); L.execute('close(); menu(0); menu(.1)'); expect('closed and opened again: from the beginning', (asked(L), errors(L)), (['clip0', 'clip1'], []))
L = film(); L.execute('menu(0); menu(.51, "theirs"); for _=1,50 do menu(.02) end; PLAYING = true; menu(.02)'); expect('Blake Works is there and has asked: left alone', (asked(L), L.eval('STATE'), L.eval('pictures()'), errors(L)), (['theirs'], None, None, [])); L.execute('PLAYING = false; UI.index = 1; for _=1,40 do menu(.02) end'); expect('  the next row nobody asks for: ours', asked(L), ['theirs', 'clip1'])
L = film(); L.execute('HOLDERS = false; menu(0); for _=1,50 do menu(.02) end'); a = asked(L); L.execute('HOLDERS = 1; menu(.02, "theirs"); for _=1,9 do menu(.02) end'); expect('the page\'s clips come late: nobody before, then whoever is first', (a, asked(L)), ([], ['theirs']))
sys.exit(1 if bad else 0)
