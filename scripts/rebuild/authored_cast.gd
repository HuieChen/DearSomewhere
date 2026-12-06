extends RefCounted
const PLAYER_NAME:="Anne"
const COURIER_WORLD_HEIGHT:=295.0
const CICI_WORLD_HEIGHT:=258.0
const NEIGHBOUR_WORLD_HEIGHT:=312.0
const CHEF_WORLD_HEIGHT:=325.0
const NANXING_WORLD_FOOT:=Vector2(3225,850)
const BEETMAN_WORLD_FOOT:=Vector2(9685,850)
const SIRI_WORLD_FOOT:=Vector2(9850,850)
const NAMES:={"Siri":"Siri","TarotGuest":"夏透明","record_clerk":"Xanni","bookseller":"Maya","Naonao":"闹闹","lookout":"Rae","chef":"咸鱼","FoodTruckGuest":"尘缘","grocer":"冥冥","community":"cici"}
static func speaker_name(value:String,locale:String="zh")->String:
	if value in ["你","You","主角","Anne"]:return PLAYER_NAME
	if value in ["餐车老板","Chef","咸鱼"]:return "Xianyu" if locale=="en" else NAMES.chef
	return value
## The user's location assignments. Positions are in the current street's world space.
const RESIDENTS = {
	"chef":{"family":"community","foot":Vector2(12260,840),"height":CHEF_WORLD_HEIGHT,"zh":"咸鱼","en":"Xianyu"},
	"community":{"family":"community","foot":Vector2(3450,850),"height":CICI_WORLD_HEIGHT,"zh":"cici","en":"cici"},
	"grocer":{"family":"community","foot":Vector2(6660,850),"height":NEIGHBOUR_WORLD_HEIGHT,"zh":"冥冥","en":"Mingming"},
	"resident":{"family":"residential","foot":Vector2(3450,850),"height":NEIGHBOUR_WORLD_HEIGHT,"zh":"Arthur","en":"Arthur"},
	"lookout":{"family":"residential","foot":Vector2(6750,850),"height":NEIGHBOUR_WORLD_HEIGHT,"zh":"Rae","en":"Rae"},
	"bookseller":{"family":"postal","foot":Vector2(5890,850),"height":NEIGHBOUR_WORLD_HEIGHT,"zh":"Maya","en":"Maya"},
	"guitarist":{"family":"coastal","foot":Vector2(3370,850),"height":NEIGHBOUR_WORLD_HEIGHT,"zh":"吉他手","en":"Guitarist"},
	"record_clerk":{"family":"coastal","foot":Vector2(3730,850),"height":NEIGHBOUR_WORLD_HEIGHT,"zh":"Xanni","en":"Xanni"}
}
