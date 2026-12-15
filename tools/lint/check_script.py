"""Pre-deploy check for the Lua script: syntax (Lua 5.4 via lupa) and config keys.

Every cfg.X / cfg.kbm.X / cfg.roles.X the script reads must exist in the default cfg table;
a missing key is nil at runtime and only fails once the code path runs in game.
Usage: python3 tools/lint/check_script.py [src/dante_power_chord.lua]
"""
import re, sys
from lupa import LuaRuntime

path = sys.argv[1] if len(sys.argv) > 1 else "src/dante_power_chord.lua"
src = open(path, encoding="utf8").read()
ok = True
err = LuaRuntime().eval('function(s) local f, e = load(s, "script") return e end')(src)
if err:
    print("SYNTAX:", err); ok = False
m = re.search(r"local cfg = (\{.*?\n\s*roles = \{[^}]*\} \})", src, re.S)
t = LuaRuntime().eval(m.group(1))
for scope, table in (("", t), ("kbm.", t["kbm"]), ("roles.", t["roles"])):
    used = set(re.findall(r"cfg\." + re.escape(scope) + r"(\w+)", src))
    if scope == "":
        used -= {"kbm", "roles"}
    missing = used - set(table.keys())
    if missing:
        print("MISSING DEFAULTS cfg." + scope, sorted(missing)); ok = False
print("PASS" if ok else "FAIL")
sys.exit(0 if ok else 1)
