# Saved delivery feedback — 2026-12-04 / 05

Scope: distinguish giving Nanxing a bone, the recipient accepting the official letter, and returning its signed receipt to the post office. Remove the supplemental success card. Preserve supplied artwork, saves, the physical inspection desk and collaborators' public commits.

## Design and reference pass

The user rejected the green reading-page backing and requested Genuine Article as an inspection reference. Its [official Steam page and actual gameplay screenshots](https://store.steampowered.com/app/5089930/Genuine_Article/) were inspected. The useful reference is handling objects on an existing table, with tools placed beside the object and notes tied to observed marks. No reference-game assets were imported.

The desk owner implemented the original postal wood surface, envelope pickup and a resting magnifier. The bag owner removed its extra side panel. This change uses the original dialogue notebook leaf, its original close/continue controls, a carried envelope and the user's existing checkmark. Ordinary dialogue retains the accepted source panel. No new full-screen green or cream success backing is introduced.

## Implementation pass

- `five_day_state.gd`: explicit recipient acknowledgement milestones derive delivery records from committed step/choice data. Giving a bone, buying supplies and filing papers are not delivery milestones. Legacy saves need no new format or duplicated status flag.
- `five_day_campaign.gd`: a successful saved submission can open the acknowledgement. Ordinary progress uses paper feedback. The bag distinguishes a signed letter from an unfiled receipt; the journal uses the same saved delivery records.
- `campaign_bone_trade.gd`: the bone has its own reaction and an action on the existing dialogue paper. It never displays the completion check.
- `delivery_receipt.gd`: the actual recipient, delivered item, proof and next action appear on the original notebook leaf. An envelope settles into place; the original tick appears with one delayed stamp cue. Close, Escape and continue are safe after saving.
- `delivery_check.gdshader`: only the original tick's ink is displayed. Its supplied bitmap bytes are unchanged.
- `campaign_paper.gd`: a failed signature save gives a localized retry message and cannot display success.

The integration preserves physical morning mail, show-envelope conversations, authored stationery, the selected clean courier frames and the later single-registration room-object update. The root shared checkout was not reset, stashed or staged.

## Adversarial QA pass

Actual PCK tests use isolated APPDATA, LOCALAPPDATA and QA saves. External harnesses load production scripts/resources from the PCK, rather than substituting loose production source. Windows OpenGL rendering is used for layout and input checks.

| Check | Result / provenance |
| --- | --- |
| State transitions and recipient milestones | 3,596 checks, no failures; final PCK from `f9f9f77` |
| Bone purchase → one bone consumed → invalid signer → failed save → saved paw print → acknowledgement → return and filing | 171 checks, no failures in both locales; [final runtime receipt](delivery-feedback-20261204/unified-checks.json) |
| Counter pickup, private envelope, wrong destination, showing the item, correct recipient, second morning and reload | Chinese 43 / English 52 checks, no failures; final PCK from `f9f9f77`, including the desk magnifier |
| Package contents and official release startup | 486 checks, no failures; final PCK receipt linked below |
| Clean walking transition alpha | 26 checks, no failures, zero unexpected dark pigment |
| Layout | Chinese and English at 1280×720, 1920×1080 and 2560×1440; actual text ink clears the existing continue arrow |
| Duplicate submission / save failure | No premature or duplicate success; retry retains the correct step and bone quantity |

The fixture checks the stamp event itself: zero delivery stamps for bone handoff, an invalid signer or a failed save; exactly one after saved recipient acceptance. This verifies trigger count, not subjective sound quality.

## Art and native-window pass

Chinese and English render captures were inspected. The envelope and tick have no supplemental backing. The original portrait slots, name slip, rolled notebook edge and close/continue controls remain legible. The supplied source bitmaps were not edited.

A Windows native session used the exact final `f9f9f77` PCK, identified by its review window title and independently checked file hash. A real pointer click on the wrong signer kept the receipt pending and showed the retry line. Clicking Nanxing's paw-print choice displayed the envelope/tick on the original dialogue leaf. Closing it and opening the bag showed signed delivery with filing still pending. The isolated on-disk save independently confirmed step 5, `done=false` and the saved paw-print choice. No script or shader errors were reported. This is a targeted native interaction, not a full manual five-day playthrough. The earlier `ab2951f` native session is retained as prior evidence.

## Audio pass and limits

Success uses the existing short stamp sample once, after the saved acknowledgement. Bone handoff and ordinary progress use paper feedback. No new music or imported sample was added. Automated event timing/count checks passed; a separate human listening session is still required for perceived balance and timbre.

Earlier evidence is retained outside the repository. An initial full-backed receipt was rejected and replaced. A synthetic layout test originally compared the entire tall dialogue hit container instead of actual glyph ink; the corrected test checks visible ink. An earlier renderer initialization error is not counted as a pass, and package verification now rejects that error. The old `five_day_experience_smoke` fixture still assumed the first mail pile was a directly readable paper object and timed out; that result is not a production failure or a full-route pass. The current `mail_round_input` tests exercise actual pickup instead.

CORE-BOOK remains `NOT_COMPLETE`: this scoped delivery repair does not satisfy its unrelated book criteria, and no independent reviewers, novice-player study or completed listening session are invented. No story handoff advances the board. Private archive checks and a new full manual five-day playthrough remain separate.

## Earlier frozen candidate

Frozen tested runtime: `0de47ca9294775a3a25a1c1550026ce1021e32d8`. Final PCK SHA-256: `6a98c257e66ad8a5182d1bb933b9510c08c005a2286a57aa574402092744861a`.

The latest official selected-resource ZIP was exported anew. Its dependency inventory is identical to the previous official export; only the expected compiled campaign controller changed. All 316 explicit raw source files were rehashed. Unchanged staged resources were reused by content hash to avoid duplicating a large asset tree on nearly full drives. The existing packer verified every one of 1,631 entries after writing the complete PCK. No old evidence directory was modified. See [package receipt](delivery-feedback-20261204/package.json).

This remains the earlier scoped candidate and is not relabelled as the later unified release.

## Unified publication acceptance — 2026-12-05

The shared release owner exported runtime `f9f9f77a3bc2d9044397691d60882cab12faeebb`, including the restored postal portraits and desk magnifier. Its frozen PCK was tested directly at `C:/Users/22416/Documents/Codex/Deliveries/Grandma-letter-02/Mail-rounds/DearSomewhere.pck`. SHA-256: `b8ba27ce1cf7ed032dc27f22d617ee1296c095beea0aca0fef41be4267f9a487`.

All rows in the QA table were repeated on this exact PCK, including the state suite, both physical private-mail routes, the entire bone/signature/filing route, content verification and clean-walk checks. The targeted native pointer observation was also repeated. Chinese and English captures in this evidence directory are from this final PCK.

Both normal Latest locations and the still-used dated Latest were independently rehashed after copying; every PCK and EXE matches. The [unified package receipt](delivery-feedback-20261204/unified-package.json) records the exact paths. The later documentation commit does not change this runtime or the frozen package identity. Sound listening, unrelated book criteria and a new full manual five-day playthrough remain pending as stated above.
