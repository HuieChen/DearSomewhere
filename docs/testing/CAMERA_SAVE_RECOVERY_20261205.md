# Camera exposure recovery — 2026-12-05

An accepted exposure could disappear when its PNG write failed. Retrying took a new photograph, and closing during the failed write could close the camera or the application. Camera settings were also read after an asynchronous render, so a changed slider could be recorded as the recipe for an earlier material snapshot.

The camera now retains one processed exposure and its original, location, format and recipe until the primary PNG is saved. The existing shutter/C retries that exposure without another capture or shutter cue. Failed saves keep their short status visible and protect both camera and application close. A successful close retry saves before leaving. A temporary file enters the gallery only after a complete PNG write. Original and sidecar failures retain the existing best-effort warnings; this change does not promise a three-file transaction or survival of a forced process kill.

## Sequential role passes

| Role / execution | Basis and observed result | Verdict |
| --- | --- | --- |
| UX / camera recovery | Existing physical camera and approved print ejection. Retry uses its original shutter, with localized status and tooltip; no new modal or confirmation step. Native C → failure → Esc retains the camera; C after restoring the destination produces one photo. | PASS for this recovery path; novice playtest not assessed |
| Godot implementation / source review | One bounded in-memory exposure, frozen recipe before render yields, gallery publication after rename, and the existing host checkpoint guard. `_develop` geometry and timings are unchanged. | PASS |
| Adversarial QA / current OpenGL engine | Directory blocked by a file, repeated failure, delayed status, actual C input, changed location/format, queued close, backup identity and render-setting race. Baseline 42 checks / 26 failures; candidate 42 / 0. | PASS |
| Art / actual camera window | Original viewfinder, scene, paper, miniature and album remain in place. Native screenshot inspection at the displayed game scale confirmed the status fits and the recovered print opens. No bitmap or layout replacement. | PASS for this scoped change |
| Audio / trigger inspection | One `camera` cue per accepted exposure; retries produce none. Both locales assert the count. No asset or mix changes. | PASS for event behavior; subjective listening NOT_ASSESSED |
| Producer / shared impact | Source based on public main `9963bd1`, preserving collaborators' bag and postal work. Studio status/ready/dispatch/impact cannot load the sparse checkout's missing `assets/faefever_v2/manifest.json`; no studio story is advanced or represented as complete. | NOT_ASSESSED for studio completion |

## Evidence and exact limits

Baseline is the actual `56000ea` PCK, SHA-256 `247383f6e836994de6c55eadf41fcf22b09aa750fc6704999fdb5bef9aaabef5`. Its camera and lab source are unchanged at public `9963bd1`.

Before publication, the production camera source was loaded externally against that PCK's actual resources because the code-only checkout has no art. The host adapter is the unchanged `56000ea` host with only its camera preload redirected to the candidate source. These are candidate integration checks, not a claim that the old PCK contains the fix. Final unified package checks are recorded separately after export.

Evidence root: `C:/Users/22416/Documents/Codex/Deliveries/Interaction-Polish-20261205/QA/`.

| Artifact directory | Result |
| --- | --- |
| `baseline-photo_capture_recovery-043553262` | 42 / 26, expected directory/PNG failures retained |
| `candidate-photo_capture_recovery-043053501` | 42 / 0, no stderr diagnostics |
| `candidate-photo_review_resilience` | Existing album, captions, focus and double-shutter suite: 66 / 0; expected deliberately corrupt-image decoder diagnostics retained |
| `host-adapter-host_photo_save_recovery-043359070` | Chinese failed WM-close → same exposure retry → orderly exit: 10 / 0 |
| `host-adapter-host_photo_save_recovery-043404993` | English same path: 10 / 0 |
| `host-adapter-host_photo_capture_close_20261108-043927290` | Successful capture and repeated WM-close: 6 / 0 |
| `native` | Independent candidate host, real C/Esc/mouse/Alt+F4 input, live camera → blocked save → retained status → recovery → one print → thumbnail inspection → orderly exit. Observed via Computer Use; isolated QA saves. |

Host checks retain pre-existing image-as-resource export warnings; no script or shader errors occurred in the passing candidate runs. The baseline-only overlay attempt did not replace the exported `.gdc`, and a later remap experiment could not resolve the redirected script. Neither overlay run is counted as candidate acceptance. One repeated harness run reused a blocker path and errored; it was stopped, retained, and subsequent run directories were made unique.

The failed full checkout on a nearly full D drive is not a validated source tree. This change uses a separate sparse worktree and preserves that failed checkout and the shared original. No original save, source art or collaborator window was removed. Large final export and Latest synchronization are owned by the existing unified release chat.

## Unified playable verification

Runtime `50d38b7bb18265808d12b84febf624374603251b` is delivered at `C:/Users/22416/Documents/Codex/Deliveries/DearSomewhere-50d38b7/`. This release reuses the verified official EXE and base PCK with the local update archive, mount script and `override.cfg`. All five runtime files belong to the same release; the base PCK alone still contains the earlier camera.

- EXE SHA-256: `d34d36f3be1a6c49c56525ae86469b92e4f417ddf0b43cf00dd80c385c4b0562`.
- Base PCK SHA-256: `247383f6e836994de6c55eadf41fcf22b09aa750fc6704999fdb5bef9aaabef5`.
- `DearSomewhereUpdate.zip` SHA-256: `aa421bba79deee0ee4121fd8042a2fc23b61a21f06c0bce9d4ecc23f6bdede62`.

This window independently recomputed all five hashes in `SOURCE_VERSION.json`, compared the archive's camera text to the public source, and checked the runtime diff selection. The only omitted runtime-tree path is the editor-only shader UID. An independent run against the final mounted archive passed 42 / 0, exit 0, with an empty failure list and the exact `DEAR_UPDATE_LOADED` runtime SHA in `QA/independent-camera/trace.txt`. No candidate camera or host source adapter is used for this final run.

The release window's final receipts were read back: camera 42 / 0, album 66 / 0, Chinese and English failed-close recovery 10 / 0 each, normal capture/close 6 / 0, photo exploration 28 / 0, bag 34 / 0 and package content 493 / 0. Its five-day logs end with Chinese 959 / 0 and English 1035 / 0. Its hardened shutdown fixture uses the later test-only commit `35918db`, which explicitly returns a failing process code if shutdown loses an exposure. Official EXE cold-start input and exit are recorded in `QA/cold-start/receipt.json`. Those release-window executions are distinct from this window's independent 42 checks and earlier native camera operation.

The release was documented on public main `373f58e`. After Latest synchronization, this window independently reread all five runtime files and `SOURCE_VERSION.json` in the delivery and all three Latest directories: zero hash or runtime-identity mismatches. The release window's `QA/shared-launches.json` separately records successful startup from each Latest directory. Subsequent commits in this report change documentation only, so the frozen runtime remains `50d38b7`.
