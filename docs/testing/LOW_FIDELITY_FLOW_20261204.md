# Low-fidelity flow alignment — 2026-12-04

The user's hand-drawn low-fidelity diagram is the structural reference for the whole game; only its first delivery loop is drawn in detail. The original JPEG remains outside the repository and unchanged (SHA-256 `bf3b24ef731dd16a2b46f921858d612c7cc6d3afb588b9480bcf2389265d4c1c`). Blank boxes are reusable future mail and place branches, not empty screens or a literal fixed count of letters.

## Diagram to playable route

| Diagram node | Current playable equivalent | Return rule |
| --- | --- | --- |
| Title and opening card | Plain Dear Somewhere cover, opening sequence, postal arrival | Skip/Esc reaches the same saved arrival and Mossner exchange. |
| Postal hub with several envelope branches | Mossner sets incoming envelopes on the left counter. The right worktable resumes the collected letter. Picking up the left counter's magnifier during an unfinished postal inspection opens that letter with the glass already in hand. | Close the letter, change rooms, and return to the same page and recorded marks. The other incoming envelopes can still be picked up individually. |
| Letter close-up | Campaign paper modes for envelope inspection, reading, sorting, repair/sequence and other physical work | × and Esc put the work away without completing it. Progress is saved per step. |
| Town hub with several location branches | Continuous coastal street and map destinations | Exit/return to the post office preserves the current task and time milestone. No blank destination branch is exposed. |
| Resident encounter and task subpanels | Click the person or press E at the current meeting place. A delivery that requires presenting an envelope still starts with the envelope in Anne’s hand. | A deliberate visit to a different resident keeps its own response. Closing returns Anne to the same place. The recipient’s acknowledgement and the saved delivery lead to the receipt. |
| Return to hub and next encounter | The repeated postal → town → resident → postal loop across five days | Night work goes upstairs from the postal right room; sleep starts the next morning. |

Mossner sets Anne’s letter and the two outgoing items on the first morning’s counter. Players choose which envelope to pick up and can carry several errands while exploring. The mayor inquiry, food-truck errand, Xiaoliu’s materials, Xanni’s photo and the evening music card retain their own story prerequisites. Letters entrusted in the street enter play at the encounter. The current daily inventory, permissions and NPC schedule are in [the five-day counter and delivery flow](../柜台到收件人_五日流程.md).

In the ordinary room, each envelope’s outline, handwriting, stamp and clickable area share the tabletop perspective. The larger brass loupe rests between the letters and the telephone. In close-up the original fills the left side and the tool rests at the upper right. The red flyer uses its printed orange pencil alone. No annotation appears alongside it. Registers retain their readable text. A private delivery stays closed unless its recipient or the story allows the seal to be opened. The same decision follows the item into the bag and back to the counter. [Genuine Article, developer description](https://store.steampowered.com/app/5089930/Genuine_Article/)

## Pelican Post reference and adaptation

The [creator's page](https://drewg8.itch.io/pelican-post) describes a recurring rhythm of delivering mail, talking to residents, helping them and discovering interactions around town. The [official Steam demo page](https://store.steampowered.com/app/4803200/Pelican_Post_Demo/) describes three days of deliveries and community encounters. We use that public description as a pacing reference: a clear postal starting point, a short reason to visit a person, a visible local action, and a comfortable route back. This is a design inference from the official descriptions, not a claim to have completed Pelican Post or a plan to copy its town, story or assets.

## Scene identity correction

**Latest correction:** the user explicitly requires characters during dialogue. The earlier removal of both figures was an incorrect interpretation of their scene feedback. Anne and the original transparent Mossner portrait are now restored to the standard dialogue slots, with the notebook leaf in front and the approved two-room painting behind. Replies and language changes retain both characters. See `POSTAL_DIALOGUE_CAST_20261204.md` for the current evidence; the earlier absence assertions below are historical and superseded.

The user marked the clean two-room postal painting as correct and the version with the green-haired figure as wrong. Runtime room art remains `assets/authoring/post_office_20261120/post_office_base_no_clock.png`, with its separate counter foreground. The old figure was supplied as a dialogue portrait through `scripts/rebuild/supplied_character_art.gd`, not baked into this room. The opening also placed a full-height courier portrait over the left half. Both portraits are suppressed for Mossner's postal exchange, leaving the approved room visible behind the dialogue paper. Original source files and provenance remain untouched. The opening render was inspected after the change.

## Verification and limits

- Postal room layout: 48/0 at 1280×720, 1920×1080 and 2560×1440, including right/left passage, cross, Esc and transition interruption (`D:/Codex-build-cache/lowfi-20261204/r10-final/postal/results.json`).
- Opening recovery: 17/0 on packaged source commit `50bda560`, including skip, scene arrival, absence of both old portraits, actual B shortcut, language switch and Continue (`D:/Codex-build-cache/lowfi-20261204/r10-final/arrival.stdout.log`).
- Supplied cast: 93/0, including unchanged original asset hashes, clean Mossner dialogue, Siri's registered street art and a routed grocery encounter. The fixture now tests untimed cast registration, places Anne near the clicked grocer after its direct district jump, then waits for the real approach (`D:/Codex-build-cache/lowfi-20261204/r10-final/cast-fixed/receipt.json`).
- Five-day routed input: 733/0 after the opening portrait cleanup and the epilogue integration (`D:/Codex-build-cache/lowfi-20261204/r6/full-route.stdout.log`), including the day-one loop and the ending. Later collaborators' changes remain separately verified in their own reports; this number is not a claim about those later commits.
- Experience checkpoints: 175/0 for interrupted mail, night clock, second-floor return and Continue (`D:/Codex-build-cache/lowfi-20261204/r6/experience.stdout.log`).
- The Windows package from `50bda560` passed 486/0 actual PCK content assertions, 26/0 packaged walking-contour checks, and a 120-frame release executable GPU boot (`D:/Codex-build-cache/dear-lowfi-20261204-r10/test-results/verify-package-20261204-233450/verification.json`). PCK SHA-256: `da9288c9384136ee90b18d5dd8631055cafa831dc6e5bef84fcae3e324cef652`. Both playable Latest directories were hash-matched to that PCK; the later fixture-only test commit does not alter runtime files.

The route is mechanically traversable, but these are engine-input tests, not a first-player comfort study. The approved postal scene and the rejected green figure are separate decisions. The layout and story still need a human first-player comfort pass after the other ongoing interface and copy changes settle.
