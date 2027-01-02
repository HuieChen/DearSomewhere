extends SceneTree
## Short rendering and input check for the bookshop's printed matter.
const Desk=preload("res://scripts/bookshop/desk.gd")
var shop:Desk
var en:=false
var out:=""
var checks:=0
var failures:=0
var heard:Array[String]=[]

func _initialize()->void:
	if not OS.get_user_data_dir().replace("\\","/").contains("/isolated/"):
		quit(2)
		return
	for arg in OS.get_cmdline_user_args():
		if arg=="--english":en=true
		if arg.begins_with("--qa-out="):out=arg.trim_prefix("--qa-out=")
	run.call_deferred()

func check(passed:bool,why:String)->bool:
	checks+=1
	if not passed:
		failures+=1
		if failures<32:print("FAIL ",why)
	return passed

func photo(id:String)->void:
	await RenderingServer.frame_post_draw
	if out!="":check(root.get_texture().get_image().save_png(out+"/"+id+".png")==OK,id)

func tap(id:String)->void:
	await process_frame
	var target:=shop.canvas.find_child(id,true,false) as Button
	if not check(target!=null and target.is_visible_in_tree() and not target.disabled,"reachable "+id):return
	for down in [true,false]:
		var press:=InputEventMouseButton.new()
		press.button_index=MOUSE_BUTTON_LEFT
		press.pressed=down
		press.position=target.get_global_rect().get_center()
		press.global_position=press.position
		press.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
		root.push_input(press,true)
		await process_frame

func fits(board:Control,id:String)->void:
	var occupied:Array[Rect2]=[]
	for child in board.get_children():
		if not child is Label:continue
		var l:=child as Label
		var box:=l.get_rect()
		var width:=box.size.x if l.autowrap_mode!=TextServer.AUTOWRAP_OFF else -1.
		var flags:=TextServer.BREAK_MANDATORY|TextServer.BREAK_WORD_BOUND|TextServer.BREAK_ADAPTIVE
		var ink:=l.get_theme_font("font").get_multiline_string_size(l.text,HORIZONTAL_ALIGNMENT_LEFT,width,l.get_theme_font_size("font_size"),-1,flags)
		check(ink.x<=box.size.x+1,id+" "+l.name+" full width")
		check(l.get_visible_line_count()==l.get_line_count() and Rect2(Vector2.ZERO,board.size).encloses(box),id+" "+l.name+" fits")
		for area in occupied:check(not area.intersects(box),id+" "+l.name+" separate type")
		if board is Desk.Binding.Jacket and board.plate!=null:
			check(not board.image_rect.intersects(box),id+" "+l.name+" clear of plate")
		occupied.append(box)

func run()->void:
	root.unfocusable=true
	root.content_scale_size=Vector2i(1600,900)
	root.size=Vector2i(960,540) if en else Vector2i(1280,720)
	var room:=TextureRect.new()
	room.texture=preload("res://scripts/rebuild/authored_bitmap.gd").texture("res://assets/authoring/coastal_shop_interiors_20261206/bookstore.webp")
	room.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	room.mouse_filter=Control.MOUSE_FILTER_IGNORE
	room.size=Vector2(1600,900)
	root.add_child(room)
	shop=Desk.new()
	shop.en=en
	shop.size=Vector2(1600,900)
	root.add_child(shop)
	shop.cue.connect(func(id:String):heard.append(id))
	await process_frame
	var total:=0
	for id:String in Desk.BOOKS:
		var local:=id.begins_with("S")
		shop.route={"screen":"inspect","id":id}
		shop.draw_page()
		await RenderingServer.frame_post_draw
		var board:=shop.canvas.get_node("PressJacket" if local else "EditionJacket") as Control
		fits(board,id)
		if not local:
			var jacket:=board as Desk.Binding.Jacket
			check(jacket.plate!=null and jacket.image_rect.position.x>=94,id+" plate clear of decorated spine")
			check(jacket.get_node("CoverTitle").position.x>=92,id+" text off the cloth hinge")
			if id=="090":check(jacket.board==1 and jacket.plate==Desk.Binding.Jacket.Plates.load_plate("090"),"Alice keeps her red cloth and original print")
		var printed:=""
		for name in ["Prefix","CoverTitle","Subtitle"]:
			if board.has_node(name):printed+=board.get_node(name).text
		var expected:String=shop.volume(id).title
		check(printed.replace("\n","").replace(" ","")==expected.replace(" ","").replace("：","" if local else "："),"original title "+id)
		check(shop.canvas.has_node("ReadTab")==shop.can_read(id),id+" actual edition")
		for child in shop.canvas.get_children():
			if not child is Button or child.name in ["CloseLeaf","ReadSolmereEdition"]:continue
			check(not board.get_global_rect().intersects(child.get_global_rect()),id+" cover clear "+child.name)
			fits(child,id+" "+child.name)
		if id in ["090","014","S06","R08","003","040"]:await photo("cover-"+id)
		if local:
			await tap("FlipCover")
			await create_timer(.29).timeout
			board=shop.canvas.get_node("PressJacket") as Control
			check(board.has_node("BackCopy") and is_equal_approx(board.scale.x,1.),id+" back")
			fits(board,id+" verso")
			if id=="S06":await photo("back-S06")
		total+=1
	shop.go("index",{"group":"all","q":shop.volume("090").title})
	check(shop.canvas.has_node("ShopRegister/PaperFibre"),"shop stationery uses the shared light fibre")
	await photo("index")
	var tiny:=shop.canvas.find_child("CoverThumbnail",true,false)
	check(tiny!=null and tiny.get_child(0).key=="090","matching miniature")
	await tap("Entry090")
	check(shop.route.screen=="inspect" and shop.route.id=="090","open thumbnail")
	if not shop.canvas.has_node("Borrow"):shop.inspect("S06")
	var loan_id:String=shop.route.id
	if shop.canvas.has_node("Borrow"):
		await tap("Borrow")
		await photo("borrow")
		check(shop.canvas.has_node("BorrowersCard"),"issued on card stock")
		await tap("Stamp")
		check(shop.lib.data.loans.has(loan_id),"loan persisted")
	shop.go("blind",{"tray":0})
	await photo("wrapped")
	for key in ["S06","S02","S04"]:
		var parcel:=shop.canvas.get_node("Parcel"+key) as Button
		var tag:=parcel.get_node("ShopNote") as Label
		check(tag.get_line_count()==tag.get_visible_line_count(),"whole note "+key)
	await tap("ParcelS06")
	await create_timer(.2).timeout
	check(int(shop.lib.data.blind.get("S06",0))==1,"untie")
	await tap("ParcelS06")
	await create_timer(.2).timeout
	check(int(shop.lib.data.blind.get("S06",0))==2,"untape")
	await tap("ParcelS06")
	check(shop.route.screen=="inspect" and shop.route.id=="S06","unwrap the right book")
	shop.open_slip("S06")
	await photo("insert")
	await tap("TurnSlip")
	check(shop.canvas.has_node("ReplyText"),"note turns over")
	await photo("slip-back")
	await tap("TuckSlip")
	var title:="The notebook I found behind the kitchen shelf" if en else "上次搬家时从厨房架子背后翻出来的那本笔记"
	var book:=shop.new_work(title)
	book.author="Marjorie & Joan" if en else "琼和梅"
	book.pages=["one","two","three","four","five"]
	check(shop.lib.store("works","local",book),"start on private shelf")
	shop.go("writing",{"key":"local"})
	await photo("manuscript")
	await tap("Bind")
	heard.clear()
	for step in 4:
		if not check(shop.route.screen=="binding" and int(shop.route.get("step",0))==step,"binding order"):break
		await create_timer(.34).timeout
		if step>=2:
			var binding:=shop.canvas.get_node("StitchedCover") as TextureRect
			check(binding.texture is AtlasTexture,"printed cover")
			fits(binding,"player copy")
		await photo("bind-"+str(step))
		await tap("BindStep")
	check(heard==["letter_fold","letter_slide","stamp","stamp","letter_slot"],"fold, nest, two staples, file "+str(heard))
	var restored:=Desk.Library.new()
	var versions:Array=restored.data.works.local.versions
	if check(versions.size()==1,"single bound edition"):
		check(versions[0].title==title and versions[0].author==book.author and versions[0].pages==book.pages,"edition read back")
	shop.queue_free()
	room.queue_free()
	await process_frame
	await process_frame
	print("BINDERY ",total," titles, ",checks," checks, ",failures," failed")
	quit(1 if failures else 0)
