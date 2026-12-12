# Drag cancellation on a shared counter

Runtime baseline 4b0a99ad3dfcdd9c6d2a3f914f27da911f09044d. Windows 11 26300, i7-13620H, RTX 4050 laptop, Godot 4.7.2 stable OpenGL. Isolated QA user profiles. Main scene boot exited 0 after import. Existing raw Image.load_from_file warnings occur in authored_bitmap.gd. Export verification is separate.

## P2 · Sibling mail receiving the same return event

Run `godot --path . --windowed --resolution 1280x720 --max-fps 60 --script res://tests/transfer_cancel_scope.gd -- --sample`. Two actual postal transfer sources sit on one surface. Start a viewport drag on the first, move away and release on empty space. A renderer-side check confirms a drag was active. Before the fix the two return signals fired once each, failing one of two checks. Viewport drag-end notifications reach all sources, including untouched letters. claim_pickup.gd binds each return to selection and caption cleanup. Those side effects must be limited to the dragged item.

Only the source that handed out drag data now clears its flag, restores its appearance and dispatches a return on an unsuccessful drop. A successful drop still goes through the receiving station. No new save fields, content, texture, dialogue, scene or input shortcut.

|Window|Observed result|
|---|---|
|Before, 1280×720|[1, 1] · reproduced|
|After, 1280×720|[1, 0] · 2/2|
|claim_pickup_input zh 1600×900, en 1280×720|32/32 and 34/34|
|mail_pickup_atomic_20261207|53/53 including interrupted legacy pickup, reload and write fault|

120 frame-post-draw intervals on the two-item fixture before/after, milliseconds. Median 16.645 / 16.688, p95 21.351 / 17.770, p99 34.169 / 18.429, max 56.573 / 21.508. Godot static memory 164812360 / 164814424 bytes. One run per side. These are idle samples on the fixture and cannot establish any general performance improvement or five-day result.

Local logs under D:/Codex-build-cache/DearSomewhere-Playtest-Fixes: scope13-original.log, scope13-fixed.log, trial13-claim_pickup_input-{zh,en}.log, trial13-mail_pickup_atomic_20261207-zh.log, base13-{entry,import}.log. Programmatic GUI input, no human subjects.
