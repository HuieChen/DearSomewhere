extends RefCounted
## The reader uses one UTF-8 body and six sets of leaf boundaries per edition.
## Locations are always relative to the complete text, even after reflow.
const DIR="res://assets/bookshop/library/"
static var FACE:Font=reader_face()

static func reader_face()->Font:
	var face:=FontVariation.new()
	face.base_font=preload("res://modules/restaurant/assets/fonts/noto_serif_sc.ttf")
	face.fallbacks=[preload("res://modules/restaurant/assets/fonts/lxgw_wenkai_lite.ttf")]
	return face
static var manifest:Dictionary={}
static var checked:Dictionary={}
static var current:=""
static var body:=""
static var layouts:Dictionary={}

static func edition(id:String)->Dictionary:
	if manifest.is_empty() and FileAccess.file_exists(DIR+"editions.json"):
		var obj=JSON.parse_string(FileAccess.get_file_as_string(DIR+"editions.json"))
		if obj is Dictionary:manifest=obj
		var extra=JSON.parse_string(FileAccess.get_file_as_string(DIR+"translations.json"))
		if extra is Dictionary:manifest.merge(extra)
	return manifest.get(id,{})

static func available(id:String)->bool:
	if checked.has(id):return checked[id]
	var meta:=edition(id)
	checked[id]=false
	if meta.is_empty():return false
	if meta.has("folio"):
		var offsets:Array=meta.folio
		if offsets.size()!=int(meta.length)+1 or offsets[0]!=0:return false
		checked[id]=FileAccess.get_sha256(DIR+id+".folio")==meta.sha256
		return checked[id]
	var file:=FileAccess.open(DIR+id+".idx",FileAccess.READ)
	if file==null or file.get_line()!=meta.sha256:return false
	checked[id]=FileAccess.get_sha256(DIR+id+".txt")==meta.sha256
	return checked[id]

static func open(id:String)->bool:
	if current==id and (not body.is_empty() or edition(id).has("folio")):return true
	if not available(id):return false
	if edition(id).has("folio"):
		current=id
		layouts={}
		body=""
		return true
	var file:=FileAccess.open(DIR+id+".idx",FileAccess.READ)
	if file==null or file.get_line()!=manifest[id].sha256:return false
	var index=file.get_var()
	if not index is Dictionary or index.size()!=6:return false
	var text:=FileAccess.get_file_as_string(DIR+id+".txt")
	if text.length()!=int(manifest[id].length) or text.sha256_text()!=manifest[id].sha256:return false
	current=id
	layouts=index
	body=text
	return true

# A bound facsimile stores consecutive monochrome PNG pages. The position
# saved with a note is the original leaf index, independent of zoom.
static func imprint(id:String,n:int)->Texture2D:
	var offsets:Array=edition(id).get("folio",[])
	if n<0 or n+1>=offsets.size():return null
	var stream:=FileAccess.open(DIR+id+".folio",FileAccess.READ)
	if stream==null:return null
	stream.seek(int(offsets[n]))
	var ink:=Image.new()
	if ink.load_png_from_buffer(stream.get_buffer(int(offsets[n+1]-offsets[n])))!=OK:return null
	ink.generate_mipmaps()
	return ImageTexture.create_from_image(ink)

static func translated(id:String)->bool:
	return not edition(id+"-zh").is_empty() and available(id+"-zh")

static func language(id:String,en:bool)->String:
	if id=="008":return "Chinese · Four surviving volumes" if en else "中文 · 传世四卷本"
	var code:String=edition(id).get("lang","zh")
	return {"zh":["中文","Chinese"],"en":["英文","English"],"de":["德文","German"],"it":["意大利文","Italian"]}[code][int(en)]

static func anchor(id:String,n:int)->Dictionary:
	var info:=edition(id)
	return {"edition":info.sha256,"language":info.lang,"paragraph":n,"offset":0}

static func spreads(id:String,pt:int,spacing:int)->Array:
	if not open(id):return []
	var pages:=[]
	if edition(id).has("folio"):
		for j in range(0,int(edition(id).length),2):
			pages.append({"anchor":anchor(id,j),"leaf":j,"parts":[]})
		return pages
	var starts:PackedInt32Array=layouts[pt*10+spacing]
	for j in range(0,starts.size(),2):
		pages.append({"anchor":anchor(id,starts[j]),"leaf":j,"parts":[]})
	return pages

static func leaves(id:String,pt:int,spacing:int,spread:Dictionary)->Array:
	if not open(id):return []
	if edition(id).has("folio"):return []
	var starts:PackedInt32Array=layouts[pt*10+spacing]
	var parts:=[]
	for side in 2:
		var j:int=spread.leaf+side
		if j>=starts.size():break
		var a:=starts[j]
		var b:=starts[j+1] if j+1<starts.size() else body.length()
		var content:=body.substr(a,b-a)
		parts.append({"side":side,"y":0,"index":a,"text":content.trim_suffix("\n"),"height":459})
	return parts
