extends SceneTree
## Check player-facing content, leaving internal item IDs and private player writing alone.
const Host = preload("res://scripts/rebuild/final_playable.gd")
const Observation = preload("res://scripts/rebuild/field_observation.gd")
const Stationery = preload("res://modules/letter_office/studio/localization.gd")
const NAMES := ["Solmere","Maya","cici","Arthur","Anne","Rae","Xanni","Theo","Visible","Mossner","Dear","Somewhere","Siri","Th","BEETMAN","Jo","Mira","Vale","June","Arlen","Old","Quay","Lane","Bay","Steps","Moran","Rose","Court","Helena","Voss","HV"]
var han := RegEx.new()
var latin := RegEx.new()
var checks := 0
var failures := 0
var out_dir := ""
var host: Control

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--qa-out="): out_dir = arg.trim_prefix("--qa-out=")
	if not str(OS.get_cmdline_user_args()).contains("--final-save=user://qa/"): quit(1);return
	han.compile("[\\x{3400}-\\x{9fff}]")
	latin.compile("[A-Za-z]{2,}")
	run.call_deferred()

func expect(ok: bool, where: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(where)

func inspect_text(value: Variant, locale: String, where: String) -> void:
	if value is Array:
		for entry in value: inspect_text(entry, locale, where)
		return
	if not value is String: return
	if locale == "en":
		expect(han.search(value) == null, where + " " + value.left(100))
	else:
		var unexpected: Array[String] = []
		for word in latin.search_all(value):
			if word.get_string() not in NAMES: unexpected.append(word.get_string())
		expect(unexpected.is_empty(), where + " " + str(unexpected))

func check_pairs(value: Variant, path: String) -> void:
	if value is Array:
		for i in value.size(): check_pairs(value[i], path + "/" + str(i))
	elif value is Dictionary:
		for key: String in value:
			if key == "en" or key.ends_with("_en"):
				var chinese := "zh" if key == "en" else key.trim_suffix("_en")
				inspect_text(value[key], "en", path + "/" + key)
				if value.has(chinese): inspect_text(value[chinese], "zh", path + "/" + chinese)
			if value[key] is Dictionary or value[key] is Array: check_pairs(value[key], path + "/" + key)

func frame(name_: String) -> void:
	if out_dir.is_empty() or DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out_dir.path_join(name_+".png"))

func run() -> void:
	root.content_scale_size=Vector2i(1600,900)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	host=Host.new()
	host.allow_display_changes=false
	root.add_child(host)
	host.size=Vector2(1600,900)
	var catalog: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/campaign/five_days.json"))
	var days := {}
	for event: Dictionary in catalog.events: days[int(event.day)]=true
	expect(days.size()==5,"all five days in catalogue")
	check_pairs(catalog,"campaign")
	var supplies: Array=JSON.parse_string(FileAccess.get_file_as_string("res://modules/letter_office/studio/assets/materials.json"))
	expect(supplies.size()>=678,"complete studio catalogue")
	var paper=Observation.new()
	for language: String in ["zh","en"]:
		paper._locale=language
		for row: Dictionary in supplies:
			var item:=Stationery.material(row,language)
			for field in ["title","headline","body","brand","footer","badge"]: inspect_text(item[field],language,str(row.get("id",""))+"/"+field)
		for id: String in Observation.PUBLIC_IDS:
			var sheet: Dictionary=paper._make_spec(id)
			for field in ["title","subtitle","heading","columns","body","footer","rows"]:
				if sheet.has(field): inspect_text(sheet[field],language,id+"/"+field)
		inspect_text(paper._source_error("invalid"),language,"unavailable record")
	paper.free()
	host.preferences.set_value("language","zh")
	host._settings_page(false)
	var menu=host.modal
	for language: String in ["zh","en","zh"]:
		await process_frame
		await process_frame
		if not is_instance_valid(menu):expect(false,"settings closed on switch");break
		var choices:Array=["中文","英文"] if language=="zh" else ["Chinese","English"]
		expect(menu._option_texts.language==choices,"both language names in "+language)
		expect(menu._option_texts.resolution[0]==("自动" if language=="zh" else "Auto"),"automatic resolution in "+language)
		menu.controls.language.pressed.emit()
		var row=menu.find_child("Option_language_1" if language=="zh" else "Option_language_0",true,false)
		expect(is_instance_valid(row),"language dropdown row")
		if not is_instance_valid(row):break
		expect(row.text==choices[1 if language=="zh" else 0],"visible dropdown in "+language)
		await frame("settings-"+language)
		row.pressed.emit()
	await process_frame
	host._close()
	# Keep the very same open record and page while switching both ways.
	host.core.new_game()
	var notice=Observation.new()
	root.add_child(notice)
	notice.effective_clue_id="shuttle_timetable"
	notice._spec=notice._make_spec(notice.effective_clue_id)
	notice._build_notice()
	notice._page=1
	notice._recorded=true
	notice._core=host.core
	host.preferences.changed.connect(notice.preference_changed)
	for language: String in ["en","zh"]:
		host.preferences.set_value("language","zh" if language=="en" else "en")
		host.preferences.set_value("language",language)
		expect(notice._spec.title==("上山电车时刻表" if language=="zh" else "Uphill tram timetable"),"open notice title "+language)
		expect(notice._page==1 and notice._recorded,"same record position after switch")
		for label in notice.find_children("*","Label",true,false):inspect_text(label.text,language,"visible notice")
		await frame("notice-"+language)
	notice.queue_free()
	host.sound.shutdown()
	host.queue_free()
	await process_frame
	print("LOCALE_COVERAGE days=",days.size()," materials=",supplies.size()," observations=",Observation.PUBLIC_IDS.size()," checks=",checks," failures=",failures)
	quit(0 if failures==0 else 1)

