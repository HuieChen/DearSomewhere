# Kitchen cabinet and burner follow-up

In progress. This records sequential implementation and adversarial evidence;
it is not a native acceptance or publication receipt.

## Direct requirements

The user rejected cabinet deformation as interaction feedback, then asked for
visible animated fire matching the supplied art, water extinguishing a gas
ring, oil poured onto the fire charring the truck in black and white with thick
smoke, the achievement **碳烤餐车**, and a fixed warning on the upper-right window
paper: **不要往火上浇油。** An oil asset should be generated only if none exists.

The actual source already contains `food_truck_20261206/oil.webp` and a separate
`parts.json` entry, plus the `oil` ingredient (240 ml, density .91 g/ml). These
are reused unchanged. There is no generated replacement oil bottle.

## Implementation and design pass

- Hover/focus no longer duplicates or moves either cabinet face. Only a cropped
  sample of the existing handle or open cupboard edge brightens. Hit polygons
  stay fixed. Opening still uses the supplied storage artwork.
- The fixed gas ring uses two flat colours and bounded animated tips. The deep
  pan rests on a physical support aligned with the painted grate; it no longer
  sinks through the ring. Small/medium/high follow the actual heat state.
- Existing finite-volume ballistic water reports contact at the ring. Only
  impact stops the flame and resets the knob; water volume/pigment accounting
  remains in the original runoff model. A short wet interval prevents immediate
  relighting. This is a bounded game simulation, not CFD or a real-world safety
  model.
- With the pan moved aside, the existing bottle can pour onto the actual stove.
  A dispensed portion falls from its nozzle; no extra oil is created. An unlit
  stove or a gesture with oil still in flight grants nothing. On a lit ring,
  actual arriving oil transfers to an accounted fuel pool, flashes, produces a
  broad rising two-tone plume and desaturates the rendered truck.
- The achievement is saved atomically before displaying success. It is deduped
  on repeated triggers and survives reload. Failure stays pending, retries on
  exit and blocks a false successful departure. The kitchen notebook retains
  the earned title; its text follows the selected language.
- The window warning is separate from paged guest preferences and always stays
  on the original paper. No new backing panel was added. Turning off the gas and
  cleaning restores the scene without deleting the achievement.
- Existing recorded wet contact and hot-drop effects follow impact. Actual
  audible/native checks remain pending; no new sound recording or subjective
  listening claim is made by this document.

## Evidence and rejected iterations

Root: `D:/Codex-build-cache/Kitchen-materials-20261207/qa/`.
These runs used the verified b21ae4c8 base PCK plus explicitly mounted current
source and test resources. They are not an unmodified final release.

| Evidence directory | Result and scope |
| --- | --- |
| `test_storage_still_feedback-204601354` | GPU 30/0, both fixed storage outlines at 1280/1920/2560; actual cabinet pixels outside handle/edge remain identical; no hover opening sound |
| `test_truck_burner-204231706` | Rejected: test called ingredient pickup with wrong type and water observation was too early |
| `test_truck_burner-204319223` / `-204353648` | Rejected: fixture left the pan under physics control while asserting a held sink pose; it returned over the stove, correctly shielding oil |
| `test_truck_burner-204428903` | Headless 23/0 controlled contacts; exit resource diagnostics retained |
| `test_truck_burner-204512275` | GPU 32/0; screenshot exposed incomplete desaturation, so no final visual acceptance |
| `test_truck_burner-224851571` | Rejected parse error introduced while adjusting smoke; corrected indentation |
| `test_truck_burner-225001408` | English GPU 33/0; actual scene pixel chroma checked, plus 3 widths, animated small/high fire, finite water, actual oil portions, saved/deduped achievement, failed-write retry |
| `test_truck_burner-225210550` | Chinese GPU 33/0 after real grate alignment; captures inspected |
| `test_fast_pan_place-225254380` | Rejected: changed stove height broke a fast horizontal release into the lower sink |
| `test_fast_pan_place-225412938` | 10/0 after bounded destination handling; original handle input, no release teleport, sink placement/water/aeration and interrupted R return |
| `authored_entry-225552717` | English actual engine entry chain 205/0; three OS focus checks explicitly unassessed, six early-host teardown objects retained |

An earlier production-host native session was normally closed and saved its
actual Master PCM (1,325.024 s, 48 kHz stereo). It proves the invitation pages
actually clicked, not cooking: user desktop activity interrupted the session.
The newer fire, water, oil, achievement and full cooking chain still require
native testing in the final integrated package, with its matching PCM. None of
these candidate commits have been published by this document.

The studio adapter still reports `Upstream snapshot inventory changed`; no
dispatch, finish or independent review was fabricated. Public main must be
normally merged and preserved before final testing and fast-forward push.

## Public integration and actual Windows follow-up

Public `1757212a` was normally merged as `40b68899`, preserving its knife lift,
cut portions, ingredient contact shadows, sink outline, carried sponge and UI
focus work. Finite stain capacity/rinsing were retained for both sponge forms;
the public draw/compression and water-ledger bookkeeping remain. The old green
water wash was not restored over the shared broth surface.

The first complete candidate (`3c876944...`) was rejected at the production
entry: the difference pack omitted `extensions/`, leaving the new postal desk
with an old composer. Source code did not need a duplicate method. The complete
replacement is `DearSomewhere-Kitchen-40b6889-r2`, PCK SHA-256
`5e98ffb943f41a9781e4d89689bf602ed63d82eea76cacce51aea02ef66a0deb`.
All 3,432 packed entries and 148 current source files/remaps were checked;
`composer.fragment_dimensions` is present. Bare-package production host smoke
has no script error. The runner now rejects script errors even when a fixture
prints PASS and exits zero.

The revised package passed mixed-medium 54, hot-oil 12, coloured runoff 65 and
authored-sink 11 checks. These are engine checks, not native acceptance.

Native session `native-material-zh-232608` used that exact PCK without a runtime
overlay. CUA visibly verified all four favour pages, help selection, E entry,
the original right-window warning, actual knob ignition, End selecting high
heat, visible moving flames, and Escape pause. Its actual Master PCM was saved
on normal close: `native-kitchen-mix.wav`, 2,752.128 s, 48 kHz stereo. This is not
subjective listening and does not prove the still-unplayed cooking chain.

Two real mouse drags failed to move the pan. The recorded native coordinates
showed a correct lower-basin target, while release assistance compared it with
ordinary counter height. The follow-up uses each actual support's height and
derives the sink target from the basin floor. `test_fast_pan_place-001537231`
passes 13 checks, including both the earlier horizontal stroke and the actual
downward native stroke, no teleport, real sink water and interrupted R return.
Native retesting of that correction is still required. The live tooltip was
also found stale after changing heat with a key; it now contains static controls,
while the current setting stays on the dial, notice and accessibility name.

## Second native pass, 2026-12-09

The next exact standalone package is runtime `76110a7537eed501ee4b76f251548709173e9130`,
PCK SHA-256 `0ef8d6c49e091ce381a5ed5f4366ce5a52df40930f3e4ddc3a75004dd880bbd6`.
It retains 3,432 entries; the independent source/remap probe passed 148 checks.
The production-host fixture used this PCK with **no runtime overlay**. This is an
editor-engine native fixture, not a claim that the official export template ran
with a script override.

Evidence: `D:/Codex-build-cache/Kitchen-materials-20261207/qa/native-material-zh-002949`.
CUA actually showed the pan moving from its original handle to the lower sink,
water entering the physical pot, a prolonged open tap causing an overflow/power
trip, and recovery. A real oil pour onto the exposed lit ring produced smoke and
the monochrome truck. After switching the heat off, cleanup restored colour;
the notebook displayed the earned achievement. The isolated `achievements.json`
was read back as `charred_truck: true`.

The same session actually placed a carrot on the board, moved it into the pan,
heated it, opened resident orders, entered the physical plate and plated the
carrot. Knife pickup/rest occurred, but **no successful native cut** was observed.
No photograph, recipe save or successful service was completed in this session.
The close was normal; the process and its window are gone. Later desktop
observations showed another chat's game in front, so no scene input was sent to
that mismatched screenshot.

The same-session Master WAV saved successfully: 6,546.048 seconds, 48 kHz,
16-bit stereo. A streaming PCM audit found peak -10.955 dBFS, RMS .021402, and
zero full-scale samples. `pcm-audit.json` and eight short event-adjacent WAVs are
beside it. These establish captured output and timing, **not subjective audition
or isolated-source identification**. The long record is retained; future native
QA records bounded 120-second pieces and logs each stop/save/restart gap instead
of holding hours of PCM in memory.

The native pass found a coloured held oil bottle above the monochrome effect.
The composite now sits above both held objects and material effects. The new
regression samples the actual held oil proxy as well as original room pixels.
English GPU `test_truck_burner-022749571` passes 35 checks with this correction.
This corrected source still needs its final matching package and native follow-up.

Scope remains incomplete: full native cutting/seasoning/lid/stirring/photo/service,
failure recovery, the final integrated Chinese/English package, and consistency
of reused kitchen behaviour on days 2–5 are pending. Neither this candidate nor
the prior native pass is a final publication. The 54/12/65/11 engine results above
were first run on the rejected first `40b6889` container; their kitchen bytes
match r2, but they do not by themselves validate the replacement container.
