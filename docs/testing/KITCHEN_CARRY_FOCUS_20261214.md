# Kitchen focus and native meal review, 2026-12-14

The click-carried ingredient no longer chases the mouse after switching to another window. Only the focus-out pointer fallback changes: retain `held_grip.target` while a food object is held. A new in-window mouse event resumes the same item. Existing press-drag cancellation, pending-drop rules, knife release, pour cancellation, force limits, collision shapes and all cameras remain unchanged.

## Package and method

Base: `D:/CodexDeliveries/DearSomewhere-TruckLayout-71dab49b`, source `71dab49bc768af091ad3eb107505377716c7b282`, update SHA-256 `f1a71d2508ade158dba6ed2d01d44def18fcdc810e10814b5d02d159d5e4151c`. All 227 ZIP entries passed CRC, and effective world source was read back. The isolated candidate changes only the focus handler in that world script:

- Before world SHA-256: `8981a5a68add54f51604ca6162d10b4b7f592b2a4c2c41b8da8406fc76ceaee4`.
- After world SHA-256: `d15cf3ef3f5e94fdadfd666d5a1cfce61a9a8a56ff1a40f9df88ccfb003a0bd7`.
- Candidate update SHA-256: `7f4bef8dac7b798898627dbd0eb2b371c81127ae08c68fb901922dce9e2543f4`.

Evidence root: `C:/Users/22416/.codex/visualizations/2026/12/07/01a25119-0f74-7313-8605-168f1043b506/cookery-live-1214/`. Isolated APPDATA/LOCALAPPDATA and source hardlinks were used; all original five delivery files were verified unchanged after exit. No videos were recorded. UI input was through the documented Sky Windows interface, not engine input dispatch. The fixtures set only an isolated day-one midday street checkpoint before native play. This is model-operated OS input, not an independent human participant or a new-game five-day playthrough.

## Sequential passes

Design: keep the physical hand and a visible food object consistent across focus changes. The existing Little Chef operation mapping in `design/ux/food_truck/reference_matrix.md` supplies the return-and-retry principle; no asset or code from that game was copied. This fix is supported by the regression below, not by an unobserved claim about another game's implementation.

Implementation: the focus-out notification retains the last wrist target instead of requesting the outside application's pointer. It introduces no teleport, pointer warp, widened hit region, alternative physics or special-case success.

Adversarial engine test: `tests/kitchen_carry_focus.gd` moves only an isolated viewport's simulated pointer while world input is disabled. The original package fails 3 of 12 checks: after focus loss its target changes from `(815,592)` to `(1138.889,756)` and the carried carrot moves to `(1102.71,737.6894)` in approximately 250 ms. The candidate passes all 12, retains both target and food at `(815,592)`, resumes on fresh input, places the same food on the board and still cancels an active press-drag. This test is engine-routed and does not count as native gameplay. Raw baseline and candidate reports: `focus-baseline-71-v1/focus-result.json` and `focus-fixed-71-v1/focus-result.json`.

Native English: `native-en-71-focus-v1`. Accepted Chenyuan's hot-food request; took a carrot from the fridge, set it on the board, opened the independent overhead board and cut it; sent the same pieces to the pan; selected and cut mushroom from the ingredient shelf; added it to the pan; handled oil, low heat, two stir swipes, heat-off, plating and an actual plate drag; photographed/served and reached the guest response. An accidental soap pickup was discarded through the cleanup tab; it is absent from the final dish. The oil was overpoured during this operator's recovery, and the guest correctly responded “Too much seasoning. I can't taste what's underneath.” It is a completed meal route, not an ideal recipe or a full quality pass. Raw input has 64 mouse button events. Final dish: four cut food portions plus six oil portions, all `cooked=1`, `raw_count=0`, `burnt=false`, `weirdness=0`. Internal dish `quality=0.9` is not represented as the guest's score.

Native Chinese: `native-zh-71-focus-v1`. Took mushroom from its fridge shelf, set it on the board, cut it in overhead view, sent both pieces to the pan, selected medium heat, swiped across the food, observed changed colour/shrinkage, switched off with the focused dial's Home key, plated both pieces, served and reached the positive hot-meal response. Raw input has 38 mouse button events. Final dish has two cut mushroom pieces, `cooked=1`, `raw_count=0`, `burnt=false`, `weirdness=0`. Both processes exited 0. The reservation was released before handing the engine to cooking's short EXE check and then postal QA.

Art inspection: normal room composition and proportions stayed unchanged when opening/closing the overhead views. The overhead board and skillet are separate authored views. Mushroom cut geometry remained visible through cooking and plating, with darker, smaller cooked surfaces. The final plate preserves its ceramic perspective. The isolated test does not establish that every prop or ingredient has a correct real-world scale.

Audio: the native master-bus WAVs and unmodified PCM excerpts are retained. This window's audio tool reported unsupported input, so this report makes no listening claim. Paths and event times were sent to the existing audio specialist for offline listening; signal presence is not substituted for hearing.

## Visual evidence and exclusions

The Chinese JPGs `02-native-mushroom-cut.jpg`, `03-native-mushroom-cooked.jpg`, `04-native-mushroom-plated.jpg`, `05-native-dish-showcase.jpg`, and `06-native-positive-reaction.jpg` were saved inline from the displayed native screenshot bytes and individually viewed afterward. They show the actual cut, cooked state, plate, completed dish and guest response.

English `01-overhead-cut.jpg` is valid. A retained JavaScript helper closed over an earlier screenshot binding; later English labeled captures have identical hashes and are excluded in `screenshot-exclusions.json`. The actual English operation images remain in tool results, and raw input/dish state prove the route, but those stale JPGs are not stage evidence. The earlier b836 attempt's `07-carrot-board.jpg` captured another foreground application and is separately excluded. No stale frame is relabeled as an actual new screenshot.

## Still open and assigned

- Same mushroom selected from the ingredient shelf appeared about half the size of the fridge version on the same overhead board. This is a source-route issue, not proven to be a locale issue. The portions owner was given both actual routes; that newer fix is outside this tested candidate.
- English seasoning-at-rim help appeared as a Chinese concatenated string. Exact text and the actual route were handed to the local-words owner.
- Pan-view swipes increased `stir_work` by about 0.1667 per swipe, but food displacement/tool visibility was weak. This report does not certify the swipes as the same actual spatula contact path. The pan-view owner must improve and recheck that feedback.
- This scoped review covers day-one free cooking in two languages and the shared focus handler. Days 2–5 free kitchens, second-day authored recipe trial, long-run stability and a whole-game fresh save were not replayed on this candidate. Previously tested second-day camera changes remain present in b836; their earlier acceptance is recorded separately.

The focus fix is ready for integration. Remaining view, scale, translation and stir-feedback work must be checked on a subsequent unified package; these native results do not accept unrelated later changes.

## Unified package readback and normal startup

The publisher's subsequent unified candidate `C:/Users/22416/Documents/Codex/Deliveries/DearSomewhere-Mailround-ea339b08` contains the published focus fix. Source `ea339b08de5db35a5ff159cf869eaad0b5827451`, update SHA-256 `d9f09e16629ab8edeafb771902ec57463bb046770238e13b20395a31317664c4`, PCK SHA-256 `3b4e92537a017cb39e5e97ae697d97639a4e87773adf53c68aadf221719a9ea0`. Its entire world script has the same `d15cf3ef…a0bd7` hash as the two native meals. Forty common kitchen members match byte-for-byte after source newline normalization. All compared remap targets still point to the same source resources. The local-words source difference is the separately accepted Saturday name. This comparison does not claim every base-pack member or unrelated new scene was replayed.

A separate normal production launch used no script driver, no QA autoload and isolated APPDATA/LOCALAPPDATA. The actual cover was observed after activating the intended game window, then closed with its native system close button. Exit was 0; mount marker matched the exact source/update above; all five delivery files remained unchanged; no script errors or warnings appeared. The process lasted 59.14 seconds, including obtaining the correct foreground capture, and is not represented as a 20-second load/performance measurement. Proof and exact cover JPG: `cookery-live-1214/unified-ea339b08-startup/boot.json` and `normal-cover.jpg` under the evidence root. The earlier dedicated clean-focus folder remains an unused diagnostic artifact, not a second Latest release. The three Latest entries are still owned by the release window.

The existing audio specialist separately listened to unmodified excerpts from the native recordings. Its model listening report is `C:/Users/22416/.codex/visualizations/2026/12/03/01a23cfe-19b4-7a72-9118-806b9311940f/postmark/glide14/cookery-71-focus-listening.md`. It heard a repeating oil-pour start around a 6.125-second period, weak Chinese stir contact under continuous frying, and a longer Chinese post-shutoff sizzle. Residual heat, oil and food differ, so continued sizzle is not itself proof of a playback bug. These observations were assigned to cooking/audio owners; they are not marked fixed here. The specialist heard no obvious clipping in its selected intervals, not the full recordings or real hardware. This does not change this window's explicit lack of direct audio-input capability.
