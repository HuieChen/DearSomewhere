# Pelican Post global experience review — 2026-12-04

## Acceptance basis

The game's registered reference is the inset gameplay art of Pelican Post. The target is readable silhouettes, broad flat shapes, restrained shadows, low visual noise and clear interactions. Original Solmere scenes and user supplied authored assets remain the game's own work. The source contract is `design/art/PELICAN_POST_STYLE_20261018.md`.

## Current evidence

- The complete `tools/check.ps1 -GpuChecks` run passed with exit code 0 on the integrated source. Evidence is in `test-results/check-20261204-135441`.
- A separate production map GPU fixture passed 124 checks with zero failures. It verified exact destination captions, keyboard and pointer agreement, cancellation, unchanged source art during hover, and Chinese and English captions at 1280, 1920 and 2560 widths. Its receipt is `D:/Codex-build-cache/polish-final-20261204/map_soft_focus_20261108/receipt.json`.
- The map keeps its postal transit badge visible and briefly holds the previous destination while the pointer crosses a narrow empty gap.
- The integrated UI unifies camera and recorder paper surfaces and action colors. Loading transition work includes localized percentage text and a completed frame before the scene reveal. Camera composition 21/0, camera lab 35/0, recorder 44/0 and loading transition 35/0 passed in `test-results/ui-ref-134835`.
- Visual inspection of the camera GPU capture found that the journey card covered the upper-left tool controls. The camera and recorder now hide that card while open and restore it on close. The focused camera suite passed 23/0 and recorder suite passed 46/0 in `D:/Codex-build-cache/pelican-card-20261204`.
- Audio feedback changes trim strong water contact recordings and control stacked effects. The dummy-driver tests verify routing and persistence. Listening remains open.

## Open visual and player checks

Native review was attempted, but the Windows desktop was locked. The game window, button feel, camera and recorder spacing, setting transitions, walking smoothness and audio listening therefore have no new native acceptance result in this pass. A first player has not completed the five-day flow in this pass.

The registered style review also records authored Settings and courier exceptions and incomplete global scene convergence. Those remain open against the Pelican Post art target. Automated checks cannot certify the whole game's visual uniformity or emotional feel.

## Release decision

This pass supports the tested interaction and UI improvements. Full Pelican Post global acceptance remains open until the latest package is inspected in an unlocked game window, all major scenes are checked against the inset gameplay reference, audio is listened to, and a first player completes the core flow. Do not represent the automated result as that final acceptance.
