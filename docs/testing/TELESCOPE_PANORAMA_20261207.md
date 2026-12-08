# Full-screen telescope and letter-page rule, 2026-12-07

## Requested player flow

Walk to the authored lookout telescope and click the actual lens. Anne approaches it and the view opens over the full gameplay canvas. Drag around a continuous sky, use the shared bag/map/camera/recorder/settings, choose a target through Find a nebula, and close back to the same street position. Task UI is absent. The sparse constellation mode, large frame, mode tabs, directional pad and duplicate photo/notebook actions are gone.

Five image-derived relief meshes sit in a Godot 3D sky backed by NASA SVS 8192 x 4096 imagery. Camera rendering and uncropped landscape photographs are 3840 x 2160, including during dragging. These are artistic depth surfaces, not measured tomography or freely navigable scientific volumes. Original images are unchanged; full credits, licenses and reconstruction notes are in assets/observatory_20261207/SOURCES.md and saved-photo metadata. A full panorama turn and opposite-direction views were checked.

## Evidence and limits

Frozen initial complete package: `D:/CodexDeliveries/DearSomewhere-Telescope-a33cd62d/`. Source a33cd62d17807b13d89cfa9dbe9bea1d0bae4642; PCK ddd309a2e2d0d555564adc15857aec9b0d692414e5776a6ae6da211482859ade. All 3053 package entries were read and hashed; changed raw source bytes matched Git. The base is the complete 11cde32 workshop package, preserving fonts, original art and sounds.

OpenGL exact-PCK fixtures load only tests through an external ZIP and use isolated saves. Results: geometry/render/rotation/save failure and retry 30/0; Chinese and English real viewport-input tool round trips each 37/0; letter-page line/focus/unfold/fold each 8/0. Total 120 checks, no ERROR or SCRIPT ERROR. Existing Godot warnings about intentionally shipped raw image files remain; all referenced bytes and rendering were present. This is engine-input evidence, separately from OS input below.

The official EXE was launched from its package directory with isolated AppData. Actual Windows mouse/keyboard followed Chapter, map, lookout, telescope click and approach, drag, target selection, camera shutter, recorder start/stop, X back, telescope Escape and normal window close. The saved image is 3840 x 2160 with source metadata; the actual recording is 9.0347 seconds. See QA/native/native-receipt.json. Tool Escape did not visibly leave camera/recorder on one attempt, although X and routed-key fixtures did; a telescope-scoped early cancel route in c455cf26 preserves each tool's save and nested review rules. The final exact-package and native rechecks below completed successfully.

## Separate letter-page check

Removed the permanent crease Line2D overlay and the extra underline focus style from the physical sheet. Keyboard focus instead changes the paper tint; keyboard unfolding/folding remains usable. The latest physical-envelope insertion implementation was retained during merges. The focused-sheet 8/0 per language is scoped evidence; a pre-existing broad letter_handling_input fixture stalled and is not counted as passed.

## Rejected / not counted

Earlier printable-geometry/volumetric experiments and crossed photo planes were visually rejected; unused experiments are not registered or shipped. The old Crab mosaic had a visible diagonal crop and the old Cassiopeia A image contained a baked-in annotation box; both were replaced with complete clean official Webb observations. A prior native capture showed another chat's kitchen and was not acted on or accepted. Release EXE rejects --main-pack path overrides, so automated fixtures use the matching Godot 4.7.2 engine with the actual PCK; native acceptance uses the unmodified release EXE. No human audio-balance or comfort acceptance, unrelated five-day regression, or Latest synchronization is claimed here. Latest is owned by the shared release chat.

## Final cancel fix and handoff

Final standalone EXE/PCK: `D:/CodexDeliveries/DearSomewhere-Telescope-c455cf26/`. Runtime source `c455cf263e612b60d5a4cd7721d809fb98dd4062`; PCK SHA-256 `decaab1ba4f0a46af25bb4a656bda46477eac29a246ac8d1fe6117fabac3733d`. The 3053 package entries were verified. Only seven lines of runtime differ from the initial package: observatory tools route Escape to their existing save-aware close before GUI focus consumes it.

The final exact PCK passed the expanded Chinese 38/0 and English 38/0 tool-input tests. They include the observed Windows logical Escape plus mismatched physical Pause, rather than testing only identical logical/physical keycodes. Actual Windows EXE Continue restored the lookout; the painted telescope opened the full-screen view. R then Escape returned from recorder, C then Escape returned from camera, and a final Escape returned to the same lookout. The test process was closed normally. All actions were followed by freshly inspected exact-window captures; no other chat window received input.

Final receipts: `QA/verified.json`, `QA/native/native-receipt.json`, and both `QA/town_input-*/receipt.json`. No SCRIPT ERROR or ERROR appeared. The native process reported six ObjectDB instances at shutdown; this warning is retained, not called a clean shutdown log. Prior geometry/letter tests and the real 4K photograph / 9-second recording are retained under the initial package with the source equivalence noted. No three-Latest write was performed by this chat.
