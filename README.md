# DMC5 Power Chord

A unified control scheme for Dante in Devil May Cry 5. Instead of switching styles on the D-pad,
hold a chord button to turn the face buttons into each style's action, and keep a **Home Style**
for the plain Style button, Swords Formation and the HUD.

Each chord sends what a frame-perfect vanilla player would: the style switch and Style Action in
the same frame. Cancels, buffers, follow-ups, strings and holds all behave exactly as in vanilla.

Status: in development (v0.34). Not yet ready for general use.

## Controls

Everything is relative to your own key config. Defaults in brackets.

| Input | Action |
|---|---|
| Stylish Chord [LB] + Melee / Gun / Jump / Style | Swordmaster / Gunslinger / Trickster / Royal Guard action |
| Home Style [RT] + Melee / Gun / Jump / Style | Set Home Style to Swordmaster / Gunslinger / Trickster / Royal Guard |
| Style [B] | Home Style action (vanilla behaviour) |
| Devil Trigger [LT] | Devil Trigger (hold for Sin Devil Trigger) |
| D-pad Right / Left | Next / Previous Sword |
| D-pad Up / Down | Next / Previous Gun |

Option (on by default): with Ebony & Ivory equipped, the Gunslinger Style Action is Twosome Time
(Gun + Style) instead of Power Shot. This applies to Stylish Chord + Gun and to plain Style with a
Gunslinger Home Style.

Stylish Chord, Home Style, Devil Trigger and the four weapon-switch buttons are set in the mod menu.
Melee, Gun, Jump and Style follow the game's key config. The mod fires vanilla actions (Devil
Trigger, weapon and style changes) through whatever buttons the game binds them to, so any
in-game remap carries over.

## Requirements

- Devil May Cry 5 (Steam, current version)
- [REFramework](https://github.com/praydog/REFramework-nightly/releases) (DMC5 build)

## Install

- **REFramework script:** copy `reframework/autorun/dante_power_chord.lua` from the release zip into
  your game folder.
- **Fluffy Mod Manager:** add the Fluffy zip from the release like any other mod and enable it.

Settings are in the REFramework menu under *Script Generated UI > DMC5 Power Chord*.

## Building releases

```powershell
./build.ps1
```

Creates `dist/DMC5-Power-Chord-REFramework-<version>.zip` and
`dist/DMC5-Power-Chord-Fluffy-<version>.zip`.

## Documentation

- [docs/NATIVE_NOTES.md](docs/NATIVE_NOTES.md): game internals. Style system, input pipeline,
  DSD, Royal Guard, HUD, offsets and enums.
- [docs/REFRAMEWORK_LESSONS.md](docs/REFRAMEWORK_LESSONS.md): hooking, threading and debugging lessons.
- [docs/APPROACH_HISTORY.md](docs/APPROACH_HISTORY.md): what was tried and why the current design won.
- [tools/](tools/): static-analysis scripts (function map, field cross-references, disassembly, AOB check).

## Credits

K
