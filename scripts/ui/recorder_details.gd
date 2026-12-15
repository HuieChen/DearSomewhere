extends AudioStreamPlayer
## One nearby gesture at a time. This player belongs to the recorder, not the road.
## Its signal passes through the same environment bus as the real street sounds.
const FOLEY:="res://assets/audio/foley/"
const KITCHEN:="res://modules/restaurant/assets/audio/recorded/"
# The Cynic Project, Vaporware (CC0). Credits and fingerprint in assets/audio/settings-music-provenance.json.
const DISC:="res://assets/audio/settings_vaporware.ogg"
# Each event specifies its source, level in dB and time to the next contact.
# The last gap leaves room for the original, continuously running ambience.
const GESTURES:={
	"chess":[["chess_gather.wav",-15,.54],["chess_stone.wav",-13,1.15],["chess_stone.wav",-16,5.8]],
	"stamp":[["paper_slide.wav",-15,.62],["stamp_2.wav",-9,.47],["paper_1.wav",-14,6.2]],
	"paper":[["paper_unfold.wav",-11,1.81],["paper_3.wav",-16,6.4]],
	"book":[["paper_2.wav",-11,.88],["paper_1.wav",-12,7.2]],
	"sleeve":[["paper_slide.wav",-14,.61],["paper_2.wav",-13,7.4]],
	"disc":[[DISC,-22,14.0]],
	"cards":[["tarot/fan-spread.wav",-16,1.5],["tarot/place-tight-1.wav",-17,.44],["tarot/place-tight-2.wav",-16,6.8]],
	"board":[[KITCHEN+"chop_01.wav",-13,.49],[KITCHEN+"chop_02.wav",-14,.47],[KITCHEN+"chop_soft_01.wav",-14,6.1]],
	"bag":[["paper_3.wav",-16,.84],["cord_friction.wav",-17,7.8]],
	"crate":[["wood_piece.wav",-10,.52],["wood_piece.wav",-12,8.3]],
	"spray":[["water_touch_3.wav",-18,.37],["water_touch_2.wav",-17,5.4]],
	"scope":[["tool_metal.wav",-16,10.5]]
}
const LABELS:={
	"chess":["棋子","Stones"],"stamp":["邮戳","Postmark"],"paper":["信纸","Letter paper"],
	"book":["翻页","Pages"],"sleeve":["纸套","Sleeve"],"disc":["唱针","Needle"],
	"cards":["洗牌","Cards"],"board":["切菜","Chopping"],"bag":["纸袋","Paper bag"],
	"crate":["木箱","Crate"],"spray":["水滴","Droplets"],"scope":["调焦","Focus dial"]
}
const OUTSIDE:={
	"chess":"chess","post_stamp":"stamp","book_pages":"book","record_sleeve":"sleeve",
	"tarot_cards":"cards","food_truck":"board","market":"bag","grocery_bell":"crate","fountain":"spray"
}
const INSIDE:={"bookstore":"book","tarot_shop":"cards","record_store":"sleeve","counter":"stamp",
	"post_office_room":"stamp","writing_room":"paper","observatory":"scope"}
var room:=""
var captured:Array[String]=[]
var current:=""
var target_gain:=0.0
var _gain:=0.0
var _index:=0
var _wait:=0.0
var _age:=0.0
var _level:=0.0
var _loaded:Dictionary={}

static func label_for(data:Dictionary,locale:String)->String:
	var heard=data.get("field_details",[])
	if heard is Array and not heard.is_empty() and LABELS.has(heard[0]):
		return LABELS[heard[0]][int(locale=="en")]
	return ""

func _ready()->void:
	bus="SolmereAmbience"
	volume_db=-80

func arm()->void:
	captured.clear()
	# Do not restart a note or a gesture already under the microphone.
	if not playing and _index==0:_wait=minf(_wait,.34)

func _nearby(road:Control,aim:Vector2)->String:
	target_gain=0.0
	if not is_instance_valid(road):
		if room=="record_store" and aim.distance_to(Vector2(192,798))<260:
			target_gain=1.0-.85*smoothstep(100.0,260.0,aim.distance_to(Vector2(192,798)))
			return "disc"
		if not INSIDE.has(room):return ""
		target_gain=.84
		return INSIDE[room]
	if not is_instance_valid(road.courier) or not is_instance_valid(road.field_sound):return ""
	var ear:Vector2=road.courier.foot-Vector2(0,210)
	var best:=""
	for source:Dictionary in road.field_sound.sources:
		if not OUTSIDE.has(source.id):continue
		var distance:=ear.distance_to(source.at)
		if distance>840.0:continue
		var open:Callable=source.is_open
		if open.is_valid() and not open.call():continue
		if source.id in ["chess","post_stamp","market","grocery_bell"] and (road.display_minute<360 or road.display_minute>=1140):continue
		var strength:=(1.0-smoothstep(300.0,840.0,distance))*(1.0-.72*smoothstep(160.0,810.0,aim.distance_to(source.at)))
		if strength>maxf(.09,target_gain):
			target_gain=strength
			best=OUTSIDE[source.id]
	return best

func _stream(path:String)->AudioStream:
	if not _loaded.has(path):
		var sample:AudioStream
		var source:=path if path.begins_with("res://") else FOLEY+path
		if source.ends_with(".wav") and FileAccess.file_exists(source) and not source.begins_with(KITCHEN):
			sample=AudioStreamWAV.load_from_file(source)
		elif ResourceLoader.exists(source):
			sample=load(source) as AudioStream
		_loaded[path]=sample
	return _loaded[path]

func listen(delta:float,road:Control,aim:Vector2,enabled:bool,taking:bool)->void:
	var wanted:=_nearby(road,aim) if enabled else ""
	var changing:=wanted!=current
	if changing and not playing:
		current=wanted
		_index=0
		_wait=.36 if taking else .58
		_gain=0
		changing=false
	_wait-=delta
	if current.is_empty():return
	if not changing and not playing and _wait<=0:
		var pattern:Array=GESTURES[current]
		var event:Array=pattern[_index]
		_index=(_index+1)%pattern.size()
		_wait=float(event[2])
		_level=db_to_linear(float(event[1]))
		_age=0
		stream=_stream(event[0])
		if stream==null:return
		_gain=0.0 if current=="disc" else target_gain*_level
		volume_db=linear_to_db(maxf(.0001,_gain))
		# One four-second piano phrase at the stylus. The rest of the shop stays quiet.
		play(8.0 if current=="disc" else 0.0)
	if not playing:return
	_age+=delta
	var desired:=0.0 if changing else target_gain*_level
	if current=="disc":
		desired*=smoothstep(0.0,.25,_age)*(1.0-smoothstep(3.45,4.0,_age))
	_gain=lerpf(_gain,desired,1.0-exp(-delta*21.0))
	volume_db=linear_to_db(maxf(.0001,_gain))
	if (changing and _gain<.0005) or (current=="disc" and _age>=4.08):
		stop()
	elif taking and not changing and _gain>.002 and current not in captured:
		captured.append(current)
