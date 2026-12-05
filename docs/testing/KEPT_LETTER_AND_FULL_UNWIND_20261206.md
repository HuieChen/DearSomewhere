# Carried letter rereading and complete cord unwinding — 2026-12-06

The latest direct request requires the owned letter to open over the player's current location: envelope first, then physical opening and the original pages. It also explicitly rejects opening before the complete visible winding has been removed.

## Changes

- `kept_letter_viewer.gd` owns only temporary presentation state. The journal's Grandma-letter action and a separate, earned mailbag entry open it. It uses the supplied envelope, original paper, current language and the shared painted-paper frame. It never mounts `PostalCounter`, selects a delivery, completes a step or saves campaign data.
- Opening proceeds through sealed envelope → unwind → draw out insert → unfold → both original pages. Each fresh visit starts at the envelope. Closing returns to the same world scene instance. The ownership gate remains the earned notebook evidence; unopened future mail is not exposed.
- The cord no longer permits a final 45-degree outward-pull shortcut or a 0.015-radian premature completion. Rendering and completion use the same full winding angle, with only a 0.00001-radian floating-point tolerance.
- The former 100-pixel exclusion radius incorrectly rejected the visible cord's 63-pixel rim. The blocker now sits inside the paper button. A drag through the button stops at first contact; it cannot teleport the end through the centre or erase previously completed winding. Reverse motion still winds the cord back.
- Reading-state arrow keys are handled before GUI focus navigation. Page arrows use the existing handwritten Latin font at a larger size; disabled arrows are omitted from keyboard focus.

## Current-source verification

Godot 4.7.2, isolated `APPDATA` and `user://qa/...` paths. Original player saves were not used.

| Check | Result |
| --- | --- |
| Routed cord input, three scales, reversed motion, centre crossings, focus loss, release/regrip, keyboard | 61 / 0 failures |
| Outward pull with 0.40, 0.08 and 0.01 radians still remaining | Stays sealed; completing remaining arc then releases |
| Painted-rim routes at source radii 63, 75 and 110, including button contact and regrip | Complete without losing prior winding |
| Original first-letter progression from opening, Chinese | 44 / 0 failures |
| Original first-letter progression, English | 47 / 0 failures |
| Independent carried viewer, Chinese and English GPU runs | 35 each / 0 failures |
| Viewer text at 1280×720, 1600×900 and 1920×1080 | Both original pages fit, no text changes or scrolling |
| Closing and rereading | Same scene instance/location; campaign dictionary and saved bytes unchanged; envelope shown again |

These are focused checks, not a claim that the entire game has no defects.

## Native input and visual findings

The unique Windows window `Dear Somewhere kept letter QA` was inspected over the community centre. Using actual mouse drags, the cord was unwound in several strokes with releases and regrips. Pulling outward near the end left the envelope sealed; continuing around the remaining arc opened it. The insert was then dragged out and unfolded. Tab/Enter turned to the Grandma-signature page, and Esc returned to the community centre with its residents visible.

Two interleaved attempts were interrupted by other game test windows and are not counted as passed inputs. After coordination, the native route above completed. It also exposed a real arrow-key focus issue; that was fixed and both languages rerun with explicit Left/Right checks.

Retained screenshots below are current-engine GPU captures, not OS screenshots of those manual actions:

- [Envelope over the community centre](evidence/kept_letter_20261206/sealed.png)
- [Chinese first page](evidence/kept_letter_20261206/reading-zh.png)
- [English first page](evidence/kept_letter_20261206/reading-en.png)

## Sequential role review

- **Design / UX:** The latest request explicitly authorizes this scoped frame. Reuse the approved painted paper and actual stationery. Owned correspondence stays independent of delivery progression; first opening still uses the postal workflow.
- **Implementation / Godot / UI:** Reviewed input coordinates, blocking radius, contact calculation, phase ownership, modal cleanup and keyboard focus. Source tests exercise actual routed controls rather than calling completion callbacks.
- **Adversarial QA:** Reject click-only, wrong-way, centre-crossing, rocking and incomplete outward-pull success. Preserve reversal, regrip, focus-loss recovery and same-location dismissal. Original first-opening tests still pass.
- **Art:** No supplied bitmap was changed. The envelope and paper remain proportional; the street stays behind the frame. Both languages and three sizes were inspected through captured renders.
- **Audio:** Opening, friction, release, extraction and page turns use existing sound routes. The original first-letter tests assert friction before one release. No new recording or mix was introduced; subjective headphone balance is not assessed here.

## Integration and handoff

Implementation worktree: `C:/Users/22416/AppData/Local/Temp/dear-letter-feedback-1205`.

Reproducible isolated fixture: `--script tests/kept_letter_viewer_input.gd -- --native` (add `--english` for English). It creates QA saves and opens the owned envelope at the community centre. The normal entry is B → owned Grandma letter, or J → Grandma's first letter, after earning the notebook.

The release coordinator owns the combined candidate and all three Latest writes. Final package verification and publication receipt must be appended separately; source results alone do not certify a package. Existing CORE-BOOK production-board gates remain open and are not closed by this focused task.
