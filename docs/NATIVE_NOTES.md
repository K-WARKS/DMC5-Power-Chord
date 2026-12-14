# Native notes (current Steam build)

Findings from disassembling `DevilMayCry5.exe` and the REFramework IL2CPP dump.

## Dante style fields (`app.PlayerDante`)

| Field | Offset |
|---|---|
| `currentStyle` | 0x1888 |
| `nextStyle` | 0x188C |
| `currentStyleAction` | 0x1890 |
| `styleChangeTrigger` | 0x1894 |

`StyleType`: Trickster 0, Swordmaster 1, Gunslinger 2, Royal Guard 3.

## Style Action dispatch

- `PlayerDante.checkSpecial0`: the Style Action (Special0) check. It reads `currentStyle` once and
  branches to the per-style handler (Trickster, Swordmaster, Gunslinger, or `checkRoyalGuard`).
- `PlayerDante.checkCommand`: directional style commands through `checkCommandFP/BP/LP/RP`, which
  read `currentStyle`.
- Charge/hold callbacks (`onCharge*`, `onCheckCharge*`, `updateCharge`, `udpatechargeSpecial0`)
  each compare `currentStyle` (Swordmaster for melee holds, Gunslinger for gun holds).
- These are reached through virtual calls (there are no direct call sites), so they are hooked at
  function entry.
- `DanteCheckStyleCondition.evaluate` and `updateCurrentStyleAction` are not on the
  Style Action path in normal play.

The mod gives these functions the chorded style only while they run, and restores the real style
when they return.

## Input (`app.PadInput`)

- `update` reads the controller into `padButton` (+0x98), with `padButtonDown` at +0x90 and
  `padButtonUp` at +0x94. It then calls `checkButton(keyAssignArray[i], 1 << i)` for each
  `GameAction` i.
- `checkButton` tests `padButton & button` and sets `buttonOnFlags` (+0x3C),
  `buttonTriggerFlags` (+0x48) and `buttonReleaseFlags` (+0x44).
- Action flag = `1 << GameAction` (AttackS 0, AttackL 1, Jump 2, Provoke 3, LockOn 4,
  ChangeLockOn 5, Dash 6, Avoid 7, ChgStyleTS 8, ChgStyleRG 9, ChgStyleGS 10, ChgStyleSM 11,
  Special0/Style 12, Special1/Change Sword 13, Special2/Change Gun 14, CameraReset 15,
  DevilTrigger 16).
- `PadInput.update` nests: another pad updates inside the player pad's update. Track hook entry and
  exit with a stack.
- The mod writes the scheme's button state into `padButton` / `padButtonDown` / `padButtonUp`
  before the first `checkButton` call. The game then derives every flag, hold and buffer from it
  using the player's own key assignment.

## Other style readers covered by the mod

- Strings and cancels: `checkStyleCombo`, `updateStyleCancel`, `updateStyleComboCancel`,
  `updateStyleDelayComboCancel`, `updateMirageCommandCancel`, `checkGunCancel`.
- Royal Guard: `RoyalGuardController.update` checks for Royal Guard every frame and ends the guard
  otherwise. `guardCheck`, `getParryLevel`, `onCheckDamageCatch`, `setDamageHit` and
  `setShotGuardAction` handle guard and parry resolution.
- Devil Sword Dante: `DevilSwordSheathController.update` and `checkRoundTripsReserve` read the style
  for the DSD style moves. `checkSupportType` and `checkAutoGuard` (Swords Formation type and auto
  guard) are left alone, so Swords Formation follows the Home Style.
- Guns: `WeaponEbony`/`WeaponIvory` `onCharge*`, and `WeaponEbonyIvory.doAttackL` and `effectTrigger`
  (Gunslinger).
- State machine conditions: `fsm2.player.pl0100.DanteCheckStyleCondition`,
  `player.DanteStyleCheckCondition`, `player.CheckDanteChargeCondition`.
- Left alone on purpose: anything in the HUD, and `updateCommandType`, which writes the style when
  it changes.

## v0.19 model change

Scoping `currentStyle` per function (v0.13–v0.18) can't reproduce the style-change cancel system:
`updateStyleChange{TrickStar,SwordMaster,GunSlinger,RoyalGuard}Cancel` require the style-change
input flag and `styleChangeTrigger` (+0x1894). Since v0.19, chords send the style-change input and
Style Action through the input seam, and nothing is written into Dante's state. The only pins are:
- HUD: `PlayerDante.get_currentStyle` returns the Home Style. Gameplay code reads the field inline
  and never calls the getter.
- Swords Formation: `DevilSwordSheathController.checkSupportType` / `checkAutoGuard` see the Home
  Style while they run.
- The style-switch sound and effect come from `PlayerDante.setStyle` (`GameModel.triggerSE`,
  `triggerPadSE`) and are not muted yet.
