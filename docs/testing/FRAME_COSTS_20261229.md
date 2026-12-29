# Five-day frame costs on 29 December

## How the counts changed

Each version below has two Chinese and two English journeys from new profiles. The timer reads consecutive Godot frame_post_draw signals, including covered transitions, credits and returns. The time before process_frame includes input dispatch and waiting. The second span ends at frame_pre_draw, the third at frame_post_draw. Each interval over 50,000 microseconds is counted once, by its longest span.

| Revision | Intervals | Before process | In process | Drawing | Over 50 ms | Over 100 ms |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 3b62a76d | 340,281 | 46 | 82 | 16 | 144 | 3 |
| 84f95268 | 347,219 | 54 | 67 | 44 | 165 | 0 |
| cf775a08 | 353,539 | 39 | 68 | 49 | 156 | 0 |

The first and third rows differ by 33 more draw-dominant intervals, seven fewer before processing and 14 fewer in processing. The count increased by 12. The rate per ten thousand intervals changed from 4.23 to 4.41. At the first rate the additional 13,258 intervals alone would account for about 5.6 more crossings of the threshold.

In cf775a08, 44 intervals line up with the same eleven actions on all four routes. Of the 49 draw-dominant intervals, 48 keep the same scene label, 45 have under 2 ms in processing, and 46 are followed by a frame shorter than 4 ms. Fifteen occur during the uninterrupted opening. Sampling process counters near the 49 frames found 45 without a write increase and 36 without an increase in either direction. The samples are about 40 ms apart and include cached reads. These signals do not identify which file a process opened or how long the driver queued a frame. The precise GPU or scheduler cause of each isolated delay cannot be reconstructed from these traces.

## What was measured

The instrumented copy uses a shortened diagnostic route and real rendering. Each value is a nested function timing or an individual frame in that diagnostic. The diagnostic does not contribute any of the four release runs.

* The first envelope took about 45–47 ms to construct. Two extra image reads accounted for about 33 and 6 ms. Preparing the flap and cord alongside the outside cut the whole opening action from roughly 69 to 22 ms in the probe. The private text is still revealed by pulling the paper.
* Opening the pop-up first showed the reverse after about 0.47 s. The first paint spent 47 ms touching up edges and making the mip chain. The worker now handles an independent Image. Texture upload, card angle, recording time and the point at which listening counts stay on the game thread. The original and worker results matched for both cutouts down to all mip levels.
* Theo's first portrait cost about 33 ms, including 25 ms obtaining pixels. The initial interaction frame dropped from about 58 to 27 ms. The later transition from conversation to the claim sheet is separate. It followed the conversation checkpoint by two frames. Mounting the counter took about 22 ms and opening the sheet about 15 ms. Keeping a blank surface for the ledger during the conversation reduced the measured post-commit step to about 5 ms.
* The third evening's letters and Maya's manuscript repeatedly allocated a 1256 by 1624 surface as the envelope opened. The viewer now owns at most one reusable fold surface. It removes old ink before writing the next sheet. Stored letters still require the actual pull.
* Closing Maya's letter combined a checked save with about 29 ms rebuilding the counter. Keeping the two unaffected projections reduced the post-commit work to about 2 ms. Pinning the notice took about 21 ms in checked storage alone. Both use the existing serial filing transaction. Rae's first dialogue frame fell from about 58 to 28 ms after the existing idle portrait queue included her.
* The last letter confirmation spent about 18 ms on checked storage before mounting the next step. It now uses the same filing transaction as the two fourth-day actions. The farewell proof previously combined about 17 ms of draft work with 23 ms creating the photograph and controls. A draft is verified before showing the proof. A rejected save leaves the paper editable and the last valid file intact.
* The remaining two recurring actions are the first walk out of the post office and choosing the second anonymous letter on the map after the credits. They are verified alongside the street and map changes in the shared revision.

The readback includes failed writes, retries and duplicate attempts in five_day_state_smoke. The flag --qa-proof-retry in letter_revision_input exercises a failed unsaved clipping, a successful retry and persistence of the full page. Early fixed-rate diagnostics that failed to observe the opening interaction, and a memory-pressure stop, were discarded and retained as diagnostic logs only.

## Player-facing checks and rejected changes

The handwritten Latin face lacked the photo arrows. The first arrow took 17.711 ms to place when the OS needed to find a substitute. On the same letter, using the game's existing WenKai face took 1.518 ms. Both 60 by 46 targets stayed in place. The same proof passed pointer selection, keyboard focus and Enter to go back, 41 checks in each version. The two languages each passed 82 final-letter checks including rejected and retried proof saves at 1280 by 720 and 960 by 540. A separate 500 ms injected delay during a changed draft verified that a close request waited and the reopened file still contained the text and clipping without sending the letter. An earlier probe used the wrong click coordinates and failed to reach the pending save. Only the repeat through the ordinary click helper counts.

The bilingual handling tests passed 66 checks each. The outgoing-mail tests initially required the directions to the Letter Office even inside the correct room. They now check the actual right-room task of inserting Star South's reply in the pink envelope and check the left-room directions separately. The two languages passed 165 checks each. The manuscript tests passed 275 in Chinese and 291 in English, including returning to a saved paragraph, changing languages and turning back. No new gameplay, save fields, dialogue or artwork were introduced here.

The separate overnight trial did not ship. Tracing identified a 31–36 ms paper target allocation when mounting the next day's counter. Reserving two more surfaces during sleep shortened part of the mount but introduced 37–43 ms intervals earlier in the transition. The third night in Chinese rose from a 37.122 to a 79.176 ms peak in this trial. Each of the four control and candidate language checks passed 77 functional assertions. The original timing was kept.

The pop-up card input tests passed 129 checks in each language. After merging the other teams' scripts, the state test passed 4,515 checks, and the English slow-close test repeated the 36 Chinese checks with the same independent disk readback. All tests used isolated profiles. The full-speed acceptance runs use the final Git revision with no test overlays.
