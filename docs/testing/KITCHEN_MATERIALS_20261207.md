# Restaurant materials and interaction audit — in progress

Scope: the user's 15-hour restaurant pass, including source image quality,
water/oil/temperature, ingredient and cooked-state sounds, grease, tools,
plating, photography, cancellation, recovery and the final playable release.
This is not a declaration that the full task has passed.

## Design and implementation pass

- Keep the supplied truck and actual ingredients. The observed object/workspace
  direction in `design/ux/FIVE_DAY_REFERENCE_FLOW_20261206.md` still applies.
  Pan contents, tool contacts and the resulting meal should communicate changes
  on those objects, rather than adding a separate dashboard or success dialog.
- Clear water entrains air at the actual faucet impact. This is independent of
  the existing 92–100 C boiling activity, and never starts a false boil recording.
- Broth colour has finite optical budgets per source batch. Cutting does not
  duplicate those budgets. Heat and exposed surfaces accelerate extraction.
  Salt stays clear; vegetable and sauce pigments differ; oil stays a separate
  film. These are calibrated visual approximations, not added ingredient mass.
- Water inflow dilutes; evaporation concentrates; drainage and serving remove
  proportional optical traces. The bowl, counter view and photograph use the
  same presentation state, and returning broth returns its colour.
- Existing recorded material banks remain authoritative. Cooked softness changes
  cutting; hydration and dryness change stirring; water receives a splash;
  retained hot metal can respond away from the burner. Clean oil alone does not
  invent moisture-driven frying noise.
- Short oil contact samples are derived from the existing CC0 recordings using
  `tools/build_kitchen_contact_audio.py`. The native PCM resources preserve
  320 ms duration and 6/35 ms fades across export/import formats. Source and
  output hashes, source IDs and edits are in the recorded-audio manifest.
- Sponge/cloth strokes transfer finite spill volume and mass. Stationary tools,
  distant strokes and saturated tools cannot clear grease. Rinsing moves the
  absorbed grease to recorded waste. Puddle size follows actual remaining volume.

## References and source boundaries

- [Pelican Post](https://pelican-post.github.io/) and the project's observed
  reference-step document govern the surrounding player journey.
- [Genuine Article author's examination notes](https://skuchypets.itch.io/genuine-article/devlog/1654237/one-of-these-two-hallmarks-is-lying)
  support keeping meaningful changes on inspectable objects. The kitchen liquid
  and sound model is an adaptation, not a claimed mechanic of that game.
- [Toca Boca's official Kitchen 2 trailer](https://www.youtube.com/watch?v=_dBHg4h3dPg)
  and [Kitchen Chaos Godot recreation](https://github.com/MaronkaJozsef/CookingGame)
  are additional research leads. No code or artwork has been copied from either.
- [Kenney Impact Sounds](https://kenney.nl/assets/impact-sounds) was checked as a
  CC0 fallback. No unnecessary new impact pack has been added: the existing
  licensed kitchen recordings already cover wood, metal, food and liquids.
- Supplied artwork and original recordings remain byte-identical. No synthetic
  sound is being represented as a field recording. Existing lossy-preview source
  limitations and unapproved human listening remain documented in the manifest.

## Adversarial QA evidence so far

Evidence root: `D:/Codex-build-cache/Kitchen-materials-20261207/qa/`.
Tests use isolated userdata and the d6d414f formal PCK with an explicit resource
overlay. They are not yet validation of a new standalone production package.

| Check | Evidence | Current result |
| --- | --- | --- |
| Broth extraction, dilution, finite budgets, serving/return | `test_pan_medium-213550211` | 24/0 |
| Material-state audio, native PCM endpoints, actual progressive grease/rinsing, cold tap | `test_material_feedback-213539709` | 27/0 |
| Existing recorded banks, hot/cold and ingredient routing, mute/focus | `test_recorded_audio-213558304` | 199/0 |
| Cutting, residue, real tool input, portable editable recipe sharing | `test_cut_clean_share-213050643` | 143/0, OpenGL, fixed 60 fps |
| Controlled pan/truck rendering at 1280/1920/2560 | `capture_pan_medium-205722030` | 11 images inspected; initial oil glints were too tall and have since been flattened; final render pending |

Retained failures: the first material fixture exposed compressed QOA resources
being mistaken for PCM. Those samples are now prebuilt, and the unchanged PCM
duration/end-point requirements passed. The first headless cut/share run waited
on a render-only capture, so it timed out; it was rerun with OpenGL. One natural
clock export attempt failed with `mem` / `mem_new` allocation errors; the later
standalone 143-check run exported the actual 560x760 paper (642736-byte PNG).
Neither the timeout nor the allocation failure is counted as a pass.

## Art and remaining gates

Image inspection found `worktop.webp` is only 275x106 but stretched over a
1600x299 area. The original `counter.webp` is 2512x306 and the truck room is
2560x1440. Fix and inspect that scaling mismatch before closing the clarity gate.
The original small tap cutout is 64x66 and also needs close-view assessment.

Still required: final merged-source regressions, two languages, final responsive
images, native mouse cooking/return/cleaning, simultaneous audio output evidence,
save/re-entry compatibility, package/source identity and normal GitHub main push.
Audio events, PCM checks and subjective headphone listening remain separate.

## Follow-up: actual-window findings and recovery

The code is now merged with public 50171d8. English screenshots exposed untranslated
plating buttons, live soup amounts and default guests. `kitchen_en.json` and the
local formatted-text adapter fix those actual producers without changing the
host locale or translating arbitrary player-written recipe text. The real six
page routes and guest notes passed 308 English checks; 106 Chinese checks retain
the original text. The counter now samples the broad original 2512px layer.
The small tap uses smooth, two-tone contours traced from the original alpha and
colour; its source bitmap, outlet, knob pivots and hit positions are retained.

First native session: `qa/native-material-zh-220410/`. CUA visibly verified the
uniquely titled live window after harmless Shift activation; an earlier occluded
screenshot showed another game and was not clicked or accepted. The session
used operating-system clicks for opening, stock pickup, food placement/entry,
bottle handling, R recovery and ignition. It recorded 362.272 seconds of the
actual restaurant bus, stereo 48kHz PCM. `pcm-audit.json` separates event peaks
(0.08–0.18), silence and pending subjective hearing. This is engine mix output,
not an operating-system loopback recording.

The native input log proved that the brief drag contained a 17ms press/release:
no oil was dispensed. A provisional chat statement about pouring was corrected;
the bottle's movement is not counted as a successful pour. Fast horizontal pan
placement also lost the pointer destination before its massive body could reach
it. `test_fast_pan_place-221532673` reproduced that failure. The pan now retains
that counter-height placement and follows it with bounded physical forces;
lifted or tilted releases remain free-body tosses. `test_fast_pan_place-222959352`
passed 5/0. No body position is teleported by mouse release.

P now offers an explicit keyboard start/stop for the same continuous dispensing
mechanism. Esc, focus loss and modal entry cancel it. Empty bottles stay inactive.
The mouse hold route remains. `test_keyboard_pouring-223008308` passed 9/0 and
the existing truck interruption route passed 30/0 at `222623142`. A fresh native
pour/water/cleaning/plating retest is still required.

The wider vegetable and storage audit found the missing cucumber tint profile.
After adding it, `test_pan_medium-223118350` passed 54/0, including all actual
vegetable IDs and the full bounded palette through recipe import validation.
Recipe colour data rejects negative/unknown pigments before rendering or saving.

## Native input and material follow-up (23:00 local)

The second English native run (`native-material-en-223333`) visibly completed
fast stove-to-sink placement, tap opening/closing and return by dragging. Its log
contains 831 ml retained cold water and entrained air during the actual fill.
R and P were not accepted as passes: P opened the poster, and R did not return
the pan. A logical-only regression reproduced both and first passed after a
fallback fix; the next actual run still failed P. Its recorded event is logical
P=80 with physical=4194313 (Pause), not zero. The controls now accept logical OR
physical bindings, including knife, lid and utensil cancellation. This same
observed pair passes the 12-check pouring and 8-check return fixtures. A fresh
native rerun remains required; the earlier automated pass is not substituted.

The return action also retained `recovering=true` after focus suspension had
released its force controller. Suspension now preserves that autonomous,
bounded-force return while cancelling live pointer gestures. Cold water volume
and real water temperature now replace the false empty-pan title. The expanded
English page/hover/ingredient-hint audit passes 464 checks; Chinese passes 107.
It found and fixed actual poster workbench text and tool hints. An immediate
headless exit can still report active WAV playback resources; verbose evidence
identifies drop/hot_drop streams. That teardown issue is retained for follow-up.

Moist food striking exposed hot oil now transfers at most 0.7 ml per contact
into an actual counter pool. Cold oil, dry food, bulk water and repeated resting
callbacks do not create stains. The same finite pool can be absorbed by the
existing tools. `test_hot_oil_splatter-225736268`: 12/0, with the audio shutdown
diagnostic above. Do not count this engine fixture as native input or hearing.

Runoff now carries passive colour with the same volume parcels, pairwise film
flow, sink, brim and floor transport. Counter wiping removes the corresponding
colour; tap water dilutes it. The tilted pan samples its actual soup colour,
including delayed rim outflow, rather than turning the spill turquoise.
`test_coloured_runoff-230044966`: 64/0; the unchanged full liquid conservation
fixture `test_kitchen_flood-225938351`: 18/0. Render and native verification of
these latest effects remain pending.
