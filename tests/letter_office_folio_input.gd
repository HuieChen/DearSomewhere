
extends SceneTree
const Host=preload("res://modules/letter_office/workshop_host.gd")
const Art=preload("res://extensions/collage_letter/scripts/v3/folio_picture.gd")
const Desk=preload("res://modules/letter_office/desk_view.gd")
var checks:=0
var errors:Array[String]=[]
var out:=""
var host:Control

func _initialize()->void:
	for arg:String in OS.get_cmdline_user_args():
		if arg.begins_with("--qa-out="):out=arg.trim_prefix("--qa-out=")
	if out.is_empty() or not OS.get_user_data_dir().contains("letter-office-qa"):
		quit(2)
		return
	run.call_deferred()

func check(ok:bool,message:String)->void:
	checks+=1
	if not ok:
		errors.append(message)
		push_error(message)

func check_book_pages(folio,stocks:Array,key:String)->void:
	var original:Dictionary=folio.data
	var total:=0
	for book:Dictionary in stocks:
		if book.cuts.is_empty() or not book.cuts[0].get("book_print",false):continue
		for page:int in range(folio.last_page(book)+1):
			folio.show_stock(book,[],page)
			total+=1
			var safe:=true
			var hits:Array[Rect2]=[]
			for i:int in folio.visible_indices():
				var piece:Rect2=folio._paper_rect(i)
				var typeface:Font=folio.CutStyle.font_for(book.cuts[i])
				var word:String=folio.Text.show(book.cuts[i].word)
				var point:int=folio._word_size(i,typeface,word)
				var width:=typeface.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,point).x
				safe=safe and width+8<=piece.size.x and folio._hit(i,piece.get_center())
				var leaf:=Rect2(15 if i%2==0 else 255,93,207,325)
				safe=safe and leaf.encloses(piece.grow(6))
				for other:Rect2 in hits:safe=safe and not other.intersects(piece.grow(6))
				hits.append(piece.grow(6))
			check(safe and hits.size()==8,key+" isolated paper and legible type "+book.id+" "+str(page))
	check(total==28,key+" every printed page checked")
	folio.show_stock(original,[],0)

func click(at:Vector2)->void:
	var point:=root.get_final_transform()*(at*(1600.0/1440.0))
	var move:=InputEventMouseMotion.new()
	move.position=point
	move.global_position=point
	Input.parse_input_event(move)
	Input.flush_buffered_events()
	await process_frame
	for pressed:bool in [true,false]:
		var event:=InputEventMouseButton.new()
		event.button_index=MOUSE_BUTTON_LEFT
		event.position=point
		event.global_position=point
		event.pressed=pressed
		event.button_mask=MOUSE_BUTTON_MASK_LEFT if pressed else 0
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await process_frame

func shot(name:String)->void:
	if DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name+".png"))

func _open_commission(desk:Node,key:String)->void:
	# The default view is a personal letter. PrintedStock belongs to commissions.
	if desk.is_story_job():return
	var button:=desk.find_child("ResidentLetters",true,false) as Button
	check(is_instance_valid(button) and button.is_visible_in_tree(),key+" resident entry")
	if not is_instance_valid(button):return
	await click(button.get_global_rect().get_center())
	await create_timer(.24).timeout
	if not desk.is_story_job():
		button=desk.find_child("TakeLetter",true,false) as Button
		check(is_instance_valid(button) and button.is_visible_in_tree(),key+" take the commission")
		if not is_instance_valid(button):return
		await click(button.get_global_rect().get_center())
	check(desk.is_story_job(),key+" writing for a resident")

func run()->void:
	root.unfocusable=true
	root.content_scale_size=Vector2i(1600,900)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	for locale:String in ["zh","en"]:
		root.size=Vector2i(1280,720) if locale=="zh" else Vector2i(1600,900)
		for day:int in range(1,6):
			host=Host.new()
			root.add_child(host)
			host.size=Vector2(1600,900)
			host.open("seated",locale,day)
			var desk:Node=host.desk
			await create_timer(.24).timeout
			var key:=locale+"-"+str(day)
			check(desk.day==day and desk.find_child("UseTypewriter",true,false)==null,key+" no typewriter")
			await _open_commission(desk,key)
			var folio:Control=desk.ui.get_node_or_null("PrintedStock")
			if folio==null:quit(3);return
			if day in [1,5]:await shot(key+"-request")
			check(not desk.has_method("open_studio") and not desk.has_node("CollageSurface"),key+" retired editor cannot be opened")
			check(not desk.ui.get_node("DeskKnife").get_rect().intersects(desk.ui.get_node("ResidentLetters").get_rect()),key+" blade clears the letter switch")
			# The commission's own pieces come before the shared literature.
			for attempt:int in desk.stocks.size()*2:
				if folio.data.cuts[0].get("book_print",false):break
				await click(desk.ui.get_node("NextMaterial").get_global_rect().get_center())
			if not folio.data.cuts[0].get("book_print",false):
				check(false,key+" reach the printed pages")
				quit(3)
				return
			var paper:Rect2=desk.composer.get_transform()*desk.composer.PAGE
			var folio_bounds := folio.get_transform() * Rect2(Vector2.ZERO, folio.size)
			check(folio_bounds==Rect2(desk.Folio.ORIGIN,desk.Folio.OPEN_SIZE) and folio.binding==desk.Folio.furniture("rings") and folio_bounds.end.x<paper.position.x,key+" same two open leaves, position and rings as personal writing")
			check(paper.get_center().distance_to(Desk.PAGE.get_center())<.1 and paper.size.distance_to(Desk.PAGE.size)<3,key+" commission uses the personal letter footprint")
			check(Desk.OUTGOING.position.x>paper.end.x,key+" envelope stays on the right")
			var pull:Rect2=desk.ui.get_node("StationeryDrawer").get_rect()
			check(pull==Desk.DRAWER_PULL and pull.end.y<=810,key+" stationery stays on the shared writing toolbar")
			check(desk.status.text.is_empty(),key+" glue instructions stay hidden before touching the tape")
			var tab:Button=desk.ui.get_node("SavedScraps")
			check(tab.get_transform().origin.x>=folio_bounds.end.x-4 and (tab.get_transform()*Rect2(Vector2.ZERO,tab.size)).end.x<paper.position.x,key+" saved tab sits outside page and letter")
			for id_name:String in ["ResidentLetters","RandomMaterial","StationeryDrawer","SavedScraps"]:
				var action:Button=desk.ui.get_node(id_name)
				var ink:=action.get_theme_font("font").get_string_size(action.text,HORIZONTAL_ALIGNMENT_LEFT,-1,action.get_theme_font_size("font_size")).x
				check(ink+action.get_theme_stylebox("normal").get_minimum_size().x<=action.size.x,key+" complete label on "+id_name)
			for name:String in ["CollageGuide","DeskHint","ToggleGuide"]:
				check(desk.ui.find_child(name,true,false)==null,key+" no guide or hidden target "+name)
			if day==1:
				for sheet:Dictionary in desk.stocks:
					if sheet.id not in ["receipt","train","mic","record","literature"]:continue
					var note:String=folio.Text.show(sheet.body)
					var fields:PackedStringArray=folio._caption_lines(note,16)
					check(fields.size()<=2 and "  ·  ".join(fields)=="  ·  ".join(note.split("\n",false)),key+" intact fields on "+sheet.id)
					for row in fields:check(folio.FONT.get_string_size(row,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x<=416,key+" caption width "+sheet.id)
				await click(desk.ui.get_node("DeskTape").get_global_rect().get_center())
				check(not desk.status.text.is_empty(),key+" touching the tape reveals its own hint")
				await shot(key+"-tape")
				desk.tape_work.cancel()
				check(desk.status.text.is_empty(),key+" cancelling clears the tape hint")
			check(desk.stocks.any(func(stock):return stock.id=="hometown") and desk.stocks.any(func(stock):return stock.id=="garden"),key+" both literature languages")
			var id:String=folio.data.id
			check(folio.visible_indices()==range(8) and folio.page_count()==2,key+" eight items on each literary page")
			if day==1:
				check_book_pages(folio,desk.stocks,key)
				for stock:Dictionary in desk.stocks:
					if stock.cuts.size()<8:continue
					check(stock.cuts.size()%8==0 and folio.last_page(stock)==stock.cuts.size()/8-1,key+" no short page "+stock.id)
				for slot:int in range(8):
					var rect:Rect2=folio.region_rect(slot)
					check(rect.position.y>=90 and rect.end.y<450 and rect.size.y>=68,key+" row clears header and buttons "+str(slot))
					for j:int in range(slot):check(not rect.intersects(folio.region_rect(j)),key+" individual targets")
			var variants:Dictionary={}
			for i in folio.visible_indices():variants[folio.data.cuts[i].get("print_variant",-1)]=true
			check(variants.size()==6 and not variants.has(-1),key+" distinct stocks on the first literary page")
			var print_stock:int=folio.data.cuts[0].print_variant
			if day==1:await shot(key+"-literature")
			if day==1:
				var far_corner:Vector2=folio.region_rect(0).end-Vector2(2,2)
				await click(folio.get_transform()*far_corner)
				check(desk.composer.fragments.is_empty(),key+" blank paper does not cut a word")
				var last:Rect2=folio._paper_rect(7)
				check(folio.path(7)[0].distance_to(last.position)<5,key+" bottom cut follows the paper edge")
			if day==1 or day==5:
				for slot:int in [6,7]:
					await click(folio.get_transform()*folio.region_rect(slot).get_center())
					check(desk.composer.fragments.size()==1 and desk.composer.fragments[0].data.cut_index==slot,key+" bottom row "+str(slot))
					desk.return_cut()
					await process_frame
					check(folio.removed.is_empty() and desk.composer.fragments.is_empty(),key+" bottom row restored")
			await click(folio.get_transform()*folio.region_rect(0).get_center())
			check(folio.data.id==id and desk.modal==null and folio.is_visible_in_tree(),key+" the folio remains in place")
			check(desk.composer.fragments.size()==1,key+" a cut reaches the letter")
			check(not desk.ui.has_node("CollageGuide") and not desk.ui.has_node("ToggleGuide"),key+" editing never restores a banner")
			check(desk.composer.fragments[0].data.print_variant==print_stock,key+" the pasted word keeps its ink")
			await click(desk.ui.get_node("NextMaterial").get_global_rect().get_center())
			check(folio.data.id!=id or folio.page>0,key+" next turns the scaled folio")
			check(folio.visible_indices()==range(8,16) and folio.region_rect(8)==folio.region_rect(0),key+" second page begins at index eight")
			if day==1:
				await shot(key+"-second")
				await click(folio.get_transform()*folio.region_rect(15).get_center())
				check(folio.removed==[0,15] and desk.composer.fragments.back().data.cut_index==15,key+" last piece on page two")
				desk.return_cut()
				await process_frame
				check(folio.removed==[0],key+" previous hole unchanged")
			await click(desk.ui.get_node("PreviousMaterial").get_global_rect().get_center())
			check(folio.data.id==id and folio.page==0,key+" previous returns to the same cut page")
			await click(desk.ui.get_node("RandomMaterial").get_global_rect().get_center())
			check(folio.data.id!=id and desk.modal==null,key+" random changes material in place")
			if day==1 or day==5:
				for name:String in ["current_town_views","museum_patterns"]:
					desk.stock_index=desk.stocks.find_custom(func(stock):return stock.id==name)
					check(desk.stock_index>=0,key+" "+name+" is available")
					if desk.stock_index<0:continue
					desk._show_stock(0)
					check(folio.visible_indices().size()==6 and folio.region_rect(5).size.y>74,key+" pictures keep three generous rows")
					for index:int in folio.visible_indices():
						var bounds:=Rect2(15 if index%2==0 else 255,93,207,325)
						check(bounds.encloses(folio.region_rect(index)),key+" picture stays inside its own leaf, clear of rings "+str(index))
					check(folio.data.cuts.all(func(cut):return Art.texture(cut)!=null),key+" "+name+" loads")
					await shot(key+"-"+name)
					if name=="current_town_views" and day==1:
						await click(desk.ui.get_node("PreviousMaterial").get_global_rect().get_center())
						check(folio.page==1 and folio.visible_indices()==range(8,16),key+" previous material selects the last text page")
				if day==1:
					var ornament:Dictionary=folio.data.cuts[0]
					await click(folio.get_transform()*folio.region_rect(0).get_center())
					check(desk.composer.fragments.size()==2 and desk.composer.fragments[1].data.get("asset_path")==ornament.asset_path and desk.composer.fragments[1].artwork!=null,key+" a museum cutout reaches the letter")
			var drawer:Button=desk.ui.get_node("StationeryDrawer")
			await click(drawer.get_global_rect().get_center())
			await create_timer(.30).timeout
			check(desk.modal!=null and folio.is_visible_in_tree() and desk.composer.is_visible_in_tree(),key+" drawer leaves the desk visible")
			if desk.modal:
				var sheet:Button=desk.modal.find_child("Supply_warm_sheet",true,false)
				if day==1 or day==5:await shot(key+"-drawer")
				await click(sheet.get_global_rect().get_center())
				await create_timer(.25).timeout
				check(desk.modal==null and desk.composer.paper_style==3,key+" the chosen paper replaces the draft stock")
				await click(drawer.get_global_rect().get_center())
				await create_timer(.30).timeout
				var envelope:Button=desk.modal.find_child("Supply_kraft",true,false)
				await click(envelope.get_global_rect().get_center())
				await create_timer(.25).timeout
				check(desk.modal==null and desk.draft().envelope_stock=="kraft",key+" the chosen envelope replaces the desk stock")
			check(desk.composer.fragments.size()==(2 if day==1 else 1),key+" replacing the supplies keeps the composition")
			await shot(key)
			if day==1:
				# A print and an ornament alone do not answer Mara's request.
				await click(desk.ui.get_node("DeskSeal").get_global_rect().get_center())
				await create_timer(.34).timeout
				var review:=desk.find_child("TakeLetter",true,false) as Button
				check(not is_instance_valid(desk.packing) and is_instance_valid(review),key+" missing shared memory returns to the commission")
				if not is_instance_valid(review):quit(4);return
				await click(review.get_global_rect().get_center())
				await create_timer(.24).timeout
				for attempt:int in desk.stocks.size()*2:
					if folio.data.id=="receipt":break
					await click(desk.ui.get_node("NextMaterial").get_global_rect().get_center())
				check(folio.data.id=="receipt" and folio.data.cuts[0].word=="JUNE 17",key+" find the shared date")
				await click(folio.get_global_transform()*folio.region_rect(0).get_center())
				check(desk.composer.fragments.size()==3 and desk.composer.fragments[-1].data.source=="receipt",key+" shared date beside the print and ornament")
				await click(desk.ui.get_node("DeskSeal").get_global_rect().get_center())
				await create_timer(.34).timeout
				check(is_instance_valid(desk.packing) and desk.packing.get_node("FoldingCue").visible,key+" visible folding cue")
				await shot(key+"-fold")
			await desk.shutdown_audio_for_quit()
			host.queue_free()
			await process_frame
			await process_frame
			if day==5:
				# Replay a pre-unification save with both a private letter and a
				# half-used tape still reaching the commission. Only this QA profile.
				var file_name:="user://postal_writing_desk.json"
				var old:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(file_name))
				var own:Dictionary=old.shelved.own.duplicate(true)
				old.draft.erase("atelier_page")
				var tip:=Desk.PRE_ATELIER_POSE*Vector2(721,307)
				old.draft.loose_tape=[[1047,644],[tip.x,tip.y]]
				var save:=FileAccess.open(file_name,FileAccess.WRITE)
				save.store_string(JSON.stringify(old))
				save.close()
				host=Host.new()
				root.add_child(host)
				host.size=Vector2(1600,900)
				host.open("seated",locale,day)
				await create_timer(.24).timeout
				await _open_commission(host.desk,key)
				var migrated:Dictionary=host.desk.draft()
				var end:Array=migrated.loose_tape[-1]
				var expected:Vector2=host.desk.composer.get_transform()*Vector2(721,307)
				check(migrated.get("atelier_page",false) and Vector2(end[0],end[1]).distance_to(expected)<.1,key+" loose tape migrates with the same paper point")
				check(host.desk.state.shelved.own==own,key+" migration leaves the private draft untouched")
				check(host.desk.ui.get_node("PrintedStock").binding!=null,key+" old draft opens in the current binder")
				var restored=host.desk.composer.fragments
				check(restored.size()==1 and restored[0].data.get("print_variant",-1)==print_stock,key+" ink survives a restart")
				await host.desk.shutdown_audio_for_quit()
				host.queue_free()
				await process_frame
				await process_frame
			if FileAccess.file_exists("user://postal_writing_desk.json"):
				DirAccess.remove_absolute("user://postal_writing_desk.json")
	var receipt:=FileAccess.open(out.path_join("receipt.json"),FileAccess.WRITE)
	receipt.store_string(JSON.stringify({"checks":checks,"errors":errors}))
	receipt.close()
	print("LETTER_OFFICE_FOLIO ",checks," / ",errors.size())
	quit(0 if errors.is_empty() else 1)

