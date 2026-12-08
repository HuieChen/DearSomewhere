extends RefCounted
const Archive = preload("res://modules/restaurant/storage/kitchen_archive.gd")
var path: String
var pending := false
var last_error := ""

func _init(storage_path: String) -> void:
	path=storage_path

func has_charred_truck() -> bool:
	var saved := Archive.read(path,TYPE_DICTIONARY)
	return saved.value is Dictionary and saved.value.get("charred_truck",false)==true

func unlock_charred_truck() -> int:
	# 1 newly saved; 0 already earned; -1 still pending. Do not claim success
	# before the actual write, or destroy an unreadable previous record.
	pending=true
	var saved := Archive.read(path,TYPE_DICTIONARY)
	if saved.unreadable:
		last_error="unreadable"
		return -1
	var value: Dictionary = saved.value if saved.value is Dictionary else {}
	if value.get("charred_truck",false)==true:
		pending=false
		last_error=""
		return 0
	value["charred_truck"]=true
	last_error=Archive.write(path,value,saved.primary_valid)
	if not last_error.is_empty():return -1
	pending=false
	return 1
