extends RefCounted
## All files are made in a fresh sibling directory. No content is written to the network.
static func store(path:String,data:PackedByteArray)->bool:
	var f:=FileAccess.open(path,FileAccess.WRITE)
	if not f:return false
	f.store_buffer(data);f.flush()
	var ok:=f.get_error()==OK
	f.close()
	return ok and FileAccess.get_file_as_bytes(path)==data

static func write(work:Dictionary,images:Array,catalogue:Dictionary)->String:
	var root:=ProjectSettings.globalize_path("user://Letters/")
	if DirAccess.make_dir_recursive_absolute(root)!=OK:return ""
	var path:=root+Time.get_datetime_string_from_system(false).replace(":","-")+"-"+str(Time.get_ticks_usec())
	var temp:=path+".part"
	if DirAccess.make_dir_absolute(temp)!=OK:return ""
	var words:=PackedStringArray()
	var sources:={}
	var html:="<!doctype html><meta charset='utf-8'><title>Dear Somewhere</title><style>img{max-width:100%;display:block;break-after:page}</style>"
	var zip:=ZIPPacker.new()
	if zip.open(temp+"/pages.cbz")!=OK:return ""
	for i in images.size():
		var page:Dictionary=work.pages[i]
		words.append(page.text)
		for layer in page.layers:
			if layer.has("id"):
				if not catalogue.has(layer.id):return ""
				sources[layer.id]=catalogue[layer.id]
		var stem:="page-%03d"%(i+1)
		var png:PackedByteArray=images[i].save_png_to_buffer()
		if not store(temp+"/"+stem+".png",png):return ""
		if not store(temp+"/"+stem+".jpg",images[i].save_jpg_to_buffer(.95)):return ""
		if zip.start_file(stem+".png")!=OK or zip.write_file(png)!=OK or zip.close_file()!=OK:return ""
		html+="<img src='"+stem+".png' alt='"+str(page.text).xml_escape(true)+"'>"
		var svg:="<svg xmlns='http://www.w3.org/2000/svg' width='400' height='562'><image width='400' height='562' href='data:image/png;base64,"+Marshalls.raw_to_base64(png)+"'/></svg>"
		if not store(temp+"/"+stem+"-raster.svg",svg.to_utf8_buffer()):return ""
	if zip.close()!=OK:return ""
	var credits:="Dear Somewhere · Cropped and arranged by the writer\n"
	for key in sources:
		var s:Dictionary=sources[key]
		credits+=s.title+" · "+s.creator+" · "+s.license+" "+s.source+"\n"
	credits+="https://creativecommons.org/licenses/by/4.0/\nhttps://creativecommons.org/publicdomain/zero/1.0/"
	var files:={"letter.txt":"\n\n".join(words),"letter.md":"\n\n---\n\n".join(words),"letter.html":html+"<pre>"+credits.xml_escape()+"</pre>","sources.txt":credits,"work.json":JSON.stringify({"version":2,"work":work,"sources":sources})}
	for key in files:
		if not store(temp+"/"+key,files[key].to_utf8_buffer()):return ""
	if DirAccess.rename_absolute(temp,path)!=OK:return ""
	return path

