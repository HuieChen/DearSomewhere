# Cord grip rebuild — 8 December 2026

The user reported another stuck lower-button winding and asked for the interaction to be redone. A click, a radial pull, or an unfinished turn must still leave the letter sealed.

## Design and implementation

- The visible lower winding clears the paper button. Previously its 63-pixel radius was mostly covered by the 66-pixel button face, leaving an unexplained small hook while the input still required the remaining angle.
- Hit testing follows the actual last 120 pixels of the free strand, with a minimum 12 screen-pixel tolerance. The gripped fibre remains under the pointer, including when pinched short of its endpoint.
- A valid mouse grip captures motion and release outside the envelope and across other controls. A missing button release or focus loss lays the strand down without opening.
- A released strand settles along the tangent of the remaining winding, on the same envelope. Settling changes neither winding progress nor completion.
- The same full winding angle drives drawing and opening. Clockwise movement rewinds; crossing the cap, radial pulling, clicking, and leaving the last 0.01 radians unfinished do not release the seal. Keyboard access remains equivalent.
- Original envelope, paper button and thread pixels are retained. No new image, guide bar or backing panel is added.

## Adversarial checks

Run root-viewport input against the complete `4cea6c89` package plus the source delta. Isolated userdata and logs: `D:/Codex-build-cache/cord-rebuild-1208/`.

| Check | Result |
|---|---:|
| Old implementation, new grip scenarios (before) | 48 checks, 20 failures |
| Rebuilt grip, three scales, loose-strand regrip / outside release / missing release | 51 / 0 |
| Whole winding, wrong direction, near-end radial pull, keyboard, screenshot recovery | 76 / 0 |
| Continuous actual pointer targets across cap and long upper-left pulls | 53 / 0 |
| Normal Chinese counter handover, seal, extraction, two sheets, save / Continue | 62 / 0 |
| Same English route | 72 / 0 |

The initial first-letter fixture failed before reaching the rope: it clicked the dialogue text instead of the existing advance arrow. It now follows `host.modal.advance_name`, with a bounded 50-page limit. No dialogue runtime was changed. An intermediate grip assertion compared float coordinates for exact equality; it now measures the visible fibre within 0.01 artwork pixels. These intermediate failures were not counted as passes.

## Visual and audio pass

The rendered partial winding was inspected at normal size: remaining cord is visibly outside the lower button, with a continuous free strand. Existing friction / release cues remain, and the first-letter suites verify their order and single emission. Subjective sound balance was not changed or re-certified.

## Native and release boundary

The complete standalone candidate is `D:/CodexDeliveries/DearSomewhere-Cord-Rebuilt-6d97e3ee/DearSomewhere.exe`, with adjacent PCK SHA-256 `239e9eaa7322ec0c34d6cf2d3f0687631748e60dad9a2137cec0155f7eb6821a`. It contains source `6d97e3eef1098f2674f89e8ddf0497429998dcc7`; all 3,389 entries were read back. New collaborator image dependencies were imported using Godot 4.7.2 with their supplied import settings. The same five suites above passed again on this PCK (314 checks, no failures), loading only external test fixtures and no runtime script overrides.

Native Windows mouse acceptance is **pending**, not passed. The independent real counter setup reached the sealed envelope (`native-164824/native-state.json`). The Windows helper exited with code 3221225477 during activation; after re-binding, capture returned the active Codex/PDF window or another Godot splash instead of the selected game. No mouse or keyboard input was issued against these mismatched images. The owned QA process was stopped. Two earlier setup attempts failed (release EXE disallows `--main-pack`, then reused isolated setup state); neither was counted as acceptance. The separate engine-rendered screenshots are not substitutes for native acceptance.

The unified release chat alone updates the three Latest entries. Existing telescope updates and collaborator main history are preserved. Candidate validation does not claim that those shared entries have already changed.

## Unified release readback

The release owner incorporated the two interaction scripts as public commit `84216f3ba6f117c55bca243bc314244765b1cf28`. An independent readback of all three actual Latest EXE/PCK pairs confirms PCK SHA-256 `c2ea4a6b2bf7785745164ddb0a5e29192a82744d149365e248b6bcb8e1dee1a9`, the official EXE hash, byte-identical cord scripts to the tested implementation commit `1ab981e0`, and raw-script runtime remaps. Evidence: `D:/CodexDeliveries/DearSomewhere-Cord-Rebuilt-6d97e3ee/QA/independent-latest-84216f3.json`.

Later public main adds an address-label return value to `add_address`; this is separate from the unchanged cord interaction. The release owner's exact-package suites include the new 51 grip checks, 76 winding checks in each language, 53 continuous-pointer checks, and both complete first-letter routes. Its native record explicitly refers to the preceding `ab79a54` interaction, so it does not close the new free-strand OS-mouse acceptance item. Twenty observation entries, their source data and the published telescope scripts are also present in the shared package.

The sparse checkout's studio dispatch remains blocked by its missing legacy `assets/faefever_v2/manifest.json`; it is not recorded as a successful studio gate.
