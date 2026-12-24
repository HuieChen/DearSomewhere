# 24 December · Turning pages and the closing dissolve

## What is on the desk

The four picture sections contain 177 spreads (354 leaves). Each opening pairs four or five prints with one or two of the 210 transparent pieces. The separate cutout tab is a filtered index over these same pieces. There are 1,062 distinct pictures. The text scraps, stamps, player's previous collages and original letter copy have their own stores.

The existing album and its proportions were the visual reference. The opening images remain music at the piano, La revue blanche, the classical portrait and Windrush. Tall accents sit above the edge of a mounted card. Long strips have the width of the leaf. Whole images are used when placed on stationery. The crop belongs to the album thumbnail alone. A transparent hole in an engraving should pass a click to the underlying picture.

207 new plates come from the [Cleveland Museum of Art open access collection](https://www.clevelandart.org/open-access). Each source in sources.json records the object page, attribution, original image URL and digest, CC0 designation, WebP span and digest. The separately indexed art/plates.bin keeps the other two rolls byte-identical. Three older butterfly illustrations stay addressable from saved collages and are excluded from the album and search. There is no new transparency extraction. The catalogue uses the existing signed-off cutouts. No new artwork was generated.

## Reproducing the closing frame

The previous English real-clock replay with instant text on 35fc8017 recorded 423.316 ms at frame 49763. The fifth still, an existing shop image, was already on screen, 23 frames into the dissolve from the writing desk. The interval divides into 15.627 ms before processing, 0.335 ms of processing and 407.354 ms between frame_pre_draw and frame_post_draw. Independent samples continued at roughly 50 ms, with the same 713326655 bytes read and 54637699 bytes written throughout. The six other runs examined had maxima of 21.54 to 34.436 ms across the corresponding first 75 frames. The data localize the wait to rendering. There is no GPU fence trace to identify the exact external cause. The evidence does not establish a disk write or another loading of the shop image.

The old film clock then advanced by as much as 100 ms on the first recovered frame. During the memories and title, a large delta now advances the paper, camera, captions and mix together by one 30 Hz step. Ordinary frame timing, the user's slower reading rate, focus, pause, skip and the authored shot order are preserved. This limits the jump on recovery. A blocked renderer still cannot display a new frame until it returns.

`tests/ending_frame_pacing.gd` mounts the actual reel and measures motion. Its optional `--qa-stall` accelerates the lead-in alone, restores real time at the desk, then holds the 23rd shop render for 407 ms. This is a fault injection test. It is separate from the four normal five-day journeys. The old build failed the movement check (100.000 ms step, opacity change 0.12291). After the fix the step is 33.334 ms or less and opacity change below 0.040 in both languages. Both included pause, resume and skip. The handoff editor test now waits for final_slice.tscn before F5. The old launcher sent F5 after seven seconds while the editor still showed 20% loading. Actual ready time in the repeat was 107.89 s, with child processes 15336 and 10272 both exiting normally. This was a correction to the external QA procedure.

## Verification

- D5, the shared writing desk. The Chinese 1280 × 720 and English 960 × 540 runs of `tests/workshop_mixed_1224.gd` exercised 177 openings apiece, found all 1,062 distinct entries, and checked 340 transparent hit positions in each run. 5,567 checks passed per language. This includes placement, save and reopen, earlier identifiers and exported credit records. All three art rolls also passed the static check. The first pass over exact one-pixel edges had 22 failures per language. The test now probes pixel centres to avoid rounding onto the opposite edge of a rotated thumbnail. After reviewing the first captures we offset poster pairs and put light accents on contrasting mounts. The second run supplied 53 selected screenshots. The same album code serves D1–4, which were not separately captured in this focused run.
- D5 ending. The uninjected 90-frame window in the two new runs peaked at 18.853 ms Chinese and 19.091 ms English. The largest steps of the film clock were 17.159 and 16.724 ms. Each run passed ten checks. The two fault-injected runs also passed ten each. No ending occurs on D1–4.
- The desk input, art selection and motion changes were reviewed separately. Music, ambient assets, voice and the authored text were left intact. The graphics test does not certify audio output. Final integration, full-length bilingual runs and the recipient build are recorded separately by the release team.

## A separate check on the closing walk

On de54431d the normal-speed English direct journey had one 175.394 ms frame, 16.020 seconds after the start of the rolling credits. It was at frame 76958 and was separate from the bookshop dissolve. The interval was 15.932 ms before processing, 0.398 ms processing and 159.064 ms between the rendering notifications. In the same half-second of the other three journeys the longest intervals were 18.090–22.286 ms. The extra plugged-in control peaked at 19.000 ms in that half-second. The prefetch for returning to the menu starts later, at 23.2 seconds. There is no evidence of a repeatable asset load or an exact driver-level cause.

The earlier recovery limit covered memories and the title. It missed the walk, where the same clock drives the street, Anne, the plane, the names and the fade. The optional `--qa-roll-stall` in `tests/ending_frame_pacing.gd` waits for a real walk, restores 1× speed before second 15, then holds rendering for 159 ms at second 16.02. These runs also use `--qa-stall` at the desk dissolve. The measurements below are the largest per-frame changes in the following 15 rendered frames. Motion is in scene units. The delay is injected to test recovery, so these are separate from the full-length playthroughs.

| Game | Language | Clock (ms) | Names (px) | Anne (px) | Failed out of 16 |
| --- | --- | ---: | ---: | ---: | ---: |
| base | en | 100.000 | 8.605 | 11.191 | 3 |
| fixed | en | 33.333 | 2.868 | 3.730 | 0 |
| fixed | zh | 33.333 | 2.868 | 3.730 | 0 |

The fixed test also finishes by pausing, skipping and checking the return to the main menu. The fix only limits how far motion jumps when rendering resumes. It cannot make a blocked renderer display frames during the wait.
