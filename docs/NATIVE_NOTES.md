# DMC5 native notes (current Steam build)

These notes come from disassembling `DevilMayCry5.exe` and from the REFramework IL2CPP dump
(`il2cpp_dump.json`, `Enums_Internal.hpp`). Offsets and addresses are for the current Steam build and
may shift in a future patch. Re-derive them with the scripts in `../tools/`.

Image base `0x140000000`. Methods carry a numeric suffix in the dump (for example
`checkSpecial0110278`). REFramework's `get_method("checkSpecial0")` finds them by plain name.

---

## 1. `app.PlayerDante`: style and weapon fields

| Field | Offset | Type / notes |
|---|---|---|
| `currentStyle` | 0x1888 | `StyleType`. Gameplay reads this field inline and never calls the getter. |
| `nextStyle` | 0x188C | `StyleType`. The collab trainer's style-button hook compares the requested style against this. |
| `currentStyleAction` | 0x1890 | `StyleType`. Written by `updateCurrentStyleAction` / `updateCancelBefore`; read by `checkStyleCombo`. |
| `styleChangeTrigger` | 0x1894 | `StyleChangeTrigger` { None 0, Some 1, Change 2 } |
| `styleReserveType` | 0x1A60 | `ActionReserveType` { None 0, AttackS 1, AttackL 2, TrickStar 3, SwordMaster 4, GunSlinger 5, RoyalGuard 6 } |
| `currentWeaponS` | 0x18B0 | `WeaponS` { Rebellion 0, Spada 1, DevilSword 2, Balrog 3, Cerberus 4, Emperor 5, EmperorRB 6 } |
| `currentWeaponL` | 0x18D4 | `WeaponL` { Ebony_Ivory 0, CoyoteA 1, KalinaMk1 2, KalinaMk2 3, DoubleKalinaAnn 4, FaustHat 5 } |
| `weaponBalrog` / `weaponCerberus` | 0x18CC / 0x18D0 | Balrog { Punch 0, Kick 1 }, Cerberus { Nunchaku 0, Pole 1, Triplet 2 } |
| `slotWeaponS` / `slotWeaponL` | 0x1928 / 0x1930 | `List<WeaponS>` / `List<WeaponL>` (equipped loadout) |
| pad input pointer | 0xEF0 | `app.PadInput`; the style-change cancels read `[+0xEF0]+0x48` (`buttonTriggerFlags`) |

`StyleType`: Trickster 0, Swordmaster 1, Gunslinger 2, Royal Guard 3.

Other offsets from the collab trainer source: `+0x1800` gauntlet, `+0x1AD8` isEmDante.

---

## 2. Input: `app.PadInput`

### Fields

| Field | Offset |
|---|---|
| `delayCount` (Single[]) | 0x10 |
| `buttonOnFlags` | 0x3C |
| `oldButtonOnFlags` | 0x40 |
| `buttonReleaseFlags` | 0x44 |
| `buttonTriggerFlags` | 0x48 |
| `maskedTriggerFlags` | 0x4C |
| `keyAssign` (`app.pad.KeyAssign`) | 0x78 |
| `keyAssignArray` (`via.hid.GamePadButton[]`) | 0x88 |
| `padButtonDown` | 0x90 |
| `padButtonUp` | 0x94 |
| `padButton` | 0x98 |

### Update flow (`PadInput.update`)

1. Gets the user pad device and reads the controller into `padButton` / `padButtonDown` / `padButtonUp`.
   Keyboard simulation is merged in through `HIDManager.applySimulatePadFromKeyboard`.
2. Calls `checkButton(keyAssignArray[i], 1 << i)` 17 times, once per `GameAction` 0..16, as direct calls.
3. `checkButton(button, flag)`: if `padButton & button`, it sets `flag` in `buttonOnFlags`. Trigger and
   release come from `padButtonDown`/`padButtonUp` and the old flags.

### Action flags: `flag = 1 << GameAction`

| GameAction | Flag | Default pad |
|---|---|---|
| AttackS (melee) 0 | 0x1 | Y |
| AttackL (gun) 1 | 0x2 | X |
| Jump 2 | 0x4 | A |
| Provoke 3 | 0x8 | View |
| LockOn 4 | 0x10 | RB |
| ChangeLockOn 5 | 0x20 | L3 |
| Dash 6 | 0x40 | (unbound for Dante) |
| Avoid 7 | 0x80 | (unbound for Dante) |
| ChgStyleTS 8 | 0x100 | D-pad Up |
| ChgStyleRG 9 | 0x200 | D-pad Down |
| ChgStyleGS 10 | 0x400 | D-pad Left |
| ChgStyleSM 11 | 0x800 | D-pad Right |
| Special0 = Style 12 | 0x1000 | B |
| Special1 = Change Sword 13 | 0x2000 | RT |
| Special2 = Change Gun 14 | 0x4000 | LT |
| CameraReset 15 | 0x8000 | R3 |
| DevilTrigger 16 | 0x10000 | LB |

The flag constants are static fields of `app.PadInput` (`AttackS`, `Style`, `ChgStyleSM`...).
The higher bits are shared with delay/buffer flags (`DelayDash`, `DTRecovery`...). Don't force them.

### `via.hid.GamePadButton`

| Button | Bits |
|---|---|
| D-pad Up / Down / Left / Right | 0x1 / 0x2 / 0x4 / 0x8 |
| Y / A / X / B | 0x10 / 0x20 / 0x40 / 0x80 |
| LB / LT / RB / RT | 0x100 / 0x200 / 0x400 / 0x800 |
| L3 / R3 | 0x1000 / 0x2000 |
| View | 0x4000 |
| Menu | 0x8000 |
| Decide (confirm, mirrors A) | 0x20000 |
| Cancel | 0x40000 |

Read raw state with `via.hid.GamePad.getMergedDevice(0):get_Button()`.

### Keyboard & mouse

- `PadInput.update` calls `HIDManager.applySimulatePadFromKeyboard(pad, &on, &down, &up)` and ORs the
  results into `padButton` / `padButtonDown` / `padButtonUp` (+0x98 / +0x90 / +0x94) just before the
  binding checks. Each keyboard key (`app.config.KeyLink`: `Key`, `Default`, `GameAction`) becomes the
  **pad button bound to that action**. So keyboard input is visible as `padButton & ~controller bits`.
- `via.hid.Keyboard.get_MergedDevice():isDown(KeyboardKey)`, where `KeyboardKey` = Windows virtual-key
  codes (Shift 16, Control 17, Alt/Menu 18).
- `via.hid.Mouse.get_MergedDevice():get_WheelDelta()`.

### Gotchas

- Two `PadInput` objects update per frame (the player's pad and another one), and they do **not**
  reliably nest. They likely run on different threads. Never track "which update is running" in global
  state. Key everything on the object being checked (`args[2]`).
- The player's key config is `keyAssignArray` on the player's pad. Read it directly. Capturing bindings
  from `checkButton` calls mixes in the other pad's default bindings.
- The game ignores late edits to the flags. The reliable seam is `padButton` (plus Down/Up), written
  before each `checkButton` on the player's pad.

---

## 3. Style action: who reads the style

### Dispatch

- `PlayerDante.checkSpecial0` is the Style Action check. It reads `currentStyle` once and branches:
  Trickster, Swordmaster, Gunslinger, or `checkRoyalGuard`. There is an early branch: if `[this+0x9B0]==2`,
  it does `setAction(0x87F)` and skips the switch.
- `PlayerDante.checkCommand` runs `checkCommandFP/BP/LP/RP` (locked-on directional style moves). These
  run only with a direction, so neutral locked-on presses go through `checkSpecial0` like unlocked ones.
- `updateCommand`, `updateCommandType` (writes `currentStyle` on a style change), `updateCharge`,
  `udpatechargeSpecial0`.
- No direct call sites: these are reached through virtual or delegate calls. Hook at entry.

### Style-change cancels (why a real switch matters)

`updateStyleChange{TrickStar,SwordMaster,GunSlinger,RoyalGuard}Cancel` are the vanilla "switch style
mid-move to cancel" mechanic. Each one requires:

- the current action's cancel flag `[action+0x8E]`;
- that style's style-change trigger flag in `buttonTriggerFlags` (`[PlayerDante+0xEF0]+0x48`; Trickster tests bit 0x100);
- `styleChangeTrigger == 2`;
- `currentStyle` == that style.

The game then calls `setAction(...)` (for example 0x85F for Trickster). Faking the style per function
cannot satisfy these, which is why the mod sends real style-change inputs.

### Other style readers (field `+0x1888`)

- Strings and cancels: `checkStyleCombo`, `updateStyleCancel`, `updateStyleComboCancel`,
  `updateStyleDelayComboCancel`, `updateMirageCommandCancel`, `checkGunCancel`.
- Charges: `onCharge*` / `onCheckCharge*` (Swordmaster for melee holds, Gunslinger for gun holds).
  `WeaponEbony` / `WeaponIvory` `onCharge*`, and `WeaponEbonyIvory.doAttackL` / `effectTrigger`.
- Royal Guard: `player.pl0100.RoyalGuardController.update` checks for Royal Guard every frame and
  ends the guard otherwise. Hits are resolved by `guardCheck`, `getParryLevel`, `onCheckDamageCatch`,
  `setDamageHit`, `setShotGuardAction`, and `AutoGuardManager.isRoyalDevilCounter`.
- Cavaliere: `fsm2.player.pl0100.DanteEmeperorGearChangeAction` (`checkInput` / `update` / `end`).
- State machine conditions: `fsm2.player.pl0100.DanteCheckStyleCondition.evaluate`,
  `player.DanteStyleCheckCondition.evaluate` (AI think), `player.CheckDanteChargeCondition.evaluate`.
- `onAttackHit`, `getShellRelatedToWeapon`, `setDevilTrigger`, `createBackupData` / `restorePlayerData`.

---

## 4. Devil Sword Dante: `app.DevilSwordSheathController`

- `update`: reads `currentWeaponS` (compares with `DevilSword`) and checks `currentStyle == Swordmaster`.
  Under those conditions it moves the sheath into a Swordmaster state (`setAction` on the sheath). To
  be safe, after switching to Swordmaster give it a frame before pressing Style.
- `checkSupportType`: switches on `currentStyle` and writes the sword "support type" to `[sheath+0x90]`.
  This drives Swords Formation's behaviour *and* gates the DSD Swordmaster action. Forcing a different
  style here breaks DSD Swordmaster.
- `checkAutoGuard` (Royal Guard) and `checkRoundTripsReserve` also read the style.

---

## 4b. Weapon switching

- `PlayerDante.updateWeaponChange` (0x1419c9c60, called once per update from `doBeforeCharacterUpdateCommon`) does it in two parts:
  1. **At the press** (trigger flag 0x2000 / 0x4000, pad `isEnable`, count >= static `SlotChangeMinimum`, not in Sin Devil
     Trigger = `[this+0x9B0] == 2`): `slotChangeWS/WL` = Next (2) for this one update, and `currentSlotWSID` (+0x1940) /
     `currentSlotWLID` (+0x1944) = (slot + 1) % count.
  2. **When Dante is free:** `get_isWeaponS/LChange` is true as long as `get_nextWeaponS/L` (= list[slot]) isn't the current
     weapon; then `changeWeaponS/L(next)`. Guns wait for more than swords do (tag 0x5868345e on layers 0 and 2, status
     0x800), so their change often comes many frames after the press. `updateGunCancel`, `updateStyleCancel`,
     `updateCommand`, `gunCheck`, `setDevilTrigger` make the same call.
- `changeWeaponS/L` sets the current weapon and puts the slot index on it (`setSlotWeaponS/L`); it does nothing if the weapon
  is the current one.
- The game only cycles forward. **Previous weapon (v1.0.1):** in a pre-hook on `updateWeaponChange` the slot index goes two
  back before the game adds its one. v1.0.0 changed the argument of the first `changeWeapon` call within 60 rendered frames
  of the press instead, while the slot stood on the next weapon: a change that came later, or after a second press, went
  to the next one.
- Also in this area: `setWeaponSID`, `checkWeaponChangeActiveWeaponS/L`, and the
  `isWeaponS/LChange(Trigger)` flags.

### Weapon HUD (`app.ui1018GUI`)

- `ui1018GUI` has `watcherWL` (+0xC8) and `watcherWS` (+0xD0), both `ui1018GUI.Watcher`;
  `Watcher.Type` is { WL 0, WS 1 } (field `slotType` +0x2C).
- `Watcher.update(PlayerDante.SlotChange change, int index)` stores `change` at +0x44. Both 2 and 3
  take the slide path (`setupWeaponSlide`).
- `setupWeaponSlide` picks the slide play state from the static `SlideState[change]`, and the sound from
  `ChangeSE` (change 2) or `ReverseChangeSE` (change 3).
- Dante's `SlotChange` is { None 0, Wait 1, Next 2, Quick 3 }. Vergil's is { ..., Next 2, NextReverse 3,
  Quick 4 }. The HUD tables follow Vergil's layout. Confirmed in game:
  - `SlideState` = [SLIDE_IN, SLIDE_OUT, SLIDE_IN, SLIDE_OUT], so 3 = `SLIDE_OUT` (reverse);
  - `ChangeSE` = [SND_DF_UI_WP_CHANGE_GUN, ..._SWORD];
  - `ReverseChangeSE` = [SND_DF_UI_WP_CHANGE_BACK_GUN, ..._BACK_SWORD].
- Dante's HUD sound container plays nothing for change 3 (`ReverseChangeSE`), probably because those
  events aren't in his bank. The mod keeps change 2, which has a working sound, and swaps
  `SlideState[2]` to `SLIDE_OUT` for that one `update` call.

## 4c. The Controls screen (`app.ui4000GUI`)

Changed by `src/controls.lua`, made to be shared by K's DMC5 mods (one spec per character). More on the menu itself: Blake-Warks,
`docs/MIRAGE_EDGE.md`, *Button menu*.

- Dante's list (`KeyAssign.init`, TargetID 1), GameActions in the order of the rows: 0 1 2 12 16 5 4 13 14 8 9 10 11 15. Keyboard: the same,
  then 3 (Taunt), 18 to 25. Keys: mouse left, mouse right, Space, mouse middle, F, LCtrl, LShift, E, Q, Z, C, V, X, LAlt, R, WASD, arrows.
- Row names go by position from Dante's first text, Options_menu_5000 `371287ae-5a3e-4aec-9025-5fa4dd2d24f0`, in that same order; the descriptions
  under the list, too, from Options_txt_5000 `38048882-88ac-4902-9b87-0edd4f24ef97` (V: look up Options_txt_6000).
- The four style rows (8 to 11) are free for our own actions: `checkButton` can be given another button for these flags
  (0x10000000, 0x20000000, 0x40000000 are JoyCon buttons, 0x80000 the Home button: never set on a PC), so style changes don't need a real button.
- **Two rows with the same button:** `isUniqueKeyAssign` / `isUniqueKeyboardAssign` compare within one character's list and skip rows without a
  button. While they say no, `get_IsCanExit` is false: the screen can't be left.
- **Keys the screen takes** (`ActionKeyList`, set in `.cctor`): A to Z, 0 to 9, arrows, mouse 1 to 5, Backspace, Enter, Space, left / right Shift, Ctrl, Alt,
  F1 to F12, comma, period, minus, slash. Not Tab, not Caps Lock. The scroll wheel is no `KeyboardKey`, so it can't be in a row.
- **The description box of a skill** (pause menu `ui3110`, gallery `ui5011`, Customize `ui2027`: one shared part) is `m_explanation` in `c_explanation` of layout `ui0030`: Text, 500 x 336, font 28, top left, no line breaks of its own. "Command" follows right below. **Eight lines** fit: a line is about 41.5 high (measured in K's picture of 2.0.5 against the distance of the two titles), not what the font's own metrics say (32.7). More isn't cut off, it is drawn over "Command" (seen with the box at 500 x 360). The game's own longest have nine (Japanese, Korean), in English seven.
- **The description box** is `m_description` of layout `ui0010` (Text, 1000 x 50, font 22, top left): two lines; what doesn't fit goes to a next page
  (`PageIndex`) that is never shown. `set_RegionSize` makes room; the controller picture begins about 140 below it.
- **Icons in texts:** `<ICON tag>`, tags of the icon font `ui0010.ift`: BtnU/D/L/R, DirU/D/L/R, LB, LT, RB, RT, LStP, RStP, CenL, CenR, LS, RS, KEY_A,
  KEY_1_L, KEY_CTRL_L, MOUSE_1 ... A plain pad tag becomes a key of the menus when the keyboard was used last (BtnL: B, BtnU: V, LB / RB: Tab);
  with `CFG_` before it (CFG_BtnL) it stays the pad's button. The `ACT_` tags of the game's own texts are turned into them by `app.IconTagConverter` (by GameAction, following the
  bindings). Static helpers there: `getKeyAssignIconTag(GameAction, UserPad.Button)` (what the pad has now), `getKeyboardIconTag(key, isBindKey)`.
- `setupKeyConfigList` is called for the pad's page only, `setupKeyboardConfigList` for the keyboard's only.
- **Who else reads the list, and by what:** `getParamString`'s neighbour (`LogDataSnapshotOriginal.getKeyAssign`) finds links by `ID`. The pause
  menus' button overview (`ui3105GUI` / `ui8001GUI.updateControllerInfo`) goes over the static `ActionButtonList`: text i of `padInfoText` belongs to
  the link whose `Button` is entry i, and its name is picked by that link's **`Default`** (its place in the same list). So never change a link's ID or
  Default; only its place and its button. Names of our own are written over the texts after that call. (UBW gives links new Defaults, so V's overview
  should show wrong names: not looked at yet.)
- `updatePlayerPadInput` also refills GameManager's list of KeyLinks (+0xC8) from the save: after a change of the keys it has to be called, too.
- A list of plain defaults may be the one from before the save is read: don't take it for the player's own layout.
- REFramework: `thread.get_hook_storage()` is shared by all scripts hooking the same method. Use a name of your own in it.
- Keyboard to pad (`HIDManager.applySimulatePadFromKeyboard`): for each KeyLink with GameAction < 18 the pad button in `keyAssignArray[GameAction]`;
  an action without a pad button is dead on the keyboard, too.
- `keyAssignArray` has 26 entries, `PadInput.update` checks 0 to 16 only.

## 5. HUD

- The style HUD reads the style through `PlayerDante.get_currentStyle` (the getter). Gameplay never
  calls it, so overriding the getter's return changes only the HUD.
- The mod no longer moves the style letters: the layout couldn't be made to look right. The findings
  stay here for reference.
- Player HUD: the GameObject named `c_pos` that carries `app.ui1015GUI`. Several HUD objects are named
  `c_pos`, so find it with `scene:findComponents(typeof app.ui1015GUI)`. Find its `via.gui.GUI` with
  `getComponent`, then call `get_View`.
- Style diamond: `View/c_all/c_direction/c_StyleChange/` holds four panels.

  | Panel | Style | Position | Letter art offset |
  |---|---|---|---|
  | `c_T` | Trickster | (73, 32) | `SC_T` (3, 1) |
  | `c_R` | Royal Guard | (71, 109) | `SC_R` (3, 12); also holds `c_R_gauge` |
  | `c_G` | Gunslinger | (52, 62) | `SC_G` (-8, 0) |
  | `c_S` | Swordmaster | (102, 60) | `SC_S` (0, 0) |

  Each panel also holds `*glass`, `c_shards` and `effect_glass_effect`. Move a letter with
  `set_Position(Vector3f)` on its `c_*` panel; the children follow. The game sets these positions once
  and never animates them; the active letter's growth happens below the panel (scale stays 1.0). A
  script reset does not reload the HUD, so moved positions persist. Keep the vanilla values as
  constants instead of reading them back.
- Same HUD: `c_DevilTrigger` (DT/SDT gauges), `c_HP_all_20` (health).
- Colour: `via.gui.Control` (Panel etc.) has `ColorScale` (Float4) and `ColorOffset` (Float3). Setting
  them on the `SC_*` panels has no visible effect on the letters.
- The letter art is `mesh_SC_*`, a `via.gui.Mesh` (DrawableElement, not a Control). Its colour is in
  material parameters: `get_MaterialParamCount`, `getMaterialParam(i)` -> `via.render.MaterialParam`
  (`MaterialName`, `VariableName`, `Type`, `ValueF` as Single or Float4), and
  `setMaterialValueF(material, variable, Float4)`. In this build REFramework only exposes the
  `Single` overloads of `get_ValueF` / `setMaterialValueF`, and the letter meshes report **0 material
  parameters**, so the red is baked into the asset and can't be recoloured from a script.
- Each letter panel `c_X` has a glass panel `Xglass` that the game shows only for the active style.
  Showing all four, scaling the letters and `ColorOffset` tints were tried as a chord indicator and
  rejected (ugly, wrong spacing, no effect).
- **Recolouring the letters works** (learned from SheriffSnake82's "Dante Style HUD Colors"): the letter
  texture is white and the red is the `ColorScale` of the letter control `c_X/SC_X`. Set it in
  `re.on_pre_application_entry("LateUpdateBehavior", ...)`, after the game has updated the HUD; set
  earlier, the game puts its own colour back. Values above 1 glow. Keep the original alpha.
- Glass colour: `c_X/Xglass/c_glass/mesh_T_Glass`, `getMaterialValueF4` / `setMaterialValueF4("phong1",
  "GlassColor_Surface", Vector4f)`; vanilla is 0.392 grey. (The letter mesh has no material parameters;
  the glass mesh does.)
- Other style HUD code: `app.ui1015GUI.updateBattleStyle`, `app.ui1027GUI.updateBattleStyle`,
  `StyleChangeStateFinished` (ui1015/1016/1027).
- The style-switch sound and voice come from `PlayerDante.setStyle` (`GameModel.triggerSE`,
  `triggerPadSE`) and the `PlayerDante.Effect.StyleChange.*` effects.

---

## 6. Weapon / misc enums from `Enums_Internal.hpp`

- `app.PlayerDante.WeaponS`, `WeaponL`: see section 1.
- `app.menu.TutorialType` includes `StyleAction 45, Trickster 46, Gunslinger 47, SwordMaster 48,
  RoyalGuard 49`. This could matter for in-game control prompts.

---

## 7. Collab trainer notes (SSSiyan/dmc5_collab_trainer, `tu6-backport`)

- Style-button hook: AOB `44 39 83 8C 18 00 00` = `cmp [rbx+0x188C], r8d` (Trickster). The Swordmaster,
  Gunslinger and Royal Guard compares follow at -0x22 each (`cmp dword ptr [rbx+0x188C], 1/2/3`).
  These are the per-style "requested style" checks in the style-change path.
- `AllStart`: reads `+0x1888 == 3` to allow Royal Guard cancels.
- Build: CMake, ClangCl (inline asm needs it), MinHook, vendored REFramework SDK.

## REFramework: things that differ between versions (read in its source 2026-12-28)
- **Before 2026-11-20 (`b41a1b2`) an object kept by a script can be lost.** A push of an object Lua knows already cleared the wrapper's collector bits; stored into a table or upvalue older than about two frames it was collected although still held, and its reference given back. So `t[k] = x:add_ref()`, `x:add_ref(); t[k] = x` and `up = sdk.create_instance(...):add_ref()` lose it two frames later. Safe: a new table each time (`s = { e = e }`), or storing the new object first and `add_ref` after.
- **From 2026-05-24 (`06c8e3e`) to 11-17 (`03b2500`) a method called on a value type reads garbage in DMC5** (all games up to TDB 73): `Guid:ToString()` above all. Ids of texts are read from memory instead (`guid` in `src/skill_list.lua`). Blake Works' `src/menu.lua` still uses `ToString`.
- **Its own Lua errors (a wrong field, an error in a hook) are not in the log** unless "Log Lua Errors to Disk" is on (ScriptRunner; off by default). A clean log proves nothing about them; what our `guarded` catches is always there.
- Before 2026-11-24 (`6e4324d`) a call made from inside a hook shared the argument buffers of the call it interrupted (vectors above all).

## Downed enemies (read in the code 2026-12-23, not tried in the game)
- **Is one lying?** `Character.updateDownStatus` (0x1413a1620, in every character's late update) sets it in `tempStatus` (0x3B8, flags at +0x10) anew each frame: `Down` 0x20000, with `DownFaceUp` 0x40000 or `DownFaceDown` 0x80000.
- **How long:** the state `app.fsm2.enemy.DownLoop` takes its time from `Enemy.getDownLoopTime` at the start (a base with some chance in it, from the enemy's own data; Em5800 and Em5801 have their own) and counts `Timer` (0x60) down; at 0 the state ends. Holding `Timer` should keep it down.
  `Em0700`, `Em5300`, `Em5800`, `Em5801` have down states of their own.
- **Actions all enemies share** (`app.Enemy.ActionEnum`): `DownLoopFaceUp` 3100, `DownLoopFaceDown` 3101, hit while lying `DamageDownFaceUp` 3102, `DamageDownFaceDown` 3103, death there 4010, 4011. Hell Caina's state machine: `DownLoopFaceUp` / `FaceDown` (motions 2/601, 501) leave by `GetUpCondition`; `DamageDownFaceUp` / `FaceDown` (2/603, 503; 46 and 42 frames) go back into the loop when their motion ends, and the loop's start takes a new time.
  `Em0000.setDamageReaction` (0x141e33f00) turns the damage type into an action: `Down` gives 3102, or 3103 if it lay face down the frame before.
- `DownLoop`'s owner is at +0x40, `Timer` (+0x60) goes down by the owner's `deltaTime`.
- **Which reaction a hit gives** (`HitController.getReactionDamageType`, 0x142387320): `DamageTypeBlown` if the hit passes the target's threshold for that, else `DamageTypeLean` if it passes the smaller one. Values (`AttackUserData.DamageTypeEnum`): 0 Minimum, 1 NormalS, 2 NormalL, 3 Collapse, 4 Blown, 5 Upper, 6 Slam, 8 DiagonalBlown, 9 Spin, 13 Down, 14 DownBound, 18 StraightBlown.

## Dante: states, shots and hits for moves of our own (read 2026-12-23; used by `src/moves.lua`)
- **A state to borrow: `StyleGunSlinger.Pose`** (the pose after a change to Gunslinger; the other styles have theirs): plays one motion (2/700, 221 frames), goes back to standing when it ends (`PlayerCommonAction.ReturnToWait`), walks off with the stick once the motion's track says `AllStart` (`MoveCancel`). Its parent does nothing.
  `EI_HoneycombFire.Start`, planned first, goes on to `Fire` when its motion ends, and its parents aim his arms and look for targets: whatever goes wrong there ends in Honeycomb Fire.
- **What he may do in a motion** is in its `app.PlayerDanteTrack`: `<what>Reserve` (a press is remembered) and `<what>Start` (done): Attack00, Command, Jump, Gun, Style, Provoke, All. `ConstLongWeapon` 0 = Ebony & Ivory in his hands.
- **A shot:** `CreateShellAction.update` (0x140998a60) takes the motion's `app.ShellTrack` (`Player.shellBaseTrack`, 0xD38) and calls `PlayerDante.createShell(ShellTrack)` (0x1419c3f20). A script can call that with a `ShellTrack` of its own (`updateInitialize`, then `ShellID`): without a start joint it leaves from his chest, without a direction it goes at what he is locked on to.
  Sound and muzzle flash are on by default. IDs (`app.ShellID`): 53 EI_Normal, 54 EbonyShot, 55 IvoryShot, 56 / 57 RainStorm, 58 / 59 TwosomeTime Ebony / Ivory, 60 / 61 HoneycombFire Ebony / Ivory. **Ebony is the left gun, Ivory the right one** (prefabs `wp01_001_ebony` / `_ivory`: models `_00` / `_01`).
  `Direction` (as seen from him) and `StartJointName` of the track are kept if set.
- **The flash of Ebony & Ivory goes by his style at the shot** (read 2026-12-28): `Weapon.createShell` (0x140387c90) -> `WeaponEbonyIvory.effectTrigger(level)` (0x1422e2c00); level = the charge's (0 without), and with `currentStyle` 2 four more -> `EPVExpertMuzzleFlashCustom.play(level)` (0x141b6a010) plays only the elements with just that `Level`. `epve_wp01_001_muzzle`: 0 to 3 plain (`efd_wp01_001_000_*`), 4 to 7 "gun style" (Ivory `001_*`, Ebony `002_*`).
  So a shot of ours outside Gunslinger, whatever its `ShellID`, has the plain flash, unless a hook on `effectTrigger` gives it the four (`src/moves.lua`). The level is the only condition: `play` ends the gun's last flash and makes the new one, every time. Which gun it leaves from: `getShellRelatedToWeapon` (0x1419c4e20), even IDs 54 to 60 Ebony, odd ones 55 to 61 Ivory; without that gun's object no shot at all.
- **How Capcom goes on with Twosome Time:** `BarrageContinueComboAction` waits for a press of its `Input` (0 AttackS, 1 AttackL, 2 Special0 = Style; `ComboAction.getPadInput`, 0x1420f4c20): `TwosomeTime_Left` for the gun button, `TwosomeTime_Right` for the style button.
- **The Gunslinger action** without a direction is inside `PlayerDante.checkSpecial0` (`checkGunSlinger` is never called, only its copy in there): asks the gun (`doAttackP`), answers whether something began. Hook it there.
- **Kicks:** his hits are sets in `pl0100_dante.rcol`, asked for by number (`reqId5` to 8 of a motion's `ColliderReqTracks`), whatever weapon he holds. Balrog's with the right leg: 452 (Combo A, second), 470 (Combo B, round kick; also a volume before him from the floor up), 467; with the left: 454, 494, 551 to 555. Heavy: 540 (reaction 300, DiagonalBlown), 454 (Blown), 555.
- The motion bank is added as for V (`DynamicMotionBank` behind the slots there are). Free bank number used: 390.
- **Before it lies it lands** (Hell Caina, `em0000_damage.motlist`): thrown, slammed or felled it is in `DamageBlownFace*Land`, `DamageUpperLand`, `DamageSpinBlownLand`, `CollapseFace*`, `DamageSlam`, `DamageWall`, `DamageStraightBlown` for 1 to 2.8 s, the last 0.6 to 1.9 s of it flat on the ground. Flat for good (hip, stomach, chest under 0.3 m) from: 202 frame 59 of 135, 205 50 of 103, 212 67 of 126, 215 35 of 127, 232 27 of 100, 252 55 of 168, 303 22 of 66, 402 19 of 84, 403 34 of 111, 500 57 of 94, 600 89 of 135. Then `DownLoopFace*`. After a launch (212) it doesn't slide at all, but stays half upright, 0.6 m high, until frame 60.
- **His shots push a lying demon:** about 8 cm each face up, 5 cm face down, at most 2 cm a frame (log).
- **The way it flies from our kick** (Blown; measured in the game every 6 frames, five kicks, all alike): leaves at about 12 m/s, slows to 9 in the air, highest 0.58 m, touches down at 4.7 m after about 32 frames, slides on in its landing motion (202 or 205), 7.8 m after 60 frames, 8.5 to 8.7 m in the end. (The 5.7 to 6.2 m noted before was read before it had stopped.)
- **Where a hit throws** (`HitController.setHitVec`, 0x142388320, by the attack data's `HitBackDir`): 4 AttackAngle = where the attacker looks; 7 ToAtkOwnerInverse = from the attacker's root to the target's. A lying body reaches up to half a metre beside its root, so 7 throws it anywhere.
- **Thrown, a demon begins standing** (motions 200 and 203), wherever it lay. The small ones are flat by frame 16; Judecca (hip 1.7, head 2.6 m) by 26, but her flight S is over after 21. The bounce off the floor is `Slam` (6 in both enums, `DamageSlam`, action 3040 without any condition): on the ground at once 301 (lying, head and feet as they were), then 303, as soon as the game takes it for falling and it is on the ground. How high goes by `BlownTransType`: with S the root hardly lifts, with M and more it flies up; it never goes sideways (`em0002_commondamage*`). `Down` and `DownBound` (4 and 5) are only `DamageDownFaceUp` / `FaceDown` (3102, 3103) on all of them, the flinch of one that lies.
- **Sparing a target:** `HitController.checkNoDieAttack(info)` is asked for every hit on the one that is hit (only caller: `calcDamageValue`); true = the hit leaves it its last bit of life.
- A demon killed by a hit of type Blown flies, lands and dies there. One killed while lying (`DieDownFaceUp` / `FaceDown`) ends on the spot.
- **How fast and far a hit throws** (read 2026-12-23): the demon's own motion doesn't move it, a shared one does: `Animation/Enemy/CommonDamage`, four lists, bank 90 S, 91 M, 92 L, 93 LL. The hit chooses by `AttackUserData.BlownTransType` (0 to 3). `TransScalingDamage.setMotionTransScaling` (0x140987500) writes it into the character (`commonDamageTransMotionBankType`, 0x480).
  On top a scale, `CustomTransScaleParamID` into `damagecustomtransscale.user` (kit `sh/out54`: XZ, up, down; Dante's own only make it shorter), at 0x440 / 0x444 of the character. Some demons have lists of their own (em0002, 0500, 0600, 0700, 6000), some only size M (em0101, 0300, 0800, 0801).
  | Blown, 200 | speed at the start | highest | touches down | |
  |---|---|---|---|---|
  | S | 12 m/s | 1.1 m | 5.2 m, frame 32 | measured in the game: 4.7 m, 0.58 m high |
  | M | 16 | 0.85 | 7 m, 29 | |
  | L | 23 | 1.6 | 9.5 m, 29 | |
  | LL | 34 | 2.8 | 18 m, 42 | |

  From the files; after that it slides on in its landing motion. In the game (log, metres and frames from the hit, five of which are hit stop): S down at 4.5 m, 33; M 6.1, 31; L 9.0, 33; LL 17.8, 48; at rest at 8.6, 10.2, 13.0, 21.3.
- **Twosome Time** (read 2026-12-25): the left stick aims the second gun, in four directions only. `PadInputGunBlend.update` (0x14248a490) takes `inputAngle` (Player, 0x9ac, the stick's direction in the world, radians) less his own and writes the user variable `uvPadVecter` (`PlayerDante`, 0x19b0): 0 ahead up to 45 degrees, 2 left and 3 right from there to 135, 1 behind. Without the stick (`PadInput.isNoLeverInputL(5)`) it stays.
  `TwosomeTimeChangeCondition` changes the state when the motion's track opens (`PlayerDanteTrack` 0x8b). Two sets of four states: `TwosomeTime_Left` (left gun ahead, right one free; motions 9200 to 9203) and `_Right` (9204 to 9207), each blended out of a level and an upward pose (300/5000 to 5071; stills; the recoil is an action on layer 1, `Skill_EbonyShot` at 3 and `Skill_IvoryShot` at 18), speed 1.5.
  **The beat** (tracks of 5000 to 5020): of 30 frames the gun ahead shoots at 3, the free one at 8, 13 and 18, then a pause; at that speed 2, 5.3, 8.7 and 12 of 20 frames. Mashing makes nothing faster: `BarrageContinueComboAction` only wants one press in every 15 frames, else it ends.
  Whom a shot hits: `WeaponEbony` / `WeaponIvory.createShell` ask `WeaponEbonyIvory.getLockOnRangeInTarget` (0x1422e4140) for the first demon in the sorted list within 30 m, 50 degrees to either side of the barrel and 80 up or down (`TwosomeTimeParameter.LockOnRange`), and send the bullet there; with none (0) it goes straight along the shot's direction.
  The bullets are `app.DistanceShell`: a sphere of 0.25 m, 10 m a frame, straight on, from the joint `vfx_muzzle` of the gun; `AttackID` 1209 the right one, 1211 the left one; damage 6 and 10, `HitDisableTime` 15. `Shell.ignoreHitObject` does nothing for them (`DistanceShell` registers its collider by itself); `addIgnoreHitObject(demon, 2)` on the bullet's `HitController`, right after `ShellManager.createShell`.
  **Ignore lists** (`HitController.onOverlapping`, 0x1423766b0): the number names what the *other* object does: 1 its attacks, 2 its being hit, 4 its pushing. The attacker's list is asked for the target with 2, the target's for the attacker with 1.
  **Gunslinger's level:** `PlayerDante.saveData.GunSlinger.Level`, 0 to 3 for 1 to 4. Texts of the levels: `ReportSkillD_text_6500` to `6520`, and per weapon `8180` to `8320` (in `reportskilld.msg`), put together by `ui2027GUI.setUnlockCheckSkillMemo`.
  **Its poses:** the barrel of the free gun points at 0, 90, 180 and -90 degrees (within 7). Right gun: behind the back to the left, under the left arm to the back; left gun: under the right arm to the right. The motions 5000 to 5071 are one still pose each (one key per joint), the recoil is a layer of its own. In 5070 (left gun to the left) the right gun ahead is upside down, in its sisters upright; it stays so (a file of the game's own path only gets in through Fluffy, not by hand; files with paths of our own load loose). The upward poses are blended in by the target's height (`SetupVHBlendRate`, 45 to 90 degrees).
  So all sides are covered (four times 100 degrees), but the bullet may leave the barrel by up to 50 degrees, and of two demons on one side only the first in the list is ever shot.
- **Reaction to a hit:** `getReactionDamageType` answers from the hit's own types only: `DamageTypeBlown` or `DamageTypeLean`, or -1 for none; -1 sets flag 8 of `DamageInfo` (no reaction). `setDamageType` (0x1423867b0) then converts by a table of the demon's, one row of it for lying ones. Minimum (0) on a lying one keeps it down: that is what Twosome Time's shots give.
  **The table** (from the code, 2026-12-23; its contents read out on the 24th: kit `outcp.tar`, `dmgtab.py` prints it) is `CharCommonParam.DamageTypeConvert`, by kind of demon (`DamageTypeCharEnum`: one row for all small ones, own ones for em0002, 0101, 0102, 0500, 0600, 0601, 0800), status and `DamageTypeEnum`; out comes `DamageInfo.DamageActType` (`DamageActTypeEnum`, another numbering: Blown 11, NormalS 1, NormalL 2, Down 4, None -1), and with -1 its flag 3, NoReaction.
  `setDamageReaction` of each demon then turns the act type into an action. Blown is `DamageBlown` (3020) on every ordinary demon, lying or not (their jump tables, kit `pc_tools/jt.py`). So 11 in `DamageActType` after `setDamageType` throws any of them.
  Status 0 is on the ground, 1 in the air, 2 lying. Every ordinary demon answers Blown with Blown (11), lying ones too, and anything weaker with Down (4) while lying. Exceptions: Empusa Queen and Behemoth never fly (a stagger), the bats only out of the air or lying, Death Scissors only with status 1.
  **Points of Twosome Time's bullets** (`shl01_001_00` / `01_twosometime.rcol`, `DmgReactionValue`; near, far): the gun ahead 20, 3 for its one bullet a round, the free one 4, 1 for each of three. That holds for the set with the left gun ahead; Ebony is the strong one wherever it points. `calcDamageReaction` multiplies them by the hit's `DamageRateReaction` (one float in `DamageInfo`, read right there), so a hook before it can scale them for one bullet.
  **How much a demon stands:** `DamageReactionThreshold` of the same file, against `DmgReactionLeanPoint` / `BlownPoint` of its `HitController`, which add up over hits. Points for a stagger / a throw: small demons, Antenora, Green Empusa, Scudo 50 / 50; "middle" ones and Judecca 150 / 150; Proto Angelo 200 / 250; "strong" ones 200 / 200; Nobody 400 / 400; "strongest" 700 / 700; Red Empusa 180 / 550; Empusa Queen 520 / never; bosses never. Which class each has: below.
  **Weight and class of each demon** (`CharacterParameter.BaseParameter`: `DefaultWeight`, `UseThresholdCharTbl`, `DownLoopTime` in frames; kit `outbp.tar`, `baseparam.py`, 2026-12-24): Caina, Antenora, Baphomet Middle0, normal; Empusa, Pyrobat Light2, normal; Hellbat Light2, middle; Lusachia Middle2, middle; Scudo, Proto Angelo Middle3; Death Scissors Middle0, middle; **Heavy0** Riot (middle), Chaos (strong), Judecca; **Heavy2** Nobody; **Heavy3** Empusa Queen, Behemoth (strongest). Fury, Green and Red Empusa weren't in it; Fury is built on Riot. They lie 30 (Empusa) to 180 frames, Hellbat 1.
  **A shorter flight:** `TransScalingDamage.TransScaleXZ` (`set_transScaleXZ`), which `updateMotionTransScaling` writes to 0x440 of the character every frame. The slide after touching down isn't part of it, that is the root of the demon's own landing: 4 to 7 m (Riot 7.0 in 202, 4.6 in 205).
- **How Devil Sword Dante's swords follow him** (read 2026-12-28): state `Follow` of `wp01_006_mirage.motfsm2`, `FollowAction.update` (0x141b1c7e0): every frame 0.08 of the way to `get_fixedPosition`, in the world, without the length of the frame. So they are speed / 0.08 behind: 1.15 m in his run (0.10 m a frame), 2.9 m on Free Ride (0.253). `Expansion` and `SupportReturn.Return` put them there once, at the start; those that attack have states of their own.
- **Devil Sword Dante's summoned swords** hit by `wp01_006_mirage.rcol`, component `app.WeaponDevilSwordSheath`. Those that throw: 9, 10, 17, 28, 29, 31, 35, 42, 43, 45, 47, 52, 53, 105 to 108, 111 and more. Ebony & Ivory: none (Twosome Time Lean 0, Power Shot Lean 2).
- `_currentDevilTrigger`: 0 Human, 1 Devil, 2 Majin (Sin Devil Trigger), 3 Max.
- **A hit without a collider** (read 2026-12-23, used by the kicked body): what colliders find goes into the attacker's `AttackList` as `HitInfo`; `HitController.passDamageHitInfo` makes a `DamageInfo` of each (`makeDamageInfo(HitInfo)`) and puts it into `HitManager.DamageList`; `HitManager.doUpdate` works the list off once a frame (`damageProc`) and empties it.
  So a script can call `makeDamageInfo` on the attacker and add the answer to that list. The `HitInfo` needs both sides' `HitController`, the hit's `AttackUserData`, and of the target its object, a `DamageCollidable` (the region is read from its user data) and its `DamageUserData`: copy a real one and change the target's half.
  The target's are in its `RequestSetCollider`: a set with an `app.DamageUserData` (Hell Caina: 5, shapes head, body, leg; 6 when it lies), `DamageType` not 1 (no damage there, `isHitSkip`). **Don't ask for the registered one:** sets are asked for anew every frame, before `UpdateMotion` none was registered (v1.1.4-private.6: every hit dropped).
- `AttackUserData`: `HitStopTime` stops both sides, `AddDamageHitStopTime` the one that is hit on top of that. `StylishManager.get_stylishRank`: 0 none, 1 D to 7 SSS.
- **Making an enemy:** `EnemyManager.PrefabManager` (`getPrefab(EnemyID)`, `requestLoad(id, false)` until `get_Ready`), then `instantiate(via.vec3)`; so does the Collab Trainer.
- **Sounds:** a motion names them (`TriggerIdName`: `WwiseManualTriggerTracks` for the character's own container, `WwiseWeaponTriggerTracks` for the weapon's, `WwiseFacialTriggerTracks` for the voice, with the face). The id for `trigger(System.UInt32)` is murmur3 of that name (UTF-16, seed 0xFFFFFFFF, capitals as written); voices go through `app.WwiseFacialController`, the rest through `via.wwise.WwiseContainer`.
  A container is a list of assets, most of them event lists (`.wel`), and each of those names its bank. Dante's always has his voice, `pl0100_sfx` and `pl_cmn_action`; Balrog's (`snd_wp01_004.wel`) only comes with Balrog. `setContainableAssetCount` / `setContainableAsset` were tried with Balrog's (v1.1.4-private.8): right after it `exists` still said no; not looked into, K picked sounds that are always there.
  Balrog's swings start 6 to 16 frames before the hit, his shouts 6 to 13.
- **Lying demons** (state machines and damage motions of all ordinary ones, kit `outem.tar`): every one of them has the same states and numbers for it (`DownLoopFaceUp` 2/601, `DownLoopFaceDown` 2/501, landings 202, 205, 212, 215, 600, 500), also those that never lie down; what counts is whether the motion is there. Height of the chest joint lying face up / face down, head standing:
  | Demon | up | down | head | |
  |---|---|---|---|---|
  | Hell Caina 0000, Antenora 0001 | 0.12 | 0.16, 0.25 | 1.78 | |
  | Empusa 0100, red ("keeper") 0102 | 0.19 | 0.20 | 1.83 | 0102 has 0100's motions |
  | Green Empusa ("medic") 0101 | none | 0.20 | 1.99 | |
  | Scudo Angelo 0600, Proto Angelo 0601 | none | 0.20 | 1.78 | 0601 has 0600's motions |
  | Nobody 0500 | none | 0.25 | ? | |
  | Riot 0200, Chaos 0201, Fury 0202 | 0.50 | 0.29 | 1.7 to 2.8 | lizards, 1.8 m from hip to head |
  | Baphomet 0300, Lusachia 0301 | 0.41 | 0.22 | 2.35 | float |
  | Hell Judecca 0002 | none | flat | 2.23 | bank 50 (`em0002_damage2`), 2/601 is missing |
  | Empusa Queen 0103 | 0.39 | 0.41 | 3.67 | an Empusa twice the size |
  | Behemoth 0400 | none | 1.19 | | |

  Names by the files; which numbers are Chaos and Fury is taken from their files' names (`riot_slasher`, `riot_red`).
  The chest joint says little about where a boot can stand: the lizards' and Baphomet's middle is 0.7 to 1 m high lying face down, their flanks are low (`tools/lying_sheet.py`).
  **Baphomet** (from his files, 2026-12-27): he lies on his back only out of `CollapseFaceUp` (600), when a stagger fells him that way, or out of `DamageStraightBlown`. Every other landing ends on his front, 205 (thrown on his back) too, he is over before it can be caught (frame 22). Which side is up doesn't show in the Z axis of his chest as on the others (level both ways) but in its Y: 0.5 to 1 up on his front, -0.9 on his back. Between `root` and `Hip` he has one more joint, `bank`, at rest in all his damage motions. In his ragdoll the hip comes first and the box round the standing demon (`Null_Offset`) last; he has four bodies in the tail.
- **Pyrobat 0800, Hellbat 0801** ("byakhee"): lie like the others. The Hellbat's explosion: `Em0801.requestExplodeFromPlayer(isFromBuster)` (0x14073b010) sets a flag that `updateExplode` obeys, but only once it is about to explode (0xfb0, `startExplode`), and not when its weak spot is broken (0xee8). **At its last health every hit with "no reaction" (-1) becomes a collapse** (type 12, action 3010; `onCalcDamageEnd` 0x1407382c0), in the air, too: answer `getDamageAction` with -1, then no action is set. Its hits: 22 for players (1000, 3 m), **23 for other demons (1200, reaction 400, Blown, 6.5 m)**, 26 and 27 the same after a Buster and a finisher.
  **When it is armed** (read 2026-12-25, corrected the same day): a blow that would kill it with its weak spot whole leaves it at exactly 1 health (`Em0801.onCalcDamageEnd`; not finishers and Busters) and takes it down (Collapse). In its states on the ground the action `Em0801Explode` arms it if the health of region 0 is at most 1.0 and the weak spot (region 1, 600 health) isn't broken; `ExplodeParameter.HpRate` comes after that and is 1.0, so it never matters. `startExplode()` does the arming: `IsPrepareExplode`, the variable of the same name (`VariableIsPrepareExplode`, a `UserDataHolderB`), a sound. Then `TimerExplode` (0xfc8) runs to 4 s, on the hard modes 2; it swells in the first second (`IsSwelled`; from then on a hit on the weak spot sets it off); at the end `explode()`: effect, `setForceDie`. With `requestExplodeFromPlayer` set it goes off the next time `updateExplode` runs, dead or alive, and leaves out hit 22, the one for players.
  The way up from lying on its front hangs on that variable, not on the time it lies: not armed it gets up at once (`DownLoopTime` 1 frame). That state, `GetUpFaceDown`, is most of what one sees of it on the ground: motion 502 writhes there until frame 160 and only then goes up (602 the same). `setActionFullName` puts it back into `DownLoopFaceDown`. The lying motion 501 writhes, too: its middle moves by 0.1 to 0.2 m.
- **Into a wall:** a flying demon asks `DamageBlownBase.isHitWall` (0x141a3aab0: its character controller touches one; never when it is dying), then `setWallDamage`; the state is `DamageWall`.
  What it does (read 2026-12-25): only off the ground, or higher up than `EnemyParameter.DamageWallHeight` (0 on all ordinary demons); a ray along the contact of the character controller finds the wall, and the blow must go against it. Then `isDamageWallLandTypeFaceUp` (0xb94) = the way out of the wall is against the way the demon looks: motion 400 (it hits with its front, falls on its back), else 401; `blownLandType` (0xb8c) = 2; the wall's material (0xa20); a sound. `DamageBlown` ends with that and the state machine goes to `DamageWall` next to it (`Damages.` or, on Riot, Chaos and Green Empusa, `Damage.`), which every ordinary demon has. It bounces off 1 to 2 m, falls and lands with 402 / 403. That state can be set directly (`setActionFullName`).
- **Balrog's flames:** `onOwnerAttackHit` gets every hit of Dante's; `addPouchCount` counts those whose `AttackID` differs from the last one, ten within a time ignite it (`updatePunchMode`), while it burns they make it burn longer. That way is left early if a field of the player at 0x18cc isn't 0 (most likely: kick mode); in kick mode the performance ignites it (`updateKickMode`).
  Each kick has a second set for burning gloves (454 and 462, 555 and 561). Our kick has set 470's `AttackID` 1052, one of Balrog's, but the game never counts it (log: 8 before, 8 after; why wasn't looked into).
  Its burning twin is 471, same `AttackID`: `DamageValue` 80 to 110, `DmgReactionValue` 100 to 120, `GuardDmgValue` 250 to 450, `DevilTriggerAdd` 64 to 88, `AttrElement` -1 to 0 (fire). The fiery extra hit (`createShell` 44) only comes with the 13 `AttackID`s in `BalrogParameter.PunchData.MultiHitCompare` (punches; 1052 isn't one). Burning lasts 720, 960 or 1200 frames by level.
  **Which parts are on** (`updateConstParts` 0x140cb5810, each frame): `BalrogTrack.ConstParts` of the motion, or `ConstKeepParts` (R_Hand 1, L_Hand 2, R_Foot 4, L_Foot 8); in kick mode both feet always. `setConstParts` starts and ends the effect of each. Kit: `outbal.tar`.
  **Counting by hand:** `addPouchCount(AttackID)` does it all: one more, the voice for that number, 600 frames until it lapses, and while burning a longer fire. In punch mode `doLateUpdate` lights him at ten; in kick mode only the dance does, there `setBurningMode(1, 0.0)` is needed.
  **The fire of his moves** isn't part of the greave: while he burns `BalrogColliderSwitch` sets Dante's action level to 2, and the motion's effect tracks (`app.VFXLevelTriggerTrack`, `VFXLevelRangeTrack`) start other effects by it. Container 4 of Dante's effects is Balrog's (`epvs_pl0100_balrog_mot_00.pfb`); his straight kicks burn with 4-153 (`efd_03_pl0100_005_122.efx`, on `L_Toe` and `L_Foot`), 7 to 14 frames before the hit. Kit: `outbf.tar`, `efjoints.py`.
  That one is only the small part they share. The big flames are one more effect for each kick, an arc set into the foot's way by offset, rotation and scale of its entry: Flaming Kick 2 to 5 = 4-85 to 88 (`005_126`), 1 = 4-84 (`005_128`, a thrust), Whirlwind 4-82 and 83 (`005_82`), Capoeira 4-44 to 46 (`005_13`). How they lie and how to fit one to another kick: `tools/arc_fit.py`.
  **The sounds of his swings burn by themselves:** a switch in his sound container (`WP01_004_BURNING_MODE`, read from `WeaponBalrog.burningMode`) adds a second sound to `SND_MOT_WP01_004_KICK_SWING1` to `3` and `SHORTSWING_KICK1`; not to `KICK_WSH_ADD` and `SUMMERSALT`. Started with `triggerSE` of `WeaponBalrog`. Kit: `outbs.tar`, `balsnd.py <names>` shows what a sound event of his plays.
- **The pause menu's list of skills** (`app.ui3110GUI`; the way in general: Blake-Warks' `docs/MIRAGE_EDGE.md`, *Shop and list of skills*). Dante's entries are in `ui3110.pfb`, `app.SkillInfo`: SkillID 0x10, OpenType 0x14, Mission 0x18, ids of name 0x20, text 0x30, input 0x40.
  SkillID -1 is always there; 255, 256, 257 are Gunslinger's levels 2, 3, 4 (Rainstorm, Twosome Time, Honeycomb Fire). `registerCategoryData` copies only what he has into `categoryData` and counts.
  Pictures and clips: one prefab per page (`SkillMovieHolder_D_Gunslinger.pfb`), found by the id of the name; an id that isn't on the page gets none. The names stand twice in `skillname_d.msg`, `tagE` (used) and `tagW` (used by neither menu): ids to spare for entries of our own.
  **The gallery's** (Nico's reports, `app.ui5010GUI`, in `ui5000.pfb`): `DanteSkillList` (0x108, `app.SkillListData`) has all skills by page as `app.SkillInfo`. On entering, `registerCategoryData(target, page)` (0x141daa540, target 0x17 Nero, 0x18 Dante, 0x19 V, 0x1a Vergil) copies each page into a `GallerySkillListCategory` of its own: every skill into `DataList`, whether he has it into `UnlockFlg` beside it (what he hasn't shows as unknown), so an entry has to be in the source while that runs. `updateMenuLabel` writes the rows (`SkillItem_List`), `updateExplanationText` name, text and input into panel 7 of `c_PreviewPanel_List`, in every frame; both through ids of texts (`MenuBase.setMessageId`). Clips and pictures come from the same pages of clips.
  **Customize's** (`app.ui2027GUI`): `SellSkillData[1]` is Dante's; the way in is that of Blake-Warks' `src/menu.lua`. His abilities there: 201 Speed, 203 Air Hike, 205, 202 Enemy Step, 204, 207 EX Provocation, 209. Bought, put on and taken off is all `UserCapabilityManager.checkSkillMemory`, `resetSkillMemory`, `isCheckSkillMemory` (access, SkillID), access 0 Unlock, 1 Refer, 2 Possess, 3 Equip: whoever answers those for an id of its own has a skill the save knows nothing of. Taken: 900 to 916 Blake Works, 950 Free Ride. Kit: `outgal.tar`.
  A picture (read 2026-12-27): `ui/gui/ui2000/tex/shop_dante/.../skillname_d_tage_6560.tex.11`, 43808 bytes: BC1 sRGB (format 72), 256 x 256, 6 sizes; the 16:9 frame (256 x 144) in the rows 56 to 199, black above and below. `tools/build_picture.py` writes the same header, byte for byte.
  Clips are asked for with `SkillMovieManager.requestMoviePlay(name id)` (0x1407b7880), only by Customize (`ui2027GUI`) and the gallery (`ui5010GUI`), never by the pause menu.
  A clip is two files (read 2026-12-27): `natives/x64/ui/gui/ui2000/movie/...mov.1` holds 38 bytes, `REMV` and the name `dummy.mp4`, the same in all; the film is under `natives/x64/streaming/ui/...`: MP4, H.264 High 4.2, 320 x 180, 30000/1001, about 1 Mbit/s, no sound (`patch_005`), and beside it the first release's `.mov.1.x64` as WMV (WVC1). `GameManager.get_isPause` with `re.on_pre_gui_draw_element` returning false takes the HUD off outside the menus, but not its models (`via.gui.Mesh`: the style's glass and letters, the frame of the health bar): `set_Visible(false)` on every `via.gui.GUI`'s `get_View` doesn't hide those either (K, not looked into). **The game's own way:** each part of the HUD (`app.HudBase`) calls `checkDrawParameter` (0x141fbc6f0) once a frame: it puts `IsDrawOK` (0xc0), false while the game is paused, else by `HudManager.drawEnable` (0x58, `HudBase.DrawFlag`) against its own `DrawParameter` (0xb8) and `dispTimer` (0xc4); `doUpdate` then opens or closes the part (`setPlayState`). A hook behind it that puts `IsDrawOK` to false takes all 17 parts off, glass and letters, too (K's clips; `tools/hide_hud.lua` in commit 53fa78f).
- **A voice request that plays one of several at random** (`trigger` of `app.WwiseFacialController`, e.g. 0x5C8DB572, his four taunts at a kick): which one it is comes back by itself. Every recording has a mark at its first sample, `dialog_s`, `_m`, `_l` (how wide the mouth opens), and `WwiseFacialController.callbackMarkerInfo(WwiseCallbackMarkerInfo_64)` gets its hash, with TriggerId and RequestId. `via.murmur_hash.calc32(String)` gives the hash of a label (`dialog_s` 828C0D98, `dialog_l` 7B0568B8; it comes 2 to 4 frames after the request). `stopTriggered` and a new `trigger` of the same request in one frame: silence, no mark comes any more. So the new one waits two frames.
- **Dante for a ride of our own** (`src/free_ride.lua`; works in the game): the flags that keep him and a demon from falling are Blake-Warks' (`PlayerStatusTmp.NoAutoFall` 0x1000000000 and `TempStatus.Fly` 0x2, word at 0x10, valid for one frame). A set of hit shapes can be asked for without a motion: `HitController.requestCollider(id, nil)`.
  Hell Caina lying: her root is right under her hip in 601, 603, 501, 503 (so also while she answers a shot); from hip to chest is 171.5 degrees from where she looks on her back, 4 on her front. On her back the Z axis of the chest joint points up (y 0.99; in the landings, too), on her front down.
- **Lua:** one function can hold 200 locals, and `moves.lua` was there: parts of their own go into `(function() ... end)()`.
- **A motion of ours in a state of the game's that moves him** (the leap off the ride): a copy of the state's own motion (0/1200, `BaseMove.Jump.JumpBack.Normal`) with its root joint and sequence tracks as they are and other poses, put in with `changeMotion` once the state plays its own. Bank 0 is `pl0100_basic.motlist`.
- **Never place a body by its own joints when it is moved every frame:** their places are a frame late, the error goes into the next place, and it swings up (the ridden Hell Caina, private.30). (It was the ragdoll below that made it differ from the file at all.)
- **Lying demons are ragdolls** (`app.EnemyRagdoll`, `Enemy.get_cachedEnemyRagdoll`; read in the code, seen in K's log): the lying and landing motions have a `RagdollControllerTrack` with `BlendWeight` 1 (501, 503, 601, 603; in 205 and 212 it rises during the landing). `lateUpdate` calls `updateRagdollSequence`, which takes state and weight out of the track (`get_track`), and in the two land states the demon itself is moved to where its body is, a tenth of the way or at most 10 cm a frame.
  Moved along by a script (21 cm a frame) the body hangs 0.8 to 1.4 m behind. `setStates` (0x168) forces a state for one frame, `lateUpdate` sets it back to 0; the states' hashes are static fields of `EnemyRagdoll.EnemyRagdollStates`. For a body that has to follow its motion: weight 0 in the track and `DefaultStates` in `setStates`, before each `updateRagdollSequence`.
  **Limp in parts:** the states are tables in the demon's `*_ragdoll.rdd`, one number per body (0 off, 2 follows the motion, 3 free). Hell Caina's has 20 bodies, 0 the box round the standing demon, then one per joint, hands, neck and weapon hand too. `via.dynamics.Ragdoll.setStates(i, 2 or 3)` and `setBlendWeights(i, 0 or 1)` after `updateRagdollSequence` (it sets all of them when the state changes, the weight every frame).
  Not every ragdoll has that box: Hell Antenora's body 0 is her hip (names in the file, read 2026-12-26). Ask `getJointName(0)`.
- **Hell Antenora's blades along the floor:** effect 0-5 and the sounds `SND_MOT_EM0001_FX_COUNTER_SCRAPE1` and `3` of her dash (attack motion 102, frames 44 to 55). `3` is the same recording as Hell Caina's `BIGSCRAPE`; both Hells share one event list (`snd_em0000_sfx`).
  For one blade alone there is 0-7 (file `efd_03_em0001_006_00`, only a right side: 1 m to the left, 1.5 m ahead, 20 degrees off). The blades are objects of their own on `L_WeaponHand` / `R_WeaponHand`, along the joint's z: Antenora's 1.33 m, Scudo's 1.82, Proto's 2.79.
- **Where an effect comes out:** at the place of its entry (`Offset`, `Rotation`, `JointName`), but a layer whose `ParentOptions` names a joint hangs on that joint of the character by itself, wherever the entry is laid (out of the files; it fits both of K's tests, but the place itself was never measured). All files of Antenora's scraping blades (`efd_03_em0001_004_01`, `004_03`, `005_00`, `006_00`) name `root`; no entry of the game's with an `Offset` has such a file. Hell Caina's 2-10 (`efd_03_em0000_005_00`) names none and can go anywhere; its way is to its left.
  Gashes in the floor are a decal in the file (`decal_scar_swd_000_00.pfb`): Antenora's have it, Caina's 2-10 hasn't, Dante's 1-1 (Prop) has.
- **An effect a character doesn't have:** copy one of its own entries, put another file in (`setResourcesCount`, `setResources` with an `EffectResourceHolder`) and take over what belongs to that file (`IsLanding`, `EndType`, `ActionOnProviderDestroy`).
- **A sound a character doesn't have:** its `WwiseContainer` holds a list of containers and event lists (`getContainableAssetCount`, `setContainableAsset`); `exists(id)` says whether it knows a sound. One that has started takes no more: a list added then isn't known to it, nor is one given to a container we make ourselves before it starts (`exists` false both times, K's logs, 2026-12-27). The Angelos and Dante have no sound of metal dragged along the floor; the Hells have (`snd_em0000_sfx`).
  `DynamicStates` has all bodies free like `LandStates`, but isn't one of the two states in which the demon is moved to its body. Hell Caina's file has it; the other demons' aren't looked at yet.
- **Dust, sparks and splashes along the floor:** an element of an effect list with `IsLanding` looks for the floor itself (`SearchTerrainDistance`) and takes dust, water, blood or ice by it. Started with `get_cachedEffect():requestEffectFromFsm(container, element, -1)`, on demons, too. Dante, container 0 (`epvs_pl0100_basic_mot_00`): 0 landing, 3 dust to both sides, 5 a skidding foot, 6 jump ahead, 12 dash; container 1: 5 Prop, 6 Million Stab, both sides, 21 Stinger's glow.
  Stinger: 0-6 at the end of its start, 0-3 every 4 frames, 0-4 and 1-22 at its end. Hell Caina: 1-2 dust when it comes down, 2-10 its scythe dragged along the floor (sparks, pebbles, dust; every 5 frames before its hard blow). Kit: `outdu.tar`.
- **Demons in Devil Trigger** (read 2026-12-26): `SystemStatus.DevilTrigger` (0x400 in `systemStatus` of the character), set by `Enemy.startEnemyDT`, taken back by `endEnemyDT`; `Character.checkEnemyDevilTrigger` does it every frame and ends it on game levels below 4 but for bosses.
  It is no armour of its own: `HitController.calcDamageReaction` multiplies the hit's `DmgReactionValue` by `ReactionDevilTriggerDmgRate` of the demon's `BaseParameter` (0.3 for every enemy whose file is in the kit), and the health damage by `DevilTriggerDmgRate` (0.5). The points add up over hits (and go down again with time) against the threshold above: small ones 50, so one hit of 100 (30 points) doesn't move them, two do; below it there is no answer at all, not even a flinch.
  Dante's own hits: 50 the ordinary ones, 100 to 200 the hard ones, 300 only the hardest (Balrog's 13th kick, 540). The kick our numbers come from (555, 120 damage) has 100, the round kick 470 (80 damage) 100, too.
- **Devil Sword Dante's swords in Gunslinger** (`DevilSwordSheathController.updateInterceptionAction`, 0x14073fa40): they go through all lock-on targets in `AutoInterceptionRange` and leave out whoever is in `interceptionAttackLogs` (`InterceptionAttackLog`: target, timer; each stab puts one in for `SameTargetInterval`). An entry of our own can't be made (next point). They ask `LockOnTargetWork.get_isLockOnEnable`: for a character (`LockOnType` 6) it is false when dead or with `TempStatus.NoLockOnTarget` (0x80000000), for the other types with `IsLockOnEnable` false. Both set for the length of that call didn't keep them off the ridden demon (K's test of private.42; why wasn't looked into, he doesn't mind). Controller: `cachedMirageCtrl` on Dante.
- **`sdk.create_instance` of a type whose only constructor wants something** (`InterceptionAttackLog`) gives nil and leaves an InvalidOperationException behind: the next call into the game fails ("VMContext was already corrupted"), whatever it is, `pcall` or not.
- **A `HitInfo` made from nothing** (for the hit without a collider, above): the attacker's half is `AttackUserData`, `AttackHitController`, `AttackOwnerHitController`, `AttackGameObject`, `AttackOwnerObject`, `AttackCollidable` (`getCollidable(set, 0)` of his `RequestSetCollider`), `AttackJointA/B`.
- **A damage of our own for one bullet** (read in the code): `HitController.damageProc` calls `calcDamageValue(DamageInfo)` once a hit; `Damage` holds the attack's own number then, and rates (attacker, target's region, difficulty, Devil Trigger) come after. The bullet is known by `get_AttackHitController`, the one of its shell.
- **The guns' sounds** (`snd_wp01_001.wel`, both guns have it in their own container): `SND_DF_WP_GUN_SHOT` a plain shot (1.7 s, -12 dB), the same for both; every other shot (`ShellID` not 53) `SND_DF_WP_GUN_SHOT_EVONY` (three layers, 2.4 s, up to -11 dB) or `_IVORY` (one, 1.7 s, -13 dB). `createShell` puts the name into `SoundTriggerName`; `ShellTrack.CallSE` false makes no sound, `Weapon.soundTrigger(System.String)` any other. The weapons: `weaponL_00` / `weaponL_01`, field `Obj`. Kit: `outei2.tar`.
- **Dante's glide in Devil Trigger** (`updateDevilGlideCancel`, 0x1418865f0): begins when Jump has been held for `GlideParameter.PressTime` (`devilGlidePressTimer`, back to 0 when let go) more than `EndHeight` over the ground. The timer set to 0 every frame: no glide.
- **A demon's state asked for with `setActionFullName` is there a frame or two later.**
- **Which gun of Dante's is seen** (`updateWeaponLConst`, 0x14186d3a0, every frame): by `PlayerDanteTrack.ConstLongWeapon` of the motion (0, 1, 2: which joint; 10: not drawn; -1: nothing said) and `forceConstLongWep` (set back to -1 every frame). As long as `weaponLNotDrawTimer` is above 0 nothing changes. Without lock-on, once `weaponLLockOffTimer` has run out, he puts them away with an action of the upper body (2004).
- **Hell Caina getting up:** 602 from her back: trunk's upper side 0.32 m at 0, 0.53 at 6, 0.68 at 12, 0.99 at 24; 502 from her front: 0.33, 0.37, 0.45, 0.88 (0.61 at 18). State `GetUpFaceUp` / `GetUpFaceDown`.
- **Sounds for moves along the floor** (names, hash = request, see "Sounds"): on Dante always there: `SND_COL_PL_MT_SLIDE_L` / `_S` (soles skidding, by the floor's material, 0.8 to 1.5 s), `SND_COL_PL_MT_STINGER`, `SND_MOT_PL_CMN_STINGER_JUMP`, `SND_AUTO_PL_CMN_ENEMYSTEP`, `SND_MOT_PL_CMN_JUMP`; the Cavaliere's too (`snd_wp01_009.wel` is in Dante's own container). On Hell Caina: `SND_MOT_EM0000_FX_BIGSCRAPE` (scythe along the floor, 1.7 s), `SND_MOT_HELL_DOWN_BIG`.
  His voice on the Cavaliere: `SND_AUTO_PL0100_V_SP_EMPEROR_MOTO_WHEELIE` ("Let's go for a ride, shall we?", "Come on!", "Hell yeah!", "Wahoo!", "Woo-hoo!"), `_MOTO_MAXTURN` ("Woo-hoo-hoo!", "Yee-haha!"). Every jump's dust (0-2), sound and voice are at frame 3 of its motion, an enemy step's ring (0-11) at 5 of 1340. Kit: `outrs.tar`, `snd.py` (what a sound event is: seconds, loudness).
- **A copy of an effect element with a size of our own:** `ObjectEffectManager.getStandardData(container, -1)` (without the second argument the call gives nil), a new `EPVStandardData.Element`, `CopyTo`, which leaves out the effect files: `setResourcesCount` / `setResources(i, like:getResources(i))` by hand, `get_Valid` says whether it has one; then a new `ID` and `Elements:Add`.
- **Dante's other guns, the moves for Free Ride's spin** (all read from files and code 2026-12-27, not measured in the game; kit `outgn.tar`, `outgs.tar`, `outdu.tar`; `trk.py` prints a motion's tracks with names):
  *Which action is which:* `doAttackP` of the gun = the Gunslinger button without a direction: Fireworks 2113, Multiple 2122, Multiple Twins 2129, **Mad Hatter 2139 = `FH_HatSizer`** (2137 `FH_HatBoomerang` is Set Hat). None of the four is in the lists of what a level of Gunslinger adds (texts 8180 to 8320): he has them with the gun.
  *Hands:* `ConstLongWeapon` 0 the right hand, 1 the left, checked on the model with Fireworks: 0 to 17 right, 18 to 31 left, from 32 right. The gun has a state machine and motions of its own; `DanteLongWeaponSetAction` only passes the motion's `ActionRequestTrack` on to it (`GameModel.setAction`): Fireworks sends `FireWorks` at 0 (the twirl: without it the gun lies still in the hand) - asked for by a script it begins at 0, its start frame is ignored (log, 2026-12-27) - and `Ejector` at 60. The Kalinas need nothing of the kind for Multiple.
  *Fireworks* (310/5000): he draws from his back (0 to 6), shoots at 9 ahead, 21 to his right under the right arm, 35 to his left, twirls on to 64 and puts it away by 75; track directions and barrel agree. Each shot is a cone of 15 pellets (20 charged), 15 degrees to either side, 20 up and down (`WeaponCoyoteAParameter`); a pellet is a `DistanceShell` of its own, damage 8 / 5 / 2 within 3 m / 7 m / beyond, stagger 10 / 8 / 2, near ones throw. Voice `SND_AUTO_PL0100_V_SP_ATK_FIREWORKS` at 15.
  *Multiple* (320/7000 to 7200): on the shoulder from 45 on (up over the head 8 to 33), missiles at 1, 9, 17, 25, 33, 41 of the shooting motion, his voice at 2 of the first. *Twins* (321/4000): he tosses and catches them, shoulders both by 75, nine missiles from 88 on, every 6, from the left and right one in turn (`SubID` 1, 0). A missile does nothing itself; its explosion does 60 within 2.5 m.
  **How missiles find their targets:** at the start `PlayerDante.setupMultipleLockOn(gun)` fills `multipleLockOnList` (0x1a68): with `isMultipleDispersion` (set by the button without a direction) every lock-on target within 50 m that the camera sees, else the locked-on one. `WeaponKalinaAnn.createShell` sends missile number `multipleCount` (0x38c, one more each time) at entry `multipleCount` mod length. So a list of our own there is all it takes. They fly straight for 1 m, curve, then home in with up to 0.3 m a frame; without a target straight on.
  *Mad Hatter* (330/6000; 6500 in the air): the right hand takes the hat off (6) while he winds up to his left, then he leaps with a kick: off the left foot at 27, hips 0.4 m up, the left leg level at 36 to 42, down on the right foot at 41, 1.4 m further; the whole body turns 460 degrees to his right in 45 frames. The hat leaves the right hand at 35, in the air (`R_WeaponHand`). It circles **him** (`HatsizerMoveAction`): 10 degrees a frame, out to 4.5 m at 0.8 a frame, in again at 0.09, back at 1 m, so about 45 frames. For the first 20 frames the middle of the circle is his hand, **then it stays where it was** (x and z; the height follows his chest): on a ride it would be left behind; `nowActionTimer` (0xa8) kept below 20 keeps it with him. 50 damage, 60 in Devil Trigger, a demon again after 30 frames; marks for Red Orbs. The catch: 330/5020: in the hand at 12, played with, **on the head at 69** (`ConstLongWeapon` 1, then -1), the hand holds the brim from 64 to 76. If nobody catches it: 6020; `Hat_Return` 7500 (Hat Force): it is on his head at once, the hand strokes along the brim at 22 to 28.
  *Its shell* (read 2026-12-27): `doAttackP` does nothing but `returnHatForce` while `cachedHatShell` (0x440) lives, else action 2139 and `remoteShell` (0x438) = 1; `createShell` keeps the shell in `cachedHatShell`; as long as that is there `updateSpecialStateWeaponL` (0x14186df50) sets `forceConstLongWep` 10 every frame: no hat is drawn on him. `onHatShellDeleted` puts `remoteShell` back to 0. A dead shell still hangs in the field, its pointer at 0x10 is 0. `remoteShell` can stay 1 without a shell (the action was broken off): ask the shell. `HatsizerMoveAction.update` (0x14117bf70): place = middle + (cos rot, sin rot) * radius in x, z, tilted by `SlopeDegree`; `spreadFlag` on: radius + `ToRadiusSpeed` until `Radius`, then - `ReturnRadiusSpeed` once `RadiusRotationTime` is over; at `EndRadius` it ends. `ConstLongWeapon` with the hat: 0 and -1 on his head, 2 (in 6500: 1) in the right hand, 10 none.
- **Changing guns** (`updateWeaponChange`, 0x1419c9c60): the slot changes at the press (`get_nextWeaponL`), the gun in his hands (`currentWeaponL`) only when the state allows it (its tags, the status) or he shoots (`gunCheck`). `changeWeaponL(gun, 0x7FFFFFFF)` does it at once (works on the ride). `PlayerStatusTmp.GunAttack` (0x800) keeps the game from changing it.
