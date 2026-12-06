extends RefCounted
## Source-authored text only. No postal actions, evidence or campaign writes.
const PATH := "res://data/dialogue/supplied_20261116.json"
const MAX_PAGE_CHARACTERS := 90
static var _data: Dictionary = {}

static func catalog() -> Dictionary:
	if _data.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if parsed is Dictionary and parsed.get("version") == 1: _data = parsed
	return _data.duplicate(true)

static func ambient_lines(actor: String, locale:String="zh") -> Array:
	var data := catalog()
	var rows:Array=data.get("ambient", {}).get(actor, {}).get("lines", []).duplicate(true)
	if locale=="en":
		for row:Dictionary in rows:
			if not row.has("text_en") or str(row.text_en).is_empty():return []
			row.text=row.text_en
			if row.has("speaker_en"):row.speaker=row.speaker_en
	for index:int in rows.size():rows[index].source_turn=index
	return paginate(rows)

static func chapter_records(actor: String, chapter: int) -> Array:
	# Staging API for future chapter event handlers, never the default NPC greeting.
	var result: Array = []
	for row: Dictionary in catalog().get("records", []):
		if row.get("actor") == actor and int(row.get("chapter", 0)) == chapter:
			result.append(row.duplicate(true))
	return result

static func playable_scenes(actor: String) -> Array:
	var result: Array = []
	for scene:Dictionary in catalog().get("playable_scenes", []):
		if actor in scene.get("actors", []): result.append(scene.duplicate(true))
	return result

static func _page_break(text: String) -> int:
	var limit := MAX_PAGE_CHARACTERS
	for breaks: String in ["。！？.!?…\n", "，、；：,;:—", " \t"]:
		for i in range(limit - 1, 0, -1):
			if not text[i] in breaks: continue
			# A period in an amount or a URL is part of the word.
			if text[i] == "." and text[i + 1] not in " \t\n”’\")": continue
			var end := i + 1
			while end < limit and text[end] in "”’」』）)\" \t": end += 1
			if text.left(end).strip_edges().is_empty(): continue
			return end
	return limit

static func paginate(lines: Array) -> Array:
	var result: Array = []
	for line: Dictionary in lines:
		var remaining := str(line.text)
		# Keep a complete thought on the page whenever punctuation allows it.
		while remaining.length() > MAX_PAGE_CHARACTERS:
			var cut := _page_break(remaining)
			var page := line.duplicate(true)
			page.text = remaining.left(cut)
			result.append(page)
			remaining = remaining.substr(cut)
		if not remaining.is_empty():
			var page := line.duplicate(true)
			page.text = remaining
			result.append(page)
	return result
