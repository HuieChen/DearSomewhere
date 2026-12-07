extends RefCounted
## The kitchen still reads the original JSON lists and dictionaries.

static func read(path: String, kind: int) -> Dictionary:
	var backup := path + ".bak"
	var primary_exists := FileAccess.file_exists(path)
	var value: Variant = _read_json(path, kind) if primary_exists else null
	if value != null:
		return {"value":value,"primary_valid":true,"unreadable":false}
	var backup_exists := FileAccess.file_exists(backup)
	value = _read_json(backup, kind) if backup_exists else null
	return {"value":value,"primary_valid":false,"unreadable":value == null and (primary_exists or backup_exists)}

static func _read_json(path: String, kind: int) -> Variant:
	var document := JSON.new()
	if document.parse(FileAccess.get_file_as_string(path)) != OK: return null
	return document.data if typeof(document.data) == kind else null

static func write(path: String, value: Variant, primary_valid: bool) -> String:
	if DirAccess.make_dir_recursive_absolute(path.get_base_dir()) != OK: return "directory"
	var temporary := path + ".tmp"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null: return "write"
	var payload := JSON.stringify(value, "  ")
	file.store_string(payload)
	file.flush()
	var error := file.get_error()
	file.close()
	if error != OK or FileAccess.get_file_as_string(temporary) != payload: return "verify"
	if primary_valid:
		# Keep the old primary readable until both replacement files are ready.
		var backup := path + ".bak"
		var backup_candidate := backup + ".tmp"
		if DirAccess.dir_exists_absolute(backup_candidate) or DirAccess.copy_absolute(path, backup_candidate) != OK: return "backup"
		if DirAccess.rename_absolute(backup_candidate, backup) != OK: return "backup"
	return "" if DirAccess.rename_absolute(temporary, path) == OK else "publish"
