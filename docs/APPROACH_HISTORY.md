# Approach history

How the current design was reached, so nobody repeats the dead ends.

| Version | Approach | Result |
|---|---|---|
| v0.1–v0.2 | Rewrite action flags after `PadInput.update`; set `currentStyleAction` for the chord | Chords partly worked; vanilla inputs leaked (DT on LB release, LT gun switch). |
| v0.3–v0.4 | Remap the button argument of `checkButton` per action, then per physical button | Looked dead. The cause was the nesting bug below. |
| v0.5 | Synthetic `padButton` written at the first `checkButton` | Never actually ran, because of the same bug. |
| v0.6–v0.7 | Flag writes plus answering `isButton*` queries | The game never calls those query methods (counted: 0). |
| v0.8 | Found that two pad updates don't nest; a "Dante update active" flag was cleared on most frames | Writes started landing; LT = DT worked. |
| v0.9–v0.10 | Swap `currentStyle` for the whole frame during a chord (Option 1) | Worked, but changed the HUD and Swords Formation. |
| v0.11–v0.12 | Read bindings from `keyAssignArray` and limit to GameActions 0..16 | Fixed bindings flipping between custom and default layouts; forcing high bits broke delay flags. |
| v0.13–v0.18 | Disassembly-led scoped swap: only style-deciding functions (`checkSpecial0`, `checkCommand`, strings, charges, RG controller, DSD sheath, FSM conditions) see the chord style | Strings, holds, RG and DSD worked. Buffering across styles (for example out of a Trickster dash) and the dash hop could not work, because the game's style-change cancels require a real switch. |
| v0.14–v0.16 | Input seam rebuilt: synthetic `padButton` on every `checkButton` of Dante's pad, keyed on the target object | No leaks. |
| v0.19+ | "Vanilla with perfect execution": chord = style-change input + Style Action through the input seam; nothing written into Dante's state | All vanilla tech works. Style Action waits for the switch to land; Dante returns to the Home Style on chord release. |
| v0.22 | Swords Formation pin (`checkSupportType`) removed by default | That function also sets DSD's sword type; pinning it broke DSD Swordmaster. |
| v0.24–v0.30 | HUD style letters moved to their chord buttons' face positions | Worked mechanically but never looked right (letter art isn't centred in its panel; moved positions persist across script reloads). Removed in v0.31. |
| v0.31 | Previous-weapon cycling via the game's own `changeWeaponS/L` with a forced target | Native weapon-change flow; the D-pad becomes next/previous sword and gun. |
| v0.35 | Release cleanup: toggle chord mode, yellow letter glow as the chord indicator (`via.gui.Control.ColorOffset` on `SC_*`), menu reorganised (Buttons / Options / Debug), debug log off by default | Release candidate. |
| v0.36–v0.38 | Chord indicator: material recolour attempted (letter meshes have no material params) → replaced by native HUD elements (all glass panels + slight grow, optional tint); Twosome Time made independent of the controls toggle | Release candidate. |
| v0.39 | Keyboard & mouse (keyboard bits = merged padButton minus controller bits; Ctrl/Alt read directly; scroll = Change Target); Twosome Time Streamline (tap = Power Shot, mash = Twosome Time); indicator variants removed | Pending test. |
| v0.40 | Fix: settleFrames/returnDelay defaults had been swallowed by a comment in v0.39 (nil compare on the first chord froze input). Errors now fall back to vanilla input for the frame. Added tools/lint/check_script.py (syntax + config-key check). | Pending test. |
| v0.41 | Chord indicator: SC_X ColorScale set in LateUpdateBehavior (yellow, brightness >1 glows); optional glass material colour | Pending test. |
| v0.42 | Lock-On role (default RT); new defaults: Chord LT, Home RB, DT LB, Lock-On RT, red letters + glass indicator, settle 0, mash window 14 | Pending test. |
| v1.0.0 | Release. Same code as v0.42. | Released. |
| v1.0.1 | Fix: previous weapon went to the next one when the change came late (guns while shooting) or after a second press. The slot index itself now goes back at the press (NATIVE_NOTES 4b). Added tools/test_weapons.py. | Pending test. |
| v1.1.0 | All buttons and keys in the game's own Controls screen (`src/controls.lua`, shared module); own or vanilla layout, swapped with the controls on / off; keys Q / E guns, 1 / 2 swords; the chord's four buttons can be set in the mod menu. build.py replaces build.ps1. | Rows, names, icons, saving: confirmed by K. |
| v1.1.1 | Rows renamed (Home Style Action, Power Chord, Set Home Style); the descriptions follow the rows. | Weapons, on / off, chord buttons, texts fit: confirmed by K. |
| v1.1.2 | Descriptions of Power Chord and Set Home Style as lists with icons that follow the bindings (pad or keyboard page); box made taller for them. | Confirmed by K; pad icons turned into keys once the keyboard was touched. |
| v1.1.3 | Pad icons stay pad icons (CFG_ tags). Release. | Pending test of the icons. |
| v1.1.4 | Descriptions: "Hold and press". Release. | - |
| v1.1.4-private.1 | DMC3's moves (`src/moves.lua`, `tools/build_moves.py`, `build.py --private`): first Wild Stomp in the game, on Hell Cainas. In the state `StyleGunSlinger.Pose` instead of Honeycomb Fire's; shots through `PlayerDante.createShell`; kick = Balrog's hit 470 with heavier numbers. No flying body, aiming, time limit, sound of the kick. | K: works; both guns seemed to fire, kicks too early, body flies sideways, shot dead it doesn't fly, reach too short. |
| v1.1.4-private.2 | Stomp: Ebony's shots, aimed into the body; no lock-on needed; reach 1.5 m; every press counts, 26 frames until the kick; the demon held in its place; kick where he looks, turning to a demon within 45 degrees (option Straight Shot); shots don't kill. Boot height as in the film only. | K: all good; but Power Shot or Twosome Time sometimes come before the stomp. Log: nearly every stomp began on a demon he had just shot; a Power Shot in the air can knock it off the boot. |
| v1.1.4-private.3 | Stomp also on a demon that is flat but still in its landing motion (up to 1.9 s before it counts as lying); while one within reach still bounces, mashing isn't Twosome Time. Temporary log lines: the flight, and why a press wasn't a stomp. | K: works; not yet during the little bounce when it lands. Log: refused at frames 5 to 33 of motion 212 (landing after a launch). Flight 8.5 to 8.7 m, launch speed as in DMC3. |
| v1.1.4-private.4 | The boot takes a demon that still bounces, if it is low and slow, and presses it down: its landing motion is blended over to where it is flat (`changeMotion`, 10 frames) while the foot comes down. Temporary log lines out. | K: feels great, all works, the basics are solid. In Devil Trigger it skips to the kick. |
| v1.1.4-private.5 | Stomp in Devil Trigger: the summoned swords' hits no longer throw the demon off the boot or stop its flight from the kick; the kick throws harder there (three sizes in the menu). Temporary log lines: every hit on the demon, the flight. | K: works, plain stomp unchanged; L is the one. |
| v1.1.4-private.6 | Stomp: the kicked body hits every demon it meets, once, goes through them, stops at big ones; time to shoot by style rank (2, 3, 4 s); L in Devil Trigger is the rule. For tests: a button that makes a Hell Caina. | K: button, turning, time limit work; the body goes through the others without a hit. Log: met seven, `NO HIT` each time, the script wanted a hurt shape that was on at that moment; one passed too far away. |
| v1.1.4-private.7 | The body's hits: hurt shapes whether on or not; it reaches 1.2 m from any joint, hands and feet too (0.9 from hip, chest, head). Temporary log line: by how much it missed one. | K: works, also several in a line and in Devil Trigger; reach just right. Log: ten met, ten thrown. |
| v1.1.4-private.8 | Sounds for the kick: five swings, six shouts to choose from, played from the menu, too; Balrog's sound list added to Dante's. Log lines for the body are out. | K: plain whoosh, long karate shout. Log: Balrog's sounds weren't there after adding his list. |
| v1.1.4-private.9 | K's two sounds are the rule, the choice and Balrog's list are out. | |
| v1.1.4-private.10 | Stomp on Hell Antenora, Hell Judecca, the Empusas, Scudo and Proto Angelo; the kick throws the one under the boot however tough it is; the test button makes any demon on the list. | |
