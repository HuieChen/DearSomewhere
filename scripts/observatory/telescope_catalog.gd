extends RefCounted
## Official source images; optional original poetry is separate.
static func entries()->Array:
	var rows:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://data/observatory/nebulae.json"))
	return rows if rows is Array else []
