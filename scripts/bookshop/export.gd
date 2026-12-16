extends RefCounted
## Only original messages, pages and drawings enter this module. Paths are
## generated locally. No title, markup, source path or player name is a path.
const DIR="user://BookshopExports/"

static func generate(title:String,author:String,pages:Array,format:String)->String:
	if format not in ["txt","md","html","docx"]:return ""
	if DirAccess.make_dir_recursive_absolute(DIR)!=OK:return ""
	var target:=DIR+"Solmere-"+Crypto.new().generate_random_bytes(9).hex_encode()+"."+format
	var tmp:=target+".part"
	var lines:=PackedStringArray([title,author])
	for page:String in pages:lines.append(page)
	var body:="\n\n".join(lines)
	var html:=""
	var word:=""
	for line in body.split("\n"):
		var safe:=line.xml_escape()
		html+="<p>"+safe+"</p>\n"
		word+='<w:p><w:r><w:t xml:space="preserve">'+safe+'</w:t></w:r></w:p>'
	var xml:='<?xml version="1.0" encoding="UTF-8"?>'
	var files:={}
	match format:
		"html":body='<!doctype html><html><head><meta charset="utf-8"><title>'+title.xml_escape()+'</title></head><body>'+html+'</body></html>'
		"md":body="# "+body.replace("&","&amp;").replace("<","&lt;").replace(">","&gt;")
		"docx":
			files["[Content_Types].xml"]=xml+'<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/></Types>'
			files["_rels/.rels"]=xml+'<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/></Relationships>'
			files["word/document.xml"]=xml+'<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"><w:body>'+word+'</w:body></w:document>'
	if files.is_empty():
		if not write_checked(tmp,body.to_utf8_buffer()):return ""
	else:
		var zip:=ZIPPacker.new()
		if zip.open(tmp)!=OK:return ""
		for entry:String in files:
			if zip.start_file(entry)!=OK or zip.write_file(files[entry].to_utf8_buffer())!=OK or zip.close_file()!=OK:
				zip.close()
				return ""
		if zip.close()!=OK:return ""
		var check:=ZIPReader.new()
		if check.open(tmp)!=OK:return ""
		for entry:String in files:
			if check.read_file(entry).get_string_from_utf8()!=files[entry]:return ""
		check.close()
	return finish(tmp,target)

static func write_checked(tmp:String,bytes:PackedByteArray)->bool:
	var file:=FileAccess.open(tmp,FileAccess.WRITE)
	if file==null or bytes.is_empty():return false
	file.store_buffer(bytes)
	file.flush()
	file.close()
	return FileAccess.get_file_as_bytes(tmp)==bytes

static func finish(tmp:String,target:String)->String:
	if FileAccess.file_exists(target) or DirAccess.rename_absolute(tmp,target)!=OK:return ""
	return ProjectSettings.globalize_path(target)

static func image_file(image:Image,format:String)->String:
	if DirAccess.make_dir_recursive_absolute(DIR)!=OK:return ""
	var target:=DIR+"Bookmark-"+Crypto.new().generate_random_bytes(9).hex_encode()+"."+format
	var tmp:=target+".part"
	var bytes:=image.save_png_to_buffer() if format=="png" else image.save_jpg_to_buffer(.97)
	if not write_checked(tmp,bytes):return ""
	var test:=Image.new()
	var err:=test.load_png_from_buffer(bytes) if format=="png" else test.load_jpg_from_buffer(bytes)
	if err!=OK or image.get_size()!=test.get_size():return ""
	return finish(tmp,target)

