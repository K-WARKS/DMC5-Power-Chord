# DMC5 Power Chord

Start with `docs/HANDOFF.md`: state, next steps, where things are. Read that one whole; grep the others.

- This repo is public. K is "K" here. Nothing that identifies K or K's machine: no names, drive letters, user folders. Scan the index before every push.
- No game files here, from DMC5 or DMC3: no motions, no extracted data. They stay on K's PC.
- Work goes to `main`. Commit messages say why. What was tried goes to `docs/APPROACH_HISTORY.md`, how the game works to `docs/NATIVE_NOTES.md`.
- `python3 build.py` builds and runs the tests. Bump the version in `src/dante_power_chord.lua` (two places; the private version, `OWN` in `build.py`) before K gets a build.
