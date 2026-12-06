# Shop interiors and Xianyu’s physical food truck

The record store and tarot shop use the submitted Procreate paintings. Walk to the shopfront and click the door. A task at either shop can also lead Anne inside. The map, shop identity after saving and the exit to the original street are kept. The tarot canvas keeps its 3:2 composition. The record store's 5818 × 3273 composite is sampled once for its 3200 × 1800 display raster, which is released when the player leaves.

## Kitchen art and operations

The 2560 × 1440 truck has 68 drawing layers. Its two groups separate the kitchen in its closed state from the open-fridge drawing. The paint layers that define lighting, shelves, framing and the counter remain in the environment. The 23 stock pieces are separate transparent sprites, with their original layer UUID and placement in `assets/authoring/food_truck_20261206/parts.json`. The sky comes from the empty seaward end of the existing coastal street painting, selected by time of day.

The painted shelf and refrigerator open on the same running session as the worktop. A product comes out of its real stock slot. Returning a whole item retains that body's identity and contents. The open inventory also preserves access to the rest of the previous stock. The old cutting, pan, lid, pouring, plating, recipe and receipt paths are reused. The operator can leave storage, put down a tool, return to the truck and continue.

The supplied green refrigerator tube matches the previous mustard art. The small blue-white tube on the shelf matches toothpaste. The golden pepper matches the gold variant. Oil pours from glass, mustard and toothpaste squeeze, the tennis ball rolls and rebounds, the paper roll rolls, soap slides and a mushroom settles differently from a firm root. The calibrated material response still changes when ingredients are cut, heated or coated.

The spatula head was isolated from the second utensil on the Procreate layer. The three slots retain their source alpha. ImageGen supplied the missing handle. Only the continuation past the original straight neck was used, with the source paint colour. The generated continuation and the existing head form one runtime texture. The exposed head in the cup, the long handle out of the cup and the moving spatula all use this texture for pickup. Both layers of the pan use the same cleaned silhouette and existing rim/collision projection.

## Source and verification

| Art source | SHA-256 |
|---|---|
| 未命名作品-7.procreate | 9dffc16e9da192edf742f951a0da364f44e43fb41245691d83e179494f57b120 |
| IMG_4296.procreate | a3cdcf1f0f9eae0ccf62737efc5f5133594ecf194f24055cccce3930024c1fd3 |
| a1f0972bfb856a3e8902606d30d11a72(2).procreate | 108cfe6e81d280ee21f0ebf4d36260d0cbfc8b401ac66eb783d77a93af5e2356 |

The old local release in `kitchen-physics-main/prototypes/100-restaurant` was checked against all 421 original SHA-256 values in `docs/cooking_import/source_manifest.json`. Every original file matched, and all 421 have a corresponding source path here. In the Windows pack, 330 have a runtime resource or import entry. The 91 source-only paths are 86 editor UID sidecars, four test scripts and a README.

The graphical fixture `tests/authored_shop_and_kitchen_input.gd` uses the shipping scene and an isolated save. Both languages passed 55 checks each, including actual viewport click and release on the two shop doors, shop exits, cabinet, refrigerator, carrot, spatula and knife, carrying the extended spatula on a free pointer, setting it down with a second click, starting the return into the utensil cup, return to the corresponding slot, heat with food in the pan and empty-pan refusal. The physics, stock/volume, knife, slice-cooking and recipe fixture counts were 368, 26, 38, 37 and 81. Test-only thermal fixture lookup was redirected to its identical local source file for the standalone player. Earlier runs exposed an outdated short grip test, an empty-pan assumption and a memory-pressure interruption. Audio is routed to the original kitchen sound bus. Listening comfort remains a human judgement.

Rendered frames are in [the evidence directory](evidence/coastal-shop-kitchen-20261206/). The programmatic input run captures the native application's viewport.

## Full campaign and handle artwork

The combined shop/food-truck build completed the five-day route with 1,024 Chinese checks and 1,032 English checks. The later small update affects only the spatula pickup and the front of its cup during return. The two graphical 55-check runs used that final update. A prior concurrent run ran out of memory. The serial runs passed.

The handle continuation was produced using the built-in ImageGen tool and the cleaned original spatula as input. Generation prompt:

> Precise object edit for Dear Somewhere, a 2-D illustrated cooking game. Outpaint only the missing lower-left handle of this exact single warm-grey slotted spatula. The reference ends at the short clipped stub. Extend that same straight narrow handle smoothly in its current direction so the complete gripping shaft from head to butt is approximately 1.8 times the long dimension of the blade, with a subtle softly rounded flat end. Keep the supplied flat warm grey-beige fill, gently imperfect painted silhouette of the blade and exactly three long transparent slots. Same front view, blade at upper right and handle down left; leave clear transparent margins around the complete single utensil. The original is very simple flat artwork. No second utensil, no outline, rim, metallic modelling, texture gradients, props, shadow, wrist loop, text, hardware, scene or background. Real transparent alpha including the blade slots. The blade is to remain visually identical in shape and proportions.
