# Map hover response — 2026-12-09

## Request and result

The user clarified that the delay happens when moving the mouse onto a destination: its name or selection feedback appears late. This change addresses that feedback, not street loading.

`scripts/rebuild/final_paper_map.gd` previously combined a 260 ms hover dwell, a 100 ms pointer-still requirement, a 100 ms outgoing fade, and a 160 ms incoming fade. Movement over 4 px reset the still timer. The valid before run measured 429–456 ms to a readable caption, and pressing could clear its opacity again.

The destination name and map pin now update in the input event that identifies the building. Small continued movement cannot postpone them. Keyboard focus updates immediately only after real keyboard navigation; programmatic focus does not steal the pointer label. Pressing retains the caption. Empty-space crossings retain the existing 160 ms grace and exit fade. The permanent post-office label remains separate.

Original map art, hotspot geometry, travel transitions, campaign saves, and the game clock are unchanged. The only runtime edit is `final_paper_map.gd`.

## Exact test basis

- Base PCK: `C:/Users/22416/Documents/Codex/Deliveries/DearSomewhere-Kitchen-be1e4a30/DearSomewhere.pck`.
- PCK SHA-256: `77a23e12e6f132becf2df8bc692572113062613c3feaf8150d17544d391c870a`.
- Base runtime: `7c42d12f1da6dc0d95334db4676e0787eeee8092`.
- Production map source is unchanged between that base and this worktree's initial `aed45521348e966c48b6e72aec0c9ed6d469064b`.
- After runs mount only the changed map script and its remap over that complete PCK. They are not a new standalone whole-game export.
- Godot 4.7.2, normal clock, 60 FPS cap, isolated APPDATA/LOCALAPPDATA, `--final-save=user://qa/map-response.json`. No player save is used.
- Fixture: `tests/map_response_20261209.gd`. Actual production host and map receive pointer/key events through a SubViewport. These are engine input tests, not operating-system mouse tests.
- Local receipts, immutable per-run fixture copies, logs, overlays and six rendered PNGs: `C:/Users/22416/Documents/Codex/QA/map-response-1209/`.

## Results and scope

| Run | Result | Evidence and limitations |
| --- | --- | --- |
| `before-valid` | 72 checks, 42 failures | Old map; the hover, movement, pressing and retained-selection regressions fail. First visible caption 429–456 ms. |
| `after` | 72 checks, 0 failures | Same inputs with the patch; first visible caption 15.6–16.9 ms. Actual cold/warm travel also completes once. |
| `responsive-gpu` | 384 checks, 0 failures | OpenGL rendering; zh/en, all 13 destinations, 1280×720 / 1920×1080 / 2560×1440, held press, cancellation, and actual travel. Nine first-hover samples were 16–17 ms; first Chinese sample was 42.7 ms. |
| `keyboard-and-responsive` | 396 checks, 0 failures | Headless map-only follow-up with additional Tab / Shift-Tab / programmatic-focus / 2 px pointer-restoration coverage at all three sizes and both languages. No street transition in this run. |

The two passing larger runs overlap; their counts are not additive unique coverage. The GPU receipt's original method string says “root viewport”; its retained fixture actually uses SubViewport input, as documented here and corrected in the final fixture.

Day coverage is explicit, with isolated campaign-day setup rather than five complete story replays:

| Day | Actually checked in Chinese and English | Not claimed |
| --- | --- | --- |
| 1 | Post-office map → community hover → grocery hover; continuous movement; held press; release outside; close | Full first-day journey in this change |
| 2 | Same shared map input chain | All second-day story scenes |
| 3 | Same shared map input chain | All third-day story scenes |
| 4 | Same shared map input chain | All fourth-day story scenes |
| 5 | Same shared map input chain | All fifth-day story scenes and ending |

Map feedback exists on all five days; none is classified as not applicable. The destination/size matrix separately exercises all 13 current hotspots. The actual travel sample selects community centre and market, verifies immediate acceptance, one transition under rapid repeated input, the correct destination and an unchanged clock. In the GPU run arrival took 3.23 s and 0.52 s respectively; this patch does not claim to remove destination-loading time.

## Failures retained and pending acceptance

- `before/` is rejected setup evidence: its first fixture omitted `journey.new_journey()` before setting day. The corrected `before-valid/` is the accepted comparison.
- The travel-bearing before/after/GPU runs retain an exit warning about 7 ObjectDB instances. This was present before and after the patch and is not claimed fixed. The later map-only 396 run has no such exit warning. Existing raw-image loading warnings remain.
- Additional legacy `map_input_modality_20261107.gd` GPU run (`modality-gpu/`) failed during street image/mipmap preparation with `Parameter "mem" is null` and a fatal copy-on-write allocation. System committed-memory headroom was about 1.1 GB. This run is failed/incomplete, not a pass. Its error path and log remain available.
- Our native attempt twice captured another game scene despite rebinding the identified QA window. No map mouse result is accepted. Only our positively identified isolated process was stopped. The release owner's independent attempt (`release-native-map-133921/status.json`) also remains unaccepted: it eventually saw the correct window but detected existing user input and yielded control. No further system input was sent.
- Native mouse feel and the exact final integrated package remain pending. No Latest directory was changed by this chat. The unified release owner retains all three Latest entries.

## Sequential review and handoff

Design: destination labels are immediate selection feedback, not delayed explanatory tooltips. Implementation: remove the dwell/reset path and retain gap/cancel behavior. Adversarial QA: old source fails the same regression inputs; moving, pressing, keyboard restoration, cancellation and repeated travel are exercised. Art: original map and paper styling retained; the rendered Chinese 1280 image was inspected with a visible, unclipped destination caption. Audio: no sound routing or assets changed. Producer: hand off the public commit and exact patch to the unified release owner; final package/native acceptance must be recorded separately.

`studio.py status`, `ready --chain book`, `dispatch --chain book`, and the map-file impact query were attempted. The adapter reports “Upstream snapshot inventory changed.” No inventory lock was rewritten and no missing studio review is represented as complete. These role passes were performed sequentially in this chat; no parallel agents or fabricated sign-offs were used.
