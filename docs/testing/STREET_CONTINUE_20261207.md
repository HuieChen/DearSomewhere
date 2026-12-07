# Street position and interrupted mail recovery — 2026-12-07

## Player-visible change

After walking away from a landmark, Save and title → Continue now returns Anne to her actual standing position and facing. The camera frames that position before the scene is revealed. A previous walking command is discarded. Indoor saves still resume in the saved post-office room or the loft.

Old saves without a position continue to use their existing landmark arrival. An optional checkpoint with the wrong street, a nonnumeric position, or an out-of-bounds position also falls back safely. Entering an indoor scene removes the stale outdoor checkpoint. The save format/version and authored text/art remain unchanged.

This supports the existing [five-day reference flow](../../design/ux/FIVE_DAY_REFERENCE_FLOW_20261206.md), particularly P3's continuity of the same delivered objects and G4's return to the upstairs room. It does not introduce a new reference-derived mechanic or claim newly observed external gameplay.

## Reproduction and implementation

On the shipped `3447b0a` PCK, the actual routed floor click moved Anne from market x=9420 to x=9180, facing left. After clicking the pause-sheet save action and cover Continue, she returned to x=9420 facing right. The nine-check probe failed its position and facing assertions. `before/result.json` retains those values.

The fix changes only:

- `five_day_campaign.gd`: capture an optional street checkpoint in `persist()` and restore it after rebuilding the street in `resume()`; clear it for indoor saves.
- `street_arrival.gd`: validate and restore the saved street, x-coordinate and facing; use the existing walking bounds and cancel movement before restoration.
- `street_camera_director.gd`: allow explicit immediate framing when restoring a saved position. Existing walking and map-arrival calls keep their existing behavior.

## Sequential review passes

- Design: resume preserves place, visible orientation, time and mail ownership; legacy saves retain their previous fallback. No additional screen or confirmation.
- Implementation: small optional JSON field, existing atomic campaign writer, no modification of player saves outside isolated QA directories.
- Adversarial QA: four streets, old/malformed coordinates, repeated Continue, blocked save path then retry on the same pause page, right-hand workroom and loft restoration. Separate mail tests physically take the first envelope, close it, return to title twice and check that it stays in the bag exactly once while the other two envelopes remain on the counter. Existing evening checks cover photo cancellation, deliberate collection, failed inspection save, retry and sleeping into day two.
- Art: supplied PNGs, fonts and paper resources were not changed. Before/after rendered market screenshots were inspected; the player, backdrop and camera alignment match.
- Audio: no audio resource or event-routing changes. Graphical automation uses Dummy audio; subjective sound balance is not claimed as verified.

Studio status/ready/dispatch were run in the existing full workspace. Its historical active story remains CORE-BOOK. `impact` returned no registered affected stories and made no state change. The new sparse checkout could not run that board until all historical inputs were present; its missing-input errors are not treated as a workflow pass. Do not close the unrelated historical story or fabricate reviewer approvals.

## Evidence and limits

Evidence root: `D:/Codex-build-cache/flow-recovery-1207/`.

Tests use the actual shipped `eb744ee` PCK plus a separate source overlay mounted before loading the host. Its base SHA-256 is `0000e8a06589d3e67e63fd882f7d61ea3967ada605c54ff8c4ae4e8c8a411a33`. The overlay includes the subsequent public Maya-at-the-writing-desk changes as well as this fix; `candidate-manifest.json` records every source hash. Production assets and scripts outside the explicit overlay come from the PCK, not a source checkout.

Initial graphical results on the eb744ee base: street matrix **94/0 in Chinese and 94/0 in English**; interrupted mail/loft checks **93/0 in Chinese and 95/0 in English**. These are routed engine input and rendered frames, not operating-system mouse acceptance. The English mail fixture emitted a three-resources-still-in-use message at teardown; assertions passed, but that run is not an error-free process log.

After preserving public main `45ce09a` and replaying the fix as `664aa029ea8b6d4a3fe27ae4d2a78c668738b181`, the combined overlay was tested again: **94/0 + 94/0 street checks and 93/0 + 95/0 mail/loft checks (376 total)**. These final four processes exited 0 with no SCRIPT ERROR/ERROR lines. The earlier teardown diagnostic remains recorded above. Their directories are `final-matrix-zh`, `final-matrix-en`, `final-mail-loft-zh`, `final-mail-loft-en`. The combined overlay ZIP SHA-256 is `cc08c80ae4f8981ffa6ea149ea8fea567ba442f6b878f79428ad8ef3c68447aa`.

Failures are retained: the old-position reproduction; an initial alternate-path script remap that failed to resolve; an external-fixture path written with backslashes that failed to parse; the headless dummy renderer's null-texture diagnostic; and a rejected `--main-pack` argument on the export template. None is counted as a successful run. The corrected graphic matrices have no SCRIPT ERROR/ERROR lines.

Native status: **pending**. The Windows helper selected the uniquely titled Resume acceptance window, but returned the blue Windows lock-screen clock. No operating-system mouse/keyboard actions were sent. The user was asked to unlock, and the owned test process was closed. A running process or an engine screenshot does not satisfy native acceptance.

Later independent native receipt (2026-12-07): the unified release owner used the actual unmodified `664aa02` Windows EXE after the desktop unlocked. Counter pickup → map → community street → floor click left → save/title → Continue returned to x=2788.33325195313, facing -1 before and after; the bag contained one first envelope and one childhood photo. `QA/native-save-continue-01/verified.json` and its before/after screenshots in that candidate directory were read back. This completes native verification of the normal street-resume path, but does not validate the separately reproduced two-write pickup interruption. That defect and its fix are tracked in [MAIL_PICKUP_ATOMIC_20261207.md](MAIL_PICKUP_ATOMIC_20261207.md).

Three shared Latest directories remain under the unified release owner's control. This report does not claim a newly exported or native-accepted release.
