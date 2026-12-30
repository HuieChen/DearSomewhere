extends RefCounted
## Anne's promise to go for a walk continues across one unbroken stretch of the coast.
const UI=preload("res://scripts/ui/paper_ui.gd")
const Loft=preload("res://scripts/campaign/postal_loft.gd")
const Art=preload("res://scripts/campaign/campaign_art.gd")
const Prints=preload("res://scripts/ui/kept_photo_view.gd")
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

static func room_view(game,side:String)->Control:
	var frame:=layer(game.stage,side)
	var room:=layer(frame,"Loft")
	var wall:=UI.texture(room,str(Art.get_binding("loft_background")),Loft.ROOM)
	game.RoomLight.attach(wall,"postal_loft",int(game.core.state.minute))
	for id:String in Loft.PHOTO_PLANES:
		if game.campaign.journey.state.evidence.has(id):
			var print_art:=Prints.place_on_surface(room,id,Loft.photo_plane(id))
			if Loft.PHOTO_PLANES[id] is Rect2:Loft.shade_paper(print_art,int(game.core.state.minute))
	room.scale=Vector2.ONE*1.76
	room.position=Vector2(-18,-98) if side=="LoftLeft" else Vector2(-1194,-188)
	return frame

const Walker = preload("res://scripts/rebuild/final_walker.gd")
const Camera = preload("res://scripts/ui/field_camera.gd")
const Hand = preload("res://scripts/rebuild/character_handwriting.gd")
const DUSK := "res://assets/authoring/streets_20261101/residential_sunset.png"
const NIGHT := "res://assets/authoring/streets_20261101/residential_night.jpg"
const LOGO := preload("res://assets/authoring/opening_cover_20261204/elements/logo.png")
const IVORY := Color("fff8e9")
const HONEY := Color("ffda9f")
const MATTE := 104.0
const WALK := 21.0
const LAST_LIGHT := 29.0

static func prepare(tree:SceneTree) -> void:
	for file in [DUSK,NIGHT]:
		ResourceLoader.load_threaded_request(file,"Texture2D")
	# A cold replay has eight seconds before the title. Space the full-size
	# uploads out instead of filling the GPU queue with consecutive poses.
	Walker.prepare_street(tree,8)

static func cancel_preparation() -> void:
	for file in [DUSK,NIGHT]:
		if ResourceLoader.load_threaded_get_status(file)!=ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			ResourceLoader.load_threaded_get(file)

# Only prints taken on this journey can enter the credits. Never open arbitrary
# paths or put the player's message, save file or file names on screen.
static func print_files(game) -> Array[String]:
	var chosen: Array[String] = []
	var state:Dictionary=game.campaign.journey.state
	var album:Variant=state.get("closing_photos",[])
	var files:Array=album.duplicate() if album is Array else []
	# The children asked what the town looked like. End the same four-print
	# sequence on the answer the player kept, even after later takes at that spot.
	var chosen_reply:String=str(state.get("flags",{}).get("town_reply_photo",""))
	if not chosen_reply.is_empty() and state.get("events",{}).get("solmere",{}).get("done",false):
		files.append(chosen_reply)
	if files.is_empty():return chosen
	var directory:String = game._photo_directory()
	var available:=Camera.photo_paths(directory)
	var places:Dictionary={}
	files.reverse()
	for file in files:
		if not file is String or file.get_file()!=file:continue
		var path:String=directory.path_join(file)
		if path not in available:continue
		var info:=Camera.photo_metadata(path)
		var key:=str(info.get("object",""))
		if key.is_empty():key=str(info.get("location_id",""))
		if key.is_empty():key=str(info.get("location",file))
		if key.is_empty():key=file
		if key in places:continue
		chosen.push_front(path)
		places[key]=true
		if chosen.size()==4:break
	return chosen

static func ink(parent:Control,id:String,words:String,box:Rect2,points:int,small:=false)->Label:
	var label:=Label.new()
	label.name=id
	label.text=words
	label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font",UI.ACTION_FONT if small else Hand.font_for("Anne",true))
	label.add_theme_font_size_override("font_size",points)
	label.add_theme_color_override("font_color",HONEY if small else IVORY)
	label.add_theme_color_override("font_shadow_color",Color("10182785"))
	label.add_theme_constant_override("shadow_offset_y",2)
	label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	UI.place(label,parent,box)
	return label

static func vignette(parent:Control)->void:
	var falloff:=Gradient.new()
	falloff.offsets=PackedFloat32Array([0.0,.19,.33,.58,1.0])
	falloff.colors=PackedColorArray([Color("101329dc"),Color("171932cc"),Color("171a33b1"),Color("1b1c3200"),Color("1b1c3200")])
	var light:=GradientTexture2D.new()
	light.gradient=falloff
	light.width=512
	light.height=2
	var shade:=photo(parent,light)
	shade.name="CreditFalloff"
	shade.stretch_mode=TextureRect.STRETCH_SCALE

static func dedication(game)->String:
	var letter:Dictionary=game.campaign.journey.state.events.get("somewhere",{}).get("choices",{}).get("0",{})
	match str(letter.get("recipient","")):
		"外婆":return game._tr("写给外婆","For Grandma")
		"未来的自己":return game._tr("写给未来的自己","For my future self")
		"陌生人":return game._tr("写给陌生人","For a stranger")
	return game._tr("寄往远方","To Somewhere")

# Use the same committed receipts as the mail records, without exposing
# private correspondence or giving credit for a parcel that was only picked up.
static func signatures(game,roll:Control,y:float)->float:
	var journey=game.campaign.journey
	var names:Array[String]=[]
	var english:bool=game.preferences.values.language=="en"
	for token:String in journey.DELIVERY_MILESTONES:
		var record:Dictionary=journey.delivery_record(token)
		if record.is_empty():continue
		var signer:=str(record.get("signer",record.recipient_en if english else record.recipient))
		# The end roll names the resident, even on pre-name birthday receipts.
		if token=="music_home:2" or signer in ["Siri","小浣熊","Raccoon"]:
			signer=game._tr("小浣熊Siri","Siri the raccoon")
		if signer not in names:names.append(signer)
	if names.is_empty():return y
	ink(roll,"ReceivedBy",game._tr("在回执上留下名字的人","SIGNED FOR BY"),Rect2(72,y,520,46),24,true)
	y+=60.0
	for i in names.size():
		var x:=72.0+260.0*(i%2)
		if i==names.size()-1 and i%2==0:x=202.0
		var nameplate:=ink(roll,"Signer%d"%i,names[i],Rect2(x,y,260,68),40)
		nameplate.add_theme_font_override("font",Hand.font_for(names[i],english))
		UI.contain_caption(nameplate)
		if i%2==1 or i==names.size()-1:y+=69
	return y+55.0

# Keep the player's words with the decoded image, not its queue position:
# moving or damaging one PNG must not shift captions onto the next print.
# Leave the roll geometry and the walk's clock identical even for long notes.
static func annotate(still:TextureRect,width:float)->void:
	var line:=str(still.texture.get_meta("album_inscription",""))
	if line.is_empty() or line.length()>48 or line.contains("\n") or line.contains("\r"):return
	var face:=Hand.font_for("Anne",Hand.is_latin_line(line))
	var points:=28
	while points>=22:
		var area:=face.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,points)
		if area.x<=width-26 and area.y<=39:break
		points-=1
	if points<22:return
	var caption:=ink(still,"PhotoInscription","",Rect2((still.size.x-width)*.5,165,width,40),points)
	caption.add_theme_font_override("font",face)
	caption.add_theme_color_override("font_color",IVORY)
	caption.text=line
	# Fallback glyphs can expand a Label past the font's measured ascent.
	var dims:=caption.get_combined_minimum_size().max(Vector2(width,40))
	var fit:=minf(width/dims.x,40.0/dims.y)
	if fit<.72:
		still.remove_child(caption)
		caption.queue_free()
		return
	caption.size=dims
	caption.scale=Vector2.ONE*fit
	caption.position=Vector2((still.size.x-dims.x*fit)*.5,185-dims.y*fit*.5)
	still.size.y=164
	still.set_meta("matte_height",205.0)

static func credits(game,shot:Control,prints:Array[Texture2D])->Control:
	var roll:=layer(shot,"ClosingCredits")
	const LEFT:=72.0
	var width:=520.0
	var y:=0.0
	var cast: Array = [
		[game._tr("第一封信","THE FIRST LETTER"),game._tr("外婆","Grandma")],
		[game._tr("收信人","ADDRESSED TO"),"Anne"],
		[game._tr("邮局","THE POST OFFICE"),"Mossner"],
		[game._tr("街角书店","THE CORNER BOOKSHOP"),"Maya"],
		[game._tr("最后一封信","THE LAST LETTER"),game._tr("你","You")]]
	for i in cast.size():
		if i==4:
			await shot.get_tree().process_frame
			y=signatures(game,roll,y)
		ink(roll,"Role%d"%i,cast[i][0],Rect2(LEFT,y,width,42),24,true)
		var nameplate:=ink(roll,"Name%d"%i,cast[i][1],Rect2(LEFT,y+40,width,78),62)
		if game.preferences.values.language!="en" and i in [0,4]:
			nameplate.add_theme_font_override("font",Hand.font_for("外婆",false))
			nameplate.add_theme_font_size_override("font_size",48)
		y+=177.0
		if i==1 and not prints.is_empty():
			ink(roll,"PhotoCredit",game._tr("你在小镇拍下的照片","PHOTOGRAPHS BY YOU"),Rect2(LEFT,y,width,44),23,true)
			y+=70.0
			for j in prints.size():
				var still:=photo(roll,prints[j],Rect2(LEFT+72,y,width-144,205))
				still.name="Memory%d"%j
				still.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				annotate(still,width)
				y+=243.0
			y+=28.0
	if not game.campaign.journey.state.events.get("somewhere",{}).get("choices",{}).get("0",{}).get("paper_flight",false):ink(roll,"Dedication",dedication(game),Rect2(LEFT,y-55,width,50),27,true)
	roll.set_meta("roll_extent",y)
	return roll

static func play(game,outgoing)->void:
	var stage:Control=game.stage
	var tree:=stage.get_tree()
	var shot:=layer(stage,"LastWalk")
	# Keep the opaque, moving title above each partially mounted layer.
	# The plane stays on the outgoing clock until the road is ready.
	outgoing.move_to_front()
	shot.clip_contents=true
	var road:=layer(shot,"Coast")
	# The two paintings have the same landmarks. Lock them to one world so
	# that the streetlamps light up in place while the camera follows Anne.
	var paintings:Array[TextureRect]=[]
	for path in [DUSK,NIGHT]:
		while ResourceLoader.load_threaded_get_status(path)==ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await tree.process_frame
		var painting:=ResourceLoader.load_threaded_get(path) as Texture2D
		if not painting: painting=load(path) as Texture2D
		if not painting:continue
		if paintings.is_empty():
			road.size=Vector2(900.0*painting.get_width()/painting.get_height(),900)
		var panel:=photo(road,painting,Rect2(Vector2.ZERO,road.size))
		panel.stretch_mode=TextureRect.STRETCH_SCALE
		panel.name="Sunset" if paintings.is_empty() else "Night"
		paintings.append(panel)
	var twilight:TextureRect=paintings.back() if paintings.size()>1 else null
	if twilight:twilight.modulate.a=0.0
	await tree.process_frame
	await Walker.prepare_street(tree)
	var anne:=Walker.new()
	anne.name="AnneOnThePromenade"
	anne.actor_height=188.0
	var destination:=road.size.x*.609
	var from_x:=destination-2350.0
	anne.max_speed=(destination-from_x)/WALK
	UI.place(anne,road,Rect2(Vector2.ZERO,road.size))
	anne.configure(null,Rect2(0,752,road.size.x,0),Vector2(from_x,752))
	anne.modulate=Color("ffe3c9")
	anne.footstep.connect(func():game.sound.play("step",-9.0))
	road.position=Vector2(923.0-from_x,-4)
	vignette(shot)
	await tree.process_frame
	var prints:Array[Texture2D]=outgoing.credits_prints
	var roll:=await credits(game,shot,prints)
	await tree.process_frame
	roll.position.y=838
	var entries:=roll.get_children()
	var travel:=float(roll.get_meta("roll_extent"))+836.0
	var frames:Array[String]=["Promenade"]
	for i in prints.size():frames.append("Memory%d"%i)
	frames.append("Lookout")
	stage.set_meta("closing_frames",frames)
	# A fixed closing note after the variable-length photos and receipts.
	# Keep the right side of the frame open for Anne at the lookout.
	var words:String=game._tr("你在小镇遇见的大多数人，\n都以创作组成员为原型。","Most of the people you met in town\nwere based on members of our team.")
	var origins:=ink(shot,"TownOrigins",words,Rect2(42,340,636,124),32,true)
	origins.add_theme_constant_override("line_spacing",9)
	origins.add_theme_color_override("font_color",IVORY)
	origins.modulate.a=0
	var studio:=ink(shot,"StudioCredit",game._tr("100 Game 制作","A 100 Game Production"),Rect2(83,492,554,65),29,true)
	studio.modulate.a=0
	for bottom in [false,true]:
		var bar:=ColorRect.new()
		bar.color=Color("090e18")
		bar.mouse_filter=Control.MOUSE_FILTER_IGNORE
		UI.place(bar,shot,Rect2(0,900-MATTE if bottom else 0.0,1600,MATTE))
	var black:=ColorRect.new()
	black.name="ClosingBlack"
	black.color=Color.BLACK
	black.mouse_filter=Control.MOUSE_FILTER_IGNORE
	UI.place(black,stage,Screen)
	black.modulate.a=0
	outgoing.move_to_front()
	anne.walk_to(Vector2(destination,752))
	# Use the same step for Anne and the tracking camera, including after
	# a missed frame. The normal street walker runs later than process_frame.
	anne.set_process(false)
	var gain_on_entry:float=stage.get_meta("score_gain",.84)
	var seconds:=0.0
	var warming_cover:=false
	while seconds<LAST_LIGHT:
		await tree.process_frame
		if not is_instance_valid(stage) or stage!=game.stage:return
		if not is_instance_valid(outgoing):return
		anne.set_process(false)
		var dt:float=outgoing.reading_delta()
		if dt<=0.0:continue
		if not warming_cover and (seconds>=23.2 or outgoing.skipped):
			warming_cover=true
			game.prepare_title_return()
		if stage.get_meta("skip_closing",false):
			# Include the salutation if the skip lands mid-dissolve.
			black.move_to_front()
			var start_alpha:=black.modulate.a
			var age:=0.0
			while age<.68:
				age+=outgoing._dt()
				black.modulate.a=lerpf(start_alpha,1.0,smoothstep(0,.68,age))
				stage.set_meta("score_gain",(1.0-black.modulate.a)*gain_on_entry)
				await tree.process_frame
				if not is_instance_valid(stage) or stage!=game.stage:return
				anne.set_process(false)
			break
		seconds+=dt
		outgoing.reveal_walk(seconds)
		# Losing window focus cancels ordinary trips. Complete this authored walk on return.
		if not anne.walking and anne.foot.x<destination-1.0:
			anne.walk_to(Vector2(destination,752))
			anne.set_process(false)
		anne.advance_motion(dt)
		var dark:=smoothstep(5.0,20.8,seconds)
		if twilight:twilight.modulate.a=dark
		anne.modulate=Color("ffe3c9").lerp(Color("abb8ed"),dark)
		var lead:=smoothstep(0.0,23.0,seconds)
		var settle:=smoothstep(18.8,LAST_LIGHT,seconds)
		road.scale=Vector2.ONE*(1.0+.075*settle)
		outgoing.flight.promenade=seconds
		var wind:Vector2=outgoing.flight.breeze(maxf(0.0,outgoing.flight.air_seconds-.32))
		road.position.x=923.0+164.0*lead-anne.foot.x*road.scale.x-wind.x*.24
		road.position.y=-4.0-650.0*(road.scale.y-1.0)
		roll.position.y=838.0-travel*clampf((seconds-.65)/20.0,0.0,1.0)
		roll.modulate.a=smoothstep(.45,1.65,seconds)*(1.0-smoothstep(19.1,20.65,seconds))
		# Let a whole name or photograph leave before the matte cuts through it.
		for entry:Control in entries:
			var top:=roll.position.y+entry.position.y
			var clearance:=minf(top-MATTE,Screen.size.y-MATTE-top-float(entry.get_meta("matte_height",entry.size.y)))
			entry.modulate.a=smoothstep(0.0,72.0,clearance)
		origins.modulate.a=smoothstep(20.65,21.75,seconds)
		studio.modulate.a=smoothstep(21.8,23.2,seconds)
		black.modulate.a=smoothstep(26.2,LAST_LIGHT,seconds)
		outgoing.flight.modulate.a=1.0-black.modulate.a
		stage.set_meta("score_gain",(1.0-black.modulate.a)*gain_on_entry)
		if black.modulate.a>=.9999:break
	black.modulate.a=1
	outgoing.phase="black"
	outgoing.flight.hide()
	stage.remove_child(shot)
	shot.queue_free()
	stage.set_meta("closing_finished",true)
	stage.set_meta("closing_score",false)
