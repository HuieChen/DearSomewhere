# Later ingredient artwork replacement

Keep `modules/restaurant/data/ingredients.json` IDs stable. Recipes, stock, physical pieces, cooking reactions and saved dishes use those IDs rather than filenames. Do not replace a body with a decorative image.

1. Whole ingredients: the shared entry is `modules/restaurant/assets/sprite_library.gd::food`. Prepared transparent images are registered in `assets/prepared_food_manifest.json`; other historical sources are in `handdrawn_manifest.json`, `team_jpeg_manifest.json` and `supplementary_manifest.json`. Tomato has an explicit supplied-original override. Register a new supplied whole image through this shared entry so shelves, held food, physical bodies and plating use the same picture.
2. Cut surfaces: `assets/cut_state_library.gd` provides slice/dice and interior faces. Replace these corresponding states along with a whole ingredient. Preserve the cutting plane and physical piece state; do not replace cutting with a sprite toggle.
3. Transparent boundaries: preserve alpha, check support bounds at the actual 78-unit artwork scale, and inspect `body_outline` / `alpha_at`. New transparent padding must not change which visible part the player grabs. Recompute support metadata after replacing an image; do not keep stale bounds from another drawing.
4. Equipment/backdrop: `world/food_truck_backdrop.gd` owns the scene composition. Physical board, pan, lid, sink and shelf coordinates belong to their controllers. If replacement artwork moves a tool, move its real hit area and support geometry in the same change.
5. Verify shelf → grab → cut → cook → plate → photo → saved recipe, reentry, two languages and window sizes. Retain source provenance and licenses. New art should be inspected before becoming selected runtime content.

The original art in this import is a functional placeholder where the user plans to supply replacements; it is not presented as a completed new art set.
