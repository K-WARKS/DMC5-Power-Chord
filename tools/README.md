# Analysis tools

Static-analysis helpers used to find the native seams documented in `../docs/`. They need Python 3 and
`capstone` (`pip install capstone`). No paths are hard-coded. Point them at your files with environment
variables:

```
DMC5_EXE=<path to DevilMayCry5.exe>
DMC5_FUNCS=<path to funcs.tsv>
```

| Script | Purpose |
|---|---|
| `make_funcs_map.py dump.json funcs.tsv` | Build an `address<TAB>Type::Method` map from REFramework's `il2cpp_dump.json` (Developer Tools > Dump SDK). |
| `field_xrefs.py 0x1888 [--filter Dante]` | Every instruction using a displacement (for example a field offset), grouped by function. This is how the style readers were found. |
| `disasm.py PlayerDante::checkSpecial0` | Disassemble a function (by address or name substring) with call targets named. |
| `callers.py 0x...` | Direct call sites of a function. Zero usually means it is called virtually or through a delegate, so hook its entry. |
| `test_weapons.py src/dante_power_chord.lua` | Runs the script against a stand-in game: next / previous weapon, also while Dante is busy (needs `lupa`). Run before every build. |
| `aob_check.py AOBList.ini` | Check a trainer's AOB cache against the current exe. |

IL2CPP calling convention in this build: `rcx` = VM context, `rdx` = `this`, `r8`/`r9`/stack = parameters.
In REFramework hooks these are `args[1]`, `args[2]`, `args[3]`...

The game image base is `0x140000000`. Function addresses in the dump are absolute VAs.
