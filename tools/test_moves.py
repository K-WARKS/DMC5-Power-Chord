"""Stand-in game for DMC3's moves (src/moves.lua, private build).   usage: python3 tools/test_moves.py dist/private/dante_power_chord.lua
It shows that the script does what it means to; whether the game does its part (the state, the shot, the demon staying down, the kick) only the game can show."""
import math, os, sys
from lupa import LuaRuntime
src = open(sys.argv[1], encoding='utf8').read(); here = os.path.dirname(os.path.abspath(__file__)); bad = []
def expect(what, got, want):
    print('ok  ' if got == want else 'FAIL', what, got, '' if got == want else f'(want {want})')
    if got != want: bad.append(what)
def game(home=2):
    L = LuaRuntime(unpack_returned_tuples=True); L.execute(open(os.path.join(here, 'standin.lua'), encoding='utf8').read()); L.execute(src)
    L.execute(f'''DANTE.f["<currentStyle>k__BackingField"] = {home}
      -- one frame: pad and style, then the style action (its window is open until the kick), then motions
      function both(n) for _=1,n or 1 do local before=#STYLED; frame(); if #STYLED>before then ANSWER=special0(); FLAGS=PAD.f["<buttonTriggerFlags>k__BackingField"] end; motionstep() end end
      function press(b, held, gap) RAW = RAW | b; both(held or 3); RAW = RAW & ~b; both(gap or 3) end; both(90)'''); return L
B, X, LT = 0x80, 0x40, 0x200                                # Style, Gun, Power Chord (defaults of the scheme)
def errors(L): return [x for x in L.eval('LOG').values() if 'error' in x]
def last(L): return [x for x in L.eval('LOG').values() if 'stomp:' in x][-1]

for name, home, down, up, button in (('plain Style, Home Style Gunslinger', 2, '', '', B), ('chord + Gun out of Swordmaster', 1, f'RAW = {LT}; both(2)', 'RAW = 0', X)):
    print('--', name); L = game(home); ev = L.eval; L.execute('demon(0.1, 1.4)'); L.execute(down)
    L.execute(f'press({button}, 3, 0)'); expect('it begins', (ev('MOVES.node'), ev('ANSWER'), ev('MOVES.vanilla')), ('StyleGunSlinger.Pose', 1, None)); expect('without the Gun button (Twosome Time)', ev('FLAGS') & 2, 0)
    expect('neither pushes the other', (ev('MOVES.ignore.dante.demon'), ev('MOVES.ignore.demon.dante')), (4, 4)); expect('it stays down', ev('downloop()'), 60.0)
    L.execute('both(16)'); a = ev('MOVES.d.yaw'); sx, sz = -0.102 * math.cos(a) + 0.347 * math.sin(a), 0.102 * math.sin(a) + 0.347 * math.cos(a)
    expect('the sole is over the middle of the chest', (round(ev('MOVES.d.x') + sx, 2), round(ev('MOVES.d.z') + sz, 2)), (0.14, 0.97))
    L.execute(f'while MOVES.i ~= 12 do both(1) end; for _=1,6 do press({button}, 4, 6) end'); n = ev('#MOVES.shells')
    expect('a press every 10 frames: a shot each', n in (6, 7), True); expect('fired where the recoil begins', set(ev('MOVES.shells').values()), {3}); expect('no Twosome Time in between', ev('MOVES.vanilla'), None)
    L.execute('while MOVES.i == 12 do both(1) end'); expect('presses stop: the kick, with heavy numbers', (ev('MOVES.i'), ev('MOVES.set.DamageTypeBlown'), ev('MOVES.set.DamageValue')), (13, 4, 120.0))
    L.execute('both(30)'); expect('numbers put back', (ev('MOVES.set.DamageTypeBlown'), ev('MOVES.set.DamageValue')), (-1, 80))
    L.execute(up); L.execute('both(60)'); expect('the kick runs to its end', ev('MOVES.ended'), '390/13'); expect('the lists as before', (ev('MOVES.ignore.dante.demon'), ev('MOVES.ignore.demon.dante')), (None, None)); expect('the time runs again', ev('downloop()'), 1.0)
    expect('errors', errors(L), []); print('    ' + last(L))

print('-- when not'); cases = (('too far', 'demon(0, 2.9)', 'm away'), ('standing', 'demon(0, 1.4); MOVES.foe.node = "Locomotions.Walk"', None), ('no lock-on', 'demon(0, 1.4); MOVES.lock = false', None), ('another gun', 'demon(0, 1.4); loadout({0,2},{1,0})', None),
    ('another demon', 'demon(0, 1.4, "app.Em0001")', "isn't one"), ('behind him', 'demon(0, -0.4)', 'degrees'), ('in the air', 'demon(0, 1.4); MOVES.ground = false', 'air'), ('Sin Devil Trigger', 'demon(0, 1.4); DANTE.f["<_currentDevilTrigger>k__BackingField"] = 2', None))
for what, how, why in cases:
    L = game(); L.execute(how); L.execute(f'press({B})'); told = [x for x in L.eval('LOG').values() if 'stomp: no' in x]
    expect(what + ": the game's own action", (L.eval('MOVES.node'), L.eval('MOVES.vanilla'), bool(told) and why in told[0] if why else not told), ('BaseMove.Wait', 1, True)); expect('  errors', errors(L), [])

print('-- ways out')
L = game(); L.execute(f'demon(0, 1.4); press({B}); while MOVES.i ~= 12 do both(1) end; MOVES.foe.node = "Dies.DieDownFaceUp"; both(2)'); expect('it dies: the kick at once', L.eval('MOVES.i'), 13)
L = game(); L.execute(f'demon(0, 1.4); press({B}); while MOVES.i ~= 12 do both(1) end; MOVES.foe.z = MOVES.foe.z + 0.3; both(1)'); expect('it slides away: the kick at once', L.eval('MOVES.i'), 13)
L = game(); L.execute(f'demon(0, 1.4); press({B}); both(8); MOVES.b, MOVES.i, MOVES.node = 500, 1, "Avoid.Dash"; both(1)'); expect('a dash: out, no kick, lists as before', ('Avoid.Dash' in last(L), L.eval('MOVES.i'), L.eval('MOVES.ignore.dante.demon'), L.eval('MOVES.set.DamageValue')), (True, 1, None, 80)); expect('errors', errors(L), [])
L = game(); L.execute(f'demon(0, 1.4); MOVES.ignore.dante.demon = 2; press({B}); both(3)'); expect('an entry that was in the list stays in it', L.eval('MOVES.ignore.dante.demon'), 6); L.execute('RESET()'); expect('and goes back', (L.eval('MOVES.ignore.dante.demon'), L.eval('MOVES.ignore.demon.dante')), (2, None))
L = game(); L.execute(f'MOVES.node, MOVES.b, MOVES.i, MOVES.f = "StyleGunSlinger.Pose", 2, 700, 30; demon(0, 1.4); press({B}); both(10)'); expect('out of that very pose', (L.eval('MOVES.i'), L.eval('MOVES.node')), (11, 'StyleGunSlinger.Pose'))
sys.exit(1 if bad else 0)
