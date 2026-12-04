# Map pointer polish and package repair

The map now tolerates a 160 ms crossing through empty space. The timer starts when the pointer first leaves a landmark. Further motion through empty space lets it expire. Entering another landmark immediately updates the hit target, and the existing caption dwell controls when its label appears. Leaving landmarks clears the caption even while the pointer keeps moving.

## Reference analysis

The Battle for Wesnoth samples the current mouse position because queued event coordinates can lag behind movement. This supports the current-position resolution already used by Dear Somewhere. Its GUI toolkit also exposes popup delay as an explicit setting. The 160 ms exit grace is a Dear Somewhere tuning choice. It gives short crossings continuity while keeping departures bounded. [Mouse handling source](https://devdocs.wesnoth.org/mouse__events_8cpp_source.html), [GUI toolkit settings](https://wiki.wesnoth.org/GUIToolkitWML)

Godot's recording demo uses a distinct recording effect, recorded stream, playback player and WAV save operation. The comparison guided checks of our existing environment capture lifecycle, especially stopping playback before recording and preserving audio after a failed save. [Official recording demo](https://github.com/godotengine/godot-demo-projects/blob/master/audio/mic_record/MicRecord.gd)

Implementation uses existing Dear Somewhere input and audio APIs. These references contributed design and review criteria.

## Findings and changes

- Pointer events repeatedly reset the initial gap timer. The timer now starts once per departure.
- Caption dismissal required a stationary pointer. Empty-space dismissal now proceeds during motion.
- A clean release build omitted the current postal base and counter textures. Both exact resource paths are now explicitly selected by the export refresh tool.
- The package inspector still required an older plain title, retired generated roles and the older lemon depth. Its checks now follow the current authored cover, material-provider policy and settings_pool shallow press. Settings close verification waits for its existing outro.

## Sequential review passes

- UX reviewed brief crossings, long departures, entering grocery during grace and keyboard takeover.
- Implementation reviewed the single hover resolver, bounded timer and export selection.
- Adversarial QA added continuous-motion and immediate-target regressions. Actual PCK inspection caught the postal resource omission.
- Art review inspected Chinese map and English 1280 px captures, paper caption placement and source-map SHA equality. The original map SHA is `3ace307814071c4bb8990a6eb52b28f70cfcbaa9806f9b20a167dd53cc67d815`.
- Audio review exercised the existing recording data flow. Listening remains open.

## Evidence and limits

Initial source GPU map verification passed 124 assertions. A frozen release based on `df91eb3` plus the export repair passed the same 124 assertions from PCK and 44 recording assertions. The package inspector passed 476 assertions and the official release executable booted for 120 GPU frames.

The early shared-workspace recorder run stopped on an in-progress UI node removal. The completed collaborator UI was subsequently integrated from `f0ad9be`. Final integrated results and hashes are recorded in the adjacent `map-pointer-20261204` receipts.

The first integrated runtime `dea5d83` passed 124 map, 46 recorder, 26 shared-tool and 476 package assertions. Final runtime `7b243134ce2833725f154d85826cf5630aa8c009`, including the collaborator's deferred dialogue guard, repeats all four suites successfully. PCK SHA-256 is `1bf57b160198b1ad357515c096ed56e52b2efc4f864df8e706d9f4c63d6cdc51`. The official executable completes 120 GPU frames. Four key packaged scripts were compared with committed source after CRLF normalization and match exactly.

Forced `--quit-after` reports 20 ObjectDB instances and 3 resources still in use. Verbose logging identifies audio playbacks and packet sequences; this route bypasses the host's existing bounded audio-drain shutdown. Normal native title-bar close on the final PCK exits without those leak errors. The shared-tool fixture also reports 3 retained resources at exit. These test-exit warnings are retained rather than hidden.

The initial audio smoke fixture passed 63 assertions and emitted audio-resource shutdown warnings. The recording fixture intentionally attempts a blocked file path to test recovery, producing two expected write errors. Early failed package and GUI runs are retained in the local build cache.

Native Windows input on the final PCK confirmed the grocery label, clearing the label after departure, Escape, mouse reopening, the map close button and normal title-bar exit. This used the matching Godot editor loading the actual PCK with isolated userdata; cursor placement used right-button input, which the map ignores as an activation. Screenshots are retained beside the receipts. Rapid pointer timing is covered by the routed GPU tests; human mouse-feel and listening acceptance remain open. CORE-BOOK and broad aesthetic acceptance retain their existing review status. The studio finish check does not close CORE-MAP: chain dependencies and formal full-chain role evidence remain incomplete. This is a scoped repair release.
