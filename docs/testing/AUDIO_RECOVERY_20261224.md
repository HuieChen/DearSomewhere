# Windows sound and startup recovery, 24 December 2026

Baseline was 1a89251b. No audio was generated, replaced or downloaded. The Windows output settings, player data and Latest shortcuts were left alone.

## Observed symptom

The running Windows Godot session had no silent driver flag. The application stream reached Windows. In two checks, its session was unmuted at full volume, and there was sustained nonzero signal before the endpoint mixer. The active speakers were muted with their Windows volume at zero. Stored in-game master, ambience, effects and music levels were all 100%. This accounts for silence on that endpoint during the observation. It does not establish what happened on every previous launch.

## Files and playback

- The source audit compared 207 files against the Git tree and checked the import targets. All 153 WAV, 24 OGG, 12 MP3 and 16 embedded WAV resources had samples above −60 dBFS. Of two OGV files, the original contained audio and the runtime film was intentionally video-only. Its separate opening OGG was present. The route check found 188 distinct audio and video paths with no missing targets or export rules. The audit of the preset does not constitute acceptance of a newly exported PCK.
- The title keeps surf and wind. The first 1.2 s of the original surf measured −70.2 dBFS RMS. Starting the settings sample at the cover swell instead measured −31.3 dBFS before the player's own gain. Settings do not launch unrelated music.
- Validate each persistent layer independently. Retry missing layers with a delay, fall back from original recordings to imports, and remember play positions without retaining native voices. Selectively restore interrupted loops. Do not auto-replay an opening, an individual effect or a story recording. Preserve the existing microphone, ending, master mute and close behavior.
- Check the named device on focus, on Test and after a fallback. The default device stays under Windows control. Preserve a temporarily unavailable preference and rebuild the list on demand. Do not claim hardware reconnection based on a simulated device.
- Foreground recordings duck competing sounds only when their own channel is open. The card uses ambience, the recording studio uses effects, and story music uses the music bus. Lighting the wick uses a brief segment of the existing fire recording. Tap, bell and the second metal utensil take keep their attacks with the quiet lead-in skipped.

## Reproduction

Use fresh isolated application data for each native run. Pass `--final-save=user://qa/audio24.json`, `--preferences=user://qa/preferences.json`, and `--qa-out=<empty folder>` after the Godot user-argument separator. Add `--english` for English. Use a physical output driver and inspect both console and engine logs after exit. Do not use a silent driver to infer audibility.

- `tests/audio_startup_recovery.gd` opens the real cover and settings, plays the film then skips, interrupts selected layers, covers mute and focus, and samples the five daily mail desks. It writes meter values, without retaining the music.
- `tests/audio_interrupted_load.gd` deliberately refuses the surf MP3 and first wind load. Expect one warning about wind and a successful delayed recovery alongside continued playback.
- `tests/audio_cue_sweep_20261208.gd --levels-only` exercises the registered variations, footsteps, desk and truck. Sample before isolated Master attenuation. No music reel is created.


## Controlled checks on the first candidate

The isolated Windows checks used the original 1a89251b control and the revised audio on 9740de60. The control reproduced loss of the music and wind after stopping the active layers, and a stopped ocean was still silent after 1.25 seconds. These were induced interruptions. They do not identify a historical device fault.

- The revised startup test passed 54 checks per language. Surface focus passed 78 per language. The shutdown run passed 42 checks. The two ordinary Godot launches returned application peaks of 0.04416 and 0.05078.
- Fault injection recovered the sea and wind with one intentional warning. Other clean checks are kept separate from this negative test.
- The isolated cue sweep passed 615 checks over 177 takes and triggers. It covered 78 common sounds, nine footstep samples, 33 workbench cues and 57 kitchen cues. It measured the effect signals before attenuation on the test Master. Follow-up scenes include the two alternating dialogue turns from f788574f.

## Graphical checks on Windows

The second candidate 8a880f44 includes dialogue and paper feedback from f788574f. The isolated test copy uses the game's main scene, a separate user directory, a QA-only observer and a temporary editor plugin. The observer is excluded from the shipped project. Each editor launch uses the editor's own Play Main Scene command. Match the parent and editor flags against the actual game PID. Sample the running application session on the Windows side and compare it to the engine bus peaks on each day.

These scene checks stage dates in isolated saves and trigger gameplay controls or their connected methods. They test audio routing, timing and continuity. Full real-time story traversal, the physical speaker output and a hardware unplug/replug are outside their scope.


### Follow-up from the first measurements

Three paper gestures pointed into room tone on an 84.8-second recording. The blade sample also started before the scissors moved. Keep the original recordings, with the page sweep starting at 5.63 s, the short lift at 11.80 s, a press at 9.065 s and the scissors at 1.27–1.30 s. Test the peak in the first 180 ms, in addition to the full excerpt. This caught a problem that a test for any nonzero frame missed.

The first external observer accidentally nested the output path twice. That run has no usable cover reading and was discarded. The initial editor observer also mistook an empty status file between launches for completion. A close prompt was cancelled. The observer now waits through status writes. Stage times and application meter timestamps are both rounded to milliseconds before matching. Earlier results on 8a880f44 are excluded from the final matrix.

## Final gameplay coverage

Use the same engine version and an isolated profile with the native Windows audio driver. The checks below are executed by test code in visible game windows. Direct launches start the project. Editor launches start the main scene from one open editor, each time in a new child process. The save folders are isolated from the player. Evidence consists of the launch arguments, application meter readings, engine logs, screenshots and shutdown status.

| Day | Audio checks in addition to mail handling |
| --- | --- |
| 1 | Two dialogue paper turns, opening and refolding the musical card at Arthur's stall |
| 2 | Street ambience, opening the kitchen and triggering the burner sound through its audio component |
| 3 | Entering the writing desk and handling the material folio |
| 4 | Tuning Arthur's radio and checking the selected station |
| 5 | Footsteps at the lookout, Rae's recording with pause and resume, restoring the guitar, entry into the closing music |

The scene route skips the film and checks the music handoff. The second route first lets the film track give way to the letter track, then skips to the office. It also tests a simulated unavailable device, settings previews, mute, focus, interrupted loops, playback priority, a single wick contact, all five desk visits, a held ending and a return to the title. The day changes are staged. A positive Windows application peak is measured upstream of the speaker mute. It does not certify subjective loudness.

The final audio code ea36ef94 was checked in both isolation copies. All 16 files changed relative to the imported base matched the revision byte for byte. The final sweep on this revision exercised 179 actions and variants in 627 checks including two new dialogue turns. The first 180 ms changed as follows in dBFS.

| Action | Before | Revised |
| --- | ---: | ---: |
| Page | −68.7 | −29.9 |
| Lift | −68.7 | −24.3 |
| Press | −69.2 | −25.8 |
| Scissors | −53.1 | −28.2 |

A short measurement can miss a later sound. The chess bell starts about 406 ms into its 2.8 s file. Its full file peak was −9.5 dBFS. The abbreviated sweep was not used to judge the loudness of that bell.

### Eight main scene launches

| Launch | Language | Path | Checks | App peak | Exit |
| --- | --- | --- | ---: | ---: | ---: |
| Direct | en | Handoff | 60 | 0.26913 | 0 |
| Direct | en | Scenes | 211 | 0.23157 | 0 |
| Direct | zh | Handoff | 60 | 0.28857 | 0 |
| Direct | zh | Scenes | 211 | 0.24759 | 0 |
| Editor | en | Handoff | 60 | 0.26907 | 0 |
| Editor | en | Scenes | 211 | 0.18680 | 0 |
| Editor | zh | Handoff | 60 | 0.28848 | 0 |
| Editor | zh | Scenes | 211 | 0.24747 | 0 |

All eight ran on WASAPI using Godot 4.7.2. All 40 daily checks found music, effects, ambience, Master and a nonzero Windows session signal. These results cover the audio revision ea36ef94. Merge b64fe95a retains 5d5bbce7 and the identical audio patch. The shared host also received the other branch's non-audio quickbar and shop edits. The combined cold import and full campaign runs remain separate release checks.

All eight game logs were clear of script errors, warnings and resource leak reports. After the final player had exited, the parent editor unloaded the temporary observer and logged one "Scan thread aborted..." warning from editor/file_system/editor_file_system.cpp on exit. The editor exited with code zero. No game process was still running. This editor warning remains in the local evidence.
