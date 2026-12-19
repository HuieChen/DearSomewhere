extends RefCounted
## The museum pack is indexed by byte range. Exports include only the selected print.
static var stock:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://modules/letter_office/atelier/postage.json"))
static var cache:Dictionary={}
# Seeking inside a compressed resource can decompress the prefix each
# time. Share the single immutable 20.7 MiB print roll with the sea mail.
const PRINTS="res://modules/letter_office/atelier/art/prints.bin"
static var roll:=PackedByteArray()
static var roll_lock:=Mutex.new()

static func print_roll()->PackedByteArray:
	roll_lock.lock()
	if roll.is_empty():roll=FileAccess.get_file_as_bytes(PRINTS)
	var data:=roll
	roll_lock.unlock()
	return data

const TINT=["f2c1ae","c6dfd7","f3db9c","c6d8e7","d6c9df","efd7be"]

static func bytes(info:Dictionary)->PackedByteArray:
	if not info.has("offset"):return FileAccess.get_file_as_bytes(info.path)
	if info.path==PRINTS:
		var start:=int(info.offset)
		return print_roll().slice(start,start+int(info.length))
	var f:=FileAccess.open(info.path,FileAccess.READ)
	if not f:return PackedByteArray()
	f.seek(int(info.offset))
	return f.get_buffer(int(info.length))

static func stamp_pixels(id:String,info:Dictionary)->Image:
	var im:=Image.new()
	var data:=bytes(info)
	var error:=im.load_svg_from_buffer(data) if id.begins_with("noto_") else im.load_jpg_from_buffer(data)
	if error!=OK:return null
	return preload("../studio/asset_texture.gd").prepare_image(im,224)

static func texture(id:String)->Texture2D:
	if cache.has(id):return cache[id]
	if not stock.has(id):return null
	var im:=stamp_pixels(id,stock[id])
	if not im:return null
	cache[id]=ImageTexture.create_from_image(im)
	return cache[id]

static func paint(canvas:CanvasItem,r:Rect2,id:String)->void:
	var tex:=texture(id)
	if not tex:return
	var edition:=int(stock[id].edition)
	var measure:=tex.get_size() if edition==5 else Vector2(84,100)
	var extent:=measure*minf(r.size.x/measure.x,r.size.y/measure.y)
	var card:=Rect2(r.get_center()-extent*.5,extent)
	var step:=extent.y/15.0
	var paper:=Color("fff9e6")
	canvas.draw_rect(Rect2(card.position+Vector2(1,3),extent),Color("55342338"))
	canvas.draw_rect(card,paper)
	for dir:Vector2 in [Vector2.DOWN,Vector2.RIGHT]:
		var along:=dir.dot(extent)
		var n:=roundi(along/step)
		for i in n:
			var pos:=card.position+dir*(i+.5)*along/n
			canvas.draw_circle(pos,step*.39,paper,true,-1,true)
			canvas.draw_circle(pos+extent*(Vector2.ONE-dir),step*.39,paper,true,-1,true)
	var field:=card.grow(-step*.76)
	if edition==5:
		canvas.draw_texture_rect(tex,field,false)
		return
	var color:=Color(TINT[abs(id.hash())%6]) if edition<5 else paper
	canvas.draw_rect(field,color)
	var side:=field.size.x
	var square:=Rect2(field.position,Vector2.ONE*side)
	if edition<5:canvas.draw_texture_rect(tex,square.grow(-side*.075),false)
	else:
		var sample:=Vector2.ONE*minf(tex.get_width(),tex.get_height())
		canvas.draw_texture_rect_region(tex,square,Rect2((tex.get_size()-sample)*.5,sample))
	var pt:=maxi(5,roundi(extent.y*.106))
	var font:=ThemeDB.fallback_font
	canvas.draw_string(font,Vector2(field.position.x,field.end.y-step*.45),"SOLMERE  5",HORIZONTAL_ALIGNMENT_CENTER,side,pt,Color("604439"))

