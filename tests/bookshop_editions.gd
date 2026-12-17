extends SceneTree
const Desk=preload("res://scripts/bookshop/desk.gd")
const E=Desk.Editions
var out:=""
var errors:=0
var leaves:=0
var rendered:=0
var boards:=0
var audit:=0
func _initialize()->void:
	if not OS.get_user_data_dir().replace("\\","/").contains("/isolated/"):
		quit(2)
		return
	out=OS.get_cmdline_user_args()[0].trim_prefix("--qa-out=")
	run.call_deferred()

func check(ok:bool,why:String)->void:
	if ok:return
	errors+=1
	if errors<30:print("BAD ",why)

func run()->void:
	root.size=Vector2i(1280,720)
	root.content_scale_size=Vector2i(1600,900)
	var desk:=Desk.new()
	root.add_child(desk)
	desk.size=Vector2(1600,900)
	desk.lib.data.seen.turn=true
	for en in [false,true]:
		desk.en=en
		for id:String in Desk.BOOKS:
			if id.begins_with("S"):continue
			var open:=desk.can_read(id)
			desk.route={"screen":"inspect","id":id}
			desk.draw_page()
			await RenderingServer.frame_post_draw
			var title:Label=desk.canvas.find_child("CoverTitle",true,false)
			var secondary:Label=desk.canvas.find_child("Subtitle",true,false)
			check(title!=null and (title.text.replace("\n","")+(secondary.text if secondary else "")).replace(" ","")==desk.volume(id).title.replace(" ",""),"title "+id)
			check((desk.canvas.find_child("SoldOut",true,false)==null)==open,"stamp "+id)
			check((desk.canvas.find_child("ReadTab",true,false)!=null)==open,"access "+id)
			check((desk.canvas.find_child("Borrow",true,false)!=null)==open,"loan "+id)
			for tag in ["CoverTitle","CoverAuthor","SoldOut","Edition","Subtitle"]:
				var l:Label=desk.canvas.find_child(tag,true,false)
				if l:check(l.get_visible_line_count()==l.get_line_count() and Rect2(Vector2.ZERO,Vector2(510,710)).encloses(l.get_rect()),tag+" clips "+id)
			boards+=1
			if not en and id in ["001","002","003","011","014","023","024","032","038","040","077","079","R08","R12","R40","R69"]:
				root.get_texture().get_image().save_png(out+"/cover-"+id+".png")
	print("COVERS ",boards," ERRORS ",errors)
	desk.en=false
	for id:String in E.manifest:
		if not E.open(id):check(false,"load "+id);continue
		var book:=id.trim_suffix("-zh")
		desk.en=E.edition(id).lang=="en"
		desk.route={"id":book}
		if E.edition(id).has("folio"):
			for leaf in int(E.edition(id).length):
				check(E.imprint(id,leaf)!=null,"folio "+id+" "+str(leaf))
				leaves+=1
			continue
		var source:=E.body
		for key:int in E.layouts:
			var pt:=floori(key/10.0)
			var spacing:=key%10
			var starts:PackedInt32Array=E.layouts[key]
			check(starts[0]==0 and starts[-1]<source.length(),"bounds "+id)
			var end:=0
			var maxlen:=0
			var biggest:=0
			for i in starts.size():
				var a:=starts[i]
				var b:=starts[i+1] if i+1<starts.size() else source.length()
				if a!=end or b<=a or b>source.length():check(false,"gap "+id)
				if b-a>maxlen:
					maxlen=b-a
					biggest=i
				end=b
				leaves+=1
			var pages:=desk.paginate_book(book,pt,spacing)
			check(pages.size()==ceili(starts.size()/2.0),"spread count "+id)
			check(desk.spread_at(pages,E.anchor(id,source.length()-1))==pages.size()-1,"final "+id)
			var samples:=[0,biggest>>1,pages.size()>>1,pages.size()-1]
			for i:int in samples:
				desk.lib.data.settings={"pt":pt,"spacing":spacing}
				desk.route={"screen":"reader","id":book,"pages":pages,"layout":key,"anchor":pages[i].anchor}
				desk.draw_page()
				for part:Dictionary in pages[i].parts:
					var label:RichTextLabel=desk.canvas.get_node("Paragraph"+str(part.index))
					var h:=label.get_content_height()
					check(label.get_parsed_text()==part.text,"lost text "+id)
					check(h>0 and h<=label.size.y,"%s %s @ %s h %s"%[id,key,part.index,h])
					check(label.position.y+label.size.y*label.scale.y<=734,"footer overlap "+id)
					check(label.scale.x==label.scale.y and label.scale.x>=.86,"type squeezed "+id)
					rendered+=1
			audit+=1
			if audit%8==0:await process_frame
		if int(book)%10==0:print("THROUGH ",id," leaves ",leaves," failures ",errors)
	print("BOOKS_END ",E.manifest.size()," boards ",boards," layouts ",audit," leaves ",leaves," sampled ",rendered," errors ",errors)
	quit(1 if errors else 0)
