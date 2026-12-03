# Audio comfort pass — 2026-12-03

The shared effects route now uses a gentle bus compressor with a 9 ms attack and 180 ms release. It keeps paper, shutter and door detail while reducing sharp stacked transients.

The three supplied water contacts are energy-matched at playback. `water_touch_2.wav` is trimmed by 3 dB and `water_touch_3.wav` by 6 dB relative to the longer light take. The source files remain unchanged. The correction applies to both Settings water touches and ordinary water contacts.

## Verification

- `tests/audio_smoke.gd`: 63 checks, 0 failures.
- `tests/audio_settings_smoke.gd`: 20 checks, 0 failures.
- `tests/audio_transition_continuity_20261108.gd`: 22 checks, 0 failures.
- `tests/audio_interaction_coverage_20261115.gd`: 3 checks, 0 failures.

The engine runs used Godot 4.7.2 with the Dummy driver for routing and state checks. Native listening and player comfort approval still require an actual Windows playback session.
