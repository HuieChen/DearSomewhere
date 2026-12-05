# First letter: winding, legibility and paper controls — 2026-12-05

This is a scoped revision of Grandma's first letter, the magnifier focus treatment and the cover Exit tag. It does not declare the whole game or the historical CORE-BOOK story complete.

## Design and implementation passes

- The visible loose cord now follows the pointer in envelope coordinates. Clockwise winding around the lower paper fastener removes the loop; reverse motion puts it back. Releasing partway keeps the end available for the next grip. Clicking or pulling straight does not unlock the envelope.
- The centre of the fastener is not a shortcut. A segment that crosses it rolls back winding earned during that grip but immediately accepts subsequent valid movement. This replaces an early angular-jump rejection that could strand the grip at an obsolete angle after a fast drag. Collaborator `a4e4c4e` also keeps the taut end responsive beyond its physical length, lets the last short arc slip clear on a deliberate outward pull, and returns an offscreen loose end within reach; these later changes are preserved. The original supplied envelope, open-envelope and paper images are unchanged.
- Cord rendering samples the original extracted fibres, restores the narrow old cord footprint using adjacent pixels from the original paper, and redraws the paper fasteners above it. The old footprint and button-edge remnants no longer remain as dotted lines behind the moving cord.
- Keyboard access uses the same winding state: focus the cord, Right turns clockwise, Left reverses, Enter releases only a fully unwound cord. Escape returns to the desk without opening an unfinished envelope. Saved open-envelope and folded-paper states still resume correctly.
- Grandma's Chinese letter uses upstream Xiaolai 3.126 at 26 px with 3 px line separation. The glyph 候 in 时候 is distinguishable; the source text already used the correct character and was preserved verbatim. English keeps Caveat, at 25 px with 3 px separation so the complete two-page letter fits. Folio counters cannot wrap into the bottom edge.
- The magnifier's focus underline is removed. A small change of brightness keeps keyboard focus visible. The cover's translated Exit lettering mask now follows the tag's slope, preserving its lower bevel instead of creating a rectangular notch.

## Adversarial QA and native interaction

Godot 4.7.2, Compatibility renderer, isolated APPDATA and save paths under `user://qa/`; no player save was used. After rebasing onto collaborator main, the merged source passed:

| Run | Checks | Result |
| --- | ---: | --- |
| `cord_unwind_input.gd` | 45 | Click, straight drag, wrong direction, rocking, centre-crossing shortcuts, fast recovery, partial release/regrab, reverse, focus loss, correct completion, taut-end final pull, keyboard; three scales |
| `first_letter_seal_input.gd`, Chinese | 44 | Real opening/hand-off, taking Anne's envelope, winding, cancel/reentry, extraction, folding, complete text, notebook grant |
| `first_letter_seal_input.gd`, English | 47 | Same chain plus keyboard winding/extraction/folding |
| `letter_readability_input.gd` | 72 | Both languages, both pages, 1280×720 / 1920×1080 / 2560×1440, exact source text, glyph coverage, complete lines, folio bounds, Escape |

Native Windows input was also exercised in the uniquely titled `Dear Somewhere letter feedback QA (DEBUG)` window. At a 1280×720 client size (856×511 captured desktop coordinates), the pointer took the original right-hand end around the lower fastener clockwise in ten separately released/regripped segments. The final segment from approximately (334,213) to (374,196), followed by mouse release, opened the flap. Dragging (374,195) up to (374,124) extracted a folded sheet; dragging its top downward unfolded it. The next-page arrow exposed Grandma's complete signature; Escape returned to the postal counter. The window was then closed. These are observations of real OS mouse input, not direct method calls.

Accepted visual evidence is in [the evidence directory](evidence/letter_feedback_20261205/). Automated logs and rejected iterations remain in the isolated local checkout `C:/Users/22416/AppData/Local/Temp/dear-letter-feedback-1205/`.

## Art and audio passes

The user rejected Long Cang's cursive readability, especially 候. A Marker font trial was also rejected internally for its printed appearance and page overflow. Xiaolai was checked on both full pages; all supplied wording, the original sheet texture and the two-page order remain. Official upstream source and OFL notice accompany the font in `assets/fonts/grandma_20261205/`. Font SHA-256: `e2f68daf0e72777a8cf58bc83de1b98634b251e537ddbfca24b0ae50d1802da2`.

The full first-letter input tests verify exactly one `cord_friction` followed by one `cord_release` for successful opening, with no click bypass. This is event-chain evidence, not a claim of human listening approval. Existing paper/extraction sounds remain in use.

Earlier rejected results include missing imports after checkout isolation, English text overflow at 28 px, the source-footprint ghost lines, and the fast-drag angular lock. They were corrected and their affected tests rerun. An initial native session was obscured by concurrent desktop activity; that partial session was not counted as complete. A fresh unobscured session performed the full mouse chain described above.

## Publication and integration

The raw `Xiaolai-Regular.ttf` (22,220,806 bytes), OFL notice and provenance are included by `tools/refresh_export_selection.py` and `export_presets.cfg`; the font is loaded from raw bytes, so the final package must retain this path. Preserve collaborator opening, postal scene, accurate Zhou Xiaoliu pen hotspot and physical mail actions when integrating.

Normal player route: Start → finish/skip opening → click Mossner's speech bubble → finish hand-off → take Anne's own envelope on the counter → grab the loose end to the right of the upper fastener → move clockwise around the lower fastener → release → pull paper upward → unfold downward. For an isolated direct visual fixture use `tests/letter_feedback_review.gd -- --native` with a separate APPDATA; `--english` selects English.

The combined release was completed at runtime `d0fea41cfbc046e36c8d786606900f6c4e705e9b`, in `C:/Users/22416/Documents/Codex/Deliveries/DearSomewhere-d0fea41/`. Independent readback matched all five release files and the eight changed ZIP resources (including the exact font bytes). Update ZIP SHA-256: `02004cc11ea1a91c1796efc423857bce4da0efbb3d51b83819fd86afb6687776`; base PCK: `247383f6e836994de6c55eadf41fcf22b09aa750fc6704999fdb5bef9aaabef5`.

The release coordinator additionally exercised the shipping EXE with native mouse input in both languages: partial/reverse winding and regrips, valid opening, extraction, unfolding, both pages and Grandma's signature. The packaged five-day route passed Chinese 991 / English 1007 checks. Its observations and screenshots are under the release's `QA/independent-native-and-five-days.json` and `QA/native-play-{zh,en}/`; these were reviewed as the coordinator's independent evidence, not represented as this window's own input. The three Latest entries were then independently rehashed here (15 actual files plus three manifests); all match the frozen runtime. Local readback receipts are included beside this report's visual evidence.

Studio status/ready/dispatch and shared-file impact were inspected sequentially. The historical `studio.py finish --chain book` correctly remains NOT_COMPLETE because its independent book criteria and review records are outside this repair; no production story or global acceptance was marked complete.
