# DMC5 Power Chord

A unified control scheme for Dante in Devil May Cry 5. Instead of switching styles on the D-pad,
hold the **Power Chord** button to turn the face buttons into each style's action. A **Home Style**
covers the plain Style button.

Each chord sends exactly what a frame-perfect vanilla player would: the style switch, then Style
Action. Cancels, buffers, follow-ups, strings, holds and Devil Sword Dante all behave as in vanilla,
because they are vanilla. Dante returns to the Home Style when you release the chord.

Version 1.1.3.

## Controls

All buttons and keys are in the game's own **Controls screen**, on Dante's page. The four style-change rows, which
the scheme doesn't need, are Power Chord, Set Home Style, Previous Sword and Previous Gun there.

| Action | Pad | Keyboard & mouse |
|---|---|---|
| Power Chord (hold) + Melee / Gun / Jump / Style: Swordmaster / Gunslinger / Trickster / Royal Guard action | LT | Ctrl |
| Set Home Style (hold) + Melee / Gun / Jump / Style: set the Home Style to that style | RB | Alt |
| Home Style Action | B | Middle mouse |
| Devil Trigger (hold for Sin Devil Trigger) | LB | F |
| Lock-On | RT | Shift |
| Next / Previous Sword | D-pad Right / Left | 2 / 1 |
| Next / Previous Gun | D-pad Up / Down | E / Q |
| Change Target | L3 | V, scroll wheel |
| Reset Camera | R3 | C |

**The first start** puts this layout into Dante's list: buttons you had set in v1.0's mod menu stay as they were, so do
your own bindings for the game's actions. If one of them sits on a button the mod needs, its row is left empty. Keys you
had never changed move to the new layout. Your vanilla layout is put away and comes back when you turn the controls off.

**Before uninstalling, turn "Power Chord controls" off in the mod menu.** The layout is part of your save. Without the
mod, Power Chord, Set Home Style and the previous-weapon buttons would be the game's style changes; the Controls screen's
default button puts that right, too.

## Options

In the REFramework menu (Insert) under *Script Generated UI > DMC5 Power Chord*:

- **Power Chord controls** (default on): the control scheme itself. Off brings back your own vanilla layout.
- **Buttons while Power Chord is held:** each of the four style actions can have a button of its own. A button the chord
  doesn't use keeps its normal job, so with Trickster on RB, for example, Jump still jumps (and jump-cancels) in the chord.
- **Scroll wheel = Change Target** (default on).
- **Chord indicator** (default on): while the chord is on, the style letters and their glass turn red.
  Letter colour, brightness (above 1 glows) and whether the glass is coloured too are in the menu.
- **Twosome Time Streamline** (default on): with Ebony & Ivory in Gunslinger, tapping Style is still
  Power Shot and mashing it gives Twosome Time, without holding Gun. This also covers Power Chord + Gun.
  It works on its own too: with the controls off, it's the only thing the mod changes.
- **Toggle chord:** tap Power Chord to turn the style layer on, tap again to turn it off. For players
  who would rather not hold a button.
- **Chord also locks on** (default off): holding the chord also locks on. Neutral style moves are
  unchanged; moving the stick gives the locked-on directional moves, and Trickster dashes toward the
  target.
- **Settle frames / Return to Home Style delay:** timing fine-tuning. The defaults should suit everyone.

## Requirements

- Devil May Cry 5 (Steam, current version), with a controller or keyboard & mouse
- [REFramework](https://github.com/praydog/REFramework-nightly/releases) (DMC5 build)

## Install

- **REFramework script:** extract the REFramework zip into your game folder, so that
  `reframework/autorun/dante_power_chord.lua` sits next to `DevilMayCry5.exe`.
- **Fluffy Mod Manager:** add the Fluffy zip like any other mod and enable it.

## Compatibility and notes

- Dante only. Nero, V and Vergil are untouched.
- A previous-weapon switch plays the forward switch sound. Dante's HUD has no working "switch back"
  sound.
- Other mods that rewrite Dante's input may conflict.

## Building releases

```
pip install lupa
python3 build.py
```

Puts `src/controls.lua` into the script, runs the tests in `tools/` and creates the script and both zips in `dist/`.

## Documentation

- [docs/HANDOFF.md](docs/HANDOFF.md): state of the work and what comes next.
- [docs/NATIVE_NOTES.md](docs/NATIVE_NOTES.md): game internals. Style system, input pipeline,
  weapons, DSD, Royal Guard, HUD, offsets and enums.
- [docs/REFRAMEWORK_LESSONS.md](docs/REFRAMEWORK_LESSONS.md): hooking, threading and debugging lessons.
- [docs/APPROACH_HISTORY.md](docs/APPROACH_HISTORY.md): what was tried and why the current design won.
- [tools/](tools/): static-analysis scripts (function map, field cross-references, disassembly, AOB check).

## Credits

K

Thanks to SheriffSnake82 (Dante Style HUD Colors) for showing how the style letters can be recoloured.
