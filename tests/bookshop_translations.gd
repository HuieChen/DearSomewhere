extends SceneTree
const Desk=preload("res://scripts/bookshop/desk.gd")
const E=Desk.Editions
const Jacket=preload("res://scripts/bookshop/press_jacket.gd")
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

func check_jacket(parent:Control,id:String,on_back:=false)->void:
	var jacket:=parent.find_child("PressJacket",true,false) as Jacket
	var n:=int(id.right(2))
	check(jacket!=null and jacket.number==n and jacket.en==desk.en and jacket.back==on_back,"jacket "+id)
	if not jacket:return
	check(jacket.stock==Jacket.paper(n),"binding colour "+id)
	var content:=""
	for child in jacket.get_children():
		if child is Label:
			check(child.get_line_count()==child.get_visible_line_count() and Rect2(Vector2.ZERO,jacket.size).encloses(child.get_rect()),"jacket text "+id+" "+child.name)
			if child.name in ["Prefix","CoverTitle","Subtitle"]:content+=child.text
	if not on_back:
		check(content.replace("\n","").replace(" ","")==desk.volume(id).title.replace(" ","").replace("：",""),"typeset title "+id)
		if id=="S06":check(jacket.get_node("CoverAuthor").text==desk.byline(desk.volume(id)),"featured author")
	else:check(jacket.has_node("BackCopy"),"back copy "+id)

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

func mouse(pos:Vector2,button:MouseButton=MOUSE_BUTTON_LEFT)->void:
	for down in [true,false]:
		var e:=InputEventMouseButton.new()
		e.button_index=button
		e.position=pos
		e.global_position=pos
		e.pressed=down
		root.push_input(e,true)
		await process_frame

func navigation(id:String)->void:
	await mouse(desk.canvas.get_node("ReadProgress").get_global_rect().get_center())
	var middle:=int(desk.route.p)
	check(absi(middle*2-desk.route.pages.size())<=2,id+" pointer progress")
	var previous:Dictionary=desk.route.anchor.duplicate()
	await mouse(desk.canvas.get_node("Larger").get_global_rect().get_center())
	check(desk.route.anchor==previous and desk.route.layout==274,id+" anchor after pointer zoom")
	await mouse(desk.canvas.get_node("Smaller").get_global_rect().get_center())
	check(desk.route.p==middle and desk.route.layout==244,id+" restore size")
	await mouse(Vector2(1150,470),MOUSE_BUTTON_WHEEL_DOWN)
	check(desk.route.p==middle+1,id+" wheel next")
	await create_timer(.32).timeout
	var key:=InputEventKey.new()
	key.keycode=KEY_PAGEUP
	key.pressed=true
	root.push_input(key,true)
	key.pressed=false
	root.push_input(key,true)
	await create_timer(.32).timeout
	check(desk.route.p==middle,id+" keyboard previous")
	await mouse(desk.canvas.get_node("ReadContents").get_global_rect().get_center())
	check(desk.route.screen=="sections",id+" pointer contents")
	if desk.route.screen=="sections":press("BookStart")
	check(desk.route.screen=="reader" and desk.route.p==0,id+" return by contents")

func capture_original(prefix:String,id:String)->void:
	var emitted:=PackedStringArray()
	var pages:Array=desk.route.pages
	if id=="S04" and not desk.en:
		check(pages.size()==1 and pages[0].parts.map(func(p):return p.side)==[0,0,0,1,1,1],"sandwich spread")
	for i in pages.size():
		if i>0:
			press("Next")
			await create_timer(.34).timeout
		check(desk.route.p==i,"page order "+id)
		scan(desk.canvas,id)
		await capture(prefix+id+"-text-%02d"%(i+1))
		for part:Dictionary in pages[i].parts:
			var box:RichTextLabel=desk.canvas.get_node("Paragraph"+str(part.index))
			emitted.append(box.get_parsed_text())
			check(box.is_visible_in_tree() and box.get_content_height()<=box.size.y+1 and box.position.y+box.get_content_height()*box.scale.y<=730,"visible "+id+" "+str(part.index))
	check(emitted==desk.chapters(id),"complete "+prefix+id)
	print("ORIGINAL ",prefix+id," spreads ",pages.size()," paragraphs ",emitted.size())

var wrong:=RegEx.new()
func run()->void:
	root.content_scale_size=Vector2i(1600,900)
	var legacy:={"edition":Desk.Library.PREFACE_SHA,"paragraph":234}
	var profile:={"anchors":{"097":legacy},"bookmarks":{"r":{"anchor":legacy.duplicate(),"book":"097"}},"marks":{"m":{"anchor":legacy.duplicate(),"id":"097"}}}
	Desk.Library.restore_preface(profile)
	for place in [profile.anchors["097"],profile.bookmarks.r.anchor,profile.marks.m.anchor]:
		check(place.edition==E.edition("097").sha256 and place.paragraph==234,"preserve preface location")
	desk=Desk.new()
	root.add_child(desk)
	desk.size=Vector2(1600,900)
	desk.lib.data.seen.turn=true
	check(not Desk.BOOKS.has("S09") and not desk.can_read("S09") and Desk.Pile.ORDER.size()==9,"withdrawn title")
	desk.lib.data.history.append({"book":"S09","date":"2026-01-01","borrow":true})
	desk.go("list",{"table":"history"})
	check(desk.lib.data.history.size()==1,"preserve prior history")
	desk.request_close()
	desk.lib.data.history.clear()
	var materials:Dictionary={}
	for id:String in Desk.BOOKS:
		var stock:=Desk.Binding.new()
		var year:=int(E.edition(desk.edition_key(id)).get("year",0))
		stock.bind(id,desk.volume(id).title,year,false,false)
		check(not materials.has(stock.grain),id+" distinct grain")
		materials[stock.grain]=true
		stock.apply_stock(stock,0,false)
		check(stock.surface.material.get_shader_parameter("stock")==stock.finish,id+" stock")
		stock.open_at(2)
		check(stock.surface.material.get_shader_parameter("leaf")==2.,id+" page")
		stock.free()
	var old:=Desk.Binding.new()
	var fresh:=Desk.Binding.new()
	old.bind("003","",1894,false,true)
	fresh.bind("003","",1955,false,false)
	check(old.age>fresh.age and old.paper!=fresh.paper,"paper ages with printing")
	old.free()
	fresh.free()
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
			var item:=desk.volume(id)
			for field:String in ["title","author","review"]:
				var value:String=item[field]
				check(value.strip_edges().is_empty()==str(Desk.BOOKS[id][field]).strip_edges().is_empty() and wrong.search(value)==null,id+" "+field+" "+prefix)
			if id=="S04":
				var recipes:PackedStringArray=item.body.split("\n")
				var phrases:=["Germany","jam sandwich","molecular gastronomy","disagree"] if en else ["德国进口","果酱","分子料理","否定"]
				for i in phrases.size():check(phrases[i] in recipes[i if en else i*2],id+" recipe "+str(i+1))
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
			if id in endings or id in facsimiles or local:await capture(prefix+id+"-cover")
			if local:
				check_jacket(desk.canvas,id)
				var open:Control=desk.canvas.get_node("ReadSolmereEdition")
				check(open.get_rect()==Jacket.frame(int(id.right(2))),"cover hit area "+id)
				press("FlipCover")
				await process_frame
				check_jacket(desk.canvas,id,true)
				scan(desk.canvas,id)
				press("FlipCover")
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
				await capture_original(prefix,id)
				if id=="S06":
					desk.jump(desk.route.pages[0].anchor)
					await capture(prefix+id+"-contents")
					press("Chapter2")
					scan(desk.canvas,id)
					await capture(prefix+id+"-chapter")
				desk.request_close()
			desk.request_close()
			if int(id.right(2))%6==0:await process_frame
		check(stock==(86 if en else 13+translations.size()),"stock "+prefix+str(stock))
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
			if screen in ["index","indie","guide"]:
				check(desk.canvas.has_node("ShopRegister/PaperFibre"),screen+" physical pages")
				await capture(prefix+screen)
			if screen=="indie":
				check(desk.canvas.get_node("PressProof").get_meta("id")=="S06","featured proof")
				var thicknesses:={}
				var lengths:={}
				for page in 2:
					if page==1:
						press("Later")
						await capture(prefix+"indie-second")
					check(not desk.canvas.has_node("SpineS09"),"withdrawn spine")
					for j in mini(5,Desk.Pile.ORDER.size()-page*5):
						var local_id:="S%02d"%(Desk.Pile.ORDER[page*5+j])
						var spine:Button=desk.canvas.get_node("Spine"+local_id)
						check(not thicknesses.has(spine.size.y) and not lengths.has(spine.size.x),"individual cut "+local_id)
						thicknesses[spine.size.y]=true
						lengths[spine.size.x]=true
						if local_id!="S06":check(page==1 or spine.position.y>desk.canvas.get_node("SpineS06").position.y,"featured copy above "+local_id)
						var title:Label=spine.get_node("SpineTitle")
						check(title.get_visible_line_count()==title.get_line_count(),local_id+" spine title")
						spine.mouse_entered.emit()
						check(desk.canvas.get_node("PressProof").get_meta("id")==local_id,"sample follows "+local_id)
						check_jacket(desk.canvas.get_node("PressProof"),local_id)
						if j==0:check_jacket(spine,local_id)
						spine.mouse_exited.emit()
						# Hit the exposed board on the featured copy and the face of each lower spine.
						var contact:=Vector2(220,-25) if local_id=="S06" else spine.size*.5
						await mouse(spine.get_global_transform()*contact)
						check(desk.route.screen=="inspect" and desk.route.get("id")==local_id,"picked "+local_id)
						if desk.route.screen=="inspect":desk.request_close()
				press("Earlier")
				desk.canvas.get_node("SpineS03").mouse_entered.emit()
				await create_timer(.2).timeout
				await capture(prefix+"indie-preview")
				press("PressProof")
				check(desk.route.screen=="inspect" and desk.route.id=="S03","sample opens edition")
				desk.request_close()
			desk.request_close()
		if en:
			for id:String in ["056","097","098","099"]:
				desk.inspect(id)
				press("ReadTab")
				var chapter:Array=E.edition(id).sections
				if id=="097":
					check(chapter.size()==12 and E.body.ends_with("Ashore at last!"),"Dickinson all three series")
				if id!="056":
					check(chapter.size()>10,id+" poem index")
					check(desk.jump(E.anchor(id,int(chapter[1][1]))),id+" verse")
					for key:int in E.layouts:
						for entry:Array in chapter:
							check(E.layouts[key].has(int(entry[1])),id+" poem starts on fresh page")
				await capture(prefix+id+"-jacket")
				desk.request_close()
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
			check(desk.canvas.has_node("OpenVolume"),id+" binding")
			for part:Dictionary in desk.route.pages[0].parts:
				var leaf:RichTextLabel=desk.canvas.get_node("Paragraph"+str(part.index))
				check(leaf.get_parsed_text()==part.text and leaf.get_content_height()<=leaf.size.y,id+" first leaf text")
			if id=="096":
				check(desk.route.pages.size()>=163,"poem boundaries")
			var before:Dictionary=desk.route.anchor.duplicate()
			press("Larger")
			check(desk.route.layout==274 and desk.route.anchor==before,id+" larger type")
			if id=="003":await capture(prefix+id+"-large")
			press("Smaller")
			check(desk.route.layout==244 and desk.route.anchor==before,id+" smaller type")
			if id=="003":await navigation(id)
			press("ReadContents")
			check(desk.route.screen=="sections",id+" contents shortcut")
			desk.request_close()
			if id in ["096","029"]:
				check(desk.jump(desk.route.pages[2].anchor),"middle")
				await capture(prefix+id+"-middle")
				check(desk.jump(before),"back to first")
			desk.reader_tools()
			scan(desk.canvas,id+" tools")
			press("OpenSections")
			scan(desk.canvas,id+" chapters")
			if id in ["003","015","025","096","029"]:await capture(prefix+id+"-contents")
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
