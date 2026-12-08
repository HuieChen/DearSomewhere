extends RefCounted
static var language := "zh"
static var table: Dictionary = {}
static var keys: Array = []
static var initialized := false
static func initialize() -> void:
	if initialized: return
	initialized=true
	table=JSON.parse_string(FileAccess.get_file_as_string("res://modules/letter_office/studio/assets/languages.json"))
	keys=table.keys()
	keys.sort_custom(func(a,b): return a.length()>b.length())
static func t(source: String) -> String:
	if language=="zh": return source
	if table.has(source): return str(table[source])
	var result:=source
	for key in keys:
		if result.contains(key): result=result.replace(key,str(table[key]))
	return result
static func material(raw: Dictionary, locale: String) -> Dictionary:
	var data:=raw.duplicate()
	data["display_locale"]=locale
	for field in ["title","headline","body","brand","footer","badge"]:
		data[field]=raw.get(field+"_"+locale,raw.get(field,""))
	return data
