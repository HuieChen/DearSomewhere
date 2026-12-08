# Kitchen integration, 2026-12-09

## Design and implementation findings

Public `efff091d366b6fee4e67c4ccd7caf9f94926679b` was normally merged, retaining
the lid rack, painted-silhouette occlusion, compact food geometry, plate drizzle
and bottle balance, language fixes, postal work and all collaborator history.
The two gas drawings were consolidated into one: the public authored-ring
location and small blue two-tone tips now use the contact-driven burner owner.
The public pan rest height is 39; sink release still targets the actual basin
floor. `truck_room.flame` refers to the one actually rendered flame node.

The repeated-work rule now explicitly covers days 1–5. The actual chef favour,
door and kitchen were entered on each day, followed by lid/rack ownership,
four real knob detents, power/heat, detent sound, moving the pot off the ring and
returning it. All five day probes passed 91 checks: Chinese on 1/3/5, English
on 2/4. This is daily **engine input/render** coverage, not five OS-mouse playthroughs.
No claim is made here that every recipe was cooked on every day.

The first replay failed because its old pointer helper omitted the physical
SubViewport transform. The helper now projects through the actual framebuffer
before crossing the container. Assertions were retained. The former short
invitation loop was also extended to read all authored new-card pages.

## Adversarial input findings

The complete replay then found a real bug: Escape stopped a plate or pour in
the child viewport, but its handled flag did not consume the outer viewport's
copy. The campaign adapter subsequently opened Pause with the same key. The
failure was reproduced in `kitchen_cancel-025529352`, with before/after gesture
state, and in a small production-host probe (not a mock host).

Embedded kitchen tools now leave Escape to the campaign adapter. It releases
one current gesture first; a later separate Escape opens Pause. Standalone
kitchens retain their existing Escape owner. No timer or blanket key debounce
was added. Pan, lid and spatula local handlers obey the same ownership rule.

`test_campaign_cancel_routes-030243075` passes 15 checks covering logical,
physical, and mixed Escape codes. `kitchen_cancel-030407689` passes 119 checks
including plate, knob, pending fridge pickup, interrupted egg action, squeeze,
old mouse release, pause and resume. The full two-language engine replay
`kitchen_integration-030649628` passes 396 checks, including real cutting,
cut-batch pickup, water contact, kitchen reentry, failed-save retry and story
priority. These three runs used the source overlay; they are not final bare-pack
acceptance.

Further water impacts now extend the ring's wet period after the first drop
extinguishes it. Continuing cold water does not replay the hot hiss. The
English GPU burner probe `test_truck_burner-030806926` passes 37 checks.

## Audio and art pass

The same licensed recorded gas bed is quieter at low power and stronger at
high power without restarting its clip. The updated recorded-audio probe
`test_recorded_audio-030432383` passes 208 checks. This checks routing, stream
continuity and actual mix envelopes; subjective listening remains separate.
The long native Master record, PCM metrics and observed mouse actions remain
in `TRUCK_BURNER_AND_STILL_CABINETS_20261208.md`.

Bare candidate `7c9a53f5` was built before the cancellation/wet-ring/gas-envelope
follow-ups: `C:/Users/22416/Documents/Codex/Deliveries/DearSomewhere-Kitchen-Integrated-6`,
PCK `8e32a03d9dd42b2a18b4fab6fe23fa1f942de5c0a0e89e2c3ff643013edac439`.
Its 3,496 packed entries and 216 current source/remap identities were verified.
Bare-package checks passed pan placement 13, medium 54, runoff 65, hot oil 12,
gas/render/achievement 35, fixed cabinets 30, plating text layout 84, recorded
audio 205, loop frames 36 and quick gestures 59. Keep their exact package scope.

Two small material fixtures originally quit while local RefCounted owners were
still on the coroutine stack. Deferring their quit let those owners leave scope;
verbose reruns retained all assertions and removed the exit resource diagnostics.
Day-specific probes now request the production host's normal saved shutdown
instead of abandoning the mounted kitchen; its follow-up is pending.

## Remaining gates

The next complete package must include the Escape, wet-ring and gas-envelope
changes and pass matching-package checks. Native cutting, photographs, recipe
save, service, and final official-EXE entry still need completion. Existing
native evidence covers a different, precisely identified earlier package.

The full English carrot replay reached the bowl in bare runtime `1846d9bc`.
Its precise 100 ml transfer was correct, but an older supplementary translation
overrode the public current English sentence. The duplicate now uses the same
current wording. The unchanged numerical/text assertion passes in source replay
`countertop_meal-031519060`, which also cuts, fills, heats, stirs, photographs and
serves the physical meal to a resident. Its coordinate helper was corrected to
the same actual viewport projection. This was not a bare-package rerun; its
normal saved-shutdown follow-up remains necessary.
Neither an automated PASS nor this report constitutes those missing checks.
The studio adapter still reports `Upstream snapshot inventory changed`; no
dispatch, independent review or handoff was fabricated. Latest publication
continues to belong to the unified release chat.

## Native meal and recipe follow-up

The next native session used the exact standalone `4c686c531becebd10ac8e625e338f7a3e0653da4`
PCK, `fb390b6d34f47fee75e11eddd81fb67088e8f1a6848f157ed25d6260c8721a49`,
through the official editor engine's observational fixture, with no runtime
overlay. This is not an official release-EXE playthrough. Its unique window was
raised and checked before OS mouse input; the session ended through the normal
window close. Evidence is in
`D:/Codex-build-cache/Kitchen-materials-20261207/qa/native-material-en-032033`.

Actual mouse actions: read the four new-card/favour pages, enter the original
kitchen, greet town residents, take a carrot from the fridge, cut it into two
visible pieces with a forward knife stroke, take the cut batch into the pan,
set medium heat, place and remove the lid, turn off the heat, plate both pieces,
photograph the actual dish, save `Carrot supper`, serve the photographed dish,
read Beetman's rating/reaction, finish the shift and return to the same street.
The saved cookbook contains the exact player title and empty notes, with a
95,549-byte 640x357 PNG. Its SHA-256 is
`005930c5e0df7f862fcf52b657af5973f79042ef7df182ebddc84c49103dc11e`.
One recipe and one served guest were observed. Stirring was not attempted in
this native session; it remains covered by the engine replay.

`native-meal-proof.json` links the actual save records, event log, 34 engine
frames and 11 Master-bus PCM segments. Total captured PCM is 1,242.773 seconds,
peak -13.021 dBFS, zero full-scale samples. Segment stop/save/restart gaps are
recorded explicitly; this is not an uninterrupted recording or a subjective
listening verdict. The earlier Chinese session separately covered actual water,
overflow, extinguishing, oil-on-fire, saved achievement and cleanup.

The English native session exposed untranslated cut/add notices and editor
statuses, plus clipped recipe actions. These have been localized/shortened.
System recipe pages, measured steps and illustrated editor now follow the
selected language. Player titles/notes remain exactly as typed, including
Chinese writing in an English game; blank notes acquire no invented prose.
The paper renderer retains actual photographs/collages and wraps the player's
text. No new art or backing panel was introduced.

`test_recipe_locale_layout-042515373` passes 681 checks at 1280, 1920 and 2560
width: new/edit/reading/contents/illustrated modes, ink width, English system
words, live guidance, g/ml quantities and player-writing preservation. This was
a source overlay; a matching final-PCK rerun is still required. Its exit logged
two ObjectDB instances/one resource, retained as a fixture diagnostic rather
than silently treated as a clean stderr. Earlier DIY 81, drawing 39, guide 44
and stock/volume 26 source regressions also passed.

The two unshared, superseded 40b6889-r2 and 76110a7 generated PCKs were removed
only after checking their saved hashes and the complete 4c686c53 replacement.
Their source, inventories, logs, EXEs and native recordings remain, with exact
`REPLACED.json` records. No user originals, public Latest files or Git objects
were removed. Final exact-package checks and normal publication remain pending.

## Exact-package exit findings and fix

Unreleased `773089d7` PCK `8aecfb59f60a317e337f9ea6bd153fa4edb58d1822b27509a0eeea5435fcd624`
passed the 230 source identities, 681 recipe-layout checks, 396 two-language
kitchen inputs, each of five days (91), the 44-check actual cut/water/heat/stir/
bowl/photo/resident replay and material/render/audio regressions. Its build
verified all 3,509 entries. However, stderr showed two real integration issues;
those functional passes were not treated as a clean release gate.

First, both sides of an automatic merge had registered the same viewport
size_changed callback. The redundant registration is removed; one viewport and
one container-resized handler remain. Second, quitting just after a metal pot
contact let AudioStreamPlaybackWAV outlive engine shutdown. Verbose diagnostics
identified tool_metal.wav, rather than an assumed missing asset.

The production host now calls an optional modal audio shutdown hook only after
all normal checkpoint guards succeed and input is disabled. The kitchen stops
only its own voices and uses weak references to observe audio-thread retirement,
with a one-second bound. Shared buses/preferences and other owners are untouched.
A failed save retains the same kitchen and its reusable streams. The adapter
then continues the existing global-audio drain and ordinary quit.

`test_kitchen_close_audio-044522571` passes 62 source-overlay checks: actual pan
playback, real blocked atomic ledger, refused close, same-page retry, playback
retirement and unchanged served count. `close_day1-044534452` retains all 91
checks and normal production-host shutdown. Neither run reports SCRIPT ERROR,
ERROR, resource-in-use or leaked-instance diagnostics. The standalone burner
fixture also retires its controlled voices before quitting; it still retains
all original input/render/save assertions. Final matching-package checks follow.
