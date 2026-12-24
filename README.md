# after-effects-scripting

After Effects scripting has many traps that the documentation doesn't mention. This is a tested list of them, written so an AI agent (or you) gets the script right the first time and doesn't damage an open project.

A few examples:

- Setting a layer's `inPoint` can silently move its `outPoint`.
- `ADBE Advanced 3d` is the Classic renderer. The real Advanced 3D is `ADBE Calder`.
- Variable frame rate footage shows the wrong frames.
- `DoScriptFile` never gives you your script's result.
- "High Quality" exports ProRes 422, not HQ.

**[Read the full list](skills/after-effects-scripting/SKILL.md)**

It also includes `run_ae.sh`, a macOS runner that sends a script to the After Effects you already have open and prints the result in your terminal:

```bash
scripts/run_ae.sh count_layers.jsx
```

It won't launch After Effects by itself, and it won't let two scripts run at once.

## Install

As an agent skill, with the [skills CLI](https://skills.sh):

```bash
npx skills add sagarmohansingh02-cloud/after-effects-scripting
```

Or clone it and use the script directly:

```bash
git clone https://github.com/sagarmohansingh02-cloud/after-effects-scripting
```

## Scope

Found in real projects on After Effects 2026 (26.3 to 26.5) on macOS. The language and keyframe notes should hold on Windows and nearby versions, but they haven't been checked there. The runner is macOS only. Corrections are welcome.

This is an independent project, not affiliated with Adobe.

## Test

```bash
bash tests/test_run_ae.sh
```

It tests the runner with a stand-in for After Effects.

## License

[MIT](LICENSE)
