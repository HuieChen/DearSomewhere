extends SceneTree

const Truck = preload("res://scripts/campaign/food_truck_cooking.gd")
const Restaurant = preload("res://modules/restaurant/restaurant.tscn")

class KitchenNotes extends Node:
	var writable := true
	var achievements_writable := true

	func _persist_achievements(_unlock := false) -> bool:
		return achievements_writable

	func _persist_letters() -> bool:
		return writable

var passed := 0
var failed: Array[String] = []

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var truck := Truck.new()
	var kitchen := KitchenNotes.new()
	truck.kitchen = kitchen
	truck.storage_folder = "user://qa/truck-ledger-%s" % Crypto.new().generate_random_bytes(8).hex_encode()
	var path := truck.storage_folder + "/shifts.json"
	var backup := path + ".bak"
	check(DirAccess.make_dir_recursive_absolute(truck.storage_folder) == OK, "isolated fixture directory")
	var first := {"session_id":"first","served":2,"legacy_note":"picked up after the late shift"}
	var second := {"session_id":"second","served":1}
	var original := JSON.stringify({"first":first})
	write(backup, original)
	truck.result = second
	kitchen.achievements_writable = false
	check(truck._save_receipt() == "achievements", "a pending achievement blocks an incomplete receipt")
	check(not FileAccess.file_exists(path) and FileAccess.get_file_as_string(backup) == original, "an achievement retry leaves the ledger intact")
	kitchen.achievements_writable = true
	kitchen.writable = false
	check(truck._save_receipt() == "guest_notes", "a guest note must also save before the receipt")
	check(not FileAccess.file_exists(path) and FileAccess.get_file_as_string(backup) == original, "a note retry keeps the prior receipt")
	kitchen.writable = true
	check(truck._save_receipt().is_empty(), "a receipt can be added after an interrupted replacement")
	var after_recovery: Variant = read(path)
	check(after_recovery is Dictionary and after_recovery.get("first", {}).get("legacy_note") == first.legacy_note, "missing primary retains every receipt field from backup")
	check(after_recovery is Dictionary and after_recovery.has("second"), "recovery adds the current shift once")
	check(FileAccess.get_file_as_string(backup) == original, "recovery leaves the last good backup byte-identical")

	var previous_primary := FileAccess.get_file_as_string(path)
	truck.result = {"session_id":"third","served":0}
	check(truck._save_receipt().is_empty(), "an existing primary can be replaced on Windows")
	check(FileAccess.get_file_as_string(backup) == previous_primary, "backup is the previous complete primary")
	var latest: Variant = read(path)
	check(latest is Dictionary and latest.size() == 3, "three visits are kept together")

	write(path, "{incomplete")
	truck.result = {"session_id":"second","served":999}
	check(truck._save_receipt().is_empty(), "a retry can restore a truncated primary without inventing a duplicate shift")
	var retried: Variant = read(path)
	check(retried is Dictionary and retried.size() == 2 and retried.second.served == 1, "duplicate shift id retains its first saved result")
	check(FileAccess.get_file_as_string(backup) == previous_primary, "a corrupt primary never becomes the backup")

	write(path, "{corrupt main")
	write(backup, "{corrupt backup")
	check(truck._save_receipt() == "unreadable_ledger", "two damaged copies do not become an empty ledger")
	check(FileAccess.get_file_as_string(path) == "{corrupt main" and FileAccess.get_file_as_string(backup) == "{corrupt backup", "unrecoverable files are left untouched")

	write(path, original)
	write(backup, original)
	check(DirAccess.make_dir_absolute(backup + ".tmp") == OK, "fixture blocks the backup replacement")
	check(truck._save_receipt() == "backup", "backup I/O failure is reported")
	check(FileAccess.get_file_as_string(path) == original and FileAccess.get_file_as_string(backup) == original, "backup I/O failure preserves both published copies")
	check(DirAccess.remove_absolute(backup + ".tmp") == OK, "backup destination becomes usable again")
	check(truck._save_receipt().is_empty() and truck._save_receipt().is_empty(), "the same visit can retry safely")
	var after_retry: Variant = read(path)
	check(after_retry is Dictionary and after_retry.size() == 2, "retry includes the previous shift and exactly one new shift")
	# The casual visit uses a different receipt file, even on retries.
	truck._receipt_file = "town_shifts.json"
	var chapter_before := FileAccess.get_sha256(path)
	truck.result = {"session_id":"first","served":7}
	check(truck._save_receipt().is_empty() and truck._save_receipt().is_empty(), "a free meal can be safely retried")
	var town: Variant = read(truck.storage_folder + "/town_shifts.json")
	check(town is Dictionary and town.size() == 1 and town.first.served == 7, "the same shift id is independent in town")
	check(FileAccess.get_sha256(path) == chapter_before, "free meals never rewrite chapter service")
	check_guest_notes(truck.storage_folder)

	kitchen.free()
	truck.free()
	print("TRUCK_LEDGER ", passed, " passed, ", failed)
	quit(0 if failed.is_empty() else 1)

func check_guest_notes(folder: String) -> void:
	var game := Restaurant.instantiate()
	var path := folder + "/letters.json"
	var backup := path + ".bak"
	game.configure({"letters_path":path})
	var note := {"customer":"Maya","reply":"Next time I'll make another bowl.","score":82}
	var legacy := JSON.stringify([note])
	write(backup, legacy)
	game._load_letters()
	check(game._letters.size() == 1 and game._letters[0].reply == note.reply, "guest reply survives a missing primary")
	check(game._persist_letters(), "leaving the kitchen restores the notes file")
	var restored: Variant = read(path)
	check(restored is Array and restored.size() == 1, "recovered reply is written to the primary")
	check(FileAccess.get_file_as_string(backup) == legacy, "reply recovery keeps the last good backup")
	check(game._persist_letters() and FileAccess.get_file_as_string(backup) == legacy, "closing again with unchanged notes keeps the backup")
	write(path, "[unreadable")
	game._load_letters()
	check(game._letters.size() == 1, "truncated notes are recovered from backup")
	write(backup, "{wrong file kind}")
	check(not game._persist_letters(), "leaving is blocked when both guest notes are unreadable")
	var status := Label.new()
	game._save_reply(0, "Still editing", status)
	check(game._letters[0].reply == note.reply and status.text == "回信没存好，再试一次。", "a failed reply keeps the last saved words and gives a visible retry message")
	check(FileAccess.get_file_as_string(path) == "[unreadable" and FileAccess.get_file_as_string(backup) == "{wrong file kind}", "unrecoverable notes stay in place")
	write(backup, legacy)
	game._save_reply(0, "Still editing", status)
	game._load_letters()
	check(game._letters[0].reply == "Still editing" and status.text == "回信已保存。", "the same draft can be saved on retry")
	status.free()
	game.free()

func check(condition: bool, label: String) -> void:
	if condition: passed += 1
	else: failed.append(label)

func write(path: String, contents: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file:
		file.store_string(contents)
		file.close()

func read(path: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string(path))
