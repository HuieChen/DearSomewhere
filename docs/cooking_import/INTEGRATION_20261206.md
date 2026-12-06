# Recovered cooking in Dear Somewhere

The user asked to recover the earlier cooking chat and source, connect it to the current food truck, retain useful functionality and leave ingredients replaceable with later supplied art.

## Source and scope

Recovered chat: `01a080d8-2203-7701-9699-63586bb275f8`, “开发协作式烹饪模拟器”. The latest local source was `D:/CodexBuilds/kitchen-physics-main/prototypes/100-restaurant`; its release history identifies `fb9970a6c715aeeee45f906a2a3af51d491f3421`. Earlier September 8 prototypes were found but not selected. `source_manifest.json` records the exact 421 local runtime files before adaptation. The partial-clone Git object for that historical release was unavailable, so these are local source hashes, not a claim of independent commit/blob verification.

The recovered module includes ingredient stock, physical grabbing and cutting, eggs, a free pan, lid, utensils, temperature/material reactions, seasoning, plating, photography, editable recipes, guest reactions and kitchen notes. Licenses and recorded CC0 audio remain alongside their resources. It does not import the old host or overwrite Dear Somewhere's campaign catalog.

## Integration contract

- Walk to the existing food truck and talk to the chef. Required campaign conversations and purchases retain priority. During an ambient visit, choose cooking, the original conversation or leave.
- Cooking opens over the current town scene. The town and courier position remain mounted. It does not consume mail, advance the five-day campaign, or fabricate campaign rewards.
- The original mandatory story recipe remains available. The recovered free kitchen is an additional activity, not a replacement that bypasses that puzzle.
- The current supplied community panorama replaces the old restaurant's dining-room background; existing equipment/work surfaces are retained. No user original is repainted. Final replacement ingredient artwork is pending the user's later delivery.
- The kitchen uses an isolated 2D world at its original 120 Hz / 16-step contract. Closing restores the town's previous physics rate. Existing cooking effects use `SolmereFoley` and follow the game's SFX setting.
- Esc pauses or closes the inner paper. The visible × settles an active shift; leaving returns to the same truck. Keyboard and mouse share the actual controls.
- Data lives beside the selected game save in `<save_basename>_kitchen/`: `cookbook.json`, recipe poster, `letters.json`, `shifts.json`. QA uses an isolated game-save argument and separate APPDATA.
- Guest notes and receipts use temporary-file verification and backup/rename replacement. A failed write keeps the kitchen open; retry uses the same session ID and cannot duplicate the receipt. Revenue is recorded in the kitchen ledger; no nonexistent town wallet is credited.
- Closing ends the current cooking session. Prepared food on the counter is not a resumable world save. Saved recipes, posters and guest notes persist; unsubmitted food and in-memory editing drafts retain the old prototype's session lifetime.
- Chinese authored kitchen content is preserved. English entry, primary controls, ingredient names and principal help text are adapted locally; the old extended guest dialogue and some specialist authoring controls still retain their Chinese source text.

## Review passes (sequential, one agent)

Design: preserve real manipulation and optional leisure; do not hijack mail progression. Implementation: embed original code behind a host boundary and isolated saves. Adversarial QA: test the actual chef routing, root-window input, nested paper closure, failed saves, duplicate exit and reentry. Art: inspect the truck composition and retain source pixels; final ingredient art remains replaceable. Audio: verify recorded assets and bus routing; subjective headphones listening is not implied by automated checks.

## Evidence status

The working evidence directory is `D:/Codex-build-cache/cooking-1206/qa`. Initial attempts are retained: a helper-only 134-check pass missed the ambient chef early return and nested viewport input problem, both found during native inspection. Later integration checks exercise root-window mouse events. The original heat-feedback fixture assumed two frames were at least 100 ms; it now awaits the documented HUD refresh interval. The old cast fixture now loads the same canonical source roster from a repository fixture rather than an out-of-project relative path. The tomato fixture retains and hashes its supplied original JPEG.

Final result counts, native actions, package identity and remote commit must be added only after completion; this document alone is not release acceptance.
