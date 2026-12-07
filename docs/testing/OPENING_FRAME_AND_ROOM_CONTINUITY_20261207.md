# Opening film, postal rooms and frame continuity

Windows runtime `dc872f003b7cd84c7b9d8e538ebf2ef704d01bd8`. Standalone PCK SHA-256 `0d743fe8d348ce098ca50b3525c4b365889e7e953de63bcee08df6f5fcf33683`. The release template SHA-256 is `d34d36f3be1a6c49c56525ae86469b92e4f417ddf0b43cf00dd80c385c4b0562`.

## The cut the player sees

Both languages use the same shot boundaries. The original right-hand workroom stays visible for “Years later…” and “I tried the window…” / “多年后……”和“窗边、柜台、门旁的椅子……”. Once the second page clears, the movie resumes its supplied wipe. “Back at the old desk…” / “回到旧书桌……” appears on the left-hand first-person counter. The shot continues through the writing hand into the blue title, loading animation and Mossner’s invitation. Clicking the bubble opens the conversation.

In both languages the captured workroom was at source time 13.75 s. The central wipe sample had zero ink opacity. The first visible ink on the counter was at 14.64 s (zh) and 14.63 s (en). The held first-person frame was at 17.02 s. A comparison of the upper scene against decoded frames of both rooms identified the intended room for all eight text-bearing samples. Each language passed 17 actual-render checks. The screenshots used below were captured with the production PCK and the Windows OpenGL renderer.

![Bilingual screenshots of the right-hand workroom and the writing hand at the counter](opening-postal-rooms-20261207.jpg)

## Film and sound

The baseline film contained one isolated warm frame between neighbouring night frames at zero-based index 269 (8.967 s). Only that frame changed. All 626 presentation timestamps and durations, and all 625 other decoded images, matched the preceding film. The unedited original score has SHA-256 `e136d9409704ca09f9bb30f88b0e94752c3f98530fe215827d84df8e08bccc0b`. Its gain follows its own audio clock with a 0.50 s attack and 1.40 s release. The loft pause and the writing-room hold do not restart it.

Run `python tools/check_opening_film.py --ffmpeg <ffmpeg.exe>` to screen the current film for isolated colour jumps. Add `--before <previous-runtime.ogv>` for frame-by-frame decoded checksums and timestamps. For the normal Start route, `tests/opening_postal_rooms.gd` writes the two workroom pages, the wipe, the first counter text, the held counter and the blue title. Run with separate user data and `-- --qa-language=zh --qa-out=<directory>`, then repeat with `en`.

## Scene changes

Short transitions copy the outgoing frame on the GPU. A two-colour position marker confirms it stays upright when the destination is built behind it. The native renderer passed 36 loading and crossfade checks. The title prepares the first toolbar sheets, original paper and portraits over separate frames. On travel, workers decode the original street panoramas, masks and courier poses. Texture upload is spread over frames, with the original poses, alpha treatment and geometry preserved.

Timing-only probes around the street build on this RTX 4050 laptop found that first-entry courier creation fell from 844 ms to 71 ms. The measured synchronous portion of the first postal street build fell from 1,404 ms to 471 ms, and the second, lookout-bound build from 527 ms to 253 ms. These are measurements from the street fix, whose code is identical in this release. They measure scene construction on the test machine.

The source-frame comparison is exact. The game-wide flash screen checks for a large colour excursion that returns to a similar image after one to four drawn frames. It can miss a small local element or a change between samples. Audio checks compare rendered music-bus samples to the supplied recording. Speaker and headphone output remain device-dependent.

## Integrated Windows package

The integrated runtime is `b54e7e960ddad5b960261e39bb2c7b0fa3f9da89` and its PCK SHA-256 is `3dcb5f32e056f0e09a322cfc919c4489609be0f3eb570a8cfcd938a074409cfc`. It includes both the pictured opening and concurrent corrections to the cord hint and fish vendor. The normal Start route, original wipe, blue title and invitation bubble ran again in the integrated pack, once per language. Each returned 17 passes and zero errors. The four screenshots above come from that package; all eight scene comparisons against the original film matched. The individual screenshots, timing records and logs are under `QA/opening-room-check/` beside the integrated EXE.

In 48 kHz music-bus recordings on the opening candidate, all 414 consecutive windows in each language contained signal. The median correlation with the source score was 0.99996 and the largest tracked timing change between windows was 0.02 ms. The English recording completed without engine errors. The Chinese run produced valid audio samples but logged allocation failures under load, so only its audio samples count here. Hardware listening and a universal maximum frame time remain unverified.

During concurrent five-day tests, one English run encountered a truncated isolated QA save on an exhausted volume. A later English run on a different volume ended at a memory allocation failure. Both remain failed runs. The integrated package is tested with one full-playthrough process at a time.

The integrated five-day playthrough passed 1,213 checks in Chinese and 1,229 in English. Each reached the ending and anonymous delivery through the game's input controls on an isolated save. The four accepted route totals are in `QA/release-checks.json` next to the executable. An initial English integrated run with resource errors is retained separately; only the clean rerun counts.

Continuous rendering was sampled on the opening candidate for an additional 35,914 Chinese frames and 8,072 English frames. The Chinese capture was stopped at the last letter to give the integrated five-day run the memory slot. In each capture the only short colour return above the detection threshold showed the photograph appearing in the loft and being put away immediately by the scripted input. The original loft image returned after the close action. Long frames still occurred on this machine under load. The complete functional routes above were separate from these partial rendering traces.
