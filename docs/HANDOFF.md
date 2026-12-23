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
- *The kicked body is a projectile (K):* it flies at the nearest demon within 45 degrees to either side of the kick, or at a locked-on one if that is another (the stomp's own lock-on is on the body: K to say whether changing the target during the stomp aims the kick, as suggested); with nobody there straight on.
  It goes through weaker demons and knocks them over, damages and staggers heavier ones, hits each once, stops at walls and big ones. Damage the kick's or more, tuned after the first test; style for every demon hit.
  If the shots would kill: also a projectile. K's idea, the first to try: leave it at 1 HP and kill it at the end of the flight (`HitController.addHp(1 - hp, true)`, Blake-Warks' `IDEAS.md`).
  Ordinary demons have no hits "for enemies" of their own (same place), so it needs one of ours that goes with the body.
- *Code:* the script for the moves goes into this repo, never the motions; the public build leaves it out. The private zips stay on K's PC and take the public version's place, never both.
- *Aim (K):* Change Target during the stomp aims the kick; he turns to that target while the leg goes back, if it is no more than 90 degrees to either side of where he looked when the stomp began, and if it looks good.
- **DMC3's rules are read (PS2 code): `DMC3_NOTES.md`.** Free Ride's missing attack is 8-55.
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
- **Peak of Combat as FBX:** K looks for a Dante pack; those he has seem to be for scenes rather than fights. `tools/viewer/fbxanim.py` in Blake-Warks reads such files.
- If neither works: made from DMC5's own motions of his, as some of V's were.

### Steps
1. **Done (2026-12-23), K to look at the stick figures:** read one motion out of DMC3: find Dante's `.pac` with Ebony & Ivory's moves, understand skeleton and tracks, show the move as a stick figure beside a clip of the real one. Stop there and tell K if it can't be done with reasonable effort.
2. **Done, K to judge:** Wild Stomp on Dante's model as a film (`tools/dante_film.py`; game data: kit `dn_paths.txt`, unpacked in `outdn.tar`, `outdn2.tar`).
3. How DMC5 handles a downed enemy: read. The grill-me round with K is under way.
4. **Wild Stomp first:** he stands still, so it needs the downed enemy, one looping motion, shots and a kick. **Then Free Ride,** which adds a moving enemy under him, steering and the camera.

## Later
- V's Controls screen onto `src/controls.lua`: in Blake-Warks' handoff, 0a2.
- DMC4 and DMC3 versions of the scheme (K's old plan).

## Setup for a chat
1. Attach and clone this repo and Blake-Warks (push access).
2. K's PC through the device bridge: the DMC5 folder, the scratch folder, and for the moves **the Devil May Cry HD Collection folder**. Ask at once if one is missing.
3. Reading DMC5's code needs no research kit on this side: `<scratch>/DMC5/_blake_work/kit/pc_tools` runs on K's PC (`README.txt` there). The full kit (Blake-Warks' handoff) only for building natives.
4. Deploy: build, copy `dist/dante_power_chord.lua` into the game's `reframework/autorun`, check version line and md5 there. K resets scripts; with new game files he restarts.
5. After his run read `re2_framework_log.txt` (grep `PowerChord`) and `reframework/data/dante_power_chord*.json`.
