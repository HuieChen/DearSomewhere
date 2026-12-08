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

## Follow-up: optical limits and retained frames

Runtime ce41aab5911a0fcad3f2eff82c1411fbd1b073bf fixes the mismatch between the saved zoom range (24–100) and the actual camera field of view (26–85). Wheel reversal now responds immediately at either optical limit, including after loading old out-of-range saved values. The actual viewport remains 3840 × 2160. Camera changes, target changes, resize recovery and shutter requests redraw it; a stationary sky retains its rendered image. Source credit strings are rebuilt only when target or language changes.

The nineteen new GPU/input checks fail five times against the previous runtime and pass 19/0 after correction. They check actual wheel input and pixels, including changing an idle scene without requesting a redraw, immediate capture after a turn and resize recovery. The first draft incorrectly assumed UPDATE_ONCE changes the client-side property to UPDATE_DISABLED; that assertion was replaced by rendered-pixel evidence. Godot's render-once behavior is documented at https://docs.godotengine.org/en/stable/classes/class_subviewport.html .

The exact Windows candidate is D:/CodexDeliveries/DearSomewhere-Telescope-ce41aab5/DearSomewhere.exe, with PCK SHA-256 20accd6102a5cb2f540ab5327e845463cfbe54f23b3e29589e8429989cdea373. It preserves the complete 46dbf81 release and subsequent public work through 740309ee; all 3104 package entries were read back. On this same package, render 19/0, twenty-image observation 339/0 and town input zh 52/0 plus en 52/0 pass (462 checks). Forty 4K front/reverse image files are byte-identical to the previous accepted de66 candidate, recorded in QA/image-continuity.json.

Native Windows evidence is partial and explicit. Actual mouse input navigated Chapter/Continue to the lookout and clicked the painted telescope. Tab/Return hid the full interface; the E hint appeared and faded away; actual E restored the controls without the task paper. Coordinate input then rejected screenshot-0 after fresh observations. A subsequent Tab reported user input; automation stopped and left the user's window open. Native mouse dragging, selection and shutter remain pending; the corresponding engine-input checks above are passing. QA/native/receipt.json records this boundary. No player saves were used.

The initial source fixture used an obsolete 11cde32 base and failed to resolve ACTION_FONT. The constant still exists; switching to the current complete 46dbf81 base resolved that setup error. No shared-font modification was made. Failed setup and pre-fix logs remain in the candidate QA directory.

Normal fast-forward publication was independently read back as 308d4d201b8a48dd08f4e9df0af2aa4196eab60b, retaining public collaborators through 4caf1767. Observatory code, images and data match the tested ce41 candidate byte-for-byte. Three Latest entries remain exclusively owned by the unified release chat, which has the candidate, exact hashes and partial native results; this chat has not overwritten them.

## Depth movement integration

The published W/S movement was preserved during main integration. Its enlarged render suite now also sends the actual desktop mismatch (logical W/S, physical Pause): before the fix, three of 41 assertions failed; recognizing logical W/S while retaining physical-layout fallback passes 41/0. This run used the previously verified ce41 PCK plus only current observatory scripts/shader and the external fixture. It verifies movement updates retained pixels without changing FOV, release stops, and S retraces the direction. Evidence: D:/Codex-build-cache/telescope-1207/integrated-depth/before and after. This integration check is engine input, not a new OS keyboard acceptance claim.
