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
