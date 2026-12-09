# NPC dialogue stroke readability — 2026-12-09

Request: improve NPC dialogue that is too thin, consistently across the five-day game.

## Implementation and review
- Shared dialogue font variants retain each writer's face, transform, size, spacing, ink colour and static handwriting effect. Fine Wenkai/Kalam receive a 0.65 stroke floor; BadScript/Handlee/LongCang 0.5; existing brush faces 0.15; others 0.35. Existing heavier values are retained.
- Dialogue body and speaker name use the same factory. Pagination and dialogue choice measurement also use it, preventing font measurement mismatch.
- The original letter font factory is unchanged and is not mutated. No authored text, letter artwork, audio, save or day-specific interactions change.
- Five-day campaign uses the shared scene_dialogue entry. This is shared-code coverage, not five-day gameplay acceptance.

## Verification
PASS: Godot 4.7.2 headless regression, 36 profiles x 2 languages (72), identity/transform/spacing preservation, original font isolation, stable cache, aliases and representative paragraph height.
PASS: actual OpenGL GPU render at 1280x720 (1600x900 canvas), before/after English and Chinese specimens for Mossner, Rae and 尘缘; inspected clear strokes, retained handwriting shape, no specimen overlap or clipping.
PASS: source review of shared render and measurement callers; existing visual regression expectations updated to the dialogue-specific factory.
NOT RUN: full existing character_handwriting visual suite, gameplay Days 1, 2, 3, 4 and 5, other window sizes, native game interaction and exact exported PCK acceptance. This lightweight checkout cannot support a complete asset import with current disk constraints.
No Latest package was replaced. Unified release owner must include this change and perform the remaining game/package checks.

## Sequential role findings
Design: strengthen fine strokes without replacing individual handwriting.
Implementation: separate cached dialogue variants preserve letter ink.
Adversarial QA: retained original factory and aligned pagination font; pending integration checks above.
Art: bilingual GPU specimens inspected; thin writers now clearer without solid bold replacement.
Audio: no audio changes.

Run regression: Godot --headless --path <project> --script tests/dialogue_ink_readability_20261209.gd
