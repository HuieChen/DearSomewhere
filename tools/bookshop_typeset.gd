extends SceneTree
# Run with --headless --path . --script res://tools/bookshop_typeset.gd.
# Each offset is a Unicode character in a local edition, never a byte index.
const DIR="res://assets/bookshop/library/"
var FACE:Font=preload("res://scripts/bookshop/editions.gd").FACE
const FLAGS=TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
func _initialize()->void:
	var db:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(DIR+"editions.json"))
	db.merge(JSON.parse_string(FileAccess.get_file_as_string(DIR+"translations.json")))
	var ts:=TextServerManager.get_primary_interface()
	var fonts:=FACE.get_rids()
	var start:=Time.get_ticks_msec()
	var total:=0
	for id:String in db:
		if db[id].has("folio"):continue
		var text:=FileAccess.get_file_as_string(DIR+id+".txt")
		var path:String=DIR+id+".idx"
		var sha:=text.sha256_text()
		assert(text.length()==int(db[id].length) and sha==db[id].sha256)
		if not "--all" in OS.get_cmdline_user_args() and FileAccess.file_exists(path) and FileAccess.open(path,FileAccess.READ).get_line()==sha:continue
		var layouts:Dictionary={}
		for pt:int in [24,21,27]:
			var lines:=PackedInt32Array()
			var a:=0
			while a<text.length():
				var end:=text.find("\n",a+3500)+1
				if end==0:end=text.length()
				var buf:=ts.create_shaped_text()
				ts.shaped_text_add_string(buf,text.substr(a,end-a),fonts,pt)
				var pairs:=ts.shaped_text_get_line_breaks(buf,407,0,FLAGS)
				for j in range(0,pairs.size(),2):
					if pairs[j]!=pairs[j+1]:lines.append(a+pairs[j])
				ts.free_rid(buf)
				a=end
			for spacing:int in [4,8]:
				var n:=floori(445.0/(ceilf(FACE.get_height(pt))+spacing+1))
				var leaves:=PackedInt32Array()
				for i in range(0,lines.size(),n):leaves.append(lines[i])
				assert(leaves[0]==0)
				layouts[pt*10+spacing]=leaves
				total+=leaves.size()
				if id=="001":print("LAYOUT ",pt," ",spacing," rows ",n," height ",FACE.get_height(pt))
		var file:=FileAccess.open(path,FileAccess.WRITE)
		file.store_line(sha)
		file.store_var(layouts)
		file.close()
		print("PRINT ",id," leaves ",layouts[244].size()," elapsed ",Time.get_ticks_msec()-start)
	print("TYPESET_END ",total)
	quit()

