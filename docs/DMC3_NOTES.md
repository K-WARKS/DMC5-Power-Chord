# DMC3 HD: Dante's motions

Read on K's files 2026-12-23 with `tools/dmc3mot.py`; all 438 motions of his parse to the last byte. The files stay on K's PC: kit, `dmc3/pac`.
`dmc3.exe` is encrypted on the disk by Steam's copy protection and left alone. The code is read in the **PS2 Special Edition, EU** (`SLES_541.86`, K's disc; kit `dmc3/ps2`): all 438 motions, the scripts and the number tables (slots 9 to 11 of `pl000.pac`) are the same there as in HD. Timers there count in 60ths, scaled by the length of a frame.
First worked out for the PS2 version by others: `luismateusvargas/dmc-model-extractor`, `AtomechLLC/game-animation-library` (PR 49, motion scripts). Written anew here.

## Files
- `data/dmc3/dmc3-0.nbz` is a zip; in it `GData.afs/pl000.pac` (Dante: slot 1 body with skeleton, 5 motion scripts) and `pl000_00_<pack>.pac`, a slot per motion. Packs: 0 basics, 1 damage, 2 taunts, 3 Rebellion, 8 Ebony & Ivory, 18 Gunslinger with them, 23 Trickster.
- **Skeleton** (HD: offset at 0x20 of the `MOD `, 64 bits; PS2 0x1c): 24 joints, cm, Y up, he looks along +Z, his right is -X, no rotation at rest. 1 hips, 2 to 5 spine to head, 6 to 9 right arm, 10 to 13 left arm, 15 to 18 right leg, 19 to 22 left leg.
- **Motion:** little-endian; frames are 60 a second; per joint a mask: bits 3 to 5 rotation x y z, 6 to 8 place x y z, tracks in the order of the bits. Kind 3 = Hermite, 2 = linear. **Rotation X, then Y, then Z**: only so the ankles of his idle keep one height (3.1 cm). A motion may begin later than 0: it goes on where the one before ended.
  Joints without a mask belong to another motion (shots move only the upper body).
- **Scripts:** see `Scripts` in the tool. Step 06 = a hit begins (its number); steps 10 to 15 = one of several faces at random (a number of frames, ffff = until the next, then the faces: idle 0 or 1, sword blows 18 to 1a, the stomp's kick 37); no sounds in there, they are in the second table. Step 04 opens the next actions: high digit 3 = remembered, 1 = done at once; low digit 0 melee, 4 style, 5 jump, 6 guard, 8 dash, a gun, f the end.

- **Sounds:** in slot 5's second table, after the motion's number: `dmc3mot.py <folder> sounds <group> <index>`; played by 0x2564d0. Kind 0 = a sound (0x33f0a0: bank, number), 1 = Dante's voice (0x33f610: priority, line), 3 = steps, by the floor. Frames are the motion's own.
  **Wild Stomp's kick, 8-39, frame 62 (the hit): whoosh 1/3 and a voice line, 5/20, that no other motion uses.** 8-33 and 8-34 have none, 8-55 none. Free Ride: 0-10 steps at 2, 4, 26; 0-11 sound 1/6 at 99, 1/36 at 110; 0-9 cloth at 14, 18, 48; no voice in any.

## Wild Stomp (action 136, code 0x2795f0, start 0x24c040)
- **Start:** a downed enemy less than 110 cm away, height within 30 cm, within 45 degrees to either side of where he looks. Locked on: only that enemy. He is put 50 cm from it and held there while he is within 100 cm.
| Motion | Frames | |
|---|---|---|
| 8-33 | 0-20 | right foot up and onto the body, there from 16 on |
| 8-34 | 21-36 | one shot of the **left** gun straight down, one recoil; begun anew for every shot |
| 8-39 | 45-105 | right leg back, then the kick: through the body at 62, head height at 66 to 73. Guard, style, dash from 80, melee, jump, gun from 81, walking from 100 |
- **Shots:** a press from 4 frames after a shot on counts, the next shot comes at 9 at the earliest (6.7 a second); without a press he waits for the motion's end, 16 (3.75 a second).
- **How long: a Crazy Combo.** At every shot the game asks whether he is mashing enough, more strictly every 40 frames: more than 6 presses no further apart than 13 frames, later more than 3 no further apart than 11, 9; the last step can't be met. So it is over after 80 frames at the style ranks 0 to 3, 160 at 4 and 5, 200 at 6 and 7 (0x596b04, `0x61ae78`), or as soon as he stops: **then the kick.**
- **Enemy dead, up or moved more than 24 to 28 cm:** the kick at once.
- **The kick's hit** (record at 0x5a6600, chosen by the motion's script; 64 bytes): damage 150, stun 60, **thrown at 20 cm a frame (12 m/s), 10 degrees up** (+0x38, +0x10), reaction 3, stop 5 frames.
- **How a Hell flies from it** (`CComEm000`, blown states 2 and 3, 0x36d980 / 0x36db30 and 0x36e280): that speed, gravity 0.54 cm a frame per frame, no drag; from the ground it touches down after 12 frames and 2.4 m; then it slides on at 20 cm a frame, losing 1/14 a frame: 3.7 m after 22 frames, 4.4 after 32, 4.9 m in the end. The numbers are worked out from the code, not watched. Not followed: which of its states a hit on a *lying* Hell ends in; the thrown speed is used by the blown ones only.
- 8-35 (foot off without a kick) isn't played.

The heel is planted, the boot tilted 32 degrees up. The toe stands 30 cm up and 46 cm ahead of him: the enemy is about 27 cm thick there.

**Which demons** (read 2026-12-23): the start (0x24c040) takes the nearest one within 1.5 m and asks it itself, by its function table (+0x104); only the answer 1 will do. The basis of all enemies says 0. A flag at +0xd1, set in three states each, is given back by em000 to em004 and em007 (all built on `CComEm000`) and em006 with 1, by em008 with 2, so not that one.
em005 and all from em010 on: never. The factory (0x2ad6e0, table 0x5f6350) has the numbers. Names as modders list them, not in the code: 0 Pride, 1 Gluttony, 2 Lust, 3 Sloth, 4 Wrath, 5 Greed, 6 Abyss, 7 Envy, 8 Hell Vanguard. So: the ordinary Hells but for Greed.

## Free Ride (state 0x228f90, start 0x243710)
- **Start:** falling, less than 1 m over the ground, a downed enemy within 1 m to the side and less than 1 m below. No button, **no weapon asked for**; only the spin needs Ebony & Ivory in hand.
| Part | Motion | |
|---|---|---|
| lands | 0-10, 0-30 | both feet on the body, left foot down to the floor |
| pushes off, rides | 0-11, 91-232 | left foot pushes at 101 to 111, settled sideways from 141; loops from 186. Speed 0, +1 cm per frame each frame, up to 21.5 (12.9 m/s); some 21 m in all |
| **spins and fires** | 8-55, 0-27, loop | from 29 frames into the ride on, on Shoot: 60 frames, one turn in 28 to his right (-12.857 degrees a frame, at 0x229560; 8-55 begins unblended, 0-11 after it blends over 5), then on until he looks ahead again (15 degrees). Four shots a round, at 0, 6, 13 and 20 (its script, step 03 with 28), right and left hand in turn (from the recoil in the motion). Then 0-11 again from its beginning, blended: he pushes once more |
| jumps off | 0-9 from 7 | away from the way he rode |
- **Steering:** he turns towards the stick by up to 6 degrees a frame, for 110 frames; after a spin no more.
- **End:** after 110 frames, which run on in the spin, too (0x2870, counted down in every state at 0x229888); a spin is finished first, so with one begun at 29 he leaps right after it, at 113, up to four times sooner when he is stopped (slower than half speed, a wall); on Jump; when the enemy is gone.
- In 8-55 the toes are at floor height (3 cm), in 0-11 at 29: when put on a body, 8-55 has to be raised by 26.
- **The basic Hell's motions lying down** (`em000.pac`, slot 35): two loops (55, 56), two short hits (57, 58), and the writhing (29, 30), missed at first. DMC5's have 501, 601, 503, 603.
- **Which demons** (read 2026-12-26): the same question as for the stomp (+0x104, now with 2), the same answer: the ordinary Hells but for Greed, on their backs or fronts.
- **What the body does to others: no damage at all, it knocks them away.** From the push on a ball goes with him (made by 0x4166e0, kept up by 0x416880 as long as he rides): 80 cm round a point 50 cm ahead and 50 up, attack record 0x19 (table at 0x5a79c0, 64 bytes each): damage 0, stun 0, reaction 8, 20 cm a frame, 10 degrees up, hit stop 5. Whether it can hit the same demon twice: not followed.
- **The leap off is a blow:** one frame, 40 cm round where he stands, record 0x1a: **damage 100**, stun 60, 12 m/s, 5 degrees up. The body lies there, so it is what sends it off (from the places, not watched). He is first set 50 cm back and 30 up.
- **The spin's shots: 50 damage each** (shot kind 6), five times an ordinary one (10), three times the stomp's (16); on whoever stands round about, not on the ridden one.
- Landing gives style points (500 and 200 in the table) and 500 to a gauge (0x2e9240, not followed which).
- **The ridden body,** its actions 0x30 / 0x31 (front / back; 0x377950, 0x3779e0): takes no damage from being ridden. Landed on it writhes once (motion 29 / 30, 77 / 85 frames; both arms and legs up to 1.1 m), then its lying loop (55 / 56). It hangs on his **right toe** (joint 18), 29 cm under it, its long axis the way he faces, head or feet first, whichever is nearer; so in the spin it turns with him.
  When he is off: it writhes once more and gets up (21 / 22), if the leap's blow didn't throw it.
- **He can be hit while he rides** (read 2026-12-26). Every state has two words of flags (table at 0x595900, 8 bytes a state, copied to +0x2894 and +0x2898 by 0x21ecc0): the ride, 0x22, has 0 and 1 (on the ground), nothing else; only the states of being hit, 0x2c to 0x2f, have 0x80000000, "not again" (asked in 0x2e8d20). Nothing in the ride's own code or in what handles a hit (0x2e86c0, 0x2e8c10, 0x2e94d0) knows of it: he goes into 0x2c like from standing, and the ride is over, because the body lets go once his state isn't 0x22.
- **Ways off:** Jump only (the button is asked for from the push on); it is the same leap, blow and all. **Off a ledge** he rides on: he falls with the body and is only kept 30 cm over the floor, no state of falling.
- **Where to:** the way he looks at the push. The body doesn't turn into his line, it stands in it at once, in the first frame.
- **How fast that is:** he runs 8.5 cm a frame (0-2), so the ride is 2.5 times his run. DMC5's Dante runs 10.0 (100/1000) and dashes 14.3: the same metres are only 2.15 times his run there; 25.4 cm would be the same. The whole way likewise: 21.4 m here, 25.2 there, 4.2 seconds of running in both.
- **The body is no ragdoll:** it plays one motion and hangs on his toe (above).
- His numbers are in slot 9 of `pl000.pac`: ride and steering 110 frames each (0x108, 0x100), 6 degrees a frame (0x104), +1 a frame up to 21.5 (0xf8, 0xfc), spin at least 60 (0x10c).

## Onto DMC5's Dante (`tools/dante.py`, films: `tools/dante_film.py`, `tools/ride_film.py`)
- Both games hold the guns alike: the barrel lies along the arm, the top towards the thumb; left gun along +x of `L_WeaponHand` (`wp01_001_00`, in DMC5 **Ebony**), right one along -x of `R_WeaponHand` (`wp01_001_01`, Ivory). So the hand follows from DMC3's exactly; fingers from Honeycomb's (300/5230).
- Every joint takes DMC3's turn from the pose with arms out and legs straight; elbows and knees are laid by the axis they bend round. Size 0.972 (legs), feet then put where DMC3 has them (2 to 6 cm). DMC3's joint 2 is the waist, 3 the chest, 14 the pelvis.
- The coat is cloth in the game and stiff in the film. K's model is a costume mod, loose in `natives`; the archive's entries for body and head are blanked by Fluffy.
- **Hell Caina lying on its back:** body 28 cm high where he stands, DMC3's 27: the foot fits with 7 cm more. Reaction to a shot while lying: 603 (face up), 503 (face down).
