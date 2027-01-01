# Sharing Week · reading and making

## Reading desk

Add `scripts/sharing/library.gd` to a 1600 × 900 overlay, then call
`setup(host, english, key, saved)`. Use one snapshot per key in `sharing_week.books`.
The `changed(data)` signal carries only that item's persistent values.
Connect `cue(kind)` to the existing audio feedback and remove the overlay on
`closed`. Route a host-level back action to `request_close()`. A held page is
released first, an enlarged illustration lowers first, and the playing deck
fades before it closes. The reading copies do not change the parcel ledger.

| Key | Printed contents per locale | Interactions |
| --- | --- | --- |
| fables | 12 pages, including four complete tales | Select a chapter, turn by edge or keys, inspect each plate and its credit |
| fashion | 16 pages, including six pairs of flat lays | Inspect a garment and return. Rae's one insert is on the second spread |
| food | 16 pages, including six recipes | Read three supplied recipe cards, the restaurant's bilingual starter and two dishes using its ingredients. The salt note stays with recipe four |
| records | One shop register | Select a track, play, pause, lift the needle, drag, stop, or choose another side |

The three books use the bookshop's binding, textured stock, page-turn mesh,
museum archive and reading type. Pagination, fitting and paragraph breaks are
evaluated for each language. A movable bookmark is separate from the last
settled spread. Dragging back by at least 24 canvas units after a pull cancels
the gesture. A change of focus or loss of the held button cancels as well.

For the register, inject `day`, `theo_seen`, `remaining` and `sorted` from
actual campaign state on every open. The public programme begins on day three.
The slip uses the existing task paper. The day-four sleeve line requires the
actual count or confirmed P05 completion. Theo's note requires N16. The shop
remembers up to four distinct archive IDs that actually advanced during
playback that day. Browsing alone makes no entry. Nothing starts automatically.
The deck uses the existing shop controls, original centre scans and the four
Sharing Week jackets with paper inner sleeve. The host supplies
`sound.focus_story_recording`; the local player uses `SolmereMusic` and never
writes volume settings. No music is required for a puzzle.

## Workbench

The seated story host supplies a synchronous
`sharing_copy(id: String, print_copy: String) -> bool` when the bag can accept
work. It is responsible for checking the day, issuing the ticket and rolling
back if the campaign write fails. Without that callback there is no printing
entry. The existing desk draws and saves a separate original under
`sharing_print` in its own document. The personal letter stays in `draft`.
It has a separate undo/redo stack and opens as usual next time. The editor
does not copy an envelope, a recipient, a private page, a stored letter,
a resident's words, an archive entry, a photograph or a job into a print.

1. At the seated writing desk, select 分享周 / Sharing Week. Use the existing
   folio, drawing tools or writing tools on the separate sheet.
2. Choose 看看这一页 / Review this page. A folio clipping enables C06,
   ink enables C10 and typed text enables C15. Tape by itself is insufficient.
3. Select the intended copy type. Inspect the actual page image and confirm
   it contains no names, addresses or private information. Handwritten or
   typed free text is reviewed by the player, not automatically classified.
4. Cancel to keep editing, or put the copy into the bag. A declined write
   keeps the proof open for retry. Adding to the bag does not pack, dispatch,
   upload or claim receipt of anything.
5. A print contains a single 400 × 562 RGB WebP from the paper's own
   subviewport. It carries a version and type tag plus SHA-256 over the tag
   and payload. The packet is limited to 131072 characters. Invalid type,
   dimensions, metadata chunks, corruption and trailing data are rejected
   before texture creation. The checksum detects corruption, not authorship.
   Use `atelier.gd::valid` when admitting or checking the ticket and
   `atelier.gd::texture` to display its immutable image.

## Sources reviewed on 2027-01-02

**Fables.** The story selection follows the [1912 edition](https://www.gutenberg.org/ebooks/11339)
and its [text](https://www.gutenberg.org/cache/epub/11339/pg11339-images.html).
The English and Chinese pages are newly written complete retellings of
*The Prophet*, *The Rogue and the Oracle*, *The Traveller and Fortune* and
*The Farmer and Fortune*. The fourth tale replaces *The Impostor*, which
relies on the sale of enslaved people. The copyright spread credits Aesop and
the 1912 English translator V. S. Vernon Jones. A facsimile or verbatim English
edition is outstanding. No modern translation or contemporary magazine scan
is included. See the [territorial use guidance](https://www.gutenberg.org/policy/permission.html)
before introducing an original edition in another distribution territory.

**Pictures.** All four museum illustrations were already in the game's
bookshop. Their local catalogue records the artist, title, source, CC0 status
and SHA-256. The reader displays those credits and the existing loader checks
each JPEG. The [Cleveland Museum of Art](https://www.clevelandart.org/open-access)
catalogues [The Street](https://www.clevelandart.org/art/1936.547),
[Birds Gather under the Spring Willow](https://www.clevelandart.org/art/1974.31),
[A By-Road in Tipperary](https://www.clevelandart.org/art/1947.400) and
[Spring and Autumn Farming](https://www.clevelandart.org/art/2012.72.1).
No historical book illustrations were imported.

**Fashion and food.** The fashion booklet uses only the project's Sharing Week
atlas. [Commons](https://commons.wikimedia.org/wiki/File:Late_2000s_fashion.jpg)
and [The Met](https://www.metmuseum.org/hubs/open-access) were research leads.
No complete redistributable commercial magazine was established. The featured
objects and the in-game ingredients require no photo of a real person or
branded magazine. Kitchen page four reads `recipe_method.gd::starter` directly.

**Recordings.** Local catalogue entries in `assets/record_library/records.json`
supply titles, performers, durations, original URLs, label scans, item rights
links, byte ranges and digests. The code reads only the existing banks. No
music, sample or scan was fetched, generated, arranged or embedded anew.

| Library of Congress item | Artist | Duration in seconds | Existing catalogue |
| --- | --- | --- | --- |
| [Rainy day blues](https://www.loc.gov/item/jukebox-32102/) | Joseph C. Smith's Orchestra | 163.95 | [Blues](https://citizen-dj.labs.loc.gov/loc-jukebox-blues/use/) |
| [Railroad blues](https://www.loc.gov/item/jukebox-38055/) | Benson Orchestra of Chicago | 179.98 | [Blues](https://citizen-dj.labs.loc.gov/loc-jukebox-blues/use/) |
| [At the jazz band ball](https://www.loc.gov/item/jukebox-28219/) | Original Dixieland Jazz Band | 160.94 | [Jazz](https://citizen-dj.labs.loc.gov/loc-jukebox-jazz/use/) |
| [Auld lang syne](https://www.loc.gov/item/jukebox-41411/) | William H. Reitz | 154.67 | [Popular](https://citizen-dj.labs.loc.gov/loc-jukebox-popular/use/) |

These are historical staff picks with a friendship selection. The R&B notice
is the supplied public event announcement. No contemporary R&B, soul or
neo-soul master has been inserted. The [US archive guidance](https://citizen-dj.labs.loc.gov/public-domain-2022/)
is territory-specific. A worldwide commercial clearance for recordings,
compositions or packaging is not asserted. No reference song or artwork is
reconstructed.

## Reproducible checks

From the checkout run
`python -B tests/sharing_library_audit.py --assets <full-project-root> --brief ../brief/MASTER_PROMPT.md`.
This read-only check verified both languages, spread counts, exact supplied
fashion captions and ingredient methods, four CC0 plate hashes, four Ogg
sections and four label JPEG sections. The final Ogg granule divided by the
actual sample rate matched the stored seconds within 0.01 s in every case.
The command emits the hashes and links for the checked copies. It also
checks all 22 reader regions against the dimensions stored in the four
corresponding PNG headers for the clothes, covers and record sleeves.

Run the separate state integration check with
`godot --headless --audio-driver Dummy --path <project> --script res://tests/sharing_flow.gd -- --qa-out=<absolute-scratch-path>`.
This writes to a fresh directory outside player data. It submits ordinary
campaign steps through the state API for three journeys, a new journey with
no personal extras, a classic save and a new journey with extras. It uses
the production puzzle solvers, postal ledger, night transition, chapter
selection and disk reader. The opening handover and last notebook page
stand in for the corresponding GUI actions. This covers the state machine
only. It does not time the five-day gameplay or operate the live GUI.

The Godot tests are separate from the offline audit. Use an isolated
graphical QA directory with Dummy audio, never a player save. Both tests
accept `--qa-out=<directory>` after the engine argument separator for PNGs.
Use `--lang=zh` or `--lang=en` for one language per run. Without the
language argument both graphical tests exercise both locales.

- `tests/sharing_library.gd` exercises translated spreads, visible lines,
  drag reversal, bookmark and zoom recovery, real record playback progress,
  seeking, history, day changes, cue focus, and closing.
- `tests/sharing_atelier.gd` requires an empty desk directory. It checks
  both languages, all three copy types, cancellation, rejection and retry,
  independent editing, cold reopening, wrong-ticket rejection, and remaining
  in the bag until separately packed.

At handoff, the implementation checks above were offline only. The graphical
tests, editor import, audio behaviour and full bilingual campaign acceptance
require the coordinated engine run.
