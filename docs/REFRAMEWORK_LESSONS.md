# REFramework / Lua lessons from this project

**What others have written down** (REFramework's Lua, tools for DMC5's files, how larger mods are made and what breaks them on other machines; read 2027-01-01, with sources): [MODDING.md](https://github.com/K-WARKS/Blake-Warks/blob/main/docs/MODDING.md) in Blake-Warks and the three files it names. One copy, there. What concerns a released script most: the last stable REFramework (2025-03) hands a whole number over as rubbish where the game wants a Single; fixed only in nightlies since 2026-11-17.

Practical things that cost time to find out. Most apply to any RE Engine game.

## Hooks

- `sdk.hook(method, pre, post)` hooks the function entry, so direct calls are caught too. If static
  analysis finds no direct call sites, the function is reached virtually or through a delegate, and an
  entry hook still works.
- IL2CPP args: `args[1]` = VM context, `args[2]` = `this`, `args[3]`... = parameters.
- To change a return value, return `sdk.to_ptr(value)` from the post hook. To skip the original, return
  `sdk.PreHookResult.SKIP_ORIGINAL` from the pre hook and supply the return value in the post hook.
- Don't rely on nesting or ordering between hooked calls. Calls you expect to nest can run
  concurrently (here: two `PadInput.update` calls per frame). Global "currently inside X" flags and
  stacks broke silently on 95%+ of frames. Decide inside each hook from its own `this` / arguments.
- An overload set needs `td:get_methods()` and a filter on name and parameter types.
- Compare declaring types by `get_full_name()`, not by userdata equality.

## Fields and values

- Static fields: `td:get_field("Name"):get_data(nil)`.
- Enum arrays (`via.hid.GamePadButton[]`): `arr:get_element(i)` may return a boxed value; read
  `:get_field("value__")`.
- `set_field` works for value/enum fields (`<currentStyle>k__BackingField`, `<padButton>k__BackingField`).
- Hot gameplay code reads backing fields inline. Hooking the getter (`get_currentStyle`) only affects
  callers that really call it (here, the UI). That is useful for cosmetic overrides.

## Finding things

- `il2cpp_dump.json` has `offset_from_base` per field and `function` (absolute VA) per method. Combine it
  with a disp32 scan of `.text` (`tools/field_xrefs.py`) to list every function that reads a field.
- `Enums_Internal.hpp` has every enum, including input enums like `app.PadInput.GameAction`.
- Count calls before assuming a hook runs. Keep counters and log them every N frames.
  Several "obvious" functions (`DanteCheckStyleCondition.evaluate`, `updateCurrentStyleAction`) were
  not on the expected path.

## Debugging loop

- Log to `re2_framework_log.txt` with `log.info`. Log events only when the input changes, or for a
  short per-frame window after a trigger, to keep the log readable.
- Script errors show in the REFramework menu ("Last Script Error"). A load-time error disables the
  whole script.
- Syntax-check before shipping. A missing `end` or a typo costs a whole test round. Any Lua 5.4 parser
  works (for example `lupa` in Python: `load(src)`).
- `re.on_frame` counts render frames. Use it as a frame clock, but don't assume one game update per tick.

## Input design lessons

- Rewriting action flags after the game computed them isn't enough: charges, holds, buffers and
  delays come from the raw button state. Replace the raw state (`padButton`/Down/Up) before the
  game's own binding checks, and every consumer agrees.
- Express synthetic input in the player's own bindings (read `keyAssignArray`), so remaps carry over.
- Give the mod's own buttons their own config, separate from vanilla action slots.
- When a style switch has to land before an action, wait until the game reports the new style
  (`currentStyle`) instead of guessing a fixed delay.
