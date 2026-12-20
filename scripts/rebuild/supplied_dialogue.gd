extends RefCounted
## Source-authored text only. No postal actions, evidence or campaign writes.
const PATH := "res://data/dialogue/supplied_20261116.json"
const MAX_PAGE_CHARACTERS := 90
const Ink = preload("res://scripts/rebuild/character_handwriting.gd")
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
	var pages:=paginate(rows,locale)
	for i:int in pages.size():
		var same:bool=i>0 and pages[i-1].source_turn==pages[i].source_turn
		pages[i].source_part=int(pages[i-1].source_part)+1 if same else 0
	return pages

# Both reopening and changing the language in place use the same turn.
static func page_for_turn(pages:Array,turn:int,part:int)->int:
	var found:=-1
	for i:int in pages.size():
		if pages[i].source_turn!=turn:continue
		found=i
		if pages[i].source_part>=part:break
	return found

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

static func _page_limit(text: String, speaker: String, english: bool, display_scale: float) -> int:
	var limit := mini(text.length(), MAX_PAGE_CHARACTERS)
	# Leave a line of headroom for paragraph breaks and font fallback on the paper.
	var paragraph := TextParagraph.new()
	paragraph.width = 790
	paragraph.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	paragraph.add_string(text.left(limit), Ink.dialogue_font_for(speaker,english), Ink.dialogue_points(speaker,display_scale))
	return paragraph.get_line_range(1).y if paragraph.get_line_count() > 2 else limit

static func _page_break(text: String, limit: int) -> int:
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

static func paginate(lines: Array, locale: String = "", display_scale: float = 1.0) -> Array:
	var result: Array = []
	for line: Dictionary in lines:
		var remaining := str(line.text)
		# Keep a complete thought on the page whenever punctuation allows it.
		var english := locale == "en" if not locale.is_empty() else Ink.is_latin_line(remaining)
		while not remaining.is_empty():
			var limit := _page_limit(remaining, str(line.get("speaker","")), english, display_scale)
			var cut := _page_break(remaining, limit) if limit < remaining.length() else limit
			var page := line.duplicate(true)
			page.text = remaining.left(cut)
			result.append(page)
			remaining = remaining.substr(cut)
	return result
