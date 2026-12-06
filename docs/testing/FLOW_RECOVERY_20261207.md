# Tool lessons and evening recovery

This pass follows one interaction chain: try a tool, inspect something inside it, return to the same lesson; then inspect upstairs objects, put them away and start the next morning. It preserves the original objects, photographs, dialogue paper, second-night direct pickup, story text and save format.

## Reproduced on f25f7c0

- Bag lesson → real bag → childhood photograph → put away → Esc lost the lesson.
- Tasks → records → photographs and Settings → quit → cancel → close also lost their teaching return.
- Changing rooms while a trial was open called a deferred function with a freed room reference.
- The task and photo buttons in mail records occupied the same rectangle. The task click opened photographs instead.
- Ordinary attic reflections closed with × or Esc without recording that they had been inspected. The bed's refusal was sent to an intentionally hidden status label.

The old-version input log remains at `D:/Codex-build-cache/flow-recovery-1206/before.log`. Its initial fixture also incorrectly treated the first night's photograph as an ordinary object, and used an incomplete synthetic day checkpoint. Those test assumptions were corrected; its aggregate failure count is not used as a before/after success metric.

## Sequential passes

**Design:** preserve the exact lesson after nested inspection. All ordinary-object put-away controls share one saved result. A photograph remains a deliberate collection action: Esc does not collect it. A blocked bed gives a brief Anne thought in the supplied dialogue paper, then focuses the next unread object or the downstairs control.

**Implementation:** the guide follows successive `tree_exited` events until the real modal chain ends. It stores a room instance ID and checks the campaign step, location and scene before restoring. `attic_object_view.gd` commits once before closing; a failed save leaves it open for retry. Closing is deferred beyond the current input dispatch. Focus returns after the modal focus manager has released the room.

**Integration:** cabb34f supplies separate record-page navigation, contextual returns, evening directions and the morning save checkpoint. Its changes are retained, including the target focus after the new bed thought. No edits to camera, recorder, restaurant or letter opening are part of this patch.

**Adversarial QA:** `tests/flow_recovery_20261206.gd` uses real root viewport mouse/key events and isolated saves. It covers nested photos/records/settings, room departure, failed save then same-page retry, ordinary-object Esc/×, explicit photo pickup, exact next-day progression and reload deduplication. `tests/mail_records_evening_input.gd` retains all previous checks and closes the new thought before checking the next object's focus.

**Art/layout:** no art files changed. OpenGL screenshots of the restored 3/9 lesson and the bedside thought were inspected at 1600 × 900. The thought uses the original Anne portrait and paper, without a new panel or decoration.

**Audio:** existing `paper` action is used once on successful put-away. Tests use Dummy audio; subjective sound balance is not claimed.

## Evidence and limits

Evidence directory: `D:/Codex-build-cache/flow-recovery-1206/`.

- Headless merged regression: Chinese 75/0 and English 77/0 before the additional focus assertion. An early focus warning was retained and subsequently repaired.
- OpenGL Chinese regression: 76/0, with `gpu-zh/result.json` and three actual rendered screenshots.
- OpenGL English regression: 78/0 at 1280 × 720, with `gpu-en/result.json`. The English bedside thought and restored lesson were inspected. Both final GPU logs contain no `ERROR`, `SCRIPT ERROR` or focus warning.
- Integrated records/evening input: Chinese 47/0 at 1920 × 1080. All prior return, scroll, keyboard, direct second-night photo and immediate-next-morning reload assertions remain.
- Integrated English records/evening input: 47/0 after preserving public 7e13009 and its attic manuscripts. Unread manuscripts keep their real `AtticSelfLetters` focus target; ordinary object close/save and the bed thought remain.
- Windows mouse: the isolated visible window was opened, and tool lesson → bag → childhood photo → put away was performed. User activity interrupted subsequent input. Native Esc restoration and the attic path are **not** counted as passed by that partial session. `native-visible.log` records the reached states. The saved `native/guide-return.png` is an intermediate bag screenshot, not proof of a returned guide.
- Complete five-day source playthrough on published `eeea6b353dc370087faa6e65c9e7bf106e02957e`: Chinese **1192/0**, English **1206/0**, including the ending and optional unsigned deliveries. Logs: `five-day-final-zh.log` and `five-day-en.log`. Both ran headless with `--fixed-fps 60`, isolated saves, and exited 0 without `ERROR` or `SCRIPT ERROR`. These are engine input checks, not Windows mouse or final-package acceptance.
- Later public `df71f1450003c3269266b8d7059e7d4bc10759d9` was preserved before publishing this receipt. It does not change the tool-return/bed/ordinary-object implementation. Its letter migration/export changes and any subsequent task-paper redesign need their own integrated acceptance; the above full-playthrough counts remain attached to eeea6b3.
- Three shared Latest entries remain owned by the release chat; this pass does not overwrite them. Final-package/native continuation remains explicitly pending with that owner.

The historical CORE-BOOK studio story remains open. `studio.py status`, `ready`, `dispatch` and shared-file `impact` were run; this focused recovery pass does not claim the unrelated historical story's acceptance gates.
