extends SceneTree
const Desk=preload("res://scripts/bookshop/desk.gd")
const E=Desk.Editions
var errors:=0
var checks:=0
var out:=""
var desk:Desk

func _initialize()->void:
	if not OS.get_user_data_dir().replace("\\","/").contains("/isolated/"):
		quit(2)
		return
	out=OS.get_cmdline_user_args()[0].trim_prefix("--qa-out=")
	run.call_deferred()

func check(value:bool,what:String)->void:
	checks+=1
	if not value:
		errors+=1
		print("FAIL ",what)

func capture(key:String)->void:
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(out+"/"+key+".png")==OK,key)

func press(key:String)->void:
	var btn:Button=desk.canvas.find_child(key,true,false)
	check(is_instance_valid(btn),key)
	if btn:btn.pressed.emit()

func scan(node:Node,context:String)->void:
	var values:PackedStringArray=[]
	if node is Control:values.append_array([node.tooltip_text,node.accessibility_name])
	if node is Label or node is Button or node is LineEdit:values.append(node.text)
	if node is RichTextLabel and context.begins_with("S"):values.append(node.get_parsed_text())
	for v in values:
		if v.is_empty():continue
		if v in ["D坂杀人事件","Y的悲剧"]:continue
		if wrong.search(v)!=null:check(false,context+" "+v.left(64))
	for child in node.get_children():scan(child,context)

var wrong:=RegEx.new()
func run()->void:
	root.content_scale_size=Vector2i(1600,900)
	desk=Desk.new()
	root.add_child(desk)
	desk.size=Vector2(1600,900)
	desk.lib.data.seen.turn=true
	var endings:={"003":"姻缘","010":"内供自己的心里说","029":"奏丧礼进行曲","015":"形与影竞走","025":"十月二十九日","096":"最后的话"}
	var translations:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(E.DIR+"translations.json"))
	var facsimiles:=[]
	for binding:String in translations:
		if translations[binding].has("folio"):facsimiles.append(binding.trim_suffix("-zh"))
	for en:bool in [false,true]:
		desk.en=en
		var prefix:="en-" if en else ""
		wrong.compile("[\\x{3400}-\\x{9fff}]" if en else "[a-zA-Z]{2,}")
		var stock:=0
		for id:String in Desk.BOOKS:
			var key:=desk.edition_key(id)
			var local:=id.begins_with("S")
			var available:=desk.can_read(id)
			if available:stock+=1
			desk.inspect(id)
			var tab:=desk.canvas.find_child("ReadTab",true,false)
			check(available==(tab!=null) and not desk.canvas.find_child("OtherEdition",true,false),id+" access")
			if not local:
				var title:Label=desk.canvas.find_child("CoverTitle",true,false)
				var sub:Label=desk.canvas.find_child("Subtitle",true,false)
				check((title.text+(sub.text if sub else "")).replace("\n","").replace(" ","")==desk.volume(id).title.replace(" ",""),id+" title")
				for tag in ["CoverTitle","CoverAuthor","Subtitle","Edition","SoldOut"]:
					var label:Label=desk.canvas.find_child(tag,true,false)
					if label:check(label.get_visible_line_count()==label.get_line_count(),id+" clips "+tag)
				if available:check(E.edition(key).lang==("en" if en else "zh"),id+" language")
			scan(desk.canvas,id)
			if id in endings or id in facsimiles or id=="S06":await capture(prefix+id+"-cover")
			if id in ["001","008","051","S08"]:
				await capture(prefix+id+"-jacket")
			if local:
				for pt in [21,24,27]:
					for spacing in [4,8]:
						for page:Dictionary in desk.paginate_book(id,pt,spacing):
							for part:Dictionary in page.parts:
								check(part.height+part.y<=459,id+" overflow "+str(pt)+" "+part.text.left(25))
				press("ReadTab")
				scan(desk.canvas,id)
				if id=="S06":
					await capture(prefix+id+"-contents")
					press("Chapter2")
					scan(desk.canvas,id)
					await capture(prefix+id+"-chapter")
				desk.request_close()
			desk.request_close()
			if int(id.right(2))%6==0:await process_frame
		check(stock==(87 if en else 14+translations.size()),"stock "+prefix+str(stock))
		for screen:String in ["guide","counter","display","indie","blind","themes","box","index","left","right","rear","high"]:
			desk.go(screen)
			scan(desk.canvas,screen)
			if screen=="guide":
				for j in 8:
					press("GuideTopic"+str(j))
					scan(desk.canvas,screen)
				press("GuideTopic3")
			if screen=="index":
				press("Groupavailable")
				scan(desk.canvas,"stock")
			if screen in ["index","indie","guide"]:await capture(prefix+screen)
			desk.request_close()
		if not en:
			for id:String in facsimiles:
				var binding:=desk.edition_key(id)
				var info:=E.edition(binding)
				desk.inspect(id)
				press("ReadTab")
				check(E.current==binding and desk.route.p==0 and E.body=="",id+" facsimile")
				await capture(id+"-open")
				press("Leaf0")
				await capture(id+"-focus")
				press("Magnify")
				check(desk.canvas.get_node("PageView").get_child(0).custom_minimum_size.y>900,id+" zoom")
				if id=="040":await capture(id+"-detail")
				desk.next_turn=0
				press("Next")
				check(desk.route.focused_leaf==1,id+" next leaf")
				press("FoldBack")
				desk.reader_tools()
				check(not desk.canvas.find_child("FindText",true,false),id+" no OCR search")
				press("OpenSections")
				scan(desk.canvas,id+" contents")
				await capture(id+"-contents")
				press("Section0")
				check(desk.route.screen=="reader" and desk.route.p==0,id+" first chapter")
				for chapter:Array in info.sections:
					var pos:=int(chapter[1])
					check(desk.jump(E.anchor(binding,pos)) and desk.canvas.has_node("Imprint"+str(pos)),id+" "+chapter[0])
				desk.reader_tools()
				press("OpenSections")
				press("BookEnd")
				check(desk.route.p==desk.route.pages.size()-1 and desk.canvas.has_node("Imprint"+str(int(info.length)-1)),id+" last")
				await capture(id+"-end")
				var last:Dictionary=desk.route.pages.back().anchor
				check(desk.lib.store("bookmarks",binding,{"book":id,"anchor":last,"title":"1"}),"save facsimile ribbon")
				desk.request_close()
				desk.lib=Desk.Library.new()
				press("ReadTab")
				check(desk.route.p==desk.route.pages.size()-1 and desk.canvas.has_node("Ribbon0"),id+" resume facsimile")
				desk.request_close()
				desk.request_close()
		for id:String in endings:
			var key:=desk.edition_key(id)
			desk.inspect(id)
			press("ReadTab")
			check(E.current==key and desk.route.p==0,id+" first")
			check(desk.canvas.find_child("Ribbon0",true,false)==null,id+" other ribbon")
			await capture(prefix+id+"-open")
			scan(desk.canvas,id+" page")
			desk.reader_tools()
			scan(desk.canvas,id+" tools")
			press("OpenSections")
			scan(desk.canvas,id+" chapters")
			if id in ["003","015","025"]:await capture(prefix+id+"-contents")
			press("BookEnd")
			check(desk.route.p==desk.route.pages.size()-1,id+" last")
			await capture(prefix+id+"-end")
			if not en:
				desk.reader_tools()
				var field:LineEdit=desk.canvas.find_child("FindText",true,false)
				field.text=endings[id]
				press("Find")
				check(desk.route.screen=="reader" and desk.route.anchor.paragraph==E.body.find(endings[id]) and E.body.contains(endings[id]),id+" search")
			var index:=2 if en else 1
			var anchor:Dictionary=desk.route.pages[index].anchor
			check(desk.jump(anchor),id+" move")
			check(desk.lib.store("bookmarks",key,{"book":id,"anchor":anchor,"title":"1"}),"save ribbon")
			check(desk.lib.store("marks",key,{"id":id,"kind":"note","quote":"","body":"1","anchor":anchor}),"save note")
			desk.request_close()
			desk.lib=Desk.Library.new()
			press("ReadTab")
			check(E.current==key and desk.route.p==index,id+" persisted")
			for pt in [21,24,27]:
				for spacing in [4,8]:
					desk.lib.data.settings={"pt":pt,"spacing":spacing}
					desk.draw_page()
					check(desk.route.pages[desk.route.p].anchor.edition==anchor.edition,id+" layout")
					var joined:=PackedStringArray()
					for spread:Dictionary in desk.route.pages:
						for part:Dictionary in E.leaves(key,pt,spacing,spread):joined.append(part.text)
					check("".join(joined).replace("\n","")==E.body.replace("\n",""),id+" all leaves")
			desk.lib.data.settings={}
			desk.request_close()
			desk.open_item("marks",key)
			press("ReturnToMark")
			check(E.current==key and desk.route.p==index and desk.canvas.find_child("Ribbon0",true,false)!=null,id+" note and ribbon")
			desk.request_close()
			desk.request_close()
			desk.request_close()
	desk.en=false
	desk.go("counter")
	press("Resume")
	check(E.current=="096-zh" and desk.route.p==1,"saved editions independent")
	print("TRANSLATIONS_END ",checks," errors ",errors)
	quit(1 if errors else 0)
