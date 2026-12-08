# Twenty telescope panoramas — 2026-12-08

The telescope now offers twenty official images. Each selected image has its own continuous 360-degree surround, with no blank reverse side or pole. Mouse dragging and the existing 3840 × 2160 photograph capture remain. The image-derived depth, cloud surround and enlarged apparent scale are artistic reconstruction, not measured astronomical volume or sky coordinates.

“隐藏界面 / Hide interface” removes the telescope controls and the global toolbar. “按 E 恢复界面” appears for three seconds, fades out, and leaves a clean view. E restores the UI; Escape also restores it before leaving. Tool shortcuts do not expose hidden UI. The task interface remains absent when restoring.

“查看讲解 / Read about this sky” is optional. It separates factual observation notes from original poetic writing and includes the full image credit, licence and official source link. Twenty choices are grouped into four pages. Notes close without changing orientation. The first five catalogue IDs and per-target saved viewing angles remain compatible.

## Sequential review

- Design: rejected a crowded twenty-object collage after rendered inspection; each target now uses its own photo-derived continuous surround.
- Implementation: hidden mode participates in the global toolbar's visibility predicate. This fixes the first version's toolbar reappearing on its next frame.
- Adversarial QA: the first pass exposed 26 overflowing note layouts. Both languages and all full credits now fit. Both languages cover actual telescope entry, mouse dragging, hidden shortcuts, E with mismatched physical scan code, notes/Escape, recorder save, camera capture, return to street and cold-load target retention.
- Art/source review: all twenty original image hashes and dimensions checked; longest side at least 4000 pixels. Original bytes remain unchanged. Full credits and terms: ../../assets/observatory_20261207/SOURCES.md. 4K rendering does not create detail beyond the original image.
- Audio: retained existing ambience/recording; no voiceover or new music introduced.
- Studio adapter remains blocked by missing legacy assets/faefever_v2/manifest.json in this checkout; this is not counted as a pass.

## Frozen candidate and evidence

D:/CodexDeliveries/DearSomewhere-Telescope-de66e18f/DearSomewhere.exe and adjacent PCK.
Runtime de66e18fd35d70e3aca0d3432059c9c08b7ae64e; PCK 9a7a335fa4eb35b5233d764f28bf8c2ee9b5503349d7b19fd08e4a96f5cf95cd. 3073 package entries read back. The PCK includes raw images, source/JSON and the new sky shader; runtime fixture overlays contain tests only.

The same PCK passed GPU observation 339/0 and actual engine-input town routes zh 52/0 and en 52/0, total 443/0. QA/verified.json records hashes, dimensions and receipts. Full-size renders and explanatory-page screenshots are under QA/observation-zh. QA/town_input-zh and en contain actual 4K-photo and recording checks. Raw-image loader warnings persist for existing authored assets, but no SCRIPT ERROR or ERROR appears in accepted logs.

Windows native verification is pending: the official EXE was launched with isolated QA/native/qa saves, but activate_window timed out; list_windows recovery and fresh-kernel retry also timed out. No OS mouse input was sent or counted as passing. QA/native/process.json records the exact invocation. Do not replace that limitation with the GPU results.

The three Latest entries remain owned by the unified release chat. This candidate does not write them. Original player saves were not used.
