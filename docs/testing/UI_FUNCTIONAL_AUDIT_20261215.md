# UI function audit, 2026-12-15

## Implemented
The recorder initially showed a disabled Play action and an empty Recordings entry. Both now appear when a saved recording exists. Refreshing a saved or empty source updates the actions immediately. Recording, pending-save recovery and metadata retry retain their existing controls and state.

## Inspection method and scope
Source baseline 5a0834f5, checked with the DearSomewhere-DeskHints-55e8eff0 package plus the six runtime changes between that package and this baseline. Local recorder changes were mounted as raw scripts with matching remaps. Evidence is on D, not E.

Native GPU snapshots and routed GUI inventory covered 43 states, 373 visible button instances. Screens included the cover, postal workroom, empty camera, empty recorder, mailbag, map, Settings, and days 1 through 5 in the tarot shop, record shop and bookstore, in Chinese and English. No unwired or disabled visible button remained in this inventory after the recorder fix. This inventory establishes signal wiring, not successful completion of every button action.

The camera already hides an empty thumbnail. The word ledger already hides when no words are earned. The retired writing-desk typewriter entry is absent from current desk construction. The breathing action uses button-down and button-up and is functional. Resident body hotspots and dialogue bubbles share the same conversation callback. These require no removal.

Visual comparison at 1280x720 found no clipped action captions or overlapping toolbar buttons in the inspected states. Retained scene paintings are unchanged. Empty recording controls have been removed without adding filler.

## Regression evidence
Recorder recovery suite: 18 checks, zero failures, native GPU with Dummy audio. Added checks cover initial empty state, existing saved audio, switching to empty storage and restoring the saved source. Existing checks cover metadata translation, preserving player names, failed metadata writes and retry without duplicate WAVs.
- D:/CodexDeliveries/QA-FunctionalUI-1215/test-console.log
- D:/CodexDeliveries/QA-FunctionalUI-1215/buttons.json
- D:/CodexDeliveries/QA-FunctionalUI-1215/before.jpg
- D:/CodexDeliveries/QA-FunctionalUI-1215/after.jpg

## Open evidence
The supplementary fresh five-day driver stopped at mayor:0 before recording an inspected mark. It ended with 41 checks and 4 failures, including downstream route/ending assertions. The failure screenshot shows the loupe still at its dock and the collection action disabled. This is not evidence that collection should be enabled before observation. Determine whether the driver missed the loupe/mark contact before changing gameplay.
- D:/CodexDeliveries/QA-FunctionalUI-1215/flow-console.log
- D:/CodexDeliveries/QA-FunctionalUI-1215/flow/failure_mayor_0.png

The other active player QA owns D:/Codex-build-cache/DearSomewhere-QA-serial-lease.json. Our engine sessions have exited. Further shared full-route, restaurant, recording/listening, three-resolution and final-package checks remain with the serial queue. No claim of complete-game functional acceptance, a passed five-day route, actual system audio capture or Latest publication is made by this audit.
