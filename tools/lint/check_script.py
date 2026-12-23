"""Pre-deploy check for the built script: syntax (Lua 5.4 via lupa) and config keys.

Every cfg.X / cfg.kbm.X the script reads must exist in the default cfg table; a missing key is nil at runtime and only
fails once the code path runs in game.   Usage: python3 tools/lint/check_script.py dist/dante_power_chord.lua
"""
import re, sys
from lupa import LuaRuntime
src = open(sys.argv[1], encoding="utf8").read(); ok = True
err = LuaRuntime().eval('function(s) local f, e = load(s, "script") return e end')(src)
if err: print("SYNTAX:", err); ok = False
t = LuaRuntime().eval(re.search(r"local cfg = (\{.*?\n\s*chordButtons = \{[^}]*\} \})", src, re.S).group(1))
for scope, table in (("", t), ("kbm.", t["kbm"])):
    missing = set(re.findall(r"cfg\." + re.escape(scope) + r"(\w+)", src)) - set(table.keys()) - {"roles", "chord", "home"}
    if missing: print("MISSING DEFAULTS cfg." + scope, sorted(missing)); ok = False
print("PASS" if ok else "FAIL"); sys.exit(0 if ok else 1)
