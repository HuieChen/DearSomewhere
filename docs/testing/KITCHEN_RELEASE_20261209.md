# Kitchen release acceptance — 2026-12-09

Runtime: `7c42d12f1da6dc0d95334db4676e0787eeee8092` (public main through `a33c8c90` preserved).
Complete Windows package: `C:/Users/22416/Documents/Codex/Deliveries/DearSomewhere-Kitchen-be1e4a30/`.
PCK SHA-256: `77a23e12e6f132becf2df8bc692572113062613c3feaf8150d17544d391c870a`.
EXE SHA-256: `d34d36f3be1a6c49c56525ae86469b92e4f417ddf0b43cf00dd80c385c4b0562`.
The directory name is the audio-fix parent; SOURCE_VERSION.json identifies the exact later merge. It is a standalone EXE/PCK, with no update ZIP or runtime patch. All 3,509 packed entries were read back. Subsequent tests/documents do not change runtime bytes. Latest entry publication belongs to the unified release chat.

## Result and remaining human review

All 34 exact-PCK gates passed. The 2,997 assertions include 230 source identities and the explicit 91/37-check verbose repeats; they are not 2,997 unique mechanics. The final runner rejects any SCRIPT ERROR or ERROR, including exit resources. Final reruns contain none. Generic Image.load_from_file warnings remain visible: the raw image bytes and imported targets are included and the actual frames were inspected. Earlier rejected attempts remain in QA/final-package-checks.json.

Human headphone audition and first-time-player comfort remain unverified. Native mouse-wheel photo scaling/Undo passed. Two OS corner-handle drags did not grab and are not counted as native passes; exact engine pointer scale/release/Undo passes four checks. No subjective listening or independent review is fabricated.

## Implemented behaviour

- Keep the supplied truck/cast/food art. Cupboard feedback stays on its painted handle; no cabinet deformation. The burner follows its actual authored ring, with one blue two-tone animated flame. The physical upper-right note is localized.
- State-specific recorded food/tool/liquid contacts; covered-pan attenuation; continuous low/high gas envelope; bounded native PCM recording; proper loop frame bounds. Pure cold oil does not fake moisture-driven frying.
- Finite water/oil/colour transfer, cold-tap aeration versus heat-driven boiling, batch pigment budgets, proportional dilution/drain/serving, real hot-oil splatter, finite grease pickup/rinsing and recovery after flooding.
- Actual liquid contact extinguishes the ring or, for oil on exposed fire, chars the truck and held object, emits smoke and persists the achievement. Cold/covered/missed oil cannot unlock it. Heat-off cleanup restores colour without removing the achievement.
- Physical pan/lid/rack/knife/spatula/plate controls, actual batch cutting, original food photos, editable/savable recipes and real resident tasting/settlement. Xianyu asks for help over the new game card; supplied normal/chibi art uses the same expression beat. Story conversations retain priority.
- One Escape owner per mounted kitchen; cancellation releases the current gesture and the next Escape opens Pause. Old mouse release cannot pour or open a new modal. Saved ledger failures retry in the same kitchen.
- Correct physical framebuffer rendering and input projection through 1280–3840. Remove duplicated resize registration. After a successful checkpoint, stop only owned kitchen voices and observe audio-thread retirement before bounded window quit.
- Localize system recipe pages, editor, measured method and dynamic notices; keep player titles/notes verbatim and empty notes empty. Fit English paper actions without adding new panels.
- Keep envelope sides sealed; only an aligned top-mouth insertion hides paper, with one contact sound and one completion.

## Exact package gates

| Gate | Assertions | Evidence folder |
|---|---:|---|
| final-source_identity | 230 | `final-source_identity-045045482` |
| final-test_recipe_locale_layout | 681 | `final-test_recipe_locale_layout-045046370` |
| final-test_recipe_diy | 81 | `final-test_recipe_diy-045059480` |
| final-test_recipe_drawing | 39 | `final-test_recipe_drawing-045105466` |
| final-test_recipe_guide | 44 | `final-test_recipe_guide-045110631` |
| final-test_stock_volume_recipe | 26 | `final-test_stock_volume_recipe-045117385` |
| final-test_recorded_audio | 208 | `final-test_recorded_audio-045123116` |
| final-test_audio_loop_frames | 36 | `final-test_audio_loop_frames-045133039` |
| final-test_pan_medium | 54 | `final-test_pan_medium-045134242` |
| final-test_coloured_runoff | 65 | `final-test_coloured_runoff-045138328` |
| final-test_hot_oil_splatter | 12 | `final-test_hot_oil_splatter-045142077` |
| final-test_fast_pan_place | 13 | `final-test_fast_pan_place-045146247` |
| final-test_quick_gestures | 59 | `final-test_quick_gestures-045201351` |
| final-test_truck_burner | 37 | `final-test_truck_burner-045248294` |
| final-test_truck_burner-en | 37 | `final-test_truck_burner-en-045302867` |
| final-test_storage_still_feedback | 30 | `final-test_storage_still_feedback-045317640` |
| final-test_truck_render_scale | 29 | `final-test_truck_render_scale-045324766` |
| final-test_campaign_cancel_routes | 15 | `final-test_campaign_cancel_routes-045328828` |
| final-test_kitchen_close_audio | 62 | `final-test_kitchen_close_audio-045340071` |
| final-kitchen_integration | 396 | `final-kitchen_integration-045351734` |
| final-kitchen_day_1 | 91 | `final-kitchen_day_1-045510176` |
| final-kitchen_day_2-en | 91 | `final-kitchen_day_2-en-045533504` |
| final-kitchen_day_3 | 91 | `final-kitchen_day_3-045556681` |
| final-kitchen_day_4-en | 91 | `final-kitchen_day_4-en-045620137` |
| final-kitchen_day_5 | 91 | `final-kitchen_day_5-045643112` |
| final-test_material_feedback | 27 | `final-test_material_feedback-045938755` |
| final-test_playability_materials | 36 | `final-test_playability_materials-045942653` |
| final-test_thermal_reactions | 20 | `final-test_thermal_reactions-045953403` |
| final-test_plating_controls_layout | 84 | `final-test_plating_controls_layout-045954643` |
| final-test_sealed_envelope_sides | 45 | `final-test_sealed_envelope_sides-045958652` |
| final-day_exit_verbose | 91 | `final-day_exit_verbose-050007176` |
| final-burner_exit_verbose | 37 | `final-burner_exit_verbose-050031930` |
| final-countertop_meal-en | 44 | `final-countertop_meal-en-045706725` |
| final-test_recipe_handle_input | 4 | `final-test_recipe_handle_input-052423479` |

Full launch/stdout/stderr records are copied into the package QA directory. Engine probes run through the official editor engine against the exact standalone PCK plus test-only fixtures. They are distinct from OS-mouse and official-EXE results. Days 1/3/5 used Chinese and days 2/4 English; each 91-check pass enters the actual favour/door and checks shared rack/hob/sound/input behaviour. These are not five complete native cooking sessions.

## Native and audio evidence

- Earlier actual full native meal: `qa/native-material-en-032033`, exact 4c686c53 PCK, no runtime overlay. Mouse-cut carrot into two pieces, pan/heat/lid, plate, actual photo, save Carrot supper, resident rating and shift/street return. Native video frames/events and actual save records are retained. Stirring was not performed in that native session; the final engine meal replay does stir.
- Native full-meal Master PCM: 11 bounded segments, 1,242.773 seconds, peak -13.021 dBFS, zero full-scale samples. Stop/save/restart gaps are explicit. The 95,549-byte 640x357 saved dish PNG hashes to `005930c5e0df7f862fcf52b657af5973f79042ef7df182ebddc84c49103dc11e`.
- Earlier Chinese native session 76110a7 separately covered water/overflow/power recovery, exposed oil-on-fire, persisted achievement and cleanup; it is not falsely relabeled as the final source.
- Final exact-PCK engine meal: `final-countertop_meal-en-045706725`, 44 checks, real cut/water/heat/stir/bowl/photo/resident chain. Its 52.013-second Master recording peaks at -13.749 dBFS with zero full-scale samples. This is actual bus output, not a subjective listening verdict.
- Final official EXE: `qa/official-kitchen-050407` and `050933`, fresh visible windows 401036/794826. Real mouse Settings Chinese→English; actual saved preference reads back en and survives relaunch. Chapter resumes the copied QA journey. The unfinished morning story normalizes to 09:00 and correctly shows Closed 10:00–18:30. Both windows close normally. Merely changing a QA minute does not bypass authored progress; no production time logic was changed.
- Final native UI: `qa/native-recipe-final-0515` and `native-recipe-wheel-final`, same final PCK, independent standalone kitchen setup using the actual earlier native-made recipe. Mouse opens the real photo, edits/saves/reopens one record, uses Escape/Recipes, selects photo, wheel-scales, Undoes and puts the paper away. Both windows were closed and confirmed absent. Engine PNGs, events, real repository and logs remain; no claim that the official EXE cooked a second meal or entered a noon kitchen.
- `QA/native-final-readback.json`, `QA/final-package-checks.json` and copied native proofs distinguish those scopes. Original user saves and public Latest entries were not written.

## Review procedure and provenance

Sequential design, implementation, adversarial input, art and audio passes are documented in KITCHEN_MATERIALS_20261207.md, KITCHEN_HELP_AND_SEALED_SIDES_20261208.md, TRUCK_BURNER_AND_STILL_CABINETS_20261208.md and KITCHEN_CANCELLATION_AND_INTEGRATION_20261209.md. Little Chef supports physical experimentation; Pelican Post and Genuine Article retain the surrounding object/resident direction. No reference-game code or art was copied. Existing licensed recordings and derived contact-sample provenance remain in the project.

The studio adapter still reports Upstream snapshot inventory changed for status/ready/impact/dispatch. No dispatch, independent review or handoff was invented. The two refused standalone fixture exits were corrected by retiring their owned voices through the same production API after assertions, without deleting or weakening assertions.
