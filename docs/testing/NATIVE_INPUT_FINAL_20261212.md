# Exported Windows input review — 12 December 2026

Runtime `a0d89eff3b953d34f2d3f26e61318ba3d47af62d`, delivered at `D:/CodexDeliveries/DearSomewhere-Mailround-a0d89eff`. PCK SHA-256: `fcaa3a2d71eb8b60b858b2217e6337eb6ae34da4fd4632ea2b0d2d6b49156c68`. EXE SHA-256: `d34d36f3be1a6c49c56525ae86469b92e4f417ddf0b43cf00dd80c385c4b0562`. Both files remained unchanged after each run. No Latest entry was changed by this workstream.

The actual exported EXE was staged with the reviewed QA autoload, separate APPDATA/LOCALAPPDATA and the normal WASAPI device. The official Windows Sky/CUA interfaces delivered OS keyboard and pointer events to the freshly selected game window. Results below were inspected in the current rendered window. This is an isolated day-one midday input scenario, not a new-save story playthrough. Chinese began outside the post office; English began in the residential street to include grass contacts.

| Action | Chinese | English |
| --- | --- | --- |
| Short Right/Left commands and point-to-ground walking | Observed | Observed |
| B opens the bag, Esc returns, subsequent controls work | Observed | Observed |
| M opens the map; pointer selects the food truck | Observed | Observed |
| Click the visible kitchen sign, approach and enter once | Observed | Observed |
| E enters the kitchen with an immediate “Opening…” sign | Covered in the preceding 9b02 review | Observed on this exact PCK |
| Painted fridge; take a real ingredient; place on worktop | Carrot | Small mushroom |
| Painted plate opens plating; one close control and separated bottom actions | Observed | Observed |
| Switch to soup bowl; ladle/return/rotation controls fit on paper | Not exercised | Observed |
| Esc/close returns to kitchen; pause and Return to truck restore street | Observed | Observed |
| Window minimize and restore | Observed at rest | Observed during point-to-ground walking |

In the English moving-focus test, minimization occurred about 0.37 seconds after the ground input. The foot had advanced from approximately `(3150.229, 872)` to `(3202.644, 872)`. Focus-out and focus-in records, 13.40 seconds apart, both show `(3202.644, 872)` and `walking=false`; a fresh command subsequently resumed movement. The first OS restore snapshot contained an operating-system transition image; a fresh window snapshot showed the restored game. It is not presented as game artwork.

The native wrappers sent logical Right/Left correctly, but sent `physical_keycode=Pause` for letters, including Shift+D. Physical WASD was therefore not certified by this OS injector. The separate routed-engine movement suite exercises real physical WASD codes, fast down/up buffering and 30/60/144 Hz integration. Native event-to-update timings are retained as raw instrumentation; they are not hardware input-to-photon measurements.

Chinese process lifetime was 383.328 seconds and the actual Master WAV is 372.192 seconds. English process lifetime was 240.375 seconds and its WAV is 231.253 seconds. Both exported processes exited normally with code 0 and no script or shader errors. Evidence is under `D:/CodexDeliveries/QA-FrameRoot-1212/native-final-a0d89eff-zh` and `native-final-a0d89eff-en`: `source.json`, immutable `fixture.gd`, `scope.json`, `input.json`, `event-timeline.json`, `launcher.json`, `native-mix.wav` and the original PNGs. Window size and actual render-target size are recorded separately.

The capable audio review window listened at the original mix level to the corresponding Chinese and English output. It heard distinguishable light grass contacts at English 73.17–75.97 seconds; concrete contacts at 210.96–212.83 seconds were quieter under water. Door entry sounded once on arrival. Paper, map, fridge and return transitions had no obvious hard cut or breakup. Both complete WAVs have zero clipped samples. Carrot placement was quiet, while the mushroom contact had a brighter metallic flutter; different materials were used, so this is not claimed to be a language difference. The reviewer recommended keeping the +4 dB foot-contact adjustment. This is actual output listening, not a hardware/headphone certification. Reference: `C:/Users/22416/.codex/visualizations/2026/12/03/01a23cfe-19b4-7a72-9118-806b9311940f/postmark/unified/a0d89eff-fcaa3a2d/listening.md`.

Reproduce the isolated native session with `python tools/qa/run_native_response.py --pack <exact delivered DearSomewhere.pck> --name <fresh run name>`; add `--english --start residential` for the second scenario. The fixture only observes input, captures actual output and permits named still captures through its run-local `capture.txt`. Write run-local `stop.txt` to retire audio and exit. It does not automate user input or claim acceptance automatically. A global lease and process guard prevent concurrent game tests. All screenshots and audio are local; no video was recorded.


## Size provenance correction

The `render_size` field in these old fixtures is the value returned by `root.get_texture().get_size()`, not a decoded PNG dimension. The two canonical original PNGs (`native-plating.png` and `native-bowl.png`) were re-read on 12 December: both are **1120×630**, while the native fixture queried **784×441**, and Sky's window capture has separate logical bounds. Retain all three measurements. Do not relabel the texture query as verified captured-image dimensions. New visual fixtures record the captured image's own size separately; the original receipts and PNGs remain unchanged.

## Canonical queued-input fix: repeated native review

The final `DearSomewhere-Mailround-f7e51185` / PCK `70c8bb0f866bd66ce584eab99cc20a4bd6b212a05d438b07fec656dfe149ec16` was then checked in fresh, separately selected native windows. `native-f7e51185-controlled-zh` and `native-f7e51185-controlled-en` both exited 0, with unchanged EXE/PCK hashes, no script/shader errors and normal WASAPI output. Their process lifetimes were 171.547 and 214.281 seconds. The QA observer no longer pins itself over the desktop.

On both languages, actual OS Right/Left taps worked before and after B/Esc, point-to-ground movement worked, minimizing/restoring retained the same resting position, and a fresh direction resumed movement. Both new focus-out samples occurred at rest; they are not relabeled as moving-focus tests. The earlier a0d89eff moving-focus evidence remains separately identified above. Logical arrow movement is covered; the injector's physical-letter `Pause` limitation remains.

Both languages then used M, selected the truck on the map, and clicked the visible sign once to approach and enter. The painted fridge, carrot pickup, placement on the counter, physical plate, Esc back to cooking, safe pause and Return to truck were operated and inspected. English additionally switched to Soup bowl; Ladle 100 ml, Return to pan, both rotation controls and all three bottom actions fit with one close control. Original stills are `native-plating.png` (Chinese) and `native-bowl.png` (English). The ingredients matched this time; the English placement used the clear right side of the board while Chinese used the middle near the knife.

Both folders retain immutable fixture/source/launcher/scope, `input.json`, derived `event-timeline.json` and actual `native-mix.wav`. Native event-to-motion readings are internal callbacks, not hardware latency. Neither session changed in-game or system volume. Actual listening is a separate named review. A previous `native-final-f7e51185-zh` timed out, retained its logs, and is excluded from accepted native/audio evidence.


The audio window actually listened to both controlled canonical-package WAVs at their original level, not the timed-out sample. It found no obvious hard cuts, breakup or repeated door trigger and recommended retaining +4 dB footsteps. Grass, concrete, B/Esc, post-restore guitar, the single arrival cue and return to the street were covered. Both complete WAVs have zero clipped samples. Both carrot drops have a bright metallic-sounding flutter (Chinese 132.855s, English 130.273s), matching the existing `drop_dry_01.wav` material-bank sample at correlation 0.840. This is a retained timbre observation, not evidence of a language fault or a duplicate trigger; the frozen mix was not changed. Listening receipt: `C:/Users/22416/.codex/visualizations/2026/12/03/01a23cfe-19b4-7a72-9118-806b9311940f/postmark/unified/f7e51185-70c8bb0f/checks.json`.
