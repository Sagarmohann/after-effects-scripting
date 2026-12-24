---
name: after-effects-scripting
description: Write After Effects scripts (ExtendScript, .jsx) that work the first time and don't damage an open project. Covers traps found in real use - keyframes, eases, text, mattes, parenting, footage timing, renderers, exports - and a safe way to run a script from the shell on macOS and read its result. Use before writing, running or debugging any After Effects script, expression rig or panel.
---

# After Effects scripting

Found while building real projects in After Effects 2026 (26.3 to 26.5) on macOS. Other versions may differ, so read values back rather than trusting this list.

## Protect the open project

1. The project on screen is someone's work. Ask before running anything in it, and ask them to save first.
2. Work in a duplicate comp or a new one. Never save, close or render the project unless asked.
3. Wrap everything in one `app.beginUndoGroup()` / `app.endUndoGroup()`, with the end in a `finally`.
4. Find layers by name and content, never by index. People insert layers while you work.
5. If zero or several layers match, stop. Don't pick one.
6. Read back what you changed and report it.
7. One script at a time. If a second arrives while the first runs, After Effects can run it nested inside the first.
8. Keep inspection scripts small: one comp, a few properties. Dumping every property of a large comp while someone edits it has crashed the app.
9. An `alert()` or an error dialog blocks every later script until a person closes it.

## Run a script from the shell (macOS)

`DoScriptFile` returns 0, not your script's value. The runner writes the value to a file, prints it, and holds a lock so two scripts can't collide:

```bash
<skill>/scripts/run_ae.sh my_script.jsx            # finds the running After Effects
<skill>/scripts/run_ae.sh my_script.jsx 600        # allow 600 seconds
```

It refuses to run if After Effects is closed, so it never launches the app by surprise. Make the script's last expression the text you want back. `Settings > Scripting & Expressions > Allow Scripts to Write Files and Access Network` must be on.

## The language

- ExtendScript is ES3. No `let`, arrow functions, template strings, `JSON` in some contexts, or array methods such as `map` and `indexOf`.
- Nested `a ? b : c ? d : e` is read wrongly. Use `if`.
- Panels share one engine and can change it. Avoid `"text" + array` and `"text" + error`; use `.join()` and `.toString()`. Never `for..in` over an array.
- Names such as `watch` already exist on every object. Prefix the keys of lookup tables.
- `File.write` ends lines with a carriage return on macOS. Set `file.lineFeed = "Unix"`.
- Keep generated scripts ASCII, with `\uXXXX` for the rest.

## Layers and time

- Setting `inPoint` can move `outPoint` too. Always set `outPoint` after `inPoint`, then check that out is later than in.
- `copyToComp()` does not put the copy at index 1. Find it by its new layer id.
- Setting `parent` adjusts the child using the parent's values **at the current time**, not at 0. Set the child's position, scale and rotation again right after.
- `addCamera()` places the camera at x 0, y 0. Move it to the centre.
- Setting Source Text can rename the layer. Put the name back if it matters.
- `app.project.activeItem` follows panel focus. From a panel, call `app.activeViewer.setActive()` first.

## Properties and keys

- Adding a property to a shape group makes earlier references in that group invalid. Finish one before adding the next, or fetch them again.
- `setValue()` fails on a property that has keys. Two keys at the same time become one.
- `setTemporalEaseAtKey` wants 3 eases for Scale, 2 for a shape's Size, and 1 for Position, because Position speed runs along its path.
- From `cubic-bezier(x1, y1, x2, y2)`, over a change `d` in `t` seconds: outgoing influence `x1 * 100`, speed `y1 / x1 * d / t`; incoming influence `(1 - x2) * 100`, speed `(1 - y2) / (1 - x2) * d / t`. Influence must stay between 0.1 and 100.
- New position keys can curve. Set both spatial tangents to zero for a straight path.
- Time remapping must keep at least one key.
- Effect values differ by context: expressions use what the interface shows (0 to 100), `setValue` often uses 0 to 1 or 0 to 255.
- `ADBE Easy Levels2` can't be keyed by script. Use `ADBE Pro Levels2`.
- Gradient colours can't be set by script. Use a Gradient Ramp effect or a preset.
- Gaussian Blur's Blurriness measured about 2.78 times the CSS blur radius (sigma).

## Text and mattes

- Text range selectors count spaces as characters.
- `allCaps` on a text document is read-only. Change the string.
- Read `textDocument.font` back after setting it. A missing font is replaced without an error.
- A layer switched off and used as a matte ignores its own effects. For a soft edge, feather a mask on the visible layer.
- A Linear Wipe on a shape layer sweeps the whole comp, not the shape. To reveal a box from the left, key its Size and Position together.

## 3D

- `ADBE Advanced 3d` is the **Classic** renderer. Advanced 3D is `ADBE Calder`. Cinema 4D is `ADBE Ernst`.
- CSS `perspective: P` matches a camera at z `-P` with zoom `P`. X and Y rotations are inverted against CSS.

## Footage

- Variable frame rate footage shows the wrong frames and has crashed the app. If `r_frame_rate` and `avg_frame_rate` differ in ffprobe, make a constant copy: `ffmpeg -i in.mp4 -fps_mode cfr -r 60 -crf 12 out.mp4`.
- That copy starts at 0. If the source had a `start_time`, subtract it from times you measured in the original.
- Seeking exactly to a frame's time can land one frame early. Add a quarter of a frame.

## Getting pictures out

- `comp.saveFrameToPng(time, file)` is the quick check. The file can appear a few seconds after the call returns.
- It keeps transparency, so blend modes over nothing look wrong. Put a black solid at the bottom.
- Output module names mislead: "High Quality" gave ProRes 422, not HQ, and "Lossless" gave QuickTime Animation. Check the result with ffprobe.
- Before `renderQueue.render()`, make sure only your own item is queued.
