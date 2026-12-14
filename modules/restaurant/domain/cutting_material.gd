extends RefCounted
## Playable acoustic/gesture calibration, not measured food-science constants.
const Response = preload("res://modules/restaurant/domain/material_response.gd")
const BANKS := ["chop_mushroom","chop_root","chop_crisp","chop_juicy","chop_leaf","chop_protein","chop_delicate"]
const TYPES := {
    "mushroom": {"bank":"chop_mushroom","resistance":.23,"contact":.12,"gain":.65,"board":.10},
    "root": {"bank":"chop_root","resistance":.88,"contact":.19,"gain":.96,"board":.43},
    "crisp": {"bank":"chop_crisp","resistance":.59,"contact":.15,"gain":.82,"board":.25},
    "juicy": {"bank":"chop_juicy","resistance":.31,"contact":.13,"gain":.69,"board":.13},
    "leaf": {"bank":"chop_leaf","resistance":.36,"contact":.13,"gain":.72,"board":.17},
    "protein": {"bank":"chop_protein","resistance":.45,"contact":.17,"gain":.75,"board":.16},
    "delicate": {"bank":"chop_delicate","resistance":.16,"contact":.11,"gain":.52,"board":.07}
}
const ITEMS := {
    "mushroom":"mushroom", "carrot":"root", "potato":"root", "pumpkin":"root", "corn":"root", "ginger":"root", "garlic":"root", "lotus_root":"root",
    "onion":"crisp", "cucumber":"crisp", "zucchini":"crisp", "apple":"crisp", "pear":"crisp", "chili":"crisp", "bean_sprout":"crisp", "broccoli":"crisp",
    "tomato":"juicy", "orange":"juicy", "lemon":"juicy", "watermelon":"juicy", "eggplant":"juicy",
    "cabbage":"leaf", "lettuce":"leaf", "seaweed":"leaf", "spinach":"leaf",
    "chicken":"protein", "pork":"protein", "beef":"protein", "fish":"protein", "shrimp":"protein", "salmon":"protein", "squid":"protein", "mussel":"protein", "sausage":"protein",
    "tofu":"delicate", "banana":"delicate", "egg":"delicate", "cheese":"delicate", "butter":"delicate"
}
const TONES := {"carrot":1.04,"potato":.92,"pumpkin":.85,"onion":1.05,"cucumber":1.08,"zucchini":.95,
    "mushroom":1.0,"tomato":.96,"eggplant":.89,"tofu":.88,"cheese":.94,"chicken":1.02,"pork":.96,"beef":.90,"shrimp":1.1}
static func profile(definition: Dictionary, state: Dictionary = {}) -> Dictionary:
    var id := str(definition.get("id",""))
    var family := str(Response.profile(definition).get("family","soft_produce"))
    var kind: String = ITEMS.get(id, "crisp" if id.begins_with("bell_pepper") else
        {"hard_root":"root","porous":"mushroom","leaf":"leaf","protein":"protein","gel":"delicate","fat":"delicate","grain":"delicate"}.get(family,"juicy"))
    # The same cooked root no longer makes a raw vegetable's brittle snap.
    if kind in ["root","crisp"] and float(state.get("softness",0.0))>.5:kind="juicy"
    var result: Dictionary = TYPES[kind].duplicate()
    result["kind"]=kind
    result["pitch"]=float(TONES.get(id,clampf(pow(.15/maxf(.02,float(definition.get("mass",.15))),.045),.9,1.08)))
    return result
