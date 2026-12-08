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
