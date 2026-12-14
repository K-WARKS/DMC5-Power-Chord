# DMC5 Power Chord

A unified control scheme for Dante in Devil May Cry 5. Instead of switching styles on the D-pad,
hold a chord button to turn the face buttons into each style's action, and keep a **Home Style**
for the plain Style button, Swords Formation and the HUD.

Status: in development (v0.14). Not yet ready for general use.

## Controls

Everything is relative to your own key config. Defaults in brackets.

| Input | Action |
|---|---|
| Stylish Chord [LB] + Melee / Gun / Jump / Style | Swordmaster / Gunslinger / Trickster / Royal Guard action |
| Home Style [RT] + Melee / Gun / Jump / Style | Set Home Style to Swordmaster / Gunslinger / Trickster / Royal Guard |
| Style [B] | Home Style action (vanilla behaviour) |
| Devil Trigger [LT] | Devil Trigger (hold for Sin Devil Trigger) |
| D-pad Right / Left | Change Sword / Change Gun |
| D-pad Up / Down | Free |

The mod reads your bindings from the game, so remapped face buttons and triggers carry over.
Inside the game's key config: Stylish Chord uses the Devil Trigger slot, Devil Trigger uses the
Change Gun slot, Home Style uses the Change Sword slot, and Change Sword / Change Gun use the
Swordmaster / Gunslinger style slots.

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

## How it works

See [docs/NATIVE_NOTES.md](docs/NATIVE_NOTES.md).

## Credits

K
