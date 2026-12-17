extends RefCounted
## A bottle in the cook's hand uses the work surface as the ruler. The
## shelf thumbnail and its hit rectangle are deliberately independent.
const Art = preload("res://modules/restaurant/assets/sprite_library.gd")
# Visible lengths relative to the 698-unit inner diameter of the skillet.
const LENGTH := {
	"oil":352.0, "soy_sauce":270.0, "sesame_oil":300.0, "vinegar":294.0,
	"honey":218.0, "salt":202.0, "pepper":224.0, "sugar":204.0,
	"cumin":202.0, "curry":202.0, "ketchup":312.0, "mayonnaise":290.0,
	"mustard":272.0, "chili_sauce":292.0,
}

static func length_for(id:String) -> float:
	return float(LENGTH.get(id,224.0))

static func mouth(id:String) -> Vector2:
	var uv:Array = Art.dispenser_geometry(id).get("nozzle_uv",[.5,.026])
	return Vector2(uv[0],uv[1])
