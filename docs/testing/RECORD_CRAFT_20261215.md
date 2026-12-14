# Record craft — 2026-12-15

## Scope and findings
The supplied record-store interior remains unchanged. The previous sample editor read as a software window; the press frame, printer and table used unrelated primitive shapes. Replaced those three supporting props with a coherent ImageGen set referenced to the existing shop, while retaining all player-made cover art and existing save paths.

The sample desk uses four paper tapes, a ruler, source audition, tape placement, clip move/trim, track mute and gain, selection removal and bounded undo/redo. Empty actions disappear. Playback and seeking follow the actual audio, source audition and mixed playback can be switched in one action, and stale asynchronous mix results cannot overwrite newer edits. Imported nonpreset track levels and player-authored names are preserved. The shop host registers previews with the existing story-recording music ducking.

The physical sequence preserves naming, cover framing, printing, label placement, pressing, rim pickup, inner sleeve, jacket, clear sleeve, fold, numbering and shelving. Missed placements ease home; a partial lever pull returns without pressing. The lever pivots around a fixed hinge at constant length. Photo cropping follows both portrait and landscape images. All focused controls retain keyboard access and cancellation.

## Art and audio
Built-in ImageGen produced worktop.png, press_body.png and jacket_printer.png; prompts, original source references and SHA-256 values are in assets/record_craft_20261215/provenance.json. Detached alpha flecks on the press/printer are excluded by explicit runtime source regions, not painted over. Existing paper and wood sounds remain routed through the shared effects bus. Native tests use Dummy audio: signal routing and playable PCM were checked, headphone listening was not.

## Evidence
Native Godot 4.7.2 OpenGL render/input, private userdata, 1280×720, Chinese and English: 49 checks each, zero failures. Includes real mixing, preview/seek, undo/redo keyboard input, per-track mute/gain, custom level preservation, project reload, source localization, cover print/crop, all physical stages, wrong placement recovery, partial/full lever, exactly one saved record, actual audio/cover files and shelf playback/stop.

Evidence directory: D:/CodexDeliveries/QA-RecordCraft-1215/{zh,en}. Native screenshots include 01-sound-desk.png, 02-tape-arrangement.png, 04-cover.png, press-04.png, 05-finished-record.png and 06-record-shelf.png. Automated viewport input is not a claim of human mouse-feel or headphone acceptance.

The final shop-host integration test is queued behind the shared serial engine lease. No new full five-day campaign playthrough has been performed for this scoped change. This subsystem is shared by all available record-shop days; day-specific shop access remains covered by existing tests rather than a fresh five-day result.
