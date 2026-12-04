# Functional audit — 2026-12-05

Scope: test the production host's actual interactions and persistence, not only the presence of artwork. Preserve the approved scene, supplied cast, original saves and other contributors' changes. Source baseline: `98a2faa`, followed by the fixes below. Every fixture uses isolated QA userdata.

## Integrated package follow-up

The fixes were integrated above the receipt-Escape and street-memory corrections and published as `be8ddd185b27947c280defbd9342b16eb707ba4f`. Its frozen PCK SHA-256 was independently read back as `48c1907c2d21e093c683cffd0b3b5011be0e711ef4969a3f4d12bebd2db1b983`. The coordinating release run subsequently completed Chinese **919/0**, English **987/0**, dialogue retry **44/0**, photo capture/export/favorites **28/0**, bag **30/0**, settings **108/0**, and settings-write failure **91/0**. These supersede the earlier English-memory and stale-photo-fixture interruptions below; the failed logs remain preserved.

That package also exposed a clock mismatch: the handover used wall-clock microseconds while its animation used engine time. Fixed-frame accelerated playthroughs could finish the animation before collection unlocked. The final correction unlocks on the actual handover tweens' `finished` signals, preserving the rapid-input protection and matching the visible animation even when simulation speed changes. The **unmodified** dialogue retry fixture passed all 44 checks with `--fixed-fps 60` after this correction. The final corrected PCK and Latest synchronization remain the release coordinator's gate; do not treat the earlier PCK hash as the final corrected build.

Package receipts: `C:/Users/22416/AppData/Local/Temp/dear-flow-polish-1205/end.out`, `unified-package-play.out`, and `unified-photo/receipt.json`. Final source clock regression: `D:/Codex-build-cache/functional-audit-20261205/dialogue-clock.stdout.log`.

## Reproduced and repaired

1. **A rejected save locked the last dialogue page.** Both a normal conversation and the morning briefing locked their advance input before submitting. On failure, neither supplied another page nor unlocked the current one. The player could close and replay, but could not retry in place. The callback now restores the same fully readable page, retains progress and allows another attempt. Morning briefing rollback also preserves an absent `briefings` field rather than inserting an empty one. A successful retry removes the stale failure notice.
2. **Rapid Enter crossed from dialogue into a newly dealt letter.** The keyboard focus moved to the first envelope while the player was still pressing Continue. Mail handed over by Mossner now becomes collectible when its existing handover animation finishes (0.31–0.475 animation seconds according to pile size). Ordinary desk entry is unchanged. Deliberate collection after the handover remains available.

`campaign_dialogue_save_retry.gd` uses a real unwritable parent path, not a mocked success/failure flag. Before the fix it reproduced failed retries in both languages. The final source run passed **44 checks**: original file bytes, in-memory rollback, retained page, repeated failure, same-page pointer/keyboard retry, rapid repeated activation, one-step advancement, notice clearing and deliberate collection afterward. Five retained-resource diagnostics at fixture shutdown remain distinct from assertion success; no script error occurred in the final run.

Native Windows observation used the owned source fixture window (PID 4508, handle 1345722640), with a deliberately blocked temporary save path. Real Return input reached the failed final page; the original portrait/dialogue stayed visible. After releasing only the fixture's write barrier, another Return entered the mail pile and the logged token changed from `grandmother:0` to `grandmother:1`. Alt-F4 then closed that isolated window. No player save was touched.

## Coverage and limits

| Area / fixture | Current evidence |
|---|---|
| Five-day Chinese routed input | 814 checks, 0 failures; completed the final conversation on baseline 98a2faa |
| Dialogue and daily handover failure recovery | 44 checks, 0 failures after the fix; zh/en and native retry observation |
| Return to title / Continue, reading page, unsent draft and collage, second-floor topology, story time, chess reply and retained game | `five_day_experience_smoke`: 183 checks, 0 failures |
| Camera/recorder button lifecycle, nested Esc and focus restoration, live location | `field_tool_consistency_20261119`: 28 checks, 0 failures |
| Tool key-release/focus-loss, metadata failure/recovery, deferred quit | `exploration_state_integrity_20261116`: 63 checks, 0 failures |
| Camera framing, pan, zoom, actor visibility | `camera_composition_20261109`: 23 checks, 0 failures |
| Recording, playback lifecycle, saved WAV, library and focus handling | `exploration_recorder_20261110`: 46 checks, 0 failures; Dummy audio driver, not listening approval |
| Map destinations, hover labels, travel, bag-to-recording return | `exploration_navigation_20261110`: 21 checks, 0 failures after updating stale synthetic-hover input |
| Damaged print handling, photo identity, notes, focus, capture and review | `photo_review_resilience`: 66 checks, 0 failures; intentional corrupt-PNG diagnostics expected |
| Settings values | `preferences_smoke`: 23 checks, 0 failures |
| Real settings-write failures, retained dirty values, close/reopen, language, quit/save guards | `settings_save_failure_input`: 91 checks, 0 failures |
| Dialogue input, choices and bilingual responsive reading | `scene_dialogue_input_smoke`: 50 checks, 0 failures |
| Generic and quickbar audio trigger wiring | `audio_interaction_coverage_20261115`: 3 checks, 0 failures; six shutdown resource diagnostics, not subjective audio approval |
| Full English five-day route | Interrupted by engine allocation failure under system-wide memory pressure. Not counted as passed; final package must rerun it |
| Photo capture/export/favorites end-to-end | First run reached capture, note/export and reopen, then stopped at a removed test-only `preview_cards` property. Fixture updated to the current live BackBufferCopy design; full rerun recorded separately |
| Final exported build / three Latest entries | Owned by the coordinating release chat; source results do not certify a newly exported package |

Three historical fixture assumptions were corrected, without reverting accepted UI: map hover now uses routed pointer movement rather than fabricated enter/exit signals; photo review is opened through the thumbnail after capture (the approved camera keeps live view); film previews are checked against their existing live scene copy instead of a removed texture-array member. Assertion failures from these stale fixtures are not represented as product fixes.

Evidence roots: `D:/Codex-build-cache/functional-audit-20261205/` and `C:/Users/22416/AppData/Local/Temp/dear-functional-audit-20261205/`. Logs distinguish intentional filesystem/image failures, fixture teardown diagnostics, parse errors from discarded test drafts, and the English run's allocation crash.

## Sequential responsibility review

Shared fields: **chain** = current user-authorized functional audit; **execution** = sequential passes by one agent, not independent reviewers; **basis** = `project.yaml` role duties, `docs/STUDIO_WORKFLOW.md`, current source and actual input fixtures; **artifacts** = this report, named tests/logs above, and the native window observation.

| role | observed / criterion_results | verdict / findings |
|---|---|---|
| systems-designer / UX | A failed save must retain the action and offer a direct retry. A transition must not choose the next object for the player. Both defects reproduced before repair. | PASS for these two bounded behaviors; novice comprehension not assessed |
| gameplay-programmer / ui-programmer | Same-page retry, rollback and single-step advancement; deliberate next action remains usable. | PASS, 44 checks and native retry |
| godot-gdscript-specialist | Signal-lock lifecycle and focus transfer explain both defects; fixes use existing page reset and handover timing. | PASS for modified paths; retained-resource shutdown diagnostics remain recorded |
| qa-lead | Normal flow, interruptions, damaged media, wrong/save-blocked paths and stale fixtures were distinguished. | PARTIAL: full English and final package acceptance remain pending at this source checkpoint |
| art-director | Native frame retains the approved room, Anne/Mossner and original paper; no new backing or replacement bitmap. | PASS for visual preservation of the changed flow; no global art approval claimed |
| sound-designer | Trigger wiring and saved recorder audio exercised; Dummy driver used in the timed tool fixtures. | NOT_ASSESSED for subjective levels, comfort and complete listening coverage |
| producer / release-manager | Shared-file impact includes bag, map, NPC and first-letter story. Preserve later main commits; source and package results must remain separate. | PENDING final main identity and coordinated package receipt |

The historical studio story board is not advanced to complete: these checks do not substitute for missing listening or novice-player reviews.
