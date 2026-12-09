extends RefCounted
## Individual writing profiles, informed by NPC DESIGN V7 and user overrides.
## Font files remain original OFL bytes. Variation is applied only at rendering.
const PEN=preload("res://assets/fonts/handwriting/LXGWWenKaiTC-Regular.ttf")
const FINE=preload("res://assets/fonts/handwriting/LXGWWenKaiTC-Light.ttf")
const LOOSE=preload("res://assets/fonts/handwriting/LongCang-Regular.ttf")
const BRUSH=preload("res://assets/fonts/handwriting/MaShanZheng-Regular.ttf")
const ROCK=preload("res://assets/fonts/handwriting/ZhiMangXing-Regular.ttf")
const ROUND=preload("res://assets/fonts/ZCOOLKuaiLe.ttf")
const MARKER=preload("res://assets/fonts/handwriting/LXGWMarkerGothic-Regular.ttf")
const LATIN=preload("res://assets/fonts/Caveat.ttf")
const FALLBACK=preload("res://assets/fonts/NotoSansSC.ttf")
const Effect=preload("res://scripts/rebuild/handwriting_effect.gd")
const SOFT=preload("res://assets/fonts/ChillRoundF.ttf")
const KALAM=preload("res://assets/fonts/handwriting/latin/Kalam-Light.ttf")
const ITIM=preload("res://assets/fonts/handwriting/latin/Itim-Regular.ttf")
const PATRICK=preload("res://assets/fonts/handwriting/latin/PatrickHand-Regular.ttf")
const HANDLEE=preload("res://assets/fonts/handwriting/latin/Handlee-Regular.ttf")
const SCRIPT=preload("res://assets/fonts/handwriting/latin/BadScript-Regular.ttf")
const GRANDMA_FILE="res://assets/fonts/grandma_20261205/Xiaolai-Regular.ttf"
static var grandma_face:FontFile
const ALIASES={
	"主角":"Anne","安妮":"Anne","你":"Anne","我":"Anne","you":"Anne","courier":"Anne",
	"jo":"外婆","grandma":"外婆","grandmother":"外婆","西西":"cici","巫巫":"cici","cc":"cici","wu_wu":"cici","community":"cici",
	"monster":"Mossner","mauser":"Mossner","monssner":"Mossner","邮局管理员":"Mossner",
	"chenyuan":"尘缘","foodtruckguest":"尘缘","石泳琪":"咸鱼","餐车摊主":"咸鱼","餐车老板":"咸鱼","chef":"咸鱼","xianyu":"咸鱼","shi_yongqi":"咸鱼",
	"tarotguest":"夏透明","塔罗师":"夏透明","xia touming":"夏透明","xia_touming":"夏透明","yu xingqing":"宇星晴","yuxingqing":"宇星晴",
	"naonao":"闹闹","mingming":"冥冥","grocer":"冥冥","xiaoliu":"周晓六","zhou xiaoliu":"周晓六","zhou_xiaoliu":"周晓六",
	"record_clerk":"Xanni","lookout":"Rae","bookseller":"Maya","resident":"Arthur","老爷爷":"Arthur","老先生":"Arthur",
	"黄毛乐队男":"guitarist","吉他手":"guitarist","nanxing":"南星","mayor nanxing":"南星","南星镇长":"南星",
	"raccoon":"小浣熊","gull":"海鸥","seagull":"海鸥","eileen":"艾琳","金帅":"Visible","child":"小孩","neighbor":"邻居","niangao":"年糕",
	"ruth_moran":"Ruth Moran","helena_voss":"Helena Voss","next_local_exceptions_clerk":"Community Clerk",
	"elsie_moran":"Elsie Moran","mira_vale":"Mira Vale","june_arlen":"June Arlen","community_clerk":"Community Clerk","community center clerk":"Community Clerk","社区登记员":"Community Clerk","主管":"Supervisor"
}
# Chinese face, dialogue size, ink, width, slant, tracking, baseline, pressure,
# emboldening, dialogue leading, English face. Paper stock controls the point size on letters.
const PROFILES={
	"Anne":[MARKER,28,"50464a",1.00,.012,0,.03,.005,0,9,HANDLEE],
	"cici":[ROUND,28,"664b57",1.035,-.015,1,.12,.012,.05,9,ITIM],
	"Mossner":[FINE,28,"44483f",.985,.025,1,.012,.002,0,9,KALAM],
	"Maya":[PEN,28,"303e44",1.0,.012,0,.025,.005,.04,9,KALAM],
	"Rae":[FINE,28,"344748",.93,.068,0,.035,.006,0,9,SCRIPT],
	"guitarist":[ROCK,29,"413e42",1.045,.058,1,.11,.016,.10,9,LATIN],
	"Arthur":[BRUSH,28,"54483f",1.015,-.025,1,.055,.009,0,10,KALAM],
	"Xanni":[LOOSE,29,"4e444c",1.045,.062,0,.08,.01,0,9,LATIN],
	"尘缘":[FINE,27,"454950",.96,-.018,0,.025,.004,0,9,HANDLEE],
	"冥冥":[MARKER,27,"514b54",.97,-.025,1,.055,.007,0,10,PATRICK],
	"周晓六":[LOOSE,28,"514c47",.93,-.038,0,.09,.01,0,9,PATRICK],
	"BEETMAN":[MARKER,29,"444b40",1.08,-.008,1,.065,.012,.17,9,ITIM],
	"夏透明":[FINE,28,"4b4652",1.04,-.004,2,.018,.003,0,10,SCRIPT],
	"宇星晴":[PEN,27,"434d57",.94,.055,2,.035,.005,0,9,HANDLEE],
	"咸鱼":[BRUSH,29,"55473e",1.07,.043,0,.08,.012,.09,9,PATRICK],
	"闹闹":[LOOSE,29,"604c43",.99,.095,0,.09,.012,.05,9,LATIN],
	"Theo":[MARKER,27,"404b42",.945,.006,0,.028,.004,.03,9,KALAM],
	"Siri":[SOFT,28,"51465a",.99,.037,1,.045,.007,0,9,ITIM],
	"南星":[ROUND,30,"614b38",1.09,.018,0,.10,.016,.18,10,PATRICK],
	"小浣熊":[ROUND,29,"514734",1.015,0,0,.08,.01,.17,9,PATRICK],
	"海鸥":[LOOSE,28,"365971",.96,.10,1,.11,.012,0,9,HANDLEE],
	"小孩":[MARKER,28,"50485b",1.02,.055,0,.09,.012,0,9,HANDLEE],
	"年糕":[SOFT,28,"5a485a",1.06,-.035,1,.07,.009,.06,9,ITIM],
	"Visible":[LOOSE,29,"384a77",1.025,.07,0,.065,.009,0,9,PATRICK],
	"同学们":[MARKER,28,"334d63",.985,-.012,0,.055,.008,.02,9,ITIM],
	"邻居":[PEN,28,"50483f",1.035,-.03,0,.04,.006,.02,9,PATRICK],
	"艾琳":[FINE,28,"514b43",.975,.045,0,.03,.003,0,9,SCRIPT],
	"外婆":[PEN,28,"51443d",1,0,0,0,0,0,9,LATIN],
	"Ruth Moran":[SOFT,27,"575047",1.03,-.05,1,.05,.006,0,9,HANDLEE],
	"Leonie":[LOOSE,28,"534853",1.02,.08,1,.05,.008,0,9,SCRIPT],
	"Helena Voss":[FINE,27,"41494a",.91,.016,1,.02,.005,0,9,KALAM],
	"Elsie Moran":[PEN,28,"64574a",1.035,.03,1,.04,.006,0,9,KALAM],
	"Mira Vale":[FINE,28,"484a53",.96,.052,1,.04,.006,0,9,SCRIPT],
	"June Arlen":[SOFT,28,"4e5551",1.06,.03,0,.05,.006,0,9,HANDLEE],
	"Supervisor":[PEN,28,"454a43",1.01,-.021,1,.018,.003,.03,9,PATRICK],
	"Community Clerk":[MARKER,28,"514c48",.955,0,1,.025,.002,0,9,PATRICK]
}
static var _fonts:Dictionary={}
static var _keys:Dictionary={}
static func identity(speaker:String)->String:
	if _keys.is_empty():
		for key:String in PROFILES:_keys[key.to_lower()]=key
		_keys.merge(ALIASES,true)
	var name:=speaker.strip_edges()
	return str(_keys.get(name.to_lower(),name))

static func profile(speaker:String)->Array:
	return PROFILES.get(identity(speaker),[PEN,28,"493c30",1,0,0,.04,.005,0,9,KALAM])

static func grandma_chinese()->FontFile:
	if not grandma_face:
		grandma_face=FontFile.new()
		grandma_face.data=FileAccess.get_file_as_bytes(GRANDMA_FILE)
	return grandma_face

static func font_for(speaker:String,english:=false)->FontVariation:
	var writer:=identity(speaker)
	var key:=writer+("/en" if english else "/zh")
	if _fonts.has(key):return _fonts[key]
	var p:=profile(writer)
	var font:=FontVariation.new()
	if writer=="外婆" and not english:
		font.base_font=grandma_chinese()
	else:font.base_font=p[10] if english else p[0]
	var fallbacks:Array[Font]=[]
	for face:Font in [p[0],p[10],PEN,FALLBACK]:
		if face!=font.base_font and face not in fallbacks:fallbacks.append(face)
	font.fallbacks=fallbacks
	font.variation_transform=Transform2D(Vector2(float(p[3]),0),Vector2(-float(p[4]),1),Vector2.ZERO)
	font.variation_embolden=float(p[8])
	font.spacing_glyph=int(p[5])
	_fonts[key]=font
	return font

# Dialogue uses a modest stroke floor at small on-screen sizes. Keep letter ink
# unchanged, and retain every resident's face, slant, spacing and ink colour.
static var _dialogue_fonts:Dictionary={}
static func dialogue_font_for(speaker:String,english:=false)->FontVariation:
	var key:=identity(speaker)+("/en" if english else "/zh")
	if _dialogue_fonts.has(key):return _dialogue_fonts[key]
	var font:FontVariation=font_for(speaker,english).duplicate()
	var face:=font.base_font
	var stroke:=0.35
	if face==FINE or face==KALAM:stroke=0.65
	elif face==SCRIPT or face==HANDLEE or face==LOOSE:stroke=0.5
	elif face==BRUSH or face==ROCK or face==ROUND:stroke=0.15
	font.variation_embolden=maxf(font.variation_embolden,stroke)
	_dialogue_fonts[key]=font
	return font

static func is_latin_line(text:String)->bool:
	for i in text.length():
		var ch:=text.unicode_at(i)
		if ch>=0x3400 and ch<=0x9fff:return false
	return true

static func apply(body:RichTextLabel,name_label:Label,speaker:String,text:String,locale:="")->void:
	var p:=profile(speaker)
	var english:=locale=="en" if not locale.is_empty() else is_latin_line(text)
	var font:=dialogue_font_for(speaker,english)
	body.add_theme_font_override("normal_font",font)
	body.add_theme_font_size_override("normal_font_size",int(p[1]))
	body.add_theme_color_override("default_color",Color(str(p[2])))
	body.add_theme_constant_override("line_separation",int(p[9]))
	body.text=""
	body.bbcode_enabled=true
	body.custom_effects=[]
	var effect:=Effect.new()
	effect.baseline=float(p[6]);effect.pressure=float(p[7]);effect.seed_value=float(identity(speaker).hash()%997)
	body.install_effect(effect)
	# Keep the backing text synchronized: a deferred theme/layout refresh can
	# otherwise restore an earlier .text value after incremental add_text calls.
	# Escape every opening bracket so manuscript text cannot add BBCode tags.
	body.text="[hand]"+text.replace("[","[lb]")+"[/hand]"
	apply_name(name_label,speaker)

static func apply_name(label:Label,speaker:String)->void:
	var font:=dialogue_font_for(speaker,is_latin_line(speaker))
	var points:=23
	while points>14 and font.get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x>label.size.x-4:
		points-=1
	label.add_theme_font_override("font",font)
	label.add_theme_font_size_override("font_size",points)
	label.add_theme_color_override("font_color",Color(str(profile(speaker)[2])))
