# Signed receipt close routes — 2026-12-05

The signed receipt could lose its stamp feedback when Escape was pressed during its 190ms entrance. The cross and Keep receipt button called the receipt's acknowledgement, but Escape reached the host's generic 120ms dismissal first and removed the receipt before its stamp callback. The letter remained saved; the inconsistent feedback was the defect.

## Sequential design and implementation passes

The existing dedicated signed slip, pink original letter, original tick/paw artwork and handwritten fields are retained. This follows the user's delivery-specific permission for a dedicated success frame. Bone handoff remains separate from signed delivery.

`delivery_receipt.gd` now handles an unhandled, non-repeating, exact `ui_cancel` key before the host's generic dismissal and calls its existing acknowledgement. The same stamp/idempotence path handles the cross, Keep receipt and Escape. No save format, sample, timing, artwork or authored conversation was changed by this repair. The component's five-line input change was published in `0818d69`, preserving the public `109dde6` work and preceding trade/dialogue layout changes.

## Adversarial QA

`tests/delivery_receipt_input.gd` routes actual engine key and pointer events through the production host with isolated APPDATA, preferences and campaign saves. It checks one Enter signs without also dismissing the receipt, all three close methods before/after the entrance, exactly one stamp, restored walking, signed-but-unfiled state, title/Continue, reloaded bag status and subsequent filing without another celebration.

- The actual frozen `451c40c` / `309a1b04…` PCK reproduced both failures: 82 checks, two failures, each the early-Escape stamp count in one language.
- The repaired source passed 106 checks in Chinese and English, including the real title/Continue and filing round trip.
- The frozen `c11647d` candidate PCK `e0b6e162…` passed the same 106 checks and 226 bone/purchase/signature/filing checks. Package verification passed 488 checks, 26 walk-alpha checks and the official release's 120-frame startup.

The first candidate-package attempt crashed in `Image.get_image()` while loading fountain imagery after the system ran short of commit memory. It is retained as a failed attempt, not a pass. The machine had about 2.36GiB of available commit out of 45.36GiB. Owners verified and closed obsolete isolated QA instances; user/current preview windows and original saves were preserved. With about 8.54GiB available, the same PCK and unchanged fixtures passed on rerun. No page-file or OS setting was changed.

The filing fixture was extended for the published physical action-and-target interaction and passed 110 source checks. The exact `be8ddd1` unified PCK (`48c1907c…`) then passed the same 110 checks. The preceding candidate is not relabelled as this later main. Both runs logged seven resources still in use on automated fixture exit; this is retained as an unresolved fixture-teardown warning rather than described as a zero-warning run.

In the actual Windows `be8ddd1` PCK window, Enter signed the letter. Escape was pressed 74ms later while the receipt was visible. The one and only stamp event followed 3ms after Escape, before the normal 190ms arrival callback could complete. The window returned to the street; the bag showed signed delivery pending filing. The isolated file independently retained mayor step 5, `done=false`, and the paw-print choice. The real window was closed afterward; its stderr contained no script errors or ERROR lines. See [native event trace](delivery-close-20261205/native-be8ddd1.json).

## Art and audio passes

The repair has no drawing/layout changes. Original bitmap bytes are retained. It preserves the new dedicated signed slip and pink letter rather than restoring the earlier notebook-leaf success presentation.

The sound check concerns trigger consistency: an already saved acknowledgement gets exactly one existing stamp event, including an immediate explicit Escape. A bone, invalid signer or failed signature save remains outside successful delivery. This does not claim a human listening assessment of balance or timbre.

## Boundaries

Role passes are sequential work by the same agent, not independent reviews or new agents. Relevant current responsibilities were read; imported approval/model/delegation text remains inactive under project instructions. Studio impact reported no affected CORE story and no state change. CORE-BOOK is not completed by this repair. Full manual five-day play, novice clarity and subjective listening remain separate.

## Final scoped delivery

The coordinator froze this repair's final integrated package at runtime `b54868613ed6c37d045832810bdd9b97ab24911c`, including the subsequent morning-animation unlock and journal language corrections. The package is `C:/Users/22416/Documents/Codex/Deliveries/DearSomewhere-b548686/`. Its PCK SHA-256 is `509152d0d67bee17bb8a87e6bca59afcd4781a6bf6fae5c033b58256e7f69002`.

The actual final PCK was independently tested again: **110 checks / 0 failures**, with no SCRIPT ERROR, ERROR or crash lines. Thus the earlier seven-resource fixture diagnostic was not reproduced in this final run; it remains in the earlier evidence rather than being erased. The native-observed receipt, campaign controller and paper component source is unchanged between `be8ddd1` and this final bundle.

All three existing Latest PCKs and EXEs were independently rehashed and match the frozen package. Exact paths and hashes are in [the final release receipt](delivery-close-20261205/final-release.json). The separately announced subsequent manuscript/character ownership work is another release; this receipt repair is closed against the identified package, without waiting for or claiming acceptance of that later work.
