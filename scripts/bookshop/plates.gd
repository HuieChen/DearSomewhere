extends RefCounted
## Only museum photographs and scans. Archive bytes stay unmodified.
const DIR="res://assets/bookshop/plates/"
static var ledger:Dictionary={}
static var last:=""
static var image:Texture2D

static func info(id:String)->Dictionary:
	if ledger.is_empty():ledger=JSON.parse_string(FileAccess.get_file_as_string(DIR+"credits.json"))
	return ledger[id]

static func load_plate(id:String)->Texture2D:
	if last==id and image!=null:return image
	var item:=info(id)
	if item.license!="CC0":return null
	if id=="S06":
		image=preload("res://assets/bookshop/rodin_1979_138.jpg")
	else:
		var path:=DIR+id+".jpg.bin"
		if FileAccess.get_sha256(path)!=item.sha256:return null
		var original:=Image.new()
		if original.load_jpg_from_buffer(FileAccess.get_file_as_bytes(path))!=OK:return null
		original.generate_mipmaps()
		image=ImageTexture.create_from_image(original)
	last=id
	return image

static func crop(art:Texture2D,size:Vector2,portrait:=false,id:="")->Rect2:
	var source:=art.get_size()
	var visible:=size*minf(source.x/size.x,source.y/size.y)
	var focus:=Vector2(.5,.5)
	if portrait:focus.y=.2
	# Narrow hanging scrolls put figures far below the top margin.
	focus.y={"005":.7,"010":.57,"035":.77,"057":.83,"073":.86,"077":.39,"079":.81,"091":.56,"096":.09,"R11":.5,"R22":.72,"R54":.7,"R66":.94,"S07":.45,"S09":.61,"S10":.84}.get(id,focus.y)
	return Rect2((source-visible)*focus,visible)

static func caption(id:String)->String:
	var item:=info(id)
	return item.artwork+"\n"+item.credit+"\n"+item.collection+"  ·  CC0"
