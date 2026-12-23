"""Stand-in game for next / previous weapon.   usage: python3 tools/test_weapons.py dist/dante_power_chord.lua
The game's side is what PlayerDante.updateWeaponChange does in the exe: a press moves the slot index at once; the weapon follows when Dante is free to change, maybe much later."""
import os, sys
from lupa import LuaRuntime
L = LuaRuntime(unpack_returned_tuples=True); src = open(sys.argv[1], encoding='utf8').read()
L.execute(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'standin.lua'), encoding='utf8').read())
ev = L.eval; bad = []
def expect(what, got, want):
    print('ok  ' if got == want else 'FAIL', what, got, '' if got == want else f'(want {want})')
    if got != want: bad.append(what)
L.execute(src)
L.execute('run(90)')                                       # the lists are put in order within a second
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
L.execute('RAW = 2; run(1); RAW = 0; run(3); key(69)'); expect('previous on the pad, then the keyboard\'s Next Gun: back where it was', cur('L'), 5)
L.execute('loadout({0,2}, {0,1}); run(3)'); tap(D); expect('two guns', cur('L'), 1); tap(D); expect('and back', cur('L'), 0)
L.execute('loadout({0}, {0}); run(3)'); tap(D); tap(LE); expect('one weapon each: nothing', (cur('L'), cur('S')), (0, 0))
expect('errors', [x for x in ev('LOG').values() if 'error' in x], [])
sys.exit(1 if bad else 0)
