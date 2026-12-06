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

Source acceptance on 2026-12-06:
- Original regression suite: 35 headless and 16 rendered fixtures pass, with no script or engine errors in their final logs. `legacy-headless-final/results.json` and `legacy-gpu-final/results.json` retain each result. Early render failures are retained separately: the bootstrap now waits for the town's startup window override before sampling the original 1600×946 design, and passes a genuine output path as argument 0.
- Integrated town host: 156 assertions pass in headless and rendered Chinese/English runs, including root-window ingredient dragging, release over ×, required chef story/purchase/carried-letter priority, 1280/1600/1920 fit, saved notes, failure/retry and one receipt per session.
- The host's modal focus manager now allows an embedded viewport to own focus. The kitchen uses standard `SubViewportContainer` event routing. The earlier texture-only manual-routing implementation was superseded after the Windows pass; no imported mechanics were weakened to make tests pass.
- Actual Windows mouse, isolated save `qa/cooking-native-final2.json`: chef dialogue → cooking choice → practice → drag tomato to board → draw the knife completely through it (two physical pieces) → pan → medium heat/off → plate both pieces → photograph → enter `餐车番茄练习` → save recipe → Esc closes recipe → Esc pauses → leave → same food-truck street. The resulting cookbook is 138705 bytes and the first shift ledger 245 bytes; town physics returns from 120 Hz to 60 Hz. Screenshots and state receipts are `native-cut.png`, `native-heating.png/json`, `native-cookbook.png` and the isolated save directory. The successful Windows cut required a full stroke through the ingredient; short strokes did not cut.
- English primary heat advice, status and handling hints are translated locally. Original painted text and extended legacy writing/guest content remain as documented above.
- After merging public main through `ecc1239` (including the continuous-cord repair and authored handwritten pagination), the complete five-day input route passes Chinese 1023/0 and English 1032/0. Evidence: `final-five-day-zh/engine.log` and `final-five-day-en/engine.log`. The tested source integration parent is `6acfa8f8b941d81c13ae6c8930800e63ada5764a`; the final follow-up only records acceptance and narrows the kitchen raw-export filter to its data/licence files.
- Export selection covers every kitchen runtime source/data/art/font/audio file. The four module self-tests and storage README are deliberately unselected. This is a selection audit, not a substitute for checking an exported PCK.

After the source pass, the release/recording window exported the same public runtime `4189c1e6bf6d58a21adf845f86bc155e04063cac` into `D:/CodexDeliveries/DearSomewhere-DayOne-Demo-20261206/Windows-4189c1e/`. The independent readback matches EXE SHA-256 `d34d36f3be1a6c49c56525ae86469b92e4f417ddf0b43cf00dd80c385c4b0562` and PCK SHA-256 `647981518b0849e5eabf483d684aef97f7b9de9176589b773e61ed8252442821`. The exporter verified 2524 selected/raw entries.

The actual final PCK passes an independent 156-check kitchen integration fixture, plus Chinese 1023 and English 1032 five-day checks, all with zero failures and no script/engine errors. The fixtures live outside the package and load the game resources from the package, using isolated saves. Kitchen evidence is `D:/Codex-build-cache/cooking-1206/qa/pack-4189c1e/independent.json`; five-day logs are under the delivery's `制作底稿/成品五日复核/zh` and `en`. This supplements rather than relabels the earlier Windows mouse source test. The first-day recording is a separate check still in progress at this report revision.

The new standalone EXE/PCK is available at that exact delivery path. The three older Latest directories have not been updated by this cooking task; their synchronization remains with the release coordinator. The earlier local-source shortcut is still available but depends on the source checkout, Godot and import cache; prefer the new standalone package for this runtime.

## Follow-up: real exit-button dispatch

The final day-one recording revealed `!is_inside_tree()` in `_push_unhandled_input_internal` on leaving the kitchen. It was also present at line 458 in the earlier Windows mouse log; the interaction completed, but that diagnostic was missed in the initial native review. The old 156-check fixture called the exit method directly and did not cover the button's viewport dispatch.

The revised fixture presses and releases the real pause-page and settlement-page exit buttons in both languages. Against the frozen `4189c1e` PCK it reproduces four failures. The adapter now saves synchronously, then defers successful host closure until dispatch finishes, and only closes if it is still the current host modal. Save failure still leaves the session open, and duplicate exit signals remain guarded.

The corrected source passes 166/0 with no script/engine errors (`qa/exit-after-source-2`). The first after-run was invalidated by an empty isolated journey temporary file during storage exhaustion; its errors are retained in `qa/exit-after-source` and are not counted as a pass. A fresh isolated save on C was used for the successful rerun. The release coordinator is validating this small script update on the unchanged base PCK before replacing the existing entry configuration. The base package and the four-failure before evidence remain intact.

## 2026-12-06 · Windows release and the kitchen exit

Runtime `05d5dd6aa20b9b196ad5adc866b386c4478d5974` is available at `D:/CodexDeliveries/DearSomewhere-Kitchen-05d5dd6a/DearSomewhere.exe`. When moving the game, keep the complete directory. The unmodified 4189c1e PCK supplies the game and imported kitchen. The local resource pack replaces the food-truck adapter and its Godot remap. The adapter in the ZIP matches the published source byte for byte.

A fresh Windows process reached the cover and reported the patch SHA from an independent working directory. For the mouse check, an isolated profile opened Xianyu’s invitation. The operator chose to cook, started service, paused, settled the shift and clicked the apron button. The game returned Anne to the same street and wrote one shift entry. The shipped EXE, PCK and update ZIP were used throughout. The setup autoload that positioned Anne was confined to the test directory. The renderer log contained no script or engine errors.

![Closing the kitchen after settlement and returning to Xianyu in the same street](windows_kitchen_exit_20261206.jpg)

| Delivered resource and check | Result |
| --- | --- |
| Mounted update, real pause and settlement button release, both languages, and failed-save retry | 166 checks passed |
| Mounted update, Chinese five-day route | 1,023 checks passed |
| Mounted update, English five-day route | 1,032 checks passed |
| Unchanged base PCK, Chinese and English opening/title pixels | 41 checks passed in each language |
| Unchanged base PCK, loading art, cord crossing, full visible unwind | 35, 53 and 61 checks passed |
| Three shared Latest entry points | Each launched from its own working directory in Windows OpenGL and reported the new SHA. All five runtime file hashes matched. |

The earlier four button-release failures and the viewport diagnostic belong to the 4189c1e base running on its own. The updated code leaves the viewport mounted during dispatch, saves once, and closes after the button event returns. New receipts are beside the playable under `QA/cooking-exit-gpu`, `QA/native-mouse`, `QA/five-days-zh`, `QA/five-days-en` and `QA/latest-verified.json`. Kitchen font, audio and spring-damper license notices are included under `Licenses/Restaurant`. The first-day film has its own recording and review.

| Runtime file | SHA-256 |
| --- | --- |
| DearSomewhere.exe | `d34d36f3be1a6c49c56525ae86469b92e4f417ddf0b43cf00dd80c385c4b0562` |
| DearSomewhere.pck | `647981518b0849e5eabf483d684aef97f7b9de9176589b773e61ed8252442821` |
| DearSomewhereUpdate.zip | `17336a02343bc86905cc8a6f3fe716e077fd31894c9dc3d341f6957b0265a015` |
| dear_update_mount.gd | `97626a29259b45879947a9dfa003eec120200e33dd9f56a1e1f77ceb3ad4b5d6` |
| override.cfg | `83a91b60ef5a57dde5207e0cf160959dc111765150e7dbe12f7e9683694d1736` |
