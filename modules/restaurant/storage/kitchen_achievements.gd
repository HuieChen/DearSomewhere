extends RefCounted
const Archive = preload("res://modules/restaurant/storage/kitchen_archive.gd")
var path: String
var waiting:Dictionary={}
var pending:bool:
	get:return not waiting.is_empty()
var last_error := ""

func _init(storage_path: String) -> void:
	path=storage_path

const TITLES:={"charred_truck":"碳烤餐车","flooded_kitchen":"水淹厨房","charred_kitchen":"碳烧厨房"}

func earned(key:String)->bool:
	var saved:=Archive.read(path,TYPE_DICTIONARY)
	return saved.value is Dictionary and saved.value.get(key,false)==true

func has_charred_truck() -> bool:
	return earned("charred_truck")

func unlock_charred_truck() -> int:
	return unlock("charred_truck")

func unlock(key:String) -> int:
	if not TITLES.has(key):return -1
	waiting[key]=true
	var saved := Archive.read(path,TYPE_DICTIONARY)
	if saved.unreadable:
		last_error="unreadable"
		return -1
	var value: Dictionary = saved.value if saved.value is Dictionary else {}
	if value.get(key,false)==true:
		waiting.erase(key)
		last_error=""
		return 0
	value[key]=true
	last_error=Archive.write(path,value,saved.primary_valid)
	if not last_error.is_empty():return -1
	waiting.erase(key)
	return 1
