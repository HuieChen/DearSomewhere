# Player film rehearsal: street photography and the lookout

The two reusable routes are `tests/film_routes/camera.gd` and `tests/film_routes/lookout.gd`. The recorder's shared `routes` directory has the same files. These scripts use the real bag, map, telescope and shutter controls through viewport input. They never award evidence, change campaign steps, or fabricate a photograph. The isolated rehearsal fixture initializes a daytime checkpoint before calling either route.

`camera.gd` visits the community center, opens the bag and camera, and takes a landscape shot. It opens the developed print, types in the caption field, closes the camera to commit, and finds the exact same photograph and text in the bag. The street and the campaign step remain playable afterwards.

`lookout.gd` enters via the painted telescope, uses the chart to select the Pillars of Creation, Carina's Cosmic Cliffs and the Crab Nebula, then holds W and drags to look around in each sky. It opens the corresponding bilingual explanation and takes one 3840×2160 photograph per target. Saved PNGs and originals retain the target and observing position. Every print opens again from the bag on the street. Loading a fresh campaign state from disk restores the last selected object and all three stations. No campaign mail was advanced.

## Evidence

- Windows Godot 4.7.2 OpenGL on the standalone PCK for `aa1262bae484b5cb8a39e9f387314840faba9d97`. SHA-256 `add0747fc0282c216756361f599cbcd38724f1ec878b34e41c890eca866f41ef`. The optics, photo gallery, host and observatory data were unchanged between this package and the checked main baseline `6446d2d101f1ef3874335d09951aebd049f4f633`.
- Day 1, Chinese at 1600×900 and English at 1280×720. Both full routes succeeded with 48 fixture checks, zero failures and four persisted prints each. Their local receipts and actual rendered frames are under `D:/Codex-build-cache/PlayerFilm-Optics/qa/film-zh-final-235332615/` and `D:/Codex-build-cache/PlayerFilm-Optics/qa/film-en-confirmed-122322004/`. These are routed-input rehearsals. The final edited movie is produced separately.
- Days 2–5 share the optional street camera and telescope route. This film rehearsal uses day 1. The day 2 graphics rerun hit an allocation failure while loading the game. Days 2–5 were not re-certified for this pass.
- During the first Chinese rehearsal, all four prints reopened, but a test used the postal task's location radius to decide whether Anne was still at the telescope. The final route verifies the actual stage, station on the street and restored movement. An earlier English rehearsal was interrupted before its receipt and was excluded.
