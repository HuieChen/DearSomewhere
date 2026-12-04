# Pelican Post global experience review — 2026-12-04

## Acceptance basis

The game's registered reference is the inset gameplay art of Pelican Post. The target is readable silhouettes, broad flat shapes, restrained shadows, low visual noise and clear interactions. Original Solmere scenes and user supplied authored assets remain the game's own work. The source contract is `design/art/PELICAN_POST_STYLE_20261018.md`.

## Current evidence

- The complete `tools/check.ps1 -GpuChecks` run passed with exit code 0 on runtime source `7b243134ce2833725f154d85826cf5630aa8c009`. Evidence is in `test-results/check-20261204-140142`.
- A separate production map GPU fixture passed 124 checks with zero failures. It verified exact destination captions, keyboard and pointer agreement, cancellation, unchanged source art during hover, and Chinese and English captions at 1280, 1920 and 2560 widths. Its receipt is `D:/Codex-build-cache/polish-final-20261204/map_soft_focus_20261108/receipt.json`.
- The map keeps its postal transit badge visible and briefly holds the previous destination while the pointer crosses a narrow empty gap.
- The integrated UI unifies camera and recorder paper surfaces and action colors. Loading transition work includes localized percentage text and a completed frame before the scene reveal. Camera composition 21/0, camera lab 35/0, recorder 44/0 and loading transition 35/0 passed in `test-results/ui-ref-134835`.
- Visual inspection of the camera GPU capture found that the journey card covered the upper-left tool controls. The camera and recorder now hide that card while open and restore it on close. The focused camera suite passed 23/0 and recorder suite passed 46/0 in `D:/Codex-build-cache/pelican-card-20261204`.
- Audio feedback changes trim strong water contact recordings and control stacked effects. The dummy-driver tests verify routing and persistence. Listening remains open.
- The latest Windows package passed 476 actual PCK content assertions and the release EXE GPU boot in `test-results/verify-package-20261204-140947`. Both established playable entry directories now contain the same source commit. The package SHA-256 is `1bf57b160198b1ad357515c096ed56e52b2efc4f864df8e706d9f4c63d6cdc51`.
- The full five-day routed input fixture passed 654 checks with zero failures, including every saved step and the ending. Evidence is `D:/Codex-build-cache/pelican-card-20261204/five-day-6.log` with day and night captures in `D:/Codex-build-cache/dear-flow-20261117/evidence`. The fixture previously sent canvas coordinates as window coordinates, which selected the wrong title action and missed packing pieces. `tests/five_day_playthrough.gd` now applies the final viewport transform to those inputs.

## Open visual and player checks

Native review in this pass was blocked by the Windows lock screen. A separate concurrent window recorded a scoped native route through new journey, postal interior, Mossner dialogue, mailbag, camera and recorder on the same package in `SOURCE_VERSION.json`. Full scene-by-scene visual review, walking feel, audio listening and a first-player five-day completion remain open. The 654-check route is automated input, not a new-player observation.

The registered style review also records authored Settings and courier exceptions and incomplete global scene convergence. Those remain open against the Pelican Post art target. Automated checks cannot certify the whole game's visual uniformity or emotional feel.

## Release decision

This pass supports the tested interaction and UI improvements. Full Pelican Post global acceptance remains open until all major scenes are checked against the inset gameplay reference, audio is listened to, and a first player completes the core flow. The current package is a verified playable candidate.
