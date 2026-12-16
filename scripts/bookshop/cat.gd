extends TextureRect
## The room art contains two footprints, while the actual figures live on
## separate layers. Restore the local tile colour before building mipmaps.
const IMAGE=preload("res://assets/bookshop/black_cat.png")
const SOUNDS={"head":preload("res://assets/bookshop/purr.wav"),"rump":preload("res://assets/bookshop/meow.wav"),"tail":preload("res://assets/bookshop/growl.wav"),"belly":preload("res://assets/bookshop/growl.wav")}
const UI=preload("res://scripts/ui/paper_ui.gd")
const Profile=preload("res://scripts/bookshop/profile.gd")
const TILE=Rect2i(1012,1248,127,74)
static var shade:Texture2D
var player:=AudioStreamPlayer.new()
var cooldown:Dictionary={}
var last:=""
var pending:=""
var transition:Tween
var down:=false
var switched:=0
var alpha:Image
var level:=.7
var strokes:=0

static func clear_floor(pixels:Image)->void:
	if pixels.get_size()!=Vector2i(2560,1440):return
	if pixels.has_mipmaps():pixels.clear_mipmaps()
	var shadow:=pixels.get_region(TILE)
	shadow.convert(Image.FORMAT_RGBA8)
	for rect:Rect2i in [Rect2i(738,1315,181,104),TILE]:
		var light:=rect==TILE
		var sample:=pixels.get_pixel(1070,1242) if light else pixels.get_pixel(813,1422)
		for x in range(rect.position.x,rect.end.x):
			for y in range(rect.position.y,rect.end.y):
				var c:=pixels.get_pixel(x,y)
				if c.r<sample.r-.028:
					pixels.set_pixel(x,y,sample)
				elif light:shadow.set_pixel(x-rect.position.x,y-rect.position.y,Color.TRANSPARENT)
	shade=ImageTexture.create_from_image(shadow)
	pixels.generate_mipmaps()

func _ready()->void:
	texture=IMAGE
	expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	alpha=IMAGE.get_image()
	if alpha.is_compressed():alpha.decompress()
	if shade:
		var under:=UI.texture(self,"",Rect2((Vector2(TILE.position)-Vector2(1000,1040))/1.6,Vector2(TILE.size)/1.6))
		under.texture=shade
		under.show_behind_parent=true
	mouse_default_cursor_shape=CURSOR_POINTING_HAND
	player.bus="SolmereFoley"
	add_child(player)
	load_level()
	player.finished.connect(func():
		if down and last=="head":player.play())
	mouse_exited.connect(stop)
	visibility_changed.connect(func():
		if not is_visible_in_tree():stop())

func load_level()->void:
	level=Profile.new().data.settings.get("cat",.7)

func region(p:Vector2)->String:
	var v:=Vector2i(p*IMAGE.get_size()/size)
	if not Rect2i(Vector2i.ZERO,alpha.get_size()).has_point(v) or alpha.get_pixelv(v).a<.6:return ""
	if v.y<=96:return "head"
	if v.x>=130:return "tail"
	if v.y>=197 and v.x>=78:return "rump"
	# Only the narrow visible front below the chest. Exclude back and neck.
	if v.y>=151 and v.y<207 and v.x<65:return "belly"
	return ""

func _has_point(p:Vector2)->bool:return region(p)!=""

func _gui_input(e:InputEvent)->void:
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		if e.canceled:
			stop()
			accept_event()
			return
		down=e.pressed
		if down:touch(region(e.position),true)
		elif last=="head" and player.get_playback_position()>.65:stop()
		accept_event()
	elif e is InputEventMouseMotion and down:
		var part:=region(e.position)
		if part=="":stop()
		elif part!=last:touch(part)

func touch(part:String,direct:=false)->void:
	var now:=Time.get_ticks_msec()
	# Crossing boundaries while stroking is debounced. A fresh press is
	# intentional even when it lands before the previous fade has ended.
	if part=="" or (not direct and now<switched) or now<cooldown.get(part,0) or level<=0:return
	if part==pending:return
	if part==last and player.playing:return
	if transition and transition.is_valid():transition.kill()
	pending=part
	switched=now+120
	transition=create_tween()
	if player.playing:transition.tween_property(player,"volume_db",-55.0,.09)
	transition.tween_callback(func():
		player.stop()
		last=part
		pending=""
		cooldown[part]=Time.get_ticks_msec()+int({"head":300,"rump":1200,"tail":2000,"belly":2000}[part])
		player.stream=SOUNDS[part]
		player.volume_db=linear_to_db(level)
		player.play()
		strokes+=1)

func stop()->void:
	down=false
	last=""
	pending=""
	if transition and transition.is_valid():transition.kill()
	if not player.playing or not is_inside_tree():return
	transition=create_tween()
	transition.tween_property(player,"volume_db",-55.0,.10)
	transition.tween_callback(player.stop)

func _notification(what:int)->void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_WINDOW_FOCUS_OUT]:stop()

