# Supplied Grandma notebook — 2026-12-05

The carried `campaign:notebook` previously opened the generic town journal. It now uses the supplied PSD's closed cover in the backpack and opens its authored two-leaf spread. The general town journal stays available separately. The notebook shows existing obtained evidence only; the related Thursday record stays hidden until acquired. No new story text, answer, save field or progression is introduced.

The private PSD remains unchanged outside the repository. `tools/import_grandma_notebook.py` composites its original groups and crops transparent margins without redrawing or resizing. The two PNGs and source/output hashes are in `assets/authoring/grandma_notebook_20261205/provenance.json`.

## Verification
- Production host: 67 routed input/state checks, zero failures. Chinese/English at 1280, 1920 and 2560 widths; actual GPU frames captured. Evidence ownership, related-clue gating, source aspect ratio, paper-safe text, cross, Escape, keyboard close and unchanged progress checked.
- Existing backpack regression: 40 checks, zero failures.
- Final runtime archive: all 1,743 inventory entries verified after packing. Package checks: 495 content checks, zero failures, 26 walking-contour checks, release executable GPU boot exit 0. See package.json.
- Actual Windows input on the final PCK, using matching Godot 4.7.2 and an isolated QA profile: inspected the rendered notebook; mouse cross returned to the postal scene; mouse backpack opened the bag; clicking the supplied cover reopened the notebook; Escape returned to the scene. This was observed through the computer-use API, distinct from routed engine input tests.
- The initial ordinary export omitted the new script and some raw runtime dependencies. That candidate failed and was replaced. The final build uses explicit export selection plus the repository's complete_runtime_export.py and pack_runtime_inventory.gd pipeline. Failed candidate logs remain locally under D:/Codex-build-cache/Grandma-Notebook-20261205.

## Sequential role review
- UI / Godot: two narrow production-host hooks, standalone read-only notebook view; existing modal lifecycle, localization and paper sound routing reused. New script, textures and provenance are explicit export dependencies. Scoped PASS.
- UX: one backpack click opens the actual object; visible cross, Escape and keyboard close work; no undiscovered clue shown. Scoped PASS. Novice-user observation and gamepad are NOT_ASSESSED.
- Art: compared rendered Chinese and English views with original PSD composites. Pink binding, cream leaves, cover details, transparency and source proportions preserved; no extra backing panel. Scoped PASS; user aesthetic acceptance remains pending.
- QA adversarial pass: missing ownership, unavailable related clue, both languages, repeated opening/closing, progress identity, unchanged generic journal and packaged resources checked. Scoped PASS.
- Sound: existing paper cue is called through the current sound service. No sound assets or mix changed. Dedicated listening review NOT_ASSESSED.

This focused asset integration does not close the historical CORE-BOOK story or assert whole-game acceptance. Studio status/ready/dispatch/impact were inspected; no agents were spawned and no global memory was written. Unrelated collaborator edits were left unstaged.

Local playable: D:/CodexDeliveries/DearSomewhere-GrandmaNotebook-20261205/DearSomewhere.exe. The native preview uses a QA profile and does not replace the user's progress.

## 2026-12-05 · 外婆手记的日杂拼贴

对照十一张参考和旧版实机画面，旧版最明显的问题是多页共用了米色小画片、浅色衬纸和近似的上下距离。翻页后很难从外形分辨这是哪一天。

- 参考 1–3 里，剪下来的轮廓、单块亮色、圆点和手写字共同组织阅读顺序。用在海鸥、蓝外套与火车上，让正文里已经有的短句承担强调。
- 参考 4–7 用接触印样、深浅相对的纸张、花边和前后遮挡关系表现时间。旧歌页把合照放在第一眼能看到的位置，离家页让三段车景停在“但我没有”前面。
- 参考 8 的植物沿长边粘贴，只遮住很小的一截。蓝外套旁的堇菜保留完整花茎，一截胶带就能表现它是夹进本子里的。
- 参考 9–11 的深色纸和局部物件在手写段落间形成停顿。棋摊用了酒红纸和一枚放大的骑士，旧信只留下信背和浅浅的回形针印。末页用广重的雨桥局部、唱片和橙子回到买菜听歌的日常。

古罗马的细节只出现在旧歌页的谱纸边，取自阿波罗与里拉琴的红玉髓戒面。六份新采用的馆藏素材均核对了原始记录，图像地址、原件哈希和裁切用途随游戏致谢分发。
