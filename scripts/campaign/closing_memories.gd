extends RefCounted
## The last shift is a sequence of pictures, with no live toolbar or title buttons.
const UI=preload("res://scripts/ui/paper_ui.gd")
const Loft=preload("res://scripts/campaign/postal_loft.gd")
const Art=preload("res://scripts/campaign/campaign_art.gd")
const Prints=preload("res://scripts/ui/kept_photo_view.gd")
const Office=preload("res://scripts/rebuild/post_office_layout_review.gd")
const Screen=Rect2(0,0,1600,900)

static func layer(parent:Control,id:String)->Control:
	var item:=Control.new()
	item.name=id
	item.mouse_filter=Control.MOUSE_FILTER_IGNORE
	UI.place(item,parent,Screen)
	return item

static func photo(parent:Control,texture:Texture2D,rect:=Screen)->TextureRect:
	var image:=TextureRect.new()
	image.texture=texture
	image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	image.mouse_filter=Control.MOUSE_FILTER_IGNORE
	UI.place(image,parent,rect)
	return image

static func crop(art:Texture2D,region:Rect2)->AtlasTexture:
	var result:=AtlasTexture.new()
	result.atlas=art
	result.region=region
	result.filter_clip=true
	return result

static func room_view(game,side:String)->Control:
	var frame:=layer(game.stage,side)
	var room:=layer(frame,"Loft")
	var wall:=UI.texture(room,str(Art.get_binding("loft_background")),Loft.ROOM)
	game.RoomLight.attach(wall,"postal_loft",int(game.core.state.minute))
	for id:String in Loft.PHOTO_PLANES:
		if game.campaign.journey.state.evidence.has(id):
			Prints.place_on_surface(room,id,PackedVector2Array(Loft.PHOTO_PLANES[id]))
	room.scale=Vector2.ONE*1.76
	room.position=Vector2(-18,-98) if side=="LoftLeft" else Vector2(-1194,-188)
	return frame

static func album(game)->Array[Control]:
	var stage:Control=game.stage
	var frames:Array[Control]=[room_view(game,"LoftLeft"),room_view(game,"LoftRight")]
	var desk:=layer(stage,"PostOffice")
	photo(desk,crop(Office.SOURCE,Office.REGIONS[0]))
	photo(desk,crop(Office.COUNTER_SOURCE,Office.REGIONS[0]))
	frames.append(desk)
	var street:=Image.load_from_file("res://assets/authoring/streets_20261101/residential_sunset.png")
	if street!=null and not street.is_empty():
		var lookout:=layer(stage,"Lookout")
		photo(lookout,ImageTexture.create_from_image(street.get_region(Rect2i(3890,0,1067,600))))
		frames.append(lookout)
	var directory:String=game._photo_directory()
	var available:=preload("res://scripts/ui/field_camera.gd").photo_paths(directory)
	var chosen:Array[Control]=[]
	var places:Dictionary={}
	var paths:Array=game.campaign.journey.state.get("closing_photos",[]).duplicate()
	paths.reverse()
	for file in paths:
		if not file is String or file.get_file()!=file:continue
		var path:=directory.path_join(file)
		if path not in available:continue
		var info:=preload("res://scripts/ui/field_camera.gd").photo_metadata(path)
		var key:String=str(info.get("object",info.get("location_id",info.get("location",file))))
		if key in places:continue
		var print_image:=Image.load_from_file(path)
		if print_image==null or print_image.is_empty():continue
		if print_image.get_width()>1800:
			print_image.resize(1800,roundi(1800.0*print_image.get_height()/print_image.get_width()),Image.INTERPOLATE_BILINEAR)
		var item:=layer(stage,"Memory"+str(chosen.size()))
		item.set_meta("source_file",file)
		var backing:=ColorRect.new()
		backing.color=Color("151317")
		backing.mouse_filter=Control.MOUSE_FILTER_IGNORE
		UI.place(backing,item,Screen)
		photo(item,ImageTexture.create_from_image(print_image)).stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		places[key]=true
		chosen.push_front(item)
		if chosen.size()==4:break
	for item in chosen:item.move_to_front()
	frames.append_array(chosen)
	return frames

static func play(game,outgoing)->void:
	var stage:Control=game.stage
	var cover:=stage.get_node("UserCoverArt") as TextureRect
	var frames:=album(game)
	var duration:=19.2/float(frames.size())
	for frame in frames:
		frame.pivot_offset=Screen.get_center()
		frame.modulate.a=0
	cover.move_to_front()
	cover.modulate.a=0
	outgoing.move_to_front()
	var names:Array[String]=[]
	for frame in frames:
		names.append(frame.name)
		var motion:=frame.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		motion.tween_property(frame,"scale",Vector2.ONE*1.045,duration+.8)
		if frame==frames.front():
			frame.modulate.a=1
			await outgoing.uncover(false,0.0,.8)
			outgoing.queue_free()
		else:
			await frame.create_tween().set_trans(Tween.TRANS_SINE).tween_property(frame,"modulate:a",1.0,.8).finished
		await stage.get_tree().create_timer(duration-.8).timeout
	stage.set_meta("closing_frames",names)
	await cover.create_tween().set_trans(Tween.TRANS_SINE).tween_property(cover,"modulate:a",1.0,1.2).finished
	for frame in frames:frame.queue_free()
	await stage.get_tree().create_timer(2.1).timeout
	var unit:=Vector2(1600.0/7262.0,900.0/4085.0)
	var title:=photo(stage,preload("res://assets/authoring/opening_cover_20261204/elements/logo.png"),Rect2(Vector2(307,267)*unit,Vector2(2525,1152)*unit))
	title.name="ClosingTitle"
	title.modulate.a=0
	await title.create_tween().tween_property(title,"modulate:a",1.0,1.1).finished
	await stage.get_tree().create_timer(2.3).timeout
	var black:=ColorRect.new()
	black.name="ClosingBlack"
	black.color=Color.BLACK
	black.mouse_filter=Control.MOUSE_FILTER_IGNORE
	UI.place(black,stage,Screen)
	black.modulate.a=0
	await black.create_tween().set_trans(Tween.TRANS_SINE).tween_property(black,"modulate:a",1.0,1.4).finished
	title.queue_free()
	cover.queue_free()
	await stage.get_tree().create_timer(.7).timeout
	var credit:=Label.new()
	credit.name="StudioCredit"
	credit.text="100 Game制作"
	credit.add_theme_font_override("font",preload("res://scripts/rebuild/character_handwriting.gd").font_for("Anne"))
	credit.add_theme_font_size_override("font_size",54)
	credit.add_theme_color_override("font_color",Color("fff7e6"))
	credit.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	credit.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	credit.mouse_filter=Control.MOUSE_FILTER_IGNORE
	credit.visible_characters_behavior=TextServer.VC_CHARS_AFTER_SHAPING
	credit.visible_characters=0
	UI.place(credit,stage,Screen)
	for i in credit.text.length():
		await stage.get_tree().create_timer(.15 if i!=8 else .35).timeout
		credit.visible_characters=i+1
	await stage.get_tree().create_timer(2.4).timeout
	await credit.create_tween().tween_property(credit,"modulate:a",0.0,.85).finished
	stage.remove_child(credit)
	credit.queue_free()
	stage.set_meta("closing_finished",true)
	stage.set_meta("closing_score",false)
