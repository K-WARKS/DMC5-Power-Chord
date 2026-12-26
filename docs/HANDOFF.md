# Handoff: DMC5 Power Chord

_State of 2026-12-26: Wild Stomp, Twosome Stomp and Twosome Time are done, the private build v1.1.4-private.33 is on K's PC. **Step 7b, the ride on Hell Caina:** landing, push, steering, end, Jump, wall, being hit, DMC3's flip and the three voice lines work (K's tests of private.30 and 31). **Open: the body's place.** Placed by its joints it shook (30), by the file's numbers it is dragged behind him (31: its hip up to 1.5 m off); 32 by its joints' own numbers: better, but it still hung behind ("a ragdoll"). The log and the code gave the cause: **it is a ragdoll**, all demons are while they lie (`NATIVE_NOTES.md`, "Lying demons are ragdolls"); 33 takes the physics out of it for the ride, waits for K's test. **Speed:** DMC3's metres felt slow to K; now 1.18 times as fast, DMC3's by the pace of his run, with a slider in the menu until K has picked. Then 7c. The public v1.1.4 is complete (K): it is on K's PC, zips and Nexus text are in his scratch folder's `DMC5/Power Chord Nexus`. All of v1.1 is accepted by K; open is only one look at v1.1.4 (pad icons stay pad icons in the Controls screen after the keyboard
was touched). K publishes himself._

## What it is
A REFramework script for Dante: hold a chord button and the face buttons are the four styles' actions. `README.md` says how it plays, `docs/NATIVE_NOTES.md` how the game works, `docs/APPROACH_HISTORY.md` what was tried.
- `src/dante_power_chord.lua` the scheme · `src/controls.lua` the game's Controls screen, shared with Unlimited Blake Works (Blake-Warks), so nothing about Dante goes in there · `build.py` puts them together, tests, zips · `tools/` stand-in game and tests.

## Next: DMC3's moves for Dante (K, 2026-12-23)
K wants gaps in Ebony & Ivory's moves filled from DMC3, as a proof of concept, first these two:
1. **Free Ride:** he jumps onto an enemy and rides it about while shooting.
2. **Wild Stomp:** over a downed enemy, firing again and again makes him hold it down with his foot while he shoots it, in a coup-de-grace manner, then he kicks it away.

**Settled with K (2026-12-23):** a private version for him, with Fluffy and manual zips as usual, the moves on by default, nothing to buy; the public one stays as it is.
- *Stomp:* the Gunslinger action with Ebony & Ivory near a downed enemy, as in DMC3, with or without lock-on (K after the first test); locked on: only that enemy, so locked on to another one Power Shot and Twosome Time stay. He kicks when K stops tapping or the time is up, at once if the enemy dies or gets up; dash, jump and guard get him out without the kick.
- *The kicked body is a projectile (K):* it flies at the nearest demon within 45 degrees to either side of the kick, or at a locked-on one if that is another (the stomp's own lock-on is on the body: **Change Target during the stomp aims the kick**); with nobody there straight on.
  It goes through weaker demons and knocks them over, damages and staggers heavier ones, hits each once, stops at walls and big ones. Damage the kick's or more, tuned after the first test; style for every demon hit.
  If the shots would kill: also a projectile. Solved: shots leave it 1 HP, and a demon killed by the kick flies first and dies where it lands; that is the game's own way (log of the first test).
  Ordinary demons have no hits "for enemies" of their own (same place), so it needs one of ours that goes with the body.
- *Code:* the script for the moves goes into this repo, never the motions; the public build leaves it out. The private zips stay on K's PC and take the public version's place, never both.
- *Aim (K, simpler since the first test):* the kick goes straight on; while the leg goes back (17 frames) he turns to the demon he is locked on to by then, else to the nearest, if it is within 45 degrees. Built; straight on works (K), turning to a second demon is untested.
  **Option "Straight Shot", off by default:** the body goes exactly where he looks, no aiming. It may become the rule if the aimed kick isn't good.
- **DMC3's rules are read (PS2 code): `DMC3_NOTES.md`; that is the reference for all numbers.** Free Ride's missing attack is 8-55.
- **Third round, settled (2026-12-23), the design is complete:**
  - Stomp: a time limit by style rank as in DMC3, but 2 s at the low ranks, 3 s at A and S, 4 s at SS and SSS; steady tapping is enough, no stricter mashing. Then the kick.
  - Ride with any gun in hand; the spin is Ebony & Ivory's. **K's wish: shooting with some of the other guns while riding,** the upper body from their own motions laid over the ride. After the ride itself works.
  - The ridden body knocks weaker demons over and staggers heavier ones, once each, less damage than the kicked body; the ridden one takes a little on the way and is kicked off at the end. Its animation: DMC3's if it has one and it fits the skeleton, otherwise its own lying down.
  - He can steer after the spin, too (DMC3: no more). He always leaps off backwards, air control as usual.
- *Enemies:* ordinary, man-sized ones with the shared downed state; first an Empusa or a Hell Caina.
- *Ride:* landing on a downed enemy with Jump held, any style. Steering, speed, others knocked aside and the end: as in DMC3.
- DMC3 gives the timing and the number of hits, DMC5 the impact, effects and sounds.

### What is known
- **Both begin with an enemy on the ground** (DMC3's players keep one stunned there to ride it; out of the ride they leave by a "retreat jump"). So one piece comes first: finding a downed enemy near him and keeping it down.
- DMC5 has nothing left of either: no class, method or state named after them (names of all functions and Dante's state machine searched).
- **DMC5, an enemy on the ground: solved, works in the game (Hell Caina),** see `NATIVE_NOTES.md`, *Downed enemies*: a flag says whether one lies and on which side, and its time is a number that can be held.
- **Ebony & Ivory in Dante's state machine** (`dn_fsm.txt` in the kit, from `EbonyIvory` on), bank 300: `EI_HoneycombFire` (start 5200, fire 9100), `EI_TwosomeTime` (9200 to 9207, speed 1.5), `EI_RainStorm`. The way in: `PlayerDante.checkSpecial0` → `checkGunSlinger` (0x14185e750); shots:
  `WeaponEbonyIvory.doAttackL`, `WeaponEbony` / `WeaponIvory.createShell`. Inputs are data (`initCommand`, 0x141883810). Enemy step: `checkEnemyStep` (0x14185c0d0), `enemyStep`.
- **Blake-Warks has done all of the DMC5 side for V.** Read before building: `docs/ANIMATION.md` (motions on the real model), `docs/STATE_MACHINES.md` (adding states), HANDOFF's *Lessons*; for Free Ride `docs/IDEAS.md`, *Riding the Behemoth*, with `src/ride.lua` and `src/ride_camera.lua`
  (standing on a joint of a moving enemy, steering it, hits on others, the camera).

### Where the animation comes from
- **DMC3 HD Collection: works.** Dante's motions are read (`docs/DMC3_NOTES.md`, `tools/dmc3mot.py`, `tools/dmc3view.py`). Wild Stomp = 8-33, 8-34 (loop), 8-39; Free Ride = 0-10, 0-11, 8-55, 0-9.

### Steps
1. **Done:** the motions out of DMC3, its rules, the design with K (three rounds, above).
2. **Done, K accepted the film (2026-12-23):** Wild Stomp on Dante's model, `tools/dante_film.py`. The boot stands heel down, toes 32 degrees up: DMC3's pose, K keeps it. Nothing of it to be changed, the kick's weight is DMC3's.
3. **Done, the basic Wild Stomp is accepted by K (2026-12-23, v1.1.4-private.4, four tests):** starting it (also on a demon that still bounces from its landing), the shots, holding it down, the kick, the ways out. `src/moves.lua`; motions: `tools/build_moves.py`; how it hangs together: `NATIVE_NOTES.md`, last section; what was wrong on the way: `APPROACH_HISTORY.md`.
   - *The kick* leaves as fast as DMC3's (12 m/s), but flies higher and further: 8.6 m instead of 4.9. Stays so outside Devil Trigger.
4. **Done, accepted by K (v1.1.4-private.5): the stomp in Devil Trigger.** It was the summoned swords (log: every hit that would have thrown the demon was one of theirs, attack 849; his shots never). Under the boot a sword's hit does what a shot does, on the way from the kick nothing; the damage stays.
5. **Done: in Devil Trigger the kick throws with size L** (K's pick of M, L, LL): 23 m/s, down after 9 m, at rest after 13; outside S as before.
6. **The rest of the Wild Stomp, in this order:**
   a. **Done, accepted by K (v1.1.4-private.7): the kicked body as a projectile** (damage 150, reach 1.2 m "just right"), turning to a second demon, the time by style rank, the button in the menu that makes a Hell Caina (stays until the other demons are done).
      *Not verified:* what counts as a big one (boss, or head higher than 2.6 m: a guess, no big one tried); the hurt shape of other demons than Hell Caina (the log names the set, `is hurt by set`).
   b. **Done (v1.1.4-private.9): the kick's sounds,** K's pick: the plain whoosh of the dodge and Dante's long karate shout. **Wrong before: DMC3 does have a voice line for it,** one of its own, on the hit (`DMC3_NOTES.md`, *Sounds*).
      **private.29, waiting for K:** a list in the menu (*What he says at the kick*, `LINES`) of 16 lines out of his voice list, on the hit instead of the shout. Each request plays one line of its few at random, Devil Trigger's version by itself; with Balrog the shout stays, his count has the word. After K's pick: make it the default, take the list and the button out.
   c. **Done, all five steps accepted by K (2026-12-25, v1.1.4-private.22): the demons it works on.** Settled with K 2026-12-23. DMC3's rule: `DMC3_NOTES.md`, *Which demons*; DMC5's demons: `NATIVE_NOTES.md`, *Lying demons*; pictures: `tools/lying_sheet.py`.
      **Yes** to Hell Caina, Antenora, Judecca, all Empusas, Scudo and Proto Angelo, Riot, Chaos, Fury, Nobody, Baphomet, Pyrobat, Hellbat; clipping through Chaos' spines is fine. **No** to Lusachia (too thick), Empusa Queen, Behemoth, Death Scissors, trees, bosses.
      1. **Done, accepted by K (v1.1.4-private.10): the man-sized ones** (Judecca, Empusa, Green Empusa, Angelos), landing frames by demon (`tools/landing_frames.py`); **the kick always throws the one under the boot**, however tough (big ones may fly less far, but not less than in DMC3: 2.4 m to the ground, 4.9 m in all; the shortest flights of DMC5 are longer). Judecca would have resisted the kick five times in K's log; she flew.
         Red Empusa not tried: K couldn't knock her down. That is Capcom's: she stands 550 reaction points before a hit throws her, a normal demon 50 (`NATIVE_NOTES.md`, *Reaction to a hit*). The test button "knock the nearest one down" gets her there.
      2. **Done, accepted by K (v1.1.4-private.13): the thick ones** (Riot, Chaos, Fury, Nobody, Baphomet, Antenora on her front). **He never turns or walks round the body: K, "Dante sliding into position looks horrible", rather a foot that clips.** He looks at what he steps on from wherever he stands; how far in he steps goes by the direction he comes from: `OUT`, measured with `tools/boot_distance.py`. From the head he steps on the head (`NECK`, `place`).
         **Weight classes (K's idea), accepted:** Capcom's class "Heavy" (Riot, Chaos, Fury, Judecca, Nobody) and, by K, Proto Angelo (since private.14) fly 2.4 m and slide 2.5 like in DMC3, in Devil Trigger like the light ones without it (S). All others, Baphomet ("a wimpy caster") and Scudo too: S, in Devil Trigger L. `HEAVIES`.
      3. **Done, accepted by K (v1.1.4-private.14): who stops the kicked body** (`follow`, `touches`, `hitsWall`). The game's own answer to the hit decides (`DamageActType` after `setDamageType`): one that isn't knocked off its feet is a wall, one that gives no answer (guard, armour, dodge) and every boss, too. The body then goes into Capcom's own state `DamageWall` in front of it; sliding on the floor it only stops. No sound of its own, K: the normal hit is fine. A boss wasn't at hand to try.
      4. **Pyrobat: done, accepted by K (v1.1.4-private.15).** The boot between the wings (0.2 m out), from the head on the head.
         **The Hellbat: done, accepted by K (v1.1.4-private.19).** A summoned sword blew it up at Dante's feet (it collapsed in flight; `getDamageAction` hook). Under the boot it is kept down and not armed (`calm`), K: "I want it to not inflate until it's flying from the kick"; with 1 health and a whole weak spot it is armed in the air (`swell`) and goes off at the first demon or wall, else where it comes down (`boom`); with more health it is a kicked body like any other. How it is armed: `NATIVE_NOTES.md`, *Pyrobat*.
         Why K couldn't stomp it (found with a recorder in private.17, out again): it lies for one frame, then writhes on the ground in the state of getting up. Now both bats can be taken out of that (`writhes`), the stomp puts them back into lying. And the boot stood on the wing: it now goes to the average middle of the writhing motion, not to where the body is at the press (`middle`).
         **Done, accepted by K (v1.1.4-private.16): the lightest** (Pyrobat, Green Empusa) fly half the gap between the two throws further: 6.75 m to the ground instead of 4.5, in Devil Trigger 11.25 instead of 9 (`LIGHTEST`).
         **Fixed, accepted by K (v1.1.4-private.17):** the kick sometimes only killed a demon on the spot (his log: 28 and 37 health). His last bullets killed it while the kick had already begun; now only the kick may, until it flies.
         Test buttons: the one that knocks a demon down keeps a Hellbat down for ten seconds; "20 health for it".
      5. **Balrog in hand** (`balrog`, `heavy`, `strike`, `blaze`, hook on `updateConstParts`). Damage 120, with Balrog 150, burning 206 (Capcom's own step from set 470 to 471) and fire. **Accepted by K (v1.1.4-private.19):** the greave on the kicking foot.
         **Accepted by K (v1.1.4-private.20):** the kick counts as one of the ten strikes, with Balrog's voice, in kick mode, too, where the tenth lights him (`strike`).
         **Done, K's picks (v1.1.4-private.22):** while he burns, the arc of flames of his Capoeira along the foot's way (`FLAMES`, fitted with `tools/arc_fit.py`) over the small fire on the foot (`FOOT_FIRE`, `tools/build_fire.py`), and the burning swing of the Whirlwind Kick's first leg (`SWING`) instead of the whoosh.
   d. **Done, accepted by K (2026-12-26): Twosome Stomp.** The right gun shoots other demons while the left one shoots the one under the boot; Gunslinger level 4 (`master`); with no other demon the plain stomp. Twosome Time's upper body on the stomp's legs (`tools/twosome_pose.py`), motions 390/10 to 17, one for every 45 degrees, the arm turned by the rest (`fine`, `UPS`).
      Beat and rules are Twosome Time's: mashing doesn't make it faster, the stick into empty space shoots into the air there. Each of its bullets has the one under the boot on its ignore list. How it got there: `APPROACH_HISTORY.md`, private.23 to 26.
   e. **Done, accepted by K (2026-12-26, private.28): the normal Twosome Time** (`src/twosome_time.lua`). The stick's real angle chooses the demon, the arm only leans a little out of Capcom's four poses where that looks natural (`LEAN`, `tools/twosome_time_poses.py`), the bullet does the rest. K wants **no clean sweep, only slightly wider angles out of the best-looking pose**.
      Capcom's own right arm holds the gun ahead upside down when the left one shoots to the left: stays, K's choice (why: `APPROACH_HISTORY.md`, private.28).
   f. **Done, accepted by K (2026-12-26): skills.** The shop sells levels of the style, not moves: Wild Stomp is part of the style from the start, as in DMC3; Twosome Stomp comes with level 4 and stands in Customize's list there (hook on `ui2027GUI.updateMemo`). Both are in the pause menu's list of skills (`src/skill_list.lua`, `tools/build_menu.py`) with the "?" of the EX taunts. Not to be switched off in Customize; our menu does that.
   **The test buttons and the endless stomp in the menu stay for Free Ride** (put a demon there, knock it down, 20 health); they go before the mod is packed.
   **Only files with paths of our own go into the private build's natives:** both zips then work on any machine, by Fluffy or by hand (REFramework as it is). A changed file of the game's would only get in through Fluffy.
   **Names (K):** "DMC5 Power Chord" is the public mod, "Power Chord" his own with the moves; Fluffy and manual zips of it, to archive and to carry between his machines. Not to be packed before it is finished. (`build.py --private` still says DMC5 Power Chord.)
7. **Free Ride: next.** Design settled (above, *Settled with K* and *Third round*); DMC3's rules, frames and speeds: `DMC3_NOTES.md`, *Free Ride*. A way to go, in steps K can test (a proposal):
   a. **Made 2026-12-26 (`tools/ride_film.py`), waiting for K:** two versions in his `DMC5/Power Chord Moves`: A, Hell Caina writhes as DMC3's Hell does (its motion 30 on her own lying pose), B, her own answer to a shot (603). Nothing goes into the game before he has seen it.
   b. The ride itself on one Hell Caina: landing on it with Jump held, push off, speed, steering, the end, the leap off backwards. From the stomp there is: finding a lying demon and where to stand on it (`foe`, `middle`, `OUT`), keeping it down, the projectile that knocks others over. For standing on something that moves and the camera: Blake-Warks' `src/ride.lua`, `src/ride_camera.lua`.
   c. The spin with Ebony & Ivory; what the ridden body does to others and takes itself; the kick off at the end.
   d. The other demons of the stomp's list, sounds, effects, the skill list (a third entry in `src/skill_list.lua`).
   e. Last: some of the other guns while riding.
   *Found since:* damage and what the body does to others (`DMC3_NOTES.md`, *Free Ride*): ramming 0 and only throws, the spin's shots 50, the leap off 100, nothing for the ridden one on the way. DMC5's own beside it: Dante's plain shot 10, Twosome Time 15 and 8, Power Shot 25 to 30, our kick 120, the kicked body 150.
   **Round 4, settled with K (2026-12-26):**
   - Film: **B**, the demon's own answer to a shot when he lands on it. DMC3's writhing is out.
   - Ramming: 50 damage, the rules of the stomp's kicked body (`follow`, `touches`, `hitsWall`), wall splat included. A demon that stands it, or a wall: the ride ends there, he leaps off.
   - The ridden one takes nothing on the way (DMC3). The leap off: 80, and it flies on as a projectile like the stomp's.
   - The spin's shots 50 each. **K's idea, keep the way open for it: every gun of DMC5 while riding,** each from its own upper body motion.
   - 110 frames of ride, the clock stands still in the spin, one spin a ride.
   - Can he be hit: whatever DMC3 does: **he can, and a hit ends the ride** (`DMC3_NOTES.md`).
   - **Demons: a smaller list than the stomp's.** Those that lie flat; not Pyrobat and Green Empusa (too small), nothing with a hump. The lizards (Riot, Chaos, Fury): Claude's call. The foot can't be fitted to a shape here as in the stomp.
     Claude's call, with pictures of the stance on each (`tools/ride_sheet.py`): **Hell Caina, Hell Antenora, Scudo Angelo, Proto Angelo.** Out: Empusas (his left boot is in the sack, on either side), Judecca (her fan goes through him), lizards, Nobody, Baphomet (5 m long, 0.5 to 1.5 m high). Proto Angelo is the borderline one: he lies exactly like Scudo, but K counts him with the heavy ones for throws.
   **Round 5, settled with K (2026-12-26); the design is complete, 7b may be built:**
   - The body comes into his line in a fast snap (K: not a slow turn), like DMC3's. He never slides.
   - Off early: Jump only. Off a ledge he rides on; the leap comes by itself if the fall is deeper than about 5 m or into a pit. Spin: each bullet takes the nearest demon within 45 degrees of its barrel, else straight, never the ridden one. Devil Trigger: the leap throws the body like the stomp's kick there (L); the summoned swords don't get it out from under him.
   - Demons: the four are agreed. Lizards, Nobody, Baphomet: out for good. Looked at again as K said (`tools/ride_sheet.py` with places of one's own; the shift is along the body in metres, minus = he stands nearer to its head); picture with K:
     **Empusa works, K's pick: on her front, -0.65** (on her back -0.75 is the same place); **Red Empusa** -0.65 and -0.60. Both boots are level then (0.23 to 0.32 m), the back one just past the sack, he needn't stand higher.
     **Antenora on her front, K's pick: -0.30,** the front boot on top of the hump. To be mended: that ankle is bent too far and the sole isn't flat on her back.
     **Judecca:** -0.40 (right boot 0.46, left 0.58, all of him 0.19 higher). K is right about her fan: it hangs on the bones `WaistCloth_*`, none of her motions moves them, and she has a physics file (`em0002.chain.21`). Whether it gets out of his way only the game can show.
   - **The other guns' spin (step e), K's picks:** Coyote-A: Fireworks. Kalina Ann: Multiple; the shouldering during the fall onto the demon, then he holds the pose, and Shoot sends the missiles out while he turns. Double Kalina Ann: Multiple Twins, the same way. Dr Faust: Mad Hatter.
   **Voice line at the stomp's kick, K's pick:** "Go back to hell!", "Sweet dreams!", "Adios!", without "Yes! Out of the ballpark!" (too slow). The game's request picks one of the four itself; which one it hears from a mark at the beginning of the recording (`dialog_s` only on the slow one), so the script stops that one and asks again (`moves.lua`, `line`). If a scrap of it can be heard before that (it needs a frame or two; the voice begins after 16 ms, in Devil Trigger 58): a voice list of our own with the three. The log says which mark came and when; that line goes once it is proven.
   **Step b as built:** `src/free_ride.lua`, included in `moves.lua`; motions 20 to 24 (`tools/build_moves.py`). He begins up to 0.5 m over the body and 1 m beside it. **The leap (K): DMC3's flip (0-9),** as motion 24 in the game's own jump backwards, whose height, way, tracks and sounds stay; both leave the ground at frame 6, so it fits as it is. He has no guns in his hands during the ride unless he is locked on (K), so it is the same with every gun. K wants the other guns prepared all the same, for their own spins (step e). In the log of private.30: 20 rides (15 to the end, 3 to a wall, 2 off by Jump), every leap hit, he was never taken off. Still in for tests, to go when K has seen the body lie still under him: `trace` in `free_ride.lua`, and the slider for the speed (`tune.pace`) once he has picked.
8. A private build beside the public one: `src/moves.lua` only in that one, Fluffy and manual zip, moves on.

## Later
- V's Controls screen onto `src/controls.lua`: in Blake-Warks' handoff, 0a2.
- DMC4 and DMC3 versions of the scheme (K's old plan).

## Setup for a chat
1. Attach and clone this repo and Blake-Warks (push access).
2. K's PC through the device bridge: the DMC5 folder and the scratch folder. Ask at once if one is missing. (DMC3's files are in the kit, its own folder is no longer needed.)
3. Dante on the model, films: `pip install zstandard numpy pillow`; stage kit `outdn.tar`, `outdn2.tar` and `dmc3/pac`; unpack the first two to `$KIT/sh` (`.zst` inside), the last to `$KIT/dmc3/pac`; `KIT` is `/home/claude/w` unless set.
4. Reading DMC5's code needs no research kit on this side: `<scratch>/DMC5/_blake_work/kit/pc_tools` runs on K's PC (`README.txt` there). The full kit (Blake-Warks' handoff) only for building natives.
   **The private build's game files needn't be built again:** motions and the fire on the foot are in `_blake_work/pc_private7.tar` (`natives/`), the clip page too; unpack and `python3 build.py --private <folder that holds natives/>`. As long as only Lua changes after private.27, Reset Scripts is enough. Its zips go to `DMC5/Power Chord Moves/Private build`, older ones to `old` there.
5. Deploy: build, copy `dist/dante_power_chord.lua` into the game's `reframework/autorun`, check version line and md5 there. K resets scripts; with new game files he restarts.
6. After his run read `re2_framework_log.txt` (grep `PowerChord`) and `reframework/data/dante_power_chord*.json`.
