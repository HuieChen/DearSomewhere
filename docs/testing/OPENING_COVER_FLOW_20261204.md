# Opening cover and first playable transition — 2026-12-04

## Scope

The user supplied the cover title overlay, beach scene, scroll reference, two opening clips, backpack art, bilingual copy and a low-fidelity flow reference. The low-fidelity image was used for flow and placement guidance only. Supplied source files are preserved under versioned `assets/authoring/` folders; runtime uses the composed, restored or rotated outputs.

## Implemented

- Replaced the title background with a 3200×1800 composition and separated title/menu art into animated crops. The menu actions remain connected to Start, Continue, Settings and Exit.
- Started the opening film from Start with a paper-turn cue and crossfade. The destination room is prepared underneath the video. The tutorial card is suppressed during the film; the Mossner/Anne opening conversation follows the film fade, and the field hint returns after that conversation.
- Restored the separate scroll image from the supplied soft photo by upscaling it 3× and sharpening it. The runtime scroll uses 0.98 opacity. It receives a restrained per-beat tint: neutral daylight, warm indoor night, dusk amber, cool night, desk lamplight and cool post-office light.
- Added all 14 supplied sentences in English and Chinese. English uses Caveat; Chinese uses Long Cang. Lines fade in as complete sentences and hold for 2.7–4.8 seconds rather than revealing one letter at a time. The last post-office line fades to the Dear Somewhere title card.
- Added the supplied clip as Ogg/Theora video and its extracted sound as Ogg/Vorbis. The ending carries a low sea-bed fade and existing paper/flip cues. Sound continues to use the existing music, effects and ambience controls.
- Rotated the backpack image 90° clockwise, cropped isolated pixel debris, and enlarged it beside the letter/action card. Existing letter, photo and recording actions remain in place.

## Verification

- `tools/build.ps1` completed on Godot 4.7.2 with the project's headless build checks. The package inventory contains 1,490 entries, including 307 raw runtime files. The full selected-resource audit is `test-results/package-20261204-160153/export-audit.json`.
- Fresh Windows package windows were inspected in isolated English and Chinese QA saves. English copy was visible on the scroll, then Mossner and Anne alternated, followed by the first letter view. The corrected transition hides the tutorial card while the film is on screen. The package backpack displayed upright at its enlarged size.
- Release PCK SHA-256: `db6d85dd8b95391f0c17d812381d6e93df2695e603dec4e855a4411b3995df60`. Godot release template SHA-256: `d34d36f3be1a6c49c56525ae86469b92e4f417ddf0b43cf00dd80c385c4b0562`.
- QA used unique `user://qa/` saves and did not start or overwrite the player's existing journey.

## Acceptance limits

- Runtime resource presence and sound routing were checked, but a person has not completed a listening/volume-balance review on speakers or headphones.
- This check ends at the first letter view; it does not re-accept the complete first-letter investigation and delivery chain, responsive layouts, or novice usability.
- No independent art, audio or UX sign-off was recorded. `CORE-BOOK` remains in review; this work does not advance the studio board or claim full game acceptance.
