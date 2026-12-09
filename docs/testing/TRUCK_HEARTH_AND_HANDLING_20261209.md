# Food truck counter and gas ring

## Handling

The cookware and the cup project onto the same area of the counter. A carried spatula used to impulse the parked pan just by passing its rim. The native before/after fixture measured 52.49 world pixels of maximum pan displacement on the previous build and 0.00 on this build. The actual mouse journey from the cup and back covered approximately 1,208 world pixels. The two neighbouring utensils stayed at their own homes. Lifting an ingredient ignores the food already on the board or plate and placing it restores its contacts. A supported pan can still be gripped by its painted pixels, lifted off the stove, immersed and returned. Only a settled supported pan latches in place.

## Flame and sound

The gas shader puts soft blue jets at the original painted ports. The cap covers the far-side bases. The grate and cookware retain their depth order while the skillet moves independently. The dial changes burner power, jet height, and the detent sound on the same input. Native images from 1280, 1920 and 2560 pixels wide verified a visible low flame, a larger high flame, and changing flame frames. Water extinguishing, relighting delay and the oil response passed the 37-assertion burner fixture. Interruption handling passed 30 assertions. The recorded effects bus captured a 48 kHz stereo dial sequence.

## Five day checks

Each run entered through the chef invitation and door, crossed the skillet with the spatula, returned it to the cup, lifted the lid and pan, changed the four dial positions with and without the pan, verified feedback and heating, and returned the cookware. These were distinct daily checkpoints.

| Day | Language | Passed | Maximum pan displacement in world pixels |
| --- | --- | ---: | ---: |
| 1 | zh | 95 | 0 |
| 2 | en | 95 | 0 |
| 3 | zh | 95 | 0 |
| 4 | en | 95 | 0 |
| 5 | zh | 95 | 0 |

## Package and limits

The focused Windows package uses runtime commit `3713ef3b9a8a16c3d61c3a3c40f2caedeed816d2` and contains 3,831 verified entries. SHA-256 is `75e120517a7687b693c1152aa8dc2ff8278c7dd6dbcfc643eac451a8c9fe660f`. The five modified runtime resources match the source merged for publication. The Windows executable and matching game data also ran the isolated counter test successfully using the export template. The GIF, stereo recording and executable are in `C:/Users/22416/Documents/Solmere-Deliveries/DearSomewhere-TruckHearth-3713ef3b`.

The original bilingual integration produced three failures around a missed Chinese settlement retry click. The test projected a nested button through the desktop cursor. Sending the same mouse move, press and release through the embedded viewport (also used by the fridge entry check) reached the retry button. The focused Chinese and English settlement replays each passed 41 assertions, including exactly one saved receipt after retry. One earlier full rerun ran out of host memory while loading prepared ingredients. The native Chinese cooking route separately passed 206 assertions. The window-local mouse route at 1920 pixels passed all 95 stove and counter assertions in English. Native combined runs on the shared desktop produced intermittent missed input and missing audio, including utensil storage, lid clicks, detents and water splashes. In a separate English run the pan contact time was recorded while the sound assertion failed. The game deliberately stops foley and releases held gestures when its window loses focus. Repeating the complete bilingual journey offscreen with window-local input passed 404 assertions without competition for desktop focus.
