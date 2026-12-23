# Handoff: DMC5 Power Chord

_State of 2026-12-23: v1.1.4 is on K's PC, zips and Nexus text are in his scratch folder's `DMC5/Power Chord Nexus`. All of v1.1 is accepted by K; open is only one look at v1.1.4 (pad icons stay pad icons in the Controls screen after the keyboard
was touched). K publishes himself._

## What it is
A REFramework script for Dante: hold a chord button and the face buttons are the four styles' actions. `README.md` says how it plays, `docs/NATIVE_NOTES.md` how the game works, `docs/APPROACH_HISTORY.md` what was tried.
- `src/dante_power_chord.lua` the scheme · `src/controls.lua` the game's Controls screen, shared with Unlimited Blake Works (Blake-Warks), so nothing about Dante goes in there · `build.py` puts them together, tests, zips · `tools/` stand-in game and tests.

## Next: DMC3's moves for Dante (K, 2026-12-23)
K wants gaps in Ebony & Ivory's moves filled from DMC3, as a proof of concept, first these two:
1. **Free Ride:** he jumps onto an enemy and rides it about while shooting.
2. **Wild Stomp:** over a downed enemy, firing again and again makes him hold it down with his foot while he shoots it, in a coup-de-grace manner, then he kicks it away.

**Settled with K (2026-12-23):** both moves are the right ones, though Free Ride lacks the attack after it. A private version for him, with Fluffy and manual zips as usual, the moves on by default, nothing to buy; the public one stays as it is.
- *Stomp:* the Gunslinger action with Ebony & Ivory near a downed enemy, as in DMC3, only while locked on to it; without lock-on Power Shot and Twosome Time stay. **How it ends: as in DMC3; if that is different from "kick when he stops tapping", K decides.**
- *The kicked body is a projectile (K):* it flies at the nearest demon within 45 degrees to either side of the kick, or at a locked-on one if that is another (the stomp's own lock-on is on the body: **Change Target during the stomp aims the kick**); with nobody there straight on.
  It goes through weaker demons and knocks them over, damages and staggers heavier ones, hits each once, stops at walls and big ones. Damage the kick's or more, tuned after the first test; style for every demon hit.
  If the shots would kill: also a projectile. K's idea, the first to try: leave it at 1 HP and kill it at the end of the flight (`HitController.addHp(1 - hp, true)`, Blake-Warks' `IDEAS.md`).
  Ordinary demons have no hits "for enemies" of their own (same place), so it needs one of ours that goes with the body.
- *Code:* the script for the moves goes into this repo, never the motions; the public build leaves it out. The private zips stay on K's PC and take the public version's place, never both.
- *Aim (K):* he turns to the target he changed to while the leg goes back (17 frames), at most 90 degrees to either side of where he looked when the stomp began, never behind, and only if it looks good. The kick itself sweeps to his left.
  **Option "Straight Shot", off by default:** the body goes exactly where he looks, no aiming. It may become the rule if the aimed kick isn't good.
- **DMC3's rules are read (PS2 code): `DMC3_NOTES.md`; that is the reference for all numbers.** Free Ride's missing attack is 8-55.
- **Third round, settled (2026-12-23), the design is complete:**
  - Stomp: a time limit by style rank as in DMC3, but 2 s at the low ranks, 3 s at A and S, 4 s at SS and SSS; steady tapping is enough, no stricter mashing. Then the kick.
  - Ride with any gun in hand; the spin is Ebony & Ivory's. **K's wish: shooting with some of the other guns while riding,** the upper body from their own motions laid over the ride. After the ride itself works.
  - The ridden body knocks weaker demons over and staggers heavier ones, once each, less damage than the kicked body; the ridden one takes a little on the way and is kicked off at the end. Its animation: DMC3's if it has one and it fits the skeleton, otherwise its own lying down.
  - He can steer after the spin, too (DMC3: no more). He always leaps off backwards, air control as usual.
- *Enemies:* ordinary, man-sized ones with the shared downed state; first an Empusa or a Hell Caina.
- *Ride:* Ebony & Ivory in hand, landing on a downed enemy with Jump held, any style. Steering, speed, others knocked aside and the end: as in DMC3.
- DMC3 gives the timing and the number of hits, DMC5 the impact, effects and sounds.

### What is known
- **Both begin with an enemy on the ground** (DMC3's players keep one stunned there to ride it; out of the ride they leave by a "retreat jump"). So one piece comes first: finding a downed enemy near him and keeping it down.
- DMC5 has nothing left of either: no class, method or state named after them (names of all functions and Dante's state machine searched).
- **DMC5, an enemy on the ground: solved on paper,** see `NATIVE_NOTES.md`, *Downed enemies*: a flag says whether one lies and on which side, and its time is a number that can be held. Not tried in the game yet.
- **Ebony & Ivory in Dante's state machine** (`dn_fsm.txt` in the kit, from `EbonyIvory` on), bank 300: `EI_HoneycombFire` (start 5200, fire 9100), `EI_TwosomeTime` (9200 to 9207, speed 1.5), `EI_RainStorm`. The way in: `PlayerDante.checkSpecial0` → `checkGunSlinger` (0x14185e750); shots:
  `WeaponEbonyIvory.doAttackL`, `WeaponEbony` / `WeaponIvory.createShell`. Inputs are data (`initCommand`, 0x141883810). Enemy step: `checkEnemyStep` (0x14185c0d0), `enemyStep`.
- **Blake-Warks has done all of the DMC5 side for V.** Read before building: `docs/ANIMATION.md` (motions on the real model), `docs/STATE_MACHINES.md` (adding states), HANDOFF's *Lessons*; for Free Ride `docs/IDEAS.md`, *Riding the Behemoth*, with `src/ride.lua` and `src/ride_camera.lua`
  (standing on a joint of a moving enemy, steering it, hits on others, the camera).

### Where the animation comes from
- **DMC3 HD Collection: works.** Dante's motions are read (`docs/DMC3_NOTES.md`, `tools/dmc3mot.py`, `tools/dmc3view.py`). Wild Stomp = 8-33, 8-34 (loop), 8-39; Free Ride = 0-10, 0-11, 8-55, 0-9.

### Steps
1. **Done:** the motions out of DMC3, its rules, the design with K (three rounds, above).
2. **Done, K accepted the film (2026-12-23):** Wild Stomp on Dante's model, `tools/dante_film.py`. The boot stands heel down, toes 32 degrees up: DMC3's pose, K keeps it. Nothing of it to be changed, the kick's weight is DMC3's.
3. **NEXT, first test in the game, as small as it gets:** locked on to a downed Hell Caina within reach, Gunslinger action with Ebony & Ivory: foot on, shots while he taps, kick. No flying body, no aiming yet. Proposal, to be checked while building:
   - *Motions:* `retarget()` in `tools/dante.py` gives local poses by joint; write them into a motion list of our own (writer: Blake-Warks `build/build_motions.py`, kit) under a new path and a bank of its own, ids in ascending order. 8-33, 8-34 and 8-39 as three motions.
     The left arm's recoil begins between 23 and 24 of 8-34, the kick goes through at 62 of 8-39.
   - *State:* without a new state machine file: borrow `EbonyIvory.EI_HoneycombFire.Start` (plays one motion, 300/5200, and goes to `Fire` when that ends) and put ours in its place by script, before its end; check what its parent does (`Pl0100HoneycombFireAction`, `SetupVHBlendRate`: aims his arms up and down, not wanted).
     Read Blake-Warks' HANDOFF, *Lessons* (borrowed states, first frame of the borrowed motion, order of ids) and `STATE_MACHINES.md` first.
   - *Demon:* `Down` in `tempStatus`, action 3100 or 3101; hold `DownLoop.Timer`; a shot will put it into 3102 or 3103, so see how it gets back to lying and whether the time begins anew (`NATIVE_NOTES.md`, *Downed enemies*).
   - *Place:* he goes to 50 cm from its middle, as in DMC3, and the two must not push each other away (hit lists: Blake-Warks' `IDEAS.md`, *Who leaves whom alone*). The foot 7 cm higher on a Hell Caina than in DMC3 (in the film by IK): look at it in the game first.
   - *Shots:* real ones of Ivory's or Ebony's left hand (`WeaponEbonyIvory.doAttackL`), 9 to 16 frames apart.
   - *Input:* Twosome Time Streamline sits on the same button and must stand back there.
   - The kick at first only as a hit that blows it away.
4. **Then:** the body as a projectile, aiming and turning, Straight Shot, time limit by style, 1 HP until it lands. Then other demons, one by one.
5. **Then Free Ride** (8-55 to be raised by 26 cm), last other guns in the ride.
6. A private build beside the public one: `src/moves.lua` only in that one, Fluffy and manual zip, moves on.

## Later
- V's Controls screen onto `src/controls.lua`: in Blake-Warks' handoff, 0a2.
- DMC4 and DMC3 versions of the scheme (K's old plan).

## Setup for a chat
1. Attach and clone this repo and Blake-Warks (push access).
2. K's PC through the device bridge: the DMC5 folder, the scratch folder, and for the moves **the Devil May Cry HD Collection folder**. Ask at once if one is missing.
3. Dante on the model, films: `pip install zstandard numpy pillow`; stage kit `outdn.tar`, `outdn2.tar` and `dmc3/pac`; unpack the first two to `$KIT/sh` (`.zst` inside), the last to `$KIT/dmc3/pac`; `KIT` is `/home/claude/w` unless set.
4. Reading DMC5's code needs no research kit on this side: `<scratch>/DMC5/_blake_work/kit/pc_tools` runs on K's PC (`README.txt` there). The full kit (Blake-Warks' handoff) only for building natives.
5. Deploy: build, copy `dist/dante_power_chord.lua` into the game's `reframework/autorun`, check version line and md5 there. K resets scripts; with new game files he restarts.
6. After his run read `re2_framework_log.txt` (grep `PowerChord`) and `reframework/data/dante_power_chord*.json`.
