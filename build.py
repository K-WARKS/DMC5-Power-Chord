"""Builds the script (src/controls.lua goes into src/dante_power_chord.lua), checks it, and makes the release zips.   usage: python3 build.py
dist/dante_power_chord.lua, dist/DMC5-Power-Chord-REFramework-<version>.zip, dist/DMC5-Power-Chord-Fluffy-<version>.zip.   Needs lupa (pip install lupa)."""
import os, re, subprocess, sys, zipfile
ROOT = os.path.dirname(os.path.abspath(__file__)); DIST = os.path.join(ROOT, 'dist'); os.makedirs(DIST, exist_ok=True)
text = lambda *p: open(os.path.join(ROOT, *p), encoding='utf8').read()
main, mark = text('src', 'dante_power_chord.lua'), '--@@CONTROLS@@'
assert main.count(mark) == 1
script = main.replace(mark, '(function()\n' + text('src', 'controls.lua') + 'end)()')
version = re.search(r'^-- v(\d+\.\d+\.\d+)', script, re.M)[1]
assert script.count(version) >= 3, 'version line, log line and menu differ'
out = os.path.join(DIST, 'dante_power_chord.lua'); open(out, 'w', encoding='utf8', newline='\n').write(script)
for test in ('lint/check_script.py', 'test_weapons.py', 'test_controls.py'):
    r = subprocess.run([sys.executable, os.path.join(ROOT, 'tools', test), out], capture_output=True, text=True)
    if r.returncode: sys.exit(r.stdout + r.stderr + f'\n{test} failed')
info = f'name=DMC5 Power Chord\r\nversion={version}\r\ndescription=Unified Dante control scheme: hold a chord button for each style\'s action. Requires REFramework.\r\nauthor=K\r\nscreenshot=screenshot.jpg\r\n'
with zipfile.ZipFile(os.path.join(DIST, f'DMC5-Power-Chord-REFramework-{version}.zip'), 'w', zipfile.ZIP_DEFLATED) as z:
    z.write(out, 'reframework/autorun/dante_power_chord.lua')
with zipfile.ZipFile(os.path.join(DIST, f'DMC5-Power-Chord-Fluffy-{version}.zip'), 'w', zipfile.ZIP_DEFLATED) as z:
    d = 'DMC5 Power Chord/'
    z.write(out, d + 'reframework/autorun/dante_power_chord.lua'); z.write(os.path.join(ROOT, 'docs', 'screenshot.jpg'), d + 'screenshot.jpg'); z.writestr(d + 'modinfo.ini', info)
print('built', version)
