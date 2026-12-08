extends SceneTree
## Render the shipping textures at display size, independent of the desktop resolution.
const Bar = preload("res://scripts/rebuild/authored_quickbar.gd")
const Truck = preload("res://modules/restaurant/assets/truck_art.gd")
const Cast = preload("res://scripts/rebuild/supplied_character_art.gd")
var failures: Array[String] = []
var checks := 0
var folder := ""

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--qa-out="): folder=arg.trim_prefix("--qa-out=")
	run.call_deferred()

func check(value: bool, label: String) -> void:
	checks += 1
	if not value: failures.append(label)

func run() -> void:
	root.unfocusable=true
	var bar:=Bar.new()
	root.add_child(bar)
	bar.hide()
	var assets: Array[Dictionary] = []
	for id:String in Bar.IDS:
		var tex:AtlasTexture=Bar.artwork(id)
		var img:=tex.atlas.get_image()
		check(img.has_mipmaps(), "minification levels for "+id)
		check(bar.buttons[id].texture_filter==CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS,"sampling on actual "+id+" button")
		assets.append({"id":id,"texture":tex,"filter":bar.buttons[id].texture_filter})
	for id:String in ["eggplant","mushroom","basin","room"]:
		var tex:=Truck.texture(id)
		check(tex!=null and tex.get_image().has_mipmaps(),"layered truck art "+id)
		assets.append({"id":id,"texture":tex,"filter":CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS})
	var portrait:AtlasTexture=Cast.texture("chenyuan_portrait")
	check(portrait.atlas.get_width()==1019 and portrait.atlas.get_height()==2180,"original portrait resolution")
	check(portrait.region.size.y>=1900,"full-height clean cutout")
	var original_paint := portrait.atlas.get_image()
	check(original_paint.get_pixel(773,1500).a>.99,"pale shopping bag stays opaque on dark backgrounds")
	check(original_paint.get_pixel(741,1320).a<.01,"the space inside the handle shows its backdrop")
	assets.append({"id":"chenyuan","texture":portrait,"filter":CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS})
	var renders:Array=[]
	for extent:int in [40,60,96]:
		var view:=SubViewport.new()
		view.size=Vector2i(assets.size()*128,256)
		view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		root.add_child(view)
		for row in 2:
			var bg:=ColorRect.new()
			bg.color=Color("292837") if row==0 else Color("fff4d9")
			bg.position.y=row*128
			bg.size=Vector2(view.size.x,128)
			view.add_child(bg)
			for i in assets.size():
				var item:Dictionary=assets[i]
				var art:=TextureRect.new()
				art.texture=item.texture
				if item.id in Bar.IDS and "display_icon" in bar.buttons[item.id] and bar.buttons[item.id].display_icon.is_valid():
					art.texture=bar.buttons[item.id].display_icon.call(float(extent))
				var native:Vector2=item.texture.get_size()
				art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
				art.texture_filter=item.filter
				art.size=(native*(extent/maxf(native.x,native.y))).round()
				art.position=Vector2(i*128,row*128)+((Vector2(128,128)-art.size)*.5).floor()
				view.add_child(art)
				renders.append({"id":item.id,"extent":extent,"row":row,"x":int(art.position.x),"y":int(art.position.y),"w":int(art.size.x),"h":int(art.size.y)})
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		var rendered:=view.get_texture().get_image()
		check(rendered.save_png(folder.path_join("paint-%d.png"%extent))==OK,"save render at "+str(extent))
		view.queue_free()
		await process_frame
	var f:=FileAccess.open(folder.path_join("samples.json"),FileAccess.WRITE)
	f.store_string(JSON.stringify(renders))
	f.close()
	bar.queue_free()
	await process_frame
	print("PAINT_SAMPLING checks=",checks," failures=",failures.size()," ",failures)
	quit(0 if failures.is_empty() else 1)

