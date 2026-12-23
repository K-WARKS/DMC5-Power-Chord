# DMC3 HD: Dante's motions

Read on K's files 2026-12-23 with `tools/dmc3mot.py`; all 438 motions of his parse to the last byte. The files stay on K's PC: kit, `dmc3/pac`.
`dmc3.exe` is encrypted on the disk by Steam's copy protection. It is left alone, so **what only the code knows is open**: damage, hits per loop, how fast mashing makes the loop, ranges.
First worked out for the PS2 version by others: `luismateusvargas/dmc-model-extractor`, `AtomechLLC/game-animation-library` (PR 49, motion scripts). Written anew here.

## Files
- `data/dmc3/dmc3-0.nbz` is a zip; in it `GData.afs/pl000.pac` (Dante: slot 1 body with skeleton, 5 motion scripts) and `pl000_00_<pack>.pac`, a slot per motion. Packs: 0 basics, 1 damage, 2 taunts, 3 Rebellion, 8 Ebony & Ivory, 18 Gunslinger with them, 23 Trickster.
- **Skeleton** (HD: offset at 0x20 of the `MOD `, 64 bits; PS2 0x1c): 24 joints, cm, Y up, he looks along +Z, his right is -X, no rotation at rest. 1 hips, 2 to 5 spine to head, 6 to 9 right arm, 10 to 13 left arm, 15 to 18 right leg, 19 to 22 left leg.
- **Motion:** little-endian; frames are 60 a second; per joint a mask: bits 3 to 5 rotation x y z, 6 to 8 place x y z, tracks in the order of the bits. Kind 3 = Hermite, 2 = linear. **Rotation X, then Y, then Z**: only so the ankles of his idle keep one height (3.1 cm). A motion may begin later than 0: it goes on where the one before ended.
  Joints without a mask belong to another motion (shots move only the upper body).
- **Scripts:** see `Scripts` in the tool. Step 04 opens the next actions: high digit 3 = remembered, 1 = done at once; low digit 0 melee, 4 style, 5 jump, 6 guard, 8 dash, a gun, f the end.

## Wild Stomp
Gunslinger, Ebony & Ivory, shoot again and again near a downed enemy.
| Motion | Frames | |
|---|---|---|
| 8-33 | 0-20 | right foot up and onto the body, there from 16 on |
| 8-34 | 21-36, loop | the **left** gun fires straight down, one recoil per round, from 23 to 24: 3.75 shots a second at normal speed. The right arm stays drawn back |
| 8-39 | 45-105 | right leg back, then the kick: through the body at 62, head height at 66 to 73. Guard, style, dash from 80, melee, jump, gun from 81, walking from 100 |
| 8-35 | 37-52 | foot off again without a kick; the PS2 code plays 33, 34, 39 (after PR 49), when this one comes isn't known |

The toe stands 30 cm up and 46 cm ahead of him: the enemy is about 27 cm thick there.

## Free Ride
Any style, Ebony & Ivory in hand: jump onto a downed enemy; the stick steers (players' guides). It has no name in the files. Taken for it by measuring, K to confirm by eye: `0-10` and `0-11` are the only basic motions with his right toe at the very spot of Wild Stomp's (29 up, 47 ahead).
- `0-10`, 0-90, marked as a loop: lands with both feet on the body, left foot down to the floor by 27, stands with the right on it.
- `0-11`, 91-232, marked as a loop: pushes off with the left foot (101 to 111), then rides sideways, both feet on the body, settled from 141.
- **K: the attack after it is missing.** Not found by pose: all 438 motions searched, only 0-10, 0-11 and the stomp's stand on that spot (16-8 passes it in one frame). Guides: Shoot in the ride makes him spin and fire; it ends with a kick-off from the enemy, players' "retreat jump". A guess for the kick-off: `0-14` (0-103, off the left foot, 2.8 m ahead by 60).
  Not it: `0-12`, `0-13` are Pole Play (hands stay on the pole). `8-36` to `38` and `8-40` have a script but no motion in the pack.
- K may bring the **PS2 Special Edition's** program (`SLES_541.86` or `SLUS_213.61`): not encrypted, and PR 49 read moves out of it. It should say which motions the ride plays, speeds, hits, how the stomp ends and what mashing does.
