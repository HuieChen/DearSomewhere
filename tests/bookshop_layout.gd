extends SceneTree
const Desk=preload("res://scripts/bookshop/desk.gd")
var total:=0
var errors:=0
var log_dir:=""
func _initialize()->void:
	log_dir=OS.get_cmdline_user_args()[0]
	run.call_deferred()

func snap(name:String)->void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(log_dir+"/"+name+".png")

func run()->void:
	if not OS.get_user_data_dir().replace("\\","/").contains("/isolated/"):
		quit(2)
		return
	root.content_scale_size=Vector2i(1600,900)
	root.size=Vector2i(1280,720)
	var base:=ColorRect.new()
	base.size=Vector2(1600,900)
	root.add_child(base)
	var desk:=Desk.new()
	root.add_child(desk)
	desk.size=base.size
	var blank:=desk.canvas.get_child(0)
	for child in desk.canvas.get_children():
		if child!=blank:child.hide()
	base.color=Color.BLACK
	await snap("dark")
	base.color=Color.WHITE
	await snap("light")
	for size in [Vector2i(1280,720),Vector2i(1920,1080),Vector2i(2560,1440)]:
		root.size=size
		for en in [false,true]:
			desk.en=en
			desk.route={"screen":"index"}
			desk.draw_page()
			await snap(("en" if en else "zh")+str(size.x))
	root.size=Vector2i(1280,720)
	desk.en=false
	for id:String in Desk.BOOKS:
		if not id.begins_with("S") or not Desk.Library.readable(id):continue
		for pt in [21,24,27]:
			desk.lib.data.settings={"pt":pt,"spacing":8}
			var pages:=desk.paginate_book(id,pt,8)
			var emitted:=[]
			for page:Dictionary in pages:
				desk.route={"screen":"reader","id":id,"anchor":page.anchor}
				desk.draw_page()
				await process_frame
				for part:Dictionary in page.parts:
					var box:RichTextLabel=desk.canvas.get_node("Paragraph"+str(part.index))
					emitted.append(part.text)
					total+=1
					if box.get_content_height()>box.size.y+1 or box.position.y+box.get_content_height()>681:
						errors+=1
						print("OVERFLOW ",id," ",pt," ",part.index," ",box.get_content_height()," ",box.position.y)
				if id=="S09" and pt==24 and page==pages[0]:await snap("guide")
			if PackedStringArray(emitted)!=desk.chapters(id):
				print("LOST ",id)
				errors+=1
	print("TEXT_LAYOUT ",total," FAILED ",errors)
	quit(1 if errors else 0)
