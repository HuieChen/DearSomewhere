extends RefCounted
## All files are made in a fresh sibling directory. No content is written to the network.
static func store(path:String,data:PackedByteArray)->bool:
	var f:=FileAccess.open(path,FileAccess.WRITE)
	if not f:return false
	f.store_buffer(data);f.flush()
	var ok:=f.get_error()==OK
	f.close()
	return ok and FileAccess.get_file_as_bytes(path)==data

static func text_sections(pages:Array)->PackedStringArray:
	var sections:=PackedStringArray()
	for page:Dictionary in pages:
		if not sections.is_empty() and page.get("continuation",false):
			sections[sections.size()-1]+=str(page.text)
		else:sections.append(page.text)
	return sections

static func write(work:Dictionary,images:Array,catalogue:Dictionary)->String:
	var root:=ProjectSettings.globalize_path("user://Letters/")
	if DirAccess.make_dir_recursive_absolute(root)!=OK:return ""
	var path:=root+Time.get_datetime_string_from_system(false).replace(":","-")+"-"+str(Time.get_ticks_usec())
	var temp:=path+".part"
	if DirAccess.make_dir_absolute(temp)!=OK:return ""
	var words:=text_sections(work.pages)
	var sources:={}
	var postage:String=work.get("postage","")
	var post=preload("postage.gd")
	if post.stock.has(postage):sources[postage]=post.stock[postage]
	var html:="<!doctype html><meta charset='utf-8'><title>Dear Somewhere</title><style>img{max-width:100%;display:block;break-after:page}</style>"
	var zip:=ZIPPacker.new()
	if zip.open(temp+"/pages.cbz")!=OK:return ""
	for i in images.size():
		var page:Dictionary=work.pages[i]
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
	var license_note:=""
	var credits:="Dear Somewhere · Cropped and arranged by the writer\n"
	for key in sources:
		var s:Dictionary=sources[key]
		if key.begins_with("noto_"):license_note=FileAccess.get_file_as_string("res://modules/letter_office/atelier/art/Noto-LICENSE.txt")
		credits+=s.title+" · "+s.creator+" · "+s.license+" "+s.source+"\n"
	credits+="https://creativecommons.org/licenses/by/4.0/\nhttps://creativecommons.org/publicdomain/zero/1.0/"
	if license_note!="":credits+="\n"+license_note
	var files:={"letter.txt":"\n\n".join(words),"letter.md":"\n\n---\n\n".join(words),"letter.html":html+"<pre>"+credits.xml_escape()+"</pre>","sources.txt":credits,"work.json":JSON.stringify({"version":2,"work":work,"sources":sources})}
	for key in files:
		if not store(temp+"/"+key,files[key].to_utf8_buffer()):return ""
	if not store(temp+"/letter.pdf",pdf(images)) or not docx(temp+"/letter.docx",words):return ""
	var backup:={"work.json":files["work.json"],"sources.txt":credits}
	for id in sources:
		if sources[id].has("excerpt"):
			backup["assets/"+id+".txt"]=sources[id].excerpt
			if sources[id].source.contains("chinese-poetry"):
				backup["chinese-poetry-MIT.txt"]=FileAccess.get_file_as_string("res://modules/letter_office/studio/assets/licenses/chinese-poetry-MIT.txt")
			continue
		var raw:PackedByteArray=post.bytes(sources[id])
		if raw.is_empty():return ""
		var name:String=id+".webp" if sources[id].has("offset") else sources[id].path.get_file().trim_suffix(".bin")
		backup["assets/"+name]=raw
		if id.begins_with("noto_"):backup["Noto-LICENSE.txt"]=license_note
	if not package(temp+"/project.zip",backup):return ""
	if DirAccess.rename_absolute(temp,path)!=OK:return ""
	return path


static func pdf(images:Array)->PackedByteArray:
	# Each page embeds exactly the rendered sheet, including CJK, masks and ink.
	var data:="%PDF-1.4\n".to_ascii_buffer()
	var offsets:=[0]
	var pages:=""
	for i in images.size():pages+="%d 0 R "%(i*3+3)
	var objects:=["<< /Type /Catalog /Pages 2 0 R >>","<< /Type /Pages /Count %d /Kids [%s] >>"%[images.size(),pages]]
	for i in images.size():
		var index:=i*3+3
		objects.append("<< /Type /Page /Parent 2 0 R /MediaBox [0 0 420 590.1] /Resources << /XObject << /PageImage %d 0 R >> >> /Contents %d 0 R >>"%[index+1,index+2])
		var jpg:PackedByteArray=images[i].save_jpg_to_buffer(.98)
		var header:="<< /Type /XObject /Subtype /Image /Width %d /Height %d /ColorSpace /DeviceRGB /BitsPerComponent 8 /Filter /DCTDecode /Length %d >>\nstream\n"%[images[i].get_width(),images[i].get_height(),jpg.size()]
		objects.append(header.to_ascii_buffer()+jpg+"\nendstream".to_ascii_buffer())
		var stream:="q 420 0 0 590.1 0 0 cm /PageImage Do Q"
		objects.append("<< /Length %d >>\nstream\n%s\nendstream"%[stream.length(),stream])
	for part in objects:
		data.append_array(("%d 0 obj\n"%offsets.size()).to_ascii_buffer())
		offsets.append(data.size()-("%d 0 obj\n"%offsets.size()).length())
		data.append_array(part.to_ascii_buffer() if part is String else part)
		data.append_array("\nendobj\n".to_ascii_buffer())
	var start:=data.size()
	var table:="xref\n0 %d\n0000000000 65535 f \n"%offsets.size()
	for n in range(1,offsets.size()):table+="%010d 00000 n \n"%offsets[n]
	table+="trailer\n<< /Size %d /Root 1 0 R >>\nstartxref\n%d\n"%[offsets.size(),start]+"%%EOF\n"
	data.append_array(table.to_ascii_buffer())
	return data

static func package(target:String,files:Dictionary)->bool:
	var zip:=ZIPPacker.new()
	if zip.open(target)!=OK:return false
	for key in files:
		var content:PackedByteArray=files[key].to_utf8_buffer() if files[key] is String else files[key]
		if zip.start_file(key)!=OK or zip.write_file(content)!=OK or zip.close_file()!=OK:return false
	if zip.close()!=OK:return false
	var check:=ZIPReader.new()
	if check.open(target)!=OK:return false
	for key in files:
		if check.read_file(key)!=(files[key].to_utf8_buffer() if files[key] is String else files[key]):return false
	check.close()
	return true

static func docx(path:String,words:PackedStringArray)->bool:
	var paragraphs:=""
	for i in words.size():
		if i>0:paragraphs+='<w:p><w:r><w:br w:type="page"/></w:r></w:p>'
		for line in words[i].split("\n"):
			paragraphs+='<w:p><w:r><w:t xml:space="preserve">'+line.xml_escape()+'</w:t></w:r></w:p>'
	var xml:='<?xml version="1.0" encoding="UTF-8"?>'
	return package(path,{
		"[Content_Types].xml":xml+'<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/></Types>',
		"_rels/.rels":xml+'<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/></Relationships>',
		"word/document.xml":xml+'<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"><w:body>'+paragraphs+'</w:body></w:document>'})

