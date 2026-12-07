# First envelope: interrupted pickup recovery — 2026-12-07

## Player-visible behavior

Taking Grandma's first envelope commits its ownership and the move to the unopened seal together. If that write fails, the envelope stays on the counter and the same physical object can be clicked again. If a subsequent scene-checkpoint write fails, the already committed envelope still resumes at its intact seal. Repeating pickup does not unwrap it, reveal its pages, grant rewards or create another bag entry.

Older saves with `grandmother.collected=true` but `step=1` are repaired on load to the intact-seal stage (`step=2`). Uncollected and already opened letters are left at their existing stages. This preserves the [reference flow](../../design/ux/FIVE_DAY_REFERENCE_FLOW_20261206.md), P3/G1: take the addressed object, then personally open it. It adds no screen, confirmation or new reference-derived mechanic.

## Reproduction

The actual `664aa029ea8b6d4a3fe27ae4d2a78c668738b181` PCK was tested through the real counter envelope's routed click. A fixture redirected only the second state write into a child of an existing regular file, so the real filesystem writer failed. The earlier ownership write succeeded. On Continue the letter was in the bag but the campaign remained at the pre-pickup inspection stage. The old build failed **2 of 27** checks.

Evidence is retained at `D:/Codex-build-cache/pickup-recovery-1207/before/`, including the JSON, console logs and rendered frames. The original game saves were not used or modified.

## Implementation and sequential review

- Design: ownership and readiness to open represent one player action. Neither successful pickup nor old-save repair marks the contents as read.
- Implementation: `five_day_state.gd::collect_mail()` uses the existing validated submission and atomic writer for the first addressed envelope. A failed write restores the entire pre-pickup state. `load_journey()` repairs only the historical owned/step-1 combination. `five_day_campaign.gd` separates post-commit presentation from submission so pickup does not submit a second time; other completions use the same presentation as before.
- Adversarial QA: actual counter input with failure on write 1 and write 2; raw JSON checked before migration; same-object retry; duplicate pickup; Esc, title and Continue; exactly one bag item; other mail stays on the desk; legacy owned/unowned cases; repeated reload; already opened letters preserved. Full flow and evening recovery are checked separately.
- Art: no source art, font, layout or hit region changed. Chinese 1600×900 and English 1280×720 rendered failures were inspected: the first-write failure retains all three counter objects; the second-write failure shows the unopened string envelope.
- Audio: no audio asset or event-route change. The fixture uses Dummy audio; no new subjective listening claim.

The studio shared-file impact check returned no registered affected story and did not change the board. Its historical CORE-BOOK story is not marked complete by this separate recovery fix. Reviews above are sequential checks, not independent agents.

## Verification

The source overlay mounts before the host against the actual `664aa02` PCK, SHA-256 `cb60ca0679c5c80628ecd49b6e3a785e13a68ea27cfaaede23cf8227bc18c4dc`. It contains only the two modified runtime scripts and their self-path remaps. `candidate-manifest.json` records their hashes. Production resources come from that PCK; test fixtures and saves are outside it.

- `verified-zh`, `verified-en`: **49/0 each**.
- `recovery-zh`, `recovery-en`: **93/0 and 95/0**.
- Full five-day overlay regression reached `war_letter:2` before being deliberately stopped to release system commit memory for the unified package (about 1.2 GB remained). The English five-day process was not started. This partial route is retained and is not a five-day pass. Final combined-package regression belongs to the unified release owner.

The focused processes exit 0 without SCRIPT ERROR/ERROR lines. Six ObjectDB instances are reported at shutdown, also observed in the unchanged 664aa02 recovery fixture; they are not described as a warning-free exit. Two early rejected runs remain in the evidence directory: a malformed PowerShell argument list and an inferred-type GDScript compile error. Neither counts as passed.

These are engine-routed mouse/key events and rendered frames. Operating-system mouse acceptance of this new failure/repair path and final distribution remain with the unified release owner. The previous street-position fix has a separate native receipt at `D:/CodexDeliveries/DearSomewhere-Street-Continue-664aa02/QA/native-save-continue-01/`; it is not evidence of this new atomic pickup fix. This chat does not write the three Latest destinations.

Public runtime commit: `13f5744b276884f2603b93030f7c5769f04aab6b`, normal fast-forward after preserving public `84b90b2`. Both changed script hashes match the tested overlay after rebase. The release owner independently used the original failed save from `before/` for cold-start recovery: old package 2 failures of 38, corrected overlay 38/0, all other mail states preserved. A direct packaged run is still required before distributing the combined candidate.

## Combined-package receipt

The independent direct packaged run is now complete. Candidate: `D:/CodexDeliveries/DearSomewhere-LetterRoutes-504c49a/DearSomewhere.exe` and its adjacent PCK, source `504c49a9275a998ef9a4b2dc3eefdfb8a8084b18`. PCK SHA-256 was independently recomputed as `78f9ccc56e3b6a312a658e7fdc857ec6879693306189faf577443db4c85a1c3d`.

Using the actual PCK without a runtime overlay, `release-504c49a-zh` and `release-504c49a-en` each passed **49/0**, exited 0, and emitted no SCRIPT ERROR/ERROR lines. The same six ObjectDB shutdown instances remain reported. Chinese uses 1600×900 and English 1280×720. `D:/Codex-build-cache/pickup-recovery-1207/release-verification.json` records both lanes; their directories contain rendered fault states and full logs. The release owner also reported **38/0 per language** for cold-starting this exact package with the real historical interrupted save. These two suites test complementary paths.

The full five-day helper was copied outside the pack; its English launch flag was normalized to the helper's language setting before that lane could run. That lane was never started after the deliberate memory-pressure stop. No full-five-day result is inferred from it. Shared Latest writes, final native/five-day acceptance and distribution remain with the release owner.
