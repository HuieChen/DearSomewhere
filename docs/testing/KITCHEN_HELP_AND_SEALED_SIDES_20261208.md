# Kitchen help, resident service and sealed envelope sides

This is an in-progress, sequential review of the user's full kitchen request.
It is not final native acceptance, a release receipt or an independent review.
Original character, room, ingredient and stationery source bytes are unchanged.

## Design and writing pass

The new optional truck encounter asks Anne to cover for Xianyu while she grinds
for a new otome-game card. Anne notices the drool; Xianyu hands over the apron,
points out the actual fridge and cupboard, and asks her to ask the neighbours
what they want. Four short pages use the supplied conversation paper. English
and Chinese are separate lines selected by the real language preference. These
are additional optional lines; the supplied campaign and private mail are kept.

Little Chef is a supporting cooking reference, alongside the established
Pelican Post town rhythm and Genuine Article object work. Its developer's
[prototype page](https://truebiger.itch.io/little-chef) describes physics,
experimentation and discovery. The [current official game page](https://store.steampowered.com/app/3376500/Little_Chef_Cozy_Cooking/)
specifies dragging, tossing, combining, weighted objects and ingredients in
cabinets. The mapping here is a retained physical ingredient, its actual state
change and a visible/audible result, then a resident tasting the same dish.
These pages were read; no claim is made to have inspected every video frame.
No Little Chef art, code or sound has been copied into the project.

## Implementation and art pass

- Both of Xianyu's supplied cutouts carry the same timed expression at the new
  card beat. A small blue-white two-tone overlay is anchored to each original
  mouth, without a black stroke or changes to either PNG. The expression clears
  before the handoff and on departure, including forced scene exit.
- Service uses the eleven existing town residents. Xianyu is not waiting in her
  own queue while she is away playing. The current resident's original cutout
  replaces the owner at the window; the empty interval leaves that spot empty.
  Guest conversations and response portraits use that person's source art.
  Randomly invented response faces were removed.
- English dock buttons now reserve their measured text width. The poster and
  recipe colour picker is a swatch with a localized tooltip, so it cannot cover
  the fine-pen control. The shortened English back/restore labels retain full
  tooltips.
- The envelope's side seams are closed. The loose sheet remains in front of
  the envelope while outside. Placement first clears the envelope, then centres
  above the top mouth, and only then moves vertically behind the front. Its
  proportions are preserved while fitting between the seams. The contact sound
  stays on the insertion leg rather than the earlier sideways approach.

## Adversarial and engine evidence

Root: `D:/Codex-build-cache/Kitchen-materials-20261207/qa/`.
All checks here used the independently hashed Platen-b21ae4c8 PCK plus the
explicit source/fixture resource packs, not an unmodified standalone release.
Base PCK SHA-256: `0c032d4465860ec5cfd68fc57a065f994aceb81eaa079dd1301d72e4560c5e3c`.

| Evidence | Observed result | Limit |
| --- | --- | --- |
| `test_truck_favour-165825447` | Parse failure from a native class name collision; corrected | Retained failure |
| `test_truck_favour-171332671` | Three real text-fit failures: long English and the final handoff | Retained failure; shortened/split lines |
| `test_truck_favour-193546648` | OpenGL, both languages: 128 checks, zero failures | Source cutouts, same paper/portrait, timed expressions and actual waiting resident; no OS input |
| `test_craft_controls_layout-193555806` | Both languages: 18 checks, zero failures | Real control bounds; not all game layouts |
| `test_kitchen_locale-193559550` | English: 458 checks, zero assertion failures | One active audio resource at immediate exit is retained |
| `test_kitchen_locale-193603186` | Chinese: 99 checks, zero failures | Existing source guest words matched by stable ID, canonical cici spelling |
| `test_sealed_envelope_sides-175837624` | OpenGL: 45 checks, zero failures over nine insertion steps | Above-mouth clearance, centred covered leg, single contact/action; native route still pending |
| `native_campaign_kitchen-193659645` | Production host/invitation smoke exits zero | No cooking claimed; six orphan objects in early fixture exit require follow-up |

The two supplied expression cutouts and English dialogue were visually inspected
from the OpenGL captures. Long paragraphs were rejected after actual rendering;
the replacement short lines fit the original paper. The world chibi normally
fades under its portrait during conversation; a separate art capture inspects
both cutouts together and does not claim they are simultaneously shown in play.

## Still required before publication

Merge and preserve the current public main, then rerun the affected entry,
letter handling and kitchen regressions. Exercise the real production invitation,
actual NPC order, ingredient handling/cutting, pan-to-sink/return, hot oil and
water, seasonings/colour, lid/stirring, spills/cleaning, plating/photo/recipe,
serving, cancellation and exit/save recovery through the Windows controls.
Capture and inspect that same session's actual Master PCM; event tests and Dummy
audio are not listening. Check selected language and 1280/1920/2560 layouts in
the final package. Preserve unresolved diagnostics. Only then normal-push main,
verify its remote SHA and hand the matching package to the unified publisher.

The studio adapter remains blocked by its existing upstream inventory mismatch;
no dispatch, finish or handoff was fabricated or bypassed.

## Integrated standalone candidate

Runtime `21397d61000876b6e48a14f21519c3b0aa0ec3a8` preserves public main
`992d5bcd7c3a75df4d098ae5e0855d701e0723d5`. The complete two-file candidate is
`D:/CodexDeliveries/DearSomewhere-Kitchen-21397d6/`.
Its 3,415 resources were read back individually after packing. PCK SHA-256 is
`fd1dd541231e6443e536554b82e4417458e12173c42081fb205371d8b21aa6c8`;
EXE SHA-256 is `d34d36f3be1a6c49c56525ae86469b92e4f417ddf0b43cf00dd80c385c4b0562`.
New public PNGs and five Latin fonts have their matching Godot imports in the
pack; raw bytes alone were found insufficient for their Texture2D preloads.
No old Chinese font or supplied image was reimported or replaced.

Merged audio keeps the public in-pan activity model, a smooth 7 dB covered-pan
attenuation and single waterline impact. This pass also retains the new oil
contact recordings, cooked/dry material selection and sample-frame loop limits.
`test_recorded_audio-195626332` passes 204 checks and
`test_audio_loop_frames-195631743` passes 36; both remain engine event checks.

The first full entry fixture failed stock selection because its old pointer
projection omitted the SubViewport pixel transform. The actual runtime route
was unchanged. The corrected projection then reached the fridge, return slots,
knife and pan. The knife's old fixed coordinate is now on the updated source
drawing; the negative test checks an actual alpha-empty source corner instead.
Offscreen focus is explicitly NOT_ASSESSED in the JSON, not counted as passing
native audio. Actual OS focus and same-session sound remain pending.

Against the standalone PCK, with no runtime overlay:

- `test_truck_favour-195836463`: 128/0, both languages, real source cutouts.
- `authored_entry-200436871`: English, 205/0.
- `authored_entry-200523458`: Chinese, 205/0.

The two entry results include four shop doors, the real chef bubble, all new
favour pages, the fridge/stock handoff and return, tools, heat controls, material
catalogue and painted hit areas. Three native-focus assertions in each are
retained as unassessed. Six orphan objects at early host teardown also remain
reported; there is no claim of a clean final shutdown from these fixtures.

The sealed-side follow-up found that the invisible handhold is wider than the
visible folded stock. Fit and contact timing now use the actual clipped paper
edge, including TextureRect sheets, rather than shrinking the existing paper.
`test_sealed_envelope_sides-195246239`: OpenGL 45/0;
`letter_handling_flow-195122753` and `-195253862`: Chinese/English 37/0.
The latter now waits for the real completed action, with a bounded deadline,
instead of clicking the next step during the new above-mouth approach.
