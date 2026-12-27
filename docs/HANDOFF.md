# Handoff: DMC5 Power Chord

_State of 2026-12-27, evening. Everything built so far is accepted by K, private build only: Wild Stomp, Twosome Stomp, Twosome Time, and **Free Ride on all seven kinds of demon** (Hell Caina, Antenora, Judecca, Empusa, Red Empusa, Scudo and Proto Angelo, Baphomet) with the spin, the shots and the ramming; its entry stands among the abilities in the pause menu. v1.1.4-private.56 is on K's PC, with the spins with Coyote-A (accepted) and Kalina Ann (for his first test). **Now: step 7e, the spin with the other guns.**
Not looked at by K yet, new in private.44: the kick and the leap hit only the demon under him (`alone`), before they caught whoever stood close by, too. In private.43: a demon in Devil Trigger that has been hit before goes down when a kicked body hits it ("seems like it would").
The public v1.1.4 is complete (K): it is on K's PC, zips and Nexus text are in his scratch folder's `DMC5/Power Chord Nexus`; open is only one look at it (pad icons stay pad icons in the Controls screen after the keyboard was touched). K publishes himself._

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
      **Voice at the kick, K's pick, done:** "Go back to hell!", "Sweet dreams!", "Adios!"; the fourth of that request, "Yes! Out of the ballpark!", is too slow, so the script stops that one by the mark at its beginning and asks again (`line` in `moves.lua`; `NATIVE_NOTES.md`).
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
   f. **Done, accepted by K (2026-12-26): skills.** The shop sells levels of the style, not moves: Wild Stomp is part of the style from the start, as in DMC3; Twosome Stomp comes with level 4 and stands in Customize's list there (hook on `ui2027GUI.updateMemo`). Both are on Gunslinger's page of the pause menu's list of skills (`src/skill_list.lua`, `tools/build_menu.py`) with the "?" of the EX taunts. Not to be switched off in Customize; our menu does that.
   **The test buttons and the endless stomp in the menu stay for Free Ride** (put a demon there, knock it down, 20 health, Devil Trigger with its hook on `checkEnemyDevilTrigger`); they go before the mod is packed.
   **Only files with paths of our own go into the private build's natives:** both zips then work on any machine, by Fluffy or by hand (REFramework as it is). A changed file of the game's would only get in through Fluffy.
   **Names (K):** "DMC5 Power Chord" is the public mod, "Power Chord" his own with the moves; Fluffy and manual zips of it, to archive and to carry between his machines. Not to be packed before it is finished. (`build.py --private` still says DMC5 Power Chord.)
7. **Free Ride.** `src/free_ride.lua`, included in `moves.lua`; motions 20 to 25 on Hell Caina (`tools/build_moves.py`); DMC3's rules and frames: `DMC3_NOTES.md`, *Free Ride*; how it got there: `APPROACH_HISTORY.md`, private.29 to 46.
   **a to c, done on Hell Caina. Settled with K, stays:**
   - *Start:* Jump held, falling, up to 1 m beside a lying demon and 0.5 m over it, also in the first frames of its getting up (`RISES`). In Devil Trigger he doesn't glide while over one or on the way to one. The body snaps into his line, head or feet ahead, whichever is nearer.
   - *Ride:* 110 frames, speeds DMC3's times 1.18, steering 6 degrees a frame. The clock runs on in the spin as in DMC3; in Devil Trigger it stands still in it. Off a ledge he rides on. Jump: off at once; a wall, a fall deeper than 5 m, a hit on him: over. The ridden demon takes no damage; a summoned sword may skewer it as long as the ride goes on.
   - *Body:* it is a ragdoll in the game; its trunk follows the motion, neck, head, arms and lower legs are limp (`LIMP`).
   - *Spin:* Shoot, Ebony & Ivory, once a ride, from frame 29 on (earlier presses count then): nine shots of 50, each at the nearest demon within 45 degrees of its barrel, with a plain shot's sound. `r.face` is where he looks (the body goes with that), `r.yaw` the way.
   - *Ramming:* 50 damage, the rules of the stomp's kicked body (`riding` in `moves.lua`). One that stands it is a wall: he leaps off; one that lies never is.
   - *The leap:* DMC3's flip (motion 24) in the game's own jump backwards; 80 damage, the body flies on like the stomp's.
   - *Demons in Devil Trigger:* whoever can be stomped or ridden can be kicked away all the same; one that is hit by the body answers by Capcom's rule (`NATIVE_NOTES.md`, *Demons in Devil Trigger*).
   - *Looks and sounds (K's picks):* Stinger's dust, sparks and scrape from the demon's own effects, on top a sword into the floor behind him at the push, an enemy step's ring at the leap, Balrog's dive kick in Devil Trigger; a short shout, joy.
   **d. Done, accepted by K (private.45 to 53): the other demons.** Each shape of body has its own motions, made by `tools/ride_fit.py`: his boots follow what lies under them, frame by frame, tilt with it, his hips come after. Out for good: Pyrobat, Green Empusa; the lizards and Nobody are too big.
   | Demon | Motions | Where he stands |
   |---|---|---|
   | Hell Antenora | 30 to 35 back, 40 to 45 front | back: either way round; front: head first, right boot on the hump, left one on the hips |
   | Scudo, Proto Angelo | 50 to 55, front only (they roll over) | head ahead over the waist, feet ahead over the shoulder blades |
   | Empusa, Red Empusa | 60, 70; 80, 90 (back, front) | over the chest, always head first, or the sac would be in the way |
   | Hell Judecca | 100 to 105, front only | over the shoulders, head first |
   | Baphomet | 110 to 115 back, 120 to 125 front | back: on the belly; front: left boot on the small of the back, right one on the slope of the hump; head first |
   - *The leap off Judecca:* 0.83 of the flight of size M and the slide of a heavy one, in Devil Trigger all of M (`HEAVIES`, `leap`); why: `APPROACH_HISTORY.md`, private.47 to 50.
   - *Sparks:* Hell Caina's file (2-10, no gash) at the tip of each blade (`SPARKS`, `edges`); Baphomet and the Empusas have no blades. No metal scraping on Judecca and the Angelos: they have no sound for it and the Hells' can't be lent (`NATIVE_NOTES.md`); K is fine with that.
   - *The entry FREE RIDE in the list of skills:* among the abilities behind ENEMY STEP, there from the start, "?" clip. Not on Gunslinger's page (K): it isn't an action of the style. **Its text says "spin and fire Ebony & Ivory": to be changed with step e.**
   - *One more demon:* a line in `SHAPES` (`tools/ride_fit.py`) and one in `KINDS` (`src/free_ride.lua`), ids 130 ... and `LAST`; `python3 tools/ride_fit.py <out.png> <id>` shows landing, push, ride and spin on it; then `build_moves.py`, restart. Its ragdoll's bodies go into `LIMP`, its fall into `THUD`, blades into `SPARKS`. Files: kit `outem*.tar`, `outrd*.tar`, `outju.tar`, `outjd.tar`, `outbt.tar`.
   **e. Next: the spin with the other guns.** K wants every gun usable during the ride; until now it works with any gun in hand, without a spin.
   *K's picks (the design's core, settled):* Coyote-A **Fireworks**; Kalina Ann **Multiple**, shouldered during the fall onto the demon, then he holds the pose, and Shoot sends the missiles out while he turns; Double Kalina Ann **Multiple Twins**, the same way; Dr Faust **Mad Hatter**.
   *Where it goes in:* `src/free_ride.lua`: `r.bare` (another gun than Ebony & Ivory at the landing: motions + 2) is what shuts the spin off (`if r.pressed and not r.spun and r.time >= READY and r.bare == 0`); `spins`, `shots`, `SHOTS`, `shot`; the bullets are `bullet` in `src/moves.lua` (`T.shoot`): a `ShellTrack` of our own through `PlayerDante.createShell`, `ShellID` and start joint. Upper bodies on other legs: `tools/twosome_pose.py`, `tools/build_moves.py`.
   *What the game has* (read 2026-12-27, details in `NATIVE_NOTES.md`, *Dante's other guns*; weapon numbers of `currentWeaponL`: 1 Coyote-A, 2 and 3 Kalina Ann, 4 double, 5 Dr Faust):
   | Move | State | Motions (bank/id, frames) | Shots | `ShellID` |
   |---|---|---|---|---|
   | Fireworks | `Coyote.CA_FireWorks.Shot` / `.Loop` | 310/5000, 121 (ground); 5500 the same in the air | at 9 ahead, 21 right, 35 left | 64, in the air 65 |
   | Multiple | `Kalina.KA_Multiple.Start` / `Shot` / `End` | 320/7000, 75 (shouldered at 45); 7100 to 7180 aiming in nine directions; 7200 to 7280, 62 (firing); 7010, 102 (down again) | six, from 1 to 41, every 8 | 74 |
   | Multiple Twins | `Kalina.DK_Multiple.Shoot` / `End` | 321/4000, 138 (shouldered at 75); 4030, 100 | nine, from 88 to 136, every 6 | 77 |
   | Mad Hatter | `FaustHat.FH_HatSizer` | 330/6000, 136; 5020 the catch | one, at 35 | 84 |
   *Settled with K (grill-me, 2026-12-27):* one spin a ride in all, whichever gun, no second one by changing; the length, turning and clock of Ebony & Ivory's (84 frames); Capcom's damage, tuned only where it feels weak; missiles take demons all round him within 30 m, not only those the camera sees, never the ridden one; he may change guns during the ride and the chosen one decides the spin. Nothing to buy.
   *In his hands:* Coyote-A empty hands (Fireworks draws it and puts it away); Dr Faust the hat on his head; the Kalinas on the shoulder by the time he pushes off, and there until the leap, also after the missiles. Changing to a Kalina swings it up, the missiles wait for that.
   *The hat* circles **him** all along and is back before the spin ends, caught with Capcom's catch (330/5020) during the last push. The full turn of his body in 330/6000 is no problem: he winds round to his right by 12.7 degrees a frame until the throw, the ride's spin does 12.86 to the same side. So the spin is the turn; the motion gives chest, arms and head with that taken out.
   **Coyote-A: accepted by K (2026-12-27, v1.1.4-private.54: "looked sick"; strong enough, changing guns fine, Ebony & Ivory's as before).** Motions + 6 of each set (`tools/gun_pose.py`), five blasts, nothing of Fireworks cut: Capcom's at 9, 21, 35, ours on its beat where the twirl brings the barrel level, 47 (over the shoulder) and 61 (ahead). The spin begins in its frame 3, so they lie to both sides of the way. 15 to 90 pellets hit in a spin. `GUNS`, `takes`, `blasts` in `src/free_ride.lua`.
   private.55, not seen by K yet: the gun's own twirl was 3 frames behind his arms (log: `setAction` ignores its start frame; the barrel of the last blast pointed back), now set forward (`follows`).
   **Kalina Ann: built (v1.1.4-private.56), not tried by K yet.** Motions + 7 landing (she goes up over his head: 320/7000, 3 to 45 in 27 frames), + 8 the ride with her on his shoulder, + 9 the spin (7200 from the spin's frame 4: six missiles, every 8 frames). He stands sideways on the ride, hips up to 86 degrees to the left: they turn only 0.45 of that, the boots stay (`carry` in `tools/gun_pose.py`). Targets: `targets`, a list of our own in `multipleLockOnList`; explosions spare the ridden one (hook on `KalinaShell.createShell`). Two lines marked TEST (targets, explosions), out again after his test.
   *Then:* Double Kalina Ann (motions of a second hundred, + 200; her setup is 321/4000, 45 to 75), Dr Faust, the text in the list of skills.
   *Seen on the way:* the right knee flips through in one frame during the push on Antenora's and Baphomet's fronts (41, 121 at 10), accepted by K as they are ("a little rough with the twisted front ankle" on Antenora, acceptable).
   Files: kit `outgn.tar` (motions of Coyote, Double Kalina, hat; models, prefabs, sound lists of the three guns, effects of Kalina and hat), `outdu.tar` (Kalina's motions, Dante's effect lists for all of them); states: `pc_tools/dn_fsm.txt` on K's PC, `CA_`, `KA_`, `DK_`, `FH_`.
8. A private build beside the public one: `src/moves.lua` only in that one, Fluffy and manual zip, moves on.

## Later
- V's Controls screen onto `src/controls.lua`: in Blake-Warks' handoff, 0a2.
- DMC4 and DMC3 versions of the scheme (K's old plan).

## Setup for a chat
1. Attach and clone this repo and Blake-Warks (push access).
2. K's PC through the device bridge: the DMC5 folder and the scratch folder. Ask at once if one is missing. (DMC3's files are in the kit, its own folder is no longer needed.)
3. Dante on the model, films: `pip install zstandard numpy pillow`; stage kit `outdn.tar`, `outdn2.tar` and `dmc3/pac`; unpack the first two to `$KIT/sh` (`.zst` inside), the last to `$KIT/dmc3/pac`; `KIT` is `/home/claude/w` unless set.
4. Reading DMC5's code needs no research kit on this side: `<scratch>/DMC5/_blake_work/kit/pc_tools` runs on K's PC (`README.txt` there). The full kit (Blake-Warks' handoff) only for building natives.
   **The private build's game files needn't be built again:** motions and the fire on the foot are in `_blake_work/pc_private16.tar` (`natives/`), the clip pages too; unpack and `python3 build.py --private <folder that holds natives/>`. As long as only Lua changes after private.56, Reset Scripts is enough. Its zips go to `DMC5/Power Chord Moves/Private build`, older ones to `old` there.
5. Deploy: build, copy `dist/dante_power_chord.lua` into the game's `reframework/autorun`, check version line and md5 there. K resets scripts; with new game files he restarts.
6. After his run read `re2_framework_log.txt` (grep `PowerChord`) and `reframework/data/dante_power_chord*.json`.
