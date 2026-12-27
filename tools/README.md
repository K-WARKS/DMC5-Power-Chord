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
| `test_weapons.py`, `test_controls.py dist/dante_power_chord.lua` | Run the built script against a stand-in game (`standin.lua`, needs `lupa`). `build.py` runs both. |
| `build_moves.py <out>` | DMC3's motions as a motion list and bank for DMC5's Dante, for the private build. `python3 build.py --private <out>` then puts them and `src/moves.lua` together. The result is game data: never in the repo. |
| `ride_fit.py <out.png> [shape ...]` | Free Ride on another body than Hell Caina's: his boots follow what lies under them; pictures of landing, push, ride and spin. `build_moves.py` takes the motions from it. |
| `test_moves.py dist/private/dante_power_chord.lua` | The moves against the stand-in game; `build.py --private` runs it. |
| `twosome_pose.py <pl0100_pc_moves.motlist> <out.png>` | Twosome Stomp: Twosome Time's upper body on the stomp's legs with the stomp's left arm, in eight directions; as pictures, or `compose()` for the motions. |
| `twosome_time_poses.py <pl0100_pc_moves.motlist> <out.png>` | The same for Dante's own Twosome Time: how far each arm can lean out of its poses, and a picture of twelve directions (`LEAN` in `src/twosome_time.lua`). |
| `build_menu.py <folder with the two clip pages> <private folder>` | The pages of the list of skills with our three moves on them (`src/skill_list.lua`). |
| `build_clip.py <video> <name> <private folder> [cut=w:h:x:y] [picture=s]` | A clip for that list out of any video, in the game's format, and with `build_picture.py` its still picture. |
| `arm_limits.py <pl0100_pc_moves.motlist>` | How far the script may turn the right arm of the Twosome Stomp before it touches his head: `UPS` in `src/moves.lua`. |
| `boot_distance.py` | How far from the middle of a thick lying demon the boot meets its body, by the direction Dante comes from: `OUT` in `src/moves.lua`. |
| `build_fire.py <effect> <out>` | Balrog's fire for his burning straight kicks, moved to the right foot (private build). |
| `arc_fit.py <private folder>` | How Balrog's arcs of flames lie against his foot, and how one has to be turned for our kick. |
| `landing_frames.py 0000:0000_damage ...` | From which frame of each landing the boot can take a demon, and from which on it is flat: the tables in `src/moves.lua`. |
| `lying_sheet.py <pl0100_pc_moves.motlist> <out.png>` | The stomp on every demon that can lie, as pictures. |
| `aob_check.py AOBList.ini` | Check a trainer's AOB cache against the current exe. |

IL2CPP calling convention in this build: `rcx` = VM context, `rdx` = `this`, `r8`/`r9`/stack = parameters.
In REFramework hooks these are `args[1]`, `args[2]`, `args[3]`...

The game image base is `0x140000000`. Function addresses in the dump are absolute VAs.
