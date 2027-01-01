extends RefCounted
## A private library survives chapter changes and a new journey. Commit a
## candidate only after reading it back. Never rotate a corrupt primary over a good backup.
const PATH := "user://bookshop_profile.json"
const BOOKS = preload("res://scripts/bookshop/catalogue.gd").BOOKS
const TABLES := ["anchors","loans","wishes","marks","bookmarks","works","recommendations","outbox","settings","blind","seen"]
var path:=PATH
var data:Dictionary
var blocked:=false
var recovered:=false
var signature:=""

func _init(file:=PATH)->void:
	path=file
	data={"version":1,"user_id":uid(),"card":"","history":[],"last":"","completed":false}
	for field:String in TABLES:data[field]={}
	signature=_signature()
	for candidate:String in [path,path+".bak",path+".tmp"]:
		if not FileAccess.file_exists(candidate):continue
		var saved:=_read(candidate)
		if saved.is_empty():
			blocked=true
			continue
		if saved.get("version")!=1:
			blocked=true
			return
		data.merge(saved,true)
		restore_preface(data)
		recovered=candidate!=path
		blocked=false
		return

# The old Dickinson file contained exactly the first 4,080 characters
# of this edition. Its locations still refer to the same text.
const PREFACE_SHA="53d8f28f8658b8b07b8fe554f9fb61ed7d7e8b5d0f9e48542bc05b64de02a434"
static func restore_preface(profile:Dictionary)->void:
	var places:=[profile.anchors.get("097",{})]
	for table in ["bookmarks","marks"]:
		for item in profile[table].values():
			if item is Dictionary and item.get("book" if table=="bookmarks" else "id")=="097":
				places.append(item.get("anchor",{}))
	for place in places:
		if place is Dictionary and place.get("edition")==PREFACE_SHA:
			var book:=preload("res://scripts/bookshop/editions.gd").edition("097")
			if book.has("sha256"):place.edition=book.sha256

static func uid()->String:
	return Crypto.new().generate_random_bytes(16).hex_encode()

static func readable(id:String)->bool:
	var row:Dictionary=BOOKS.get(id,{})
	if not id.begins_with("S"):
		const Editions=preload("res://scripts/bookshop/editions.gd")
		return not row.is_empty() and (Editions.available(id) or Editions.translated(id))
	return row.has("body") and not row.body.is_empty() and row.body.sha256_text()==row.sha256

func _signature()->String:
	return FileAccess.get_sha256(path) if FileAccess.file_exists(path) else ""

func _read(file:String)->Dictionary:
	var reader:=JSON.new()
	if reader.parse(FileAccess.get_file_as_string(file))!=OK:return {}
	var envelope:Variant=reader.data
	if not envelope is Dictionary or not envelope.get("payload") is String:return {}
	if envelope.payload.sha256_text()!=envelope.get("sha256"):return {}
	var record:Variant=JSON.parse_string(envelope.payload)
	if not record is Dictionary:return {}
	if record.get("version")!=1:return {"version":-1}
	for field:String in TABLES:
		if not record.get(field) is Dictionary:return {}
	if not record.get("history") is Array or not record.get("user_id") is String:return {}
	return record

func commit(candidate:Dictionary)->bool:
	if blocked or _signature()!=signature:return false
	var payload:=JSON.stringify(candidate)
	var tmp:=path+".writing"
	var f:=FileAccess.open(tmp,FileAccess.WRITE)
	if f==null:return false
	f.store_string(JSON.stringify({"payload":payload,"sha256":payload.sha256_text()}))
	f.flush()
	var valid:=f.get_error()==OK
	f.close()
	if not valid or _read(tmp).get("version")!=1:return false
	var next:=path+".tmp"
	if DirAccess.rename_absolute(tmp,next)!=OK:return false
	if not recovered and FileAccess.file_exists(path):
		if DirAccess.copy_absolute(path,path+".bak.part")!=OK or _read(path+".bak.part").is_empty():return false
		if DirAccess.rename_absolute(path+".bak.part",path+".bak")!=OK:return false
	if DirAccess.rename_absolute(next,path)!=OK:return false
	signature=_signature()
	data=candidate
	recovered=false
	return true

func loan(id:String,nickname:String,borrow:bool)->bool:
	if not readable(id) or data.loans.has(id)==borrow:return false
	var next:=data.duplicate(true)
	var date:=Time.get_date_string_from_system()
	if borrow:
		if next.card.is_empty():next.card=nickname.strip_edges().left(40)
		if next.card.is_empty():return false
		next.loans[id]=date
	else:next.loans.erase(id)
	next.history.append({"book":id,"date":date,"borrow":borrow})
	return commit(next)

func store(table:String,key:String,value:Variant)->bool:
	var next:=data.duplicate(true)
	if value==null:next[table].erase(key)
	else:next[table][key]=value
	return commit(next)

# Old profiles have one last title. Only the desk knows whether its
# place still belongs to the edition on display.
func last_for(language:String)->String:
	var recent:Variant=data.get("last_by_language")
	if recent is Dictionary:return str(recent.get(language,""))
	return str(data.get("last",""))

func remember(id:String,anchor:Dictionary,turned:=false)->bool:
	if not readable(id):return false
	var next:=data.duplicate(true)
	var key:=id+"-en" if id.begins_with("S") and anchor.get("language")=="en" else id
	if anchor.get("language")=="zh" and preload("res://scripts/bookshop/editions.gd").translated(id):
		key+="-zh"
	# A bookmark, a search hit or inspecting the facing leaf also changes
	# the anchor. Only an actual page turn teaches the corner control.
	if turned:next.seen.turn=true
	next.anchors[key]=anchor
	var language:String=anchor.get("language","")
	if language in ["zh","en"]:
		# Carry over an old place before a first visit in the other language.
		if not next.get("last_by_language") is Dictionary:
			next.last_by_language={"zh":last_for("zh"),"en":last_for("en")}
		next.last_by_language[language]=id
	next.last=id
	return commit(next)

static func unlocked(journey:RefCounted)->bool:
	var library=load("res://scripts/bookshop/profile.gd").new()
	if library.data.completed:return true
	var finished:bool=journey.state.get("finished",false) and not journey.state.get("flight_pending",false)
	if not finished and journey.has_save():
		var copy=journey.get_script().new()
		copy.path=journey.path
		finished=copy.load_journey() and copy.state.get("finished",false) and not copy.state.get("flight_pending",false)
	if finished:
		var next:Dictionary=library.data.duplicate(true)
		next.completed=true
		library.commit(next)
	return finished
