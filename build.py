"""Builds the script (src/controls.lua goes into src/dante_power_chord.lua), checks it, and makes the release zips.   usage: python3 build.py
dist/dante_power_chord.lua, dist/DMC5-Power-Chord-REFramework-<version>.zip, dist/DMC5-Power-Chord-Fluffy-<version>.zip.   Needs lupa (pip install lupa).
python3 build.py --private <folder with natives/ from tools/build_moves.py, build_fire.py and build_menu.py>: K's own version with DMC3's moves (src/moves.lua, src/twosome_time.lua, src/free_ride.lua, src/skill_list.lua, the motions) in dist/private. Never published: the motions are game data."""
import os, re, subprocess, sys, zipfile
ROOT = os.path.dirname(os.path.abspath(__file__)); PRIVATE = sys.argv[2] if sys.argv[1:2] == ['--private'] else None
DIST = os.path.join(ROOT, 'dist', 'private') if PRIVATE else os.path.join(ROOT, 'dist'); os.makedirs(DIST, exist_ok=True)
text = lambda *p: open(os.path.join(ROOT, *p), encoding='utf8').read()
def put(into, mark, what): assert into.count(mark) == 1, mark; return into.replace(mark, what)
script = put(text('src', 'dante_power_chord.lua'), '--@@CONTROLS@@', '(function()\n' + text('src', 'controls.lua') + 'end)()')
version = re.search(r'^-- v(\d+\.\d+\.\d+)', script, re.M)[1]
assert script.count(version) >= 3, 'version line, log line and menu differ'
natives = []
if PRIVATE:
    moves = put(put(put(text('src', 'moves.lua'), '--@@TWOSOME_TIME@@', text('src', 'twosome_time.lua')), '--@@FREE_RIDE@@', text('src', 'free_ride.lua')), '--@@SKILL_LIST@@', text('src', 'skill_list.lua')); own = version + '-private.' + re.match(r'-- moves (\d+)\n', moves)[1]
    script = put(script.replace(version, own), '--@@MOVES@@', 'moves = (function()\n' + moves + 'end)()'); version = own
    natives = [os.path.relpath(os.path.join(r, f), PRIVATE).replace(os.sep, '/') for r, _, fs in os.walk(os.path.join(PRIVATE, 'natives')) for f in fs]; assert len(natives) == 11, natives      # motions and their bank, the fire on the foot, two clip pages, three clips of two files
else: script = put(script, '--@@MOVES@@\n\n', '')
out = os.path.join(DIST, 'dante_power_chord.lua'); open(out, 'w', encoding='utf8', newline='\n').write(script)
for test in ('lint/check_script.py', 'test_weapons.py', 'test_controls.py') + (('test_moves.py',) if PRIVATE else ()):
    r = subprocess.run([sys.executable, os.path.join(ROOT, 'tools', test), out], capture_output=True, text=True)
    if r.returncode: sys.exit(r.stdout + r.stderr + f'\n{test} failed')
info = f'name=DMC5 Power Chord\r\nversion={version}\r\ndescription=Unified Dante control scheme: hold a chord button for each style\'s action. Requires REFramework.\r\nauthor=K\r\nscreenshot=screenshot.jpg\r\n'
with zipfile.ZipFile(os.path.join(DIST, f'DMC5-Power-Chord-REFramework-{version}.zip'), 'w', zipfile.ZIP_DEFLATED) as z:
    z.write(out, 'reframework/autorun/dante_power_chord.lua')
    for n in natives: z.write(os.path.join(PRIVATE, n), n)
with zipfile.ZipFile(os.path.join(DIST, f'DMC5-Power-Chord-Fluffy-{version}.zip'), 'w', zipfile.ZIP_DEFLATED) as z:
    d = 'DMC5 Power Chord/'
    z.write(out, d + 'reframework/autorun/dante_power_chord.lua'); z.write(os.path.join(ROOT, 'docs', 'screenshot.jpg'), d + 'screenshot.jpg'); z.writestr(d + 'modinfo.ini', info)
    for n in natives: z.write(os.path.join(PRIVATE, n), d + n)
print('built', version)
