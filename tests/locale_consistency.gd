extends SceneTree
## Check player-facing content, leaving internal item IDs and private player writing alone.
const Host = preload("res://scripts/rebuild/final_playable.gd")
const Observation = preload("res://scripts/rebuild/field_observation.gd")
const Stationery = preload("res://modules/letter_office/studio/localization.gd")
const NAMES := ["Solmere","Maya","cici","Arthur","Anne","Rae","Xanni","Theo","Visible","Mossner","Dear","Somewhere","Siri","Th","BEETMAN","Jo","Mira","Vale","June","Arlen","Old","Quay","Lane","Bay","Steps","Moran","Elsie","Ruth","Rose","Court","Helena","Voss","HV"]
class DraftWorkbench extends "res://modules/letter_office/studio/editor.gd":
	func _ready() -> void: pass
	func _process(_delta: float) -> void: pass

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
		for word in latin.search_all(value.replace("Sea Watch","")):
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
				expect(value.has(chinese), path + "/" + chinese + " has Chinese copy")
				if value.has(chinese): inspect_text(value[chinese], "zh", path + "/" + chinese)
			if value[key] is Dictionary or value[key] is Array: check_pairs(value[key], path + "/" + key)

func check_draft(supplies: Array, locale: String) -> void:
	var editor := DraftWorkbench.new()
	root.add_child(editor)
	editor.font=load("res://assets/fonts/DearRounded.tres")
	editor.source_materials=supplies
	editor.textures.resize(supplies.size())
	editor.pieces_root=Node2D.new()
	editor.add_child(editor.pieces_root)
	var advert_id:=0
	while supplies[advert_id].kind!="advert":advert_id+=1
	var other:="en" if locale=="zh" else "zh"
	Stationery.language=locale
	var record:={"source":advert_id,"source_language":other,"position":[0,0],"rotation":0,"scale":[1,1],"polygon":[[0,0],[180,0],[0,100]],"uv":[[0,0],[180,0],[0,100]],"text":"My note · 我的字"}
	var paint:=Image.create_empty(2,2,false,Image.FORMAT_RGBA8)
	paint.fill(Color.CORAL)
	var marked:=record.duplicate(true)
	marked.painted_png=Marshalls.raw_to_base64(paint.save_png_to_buffer())
	editor.restore({"pieces":[record,marked]})
	var plain=editor.pieces_root.get_child(0)
	var drawn=editor.pieces_root.get_child(1)
	expect(plain.source_language==locale and editor.texture_cache.has(locale+":"+str(advert_id)+":legacy"),"old printing reads in "+locale)
	expect(plain.handwriting==record.text and drawn.handwriting==record.text,"personal writing survives switch")
	expect(drawn.painted_png==marked.painted_png and drawn.texture.get_width()==2,"painted pixels survive switch")
	editor.queue_free()
	await process_frame

func frame(name_: String) -> void:
	if out_dir.is_empty() or DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out_dir.path_join(name_+".png"))

func check_town_dialogue(catalog: Dictionary) -> void:
	var visited := {}
	# These catalogue entries don't occupy the post office simultaneously.
	# Mount a visible named speaker for each localization case. The room,
	# street and offstage paths are exercised by the bubble input tests.
	var speaker:=Label.new()
	speaker.name="ShopResident"
	speaker.position=Vector2(950,430)
	speaker.size=Vector2(190,95)
	speaker.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	speaker.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	host.stage.add_child(speaker)
	for event: Dictionary in catalog.events:
		for step: Dictionary in event.steps:
			if step.kind != "talk":continue
			speaker.text=step.speaker
			speaker.set_meta("speaker",step.speaker)
			host.preferences.set_value("language","zh")
			await process_frame
			await process_frame
			host.campaign._talk(step)
			await process_frame
			await process_frame
			var prompt=host.modal.get_node_or_null("TalkPrompt")
			expect(is_instance_valid(prompt),event.id+" has a clickable conversation")
			if not is_instance_valid(prompt):host._close();continue
			expect(host.modal.get_meta("cue_anchor").get_ref()==speaker,event.id+" prompt is attached to the current speaker")
			var zh_label:String=prompt.accessibility_name
			host.preferences.set_value("language","en")
			await process_frame
			await process_frame
			inspect_text(prompt.accessibility_name,"en",event.id+" English prompt")
			expect(prompt.accessibility_name.begins_with("Talk to "),"localized prompt")
			host.preferences.set_value("language","zh")
			await process_frame
			await process_frame
			expect(prompt.accessibility_name==zh_label,"same prompt after switching back")
			prompt.pressed.emit()
			await process_frame
			await process_frame
			var panel=host.modal
			var spoken=panel.get_node_or_null("SpokenLine")
			expect(is_instance_valid(spoken),event.id+" bubble opens dialogue")
			if not is_instance_valid(spoken):host._close();continue
			var chinese:String=spoken.get_parsed_text()
			host.preferences.set_value("language","en")
			await process_frame
			await process_frame
			var english:String=spoken.get_parsed_text()
			expect(not english.is_empty() and english!=chinese,event.id+" translated on open page")
			inspect_text(english,"en",event.id+" line")
			host.preferences.set_value("language","zh")
			await process_frame
			await process_frame
			expect(spoken.get_parsed_text()==chinese,event.id+" same Chinese dialogue restored")
			host._close()
			await process_frame
			visited[event.day]=true
	speaker.queue_free()
	expect(visited.size()==5,"real conversations checked on five days")


func check_optional_reading() -> void:
	var archive = Host.Core.new()
	archive.save_path="user://qa/optional-locale.json"
	archive.new_game()
	for clue: Dictionary in archive.catalog.clues:
		expect(not clue.text.is_empty() and not str(clue.get("text_zh","")).is_empty(),"bilingual clue "+str(clue.id))
		inspect_text(clue.text,"en","English clue "+str(clue.id))
	for person: Dictionary in archive.dialogue_catalog.people.values():
		check_pairs(person,"archive")
		for topic: Dictionary in person.topics:
			for field in ["label","question","answer"]:
				expect(not str(topic.get(field+"_en","")).is_empty(),str(topic.id)+" "+field)
	archive.state.location="residential"
	expect(archive.meet("elsie_moran").is_empty(),"visit Elsie")
	for lang: String in ["zh","en"]:
		inspect_text(archive.dialogue_greeting("elsie_moran",lang),lang,"Elsie")
		var topics: Array=archive.dialogue_topics("elsie_moran",lang)
		expect(not topics.is_empty(),"street number question")
		for t: Dictionary in topics:inspect_text([t.label,t.question],lang,"street number")
		var result:Dictionary=archive.speak("elsie_moran","elsie_street",lang)
		expect(result.error.is_empty() and not result.answer.is_empty(),"street number reply")
		inspect_text(result.answer,lang,"street number reply")
		for detected in [true,false]:
			var response:String=archive._reading_feedback("case04",archive.amendment_catalog.consequences.keys(),detected,lang)
			expect(not response.is_empty(),"recipient responses")
			inspect_text(response,lang,"recipient responses")
	archive.free()
	var pairs: Array=JSON.parse_string(FileAccess.get_file_as_string("res://data/tarot_table/answer_book.json"))
	for card: Array in preload("res://scripts/tarot/table_words.gd").DAILY:
		pairs.append_array(card)
	for pair: Array in pairs:
		expect(pair.size()==2 and not pair[0].is_empty() and not pair[1].is_empty(),"answer pair")
		inspect_text(pair[0],"zh","answers")
		inspect_text(pair[1],"en","answers")
	print("OPTIONAL_READING pairs=",pairs.size())

func run() -> void:
	check_optional_reading()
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
	for event: Dictionary in catalog.events:
		for step: Dictionary in event.steps:
			if step.has("pages"):
				expect(step.has("pages_en") and not step.pages_en.is_empty(),event.id + " English pages")
				if step.get("pull_sheet","")=="war_sheet":
					expect(step.pages_en.size()==7 and step.pages_en.back().contains("July 26th"),"Irene's seven sheets")
	var supplies: Array=JSON.parse_string(FileAccess.get_file_as_string("res://modules/letter_office/studio/assets/materials.json"))
	for row: Dictionary in supplies:
		for field in ["title","headline","body","brand","footer","badge"]:
			var cn := str(row.get(field+"_zh",row.get(field,"")))
			var en := str(row.get(field+"_en",row.get(field,"")))
			expect(cn.strip_edges().is_empty()==en.strip_edges().is_empty(),str(row.id)+"/"+field+" paired")
	expect(supplies.size()>=678,"complete studio catalogue")
	var paper=Observation.new()
	for language: String in ["zh","en"]:
		await check_draft(supplies,language)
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
	host._post_office_room()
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
	host.campaign.journey.path="user://qa/language-round.json"
	host.campaign.journey.new_journey()
	await check_town_dialogue(catalog)
	print("LOCALE_COVERAGE days=",days.size()," materials=",supplies.size()," observations=",Observation.PUBLIC_IDS.size()," checks=",checks," failures=",failures)
	if failures==0:root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	else:quit(1)

