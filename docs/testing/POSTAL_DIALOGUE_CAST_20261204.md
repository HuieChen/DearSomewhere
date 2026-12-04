# Postal dialogue characters — 2026-12-04

The user corrected the empty postal conversation: dialogue must include the people speaking. The previous null-portrait assertions were based on an incorrect interpretation of the approved clean room painting and are superseded.

## Sequential role review

- Design / art: Anne uses the established left portrait slot, Mossner the right slot, and the original notebook leaf stays in front. The current renderer supplies framing, original colors and speaker emphasis. The approved two-room painting and left/right passage are untouched. The transparent Mossner PNG remains byte-identical to its provenance hash.
- Implementation / engine: restore the Mossner and historical Monssner aliases and remove the postal-specific suppression of both dialogue artworks. Replies and language changes retain the resident portrait.
- QA: the GPU arrival test passed 22 checks on runtime commit `5b1e319`, including skip, arrival, both characters, exact Mossner texture, Chinese/English switching, 1280/1920/2560 layouts and Continue. The supplied-cast suite passed 97 checks on the same character changes before the independent attic-listener integration, including source hashes, layer order and portrait persistence during Anne's reply.
- Native Windows review: on owned Godot process 26944, entered Start, skipped the opening, observed both characters, clicked advance to Anne's reply, then used the visible cross. Both characters remained during the reply and left with the dialogue. Isolated userdata was used. An earlier observation accidentally targeted another debug window and is excluded.
- Audio: no sound routes or assets changed. The dialogue cue connection remains in place; no listening assessment was performed.

These are sequential role passes, not independent agent reviews. The arrival fixture still reports four resources in use at teardown; no script errors occurred. This diagnostic is not counted as a clean engine exit. Broader first-player comfort and audio approval remain separate.

## Evidence and delivery

Evidence: `D:/Codex-build-cache/postal-characters-20261204`.

- `final-arrival.stdout.log`, `final-arrival.stderr.log`: 22/0 final run.
- `final-arrival/postal_opening_characters_zh.png`, `postal_opening_characters_en.png`: inspected bilingual captures.
- `final-arrival/postal_cast_1280.png`, `postal_cast_1920.png`, `postal_cast_2560.png`: responsive captures; 1280 and 2560 inspected directly.
- `cast/receipt.json`: 97/0 cast run.
- `native-visible.stdout.log`, `native-visible.stderr.log`: owned native review process.

The runtime correction is based on `e5ff8f8`, retaining the collaborator's counter/attic listener fix. The release window owns the two Latest destinations; package sync is coordinated there and is not inferred from source tests.
