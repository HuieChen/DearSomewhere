# Global audio audit — 2026-12-08

The workbench, record preview and record pressing previously bypassed the game's effects channel. Turning effects to zero left their PCM present in the actual Master mix. They now use `SolmereFoley`, including its existing volume/mute control and transient compressor. The workbench's close recordings are reduced by 6 dB; record preview has 12 dB of playback headroom. The standalone prototypes retain their legacy bus fallback.

Delivery's two randomly selected paper recordings differed by approximately 8.8 dB in the pre-fix engine capture. The denser take now receives the same 9 dB trim already used for page turning; the measured difference in the first post-fix capture was 0.18 dB. Repair uses a separate 2 dB trim because its alternative is the denser paper-slide recording. Generic water contacts use the existing per-take water trims, and the denser tarot placement recording is reduced by 5 dB. No original media was edited or replaced.

## Evidence and limits

All 161 tracked WAV/OGG/MP3 files were decoded in full (1,759.67 seconds), with SHA-256, peak, active RMS, silence and seam measurements. `tools/audit_audio_inventory.py` generates the reproducible inventory and opt-in audition page; it requires numpy and soundfile. Filename-reference hits are hints, not reachability proof: dynamic footsteps and pen banks must not be called unused because literal-name searches miss them. Full-scale samples in four originals remain source diagnostics, not declared audible distortion or something repaired by gain alone.

Windows Godot 4.7.2 used the complete PCK at `D:/CodexDeliveries/DearSomewhere-LetterSeal-478cca45/DearSomewhere.pck` (SHA-256 `fdabecfeac4a9ea4ea6dc15de31f32692da7aa9a9eeef54562f3f7193e8f7e0b`) plus an explicit four-script overlay. Each run has isolated APPDATA/LOCALAPPDATA. Real PCM runs used WASAPI and AudioEffectCapture before Master attenuation, with this process's output reduced to -80 dB. They did not alter Windows volume or another game's audio.

| Check | Result | Boundary |
| --- | --- | --- |
| Before fix, real mixer | 26 checks, 4 failures | Workbench key, record preview and pressing ignore effects-zero; delivery take imbalance |
| After fix, Chinese | 86 checks, 0 failures | Actual mixer plus five day counters × four room/street contexts and retained channel levels |
| After fix, English | 86 checks, 0 failures | Same isolated mixer checks with English studio |
| Cue sweep | 489 checks, 0 failures | 141 indexed runtime excerpts: 64 global takes, 9 footsteps, 28 workbench events, 40 kitchen contacts |
| Current host settings | 27 checks, 0 failures | Headless/Dummy state, settings route, persistence and voice identity |
| Scene transition continuity | 22 checks, 0 failures | Headless/Dummy lifecycle; supplied guitar and ambience voices preserved |
| Shutdown | 40 checks, 0 failures | Owned streams/playbacks released without stopping another owner |
| Recorder recovery | 14 checks, 0 failures | Isolated saved recordings, return/retry and bus cleanup |
| Audio smoke | 95 checks, 0 failures | Decoding, material selection, cooldown, mute and ambient routing |

Evidence root: `D:/Codex-build-cache/audio-audit-1208/`. Retained runs: `before/`, rejected first `sweep/`, corrected `sweep-fixed/`, `after-five-days-zh/`, `after-five-days-en/`, `host-settings/`, `transitions/`, `shutdown/`, `recorder/`, and `smoke/`. The first sweep read metadata after a one-shot player had freed itself. The corrected fixture captures the selected source immediately and deterministically selects every global take instead of assuming random sampling covers all variants. The failed run is not counted as passed.

`sweep-fixed/runtime-cue-excerpts.wav`, its timestamped `verified.json` and `audition.html` provide actual mixed excerpts. Excerpts may omit long tails and are not a complete cooking session or a five-day playthrough. Kitchen behavior remains owned by its ongoing task; this audit does not modify kitchen_audio.gd. Existing raw-image loading warnings were retained; accepted runs contain no SCRIPT ERROR or ERROR lines. Legacy fixtures describe GPU checks in their receipt text; this run's command identity explicitly uses headless, and no GPU acceptance is inferred from that inherited wording.

**Listening is NOT ASSESSED.** The available audio tool returned `audio content omitted because you do not support audio input`. Windows playback, decoding and PCM capture do not constitute subjective listening. Material realism, fatigue across a complete cooking session, musical mood and headphone/speaker balance still need human listening. No native mouse or new visual acceptance is claimed by this audio-only change. The three shared Latest entries remain the unified release owner's responsibility; main publication alone does not mean those executables have changed.

## Sequential responsibility passes

No sub-agents were created; these are sequential passes, not independent reviewers.

| role | basis / observed | criterion results / verdict |
| --- | --- | --- |
| UX/design | Current three-channel settings, physical contacts, supplied opening/guitar | Scoped design PASS; listening NOT_ASSESSED |
| UI/Godot implementation | Four shared audio scripts; legacy standalone fallback | Shared routing and source preservation PASS |
| QA lead | Four pre-fix failures, Master captures, five-day counters, rejected fixture failure | Reproduction/regressions PASS; complete new five-day journey not claimed |
| Art | No image or original sound changes in Git diff | Preservation PASS; no visual redesign |
| Sound designer | Full-file decode, levels, cue capture, lifecycle | Technical checks PASS; material/comfort listening NOT_ASSESSED |
| Producer | Explicit source diff and QA artifacts; existing release owner | Normal main publication and handoff; Latest verification pending owner |

Studio status, ready, dispatch and impact were attempted and rejected with `Studio adapter: Upstream snapshot inventory changed`. No upstream lock, adapter state or completion receipt was falsified. This report does not close the studio story. The user's existing authorization covers the source fixes and available verification.
