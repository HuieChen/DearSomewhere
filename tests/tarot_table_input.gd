extends SceneTree

# Run against the selected game package with isolated QA storage.
var host
var locale:String
var failures:Array=[]
var cues:Array=[]
var out:String
var render:bool
var checks:=0
var finished:=false

func _initialize()->void:
	out=OS.get_environment("TAROT_QA_OUT")
	locale=OS.get_environment("TAROT_QA_LANGUAGE")
	if out.is_empty() or locale not in ["zh","en"] or not OS.get_cmdline_user_args().has("--final-save=user://qa/tarot.json"):
		quit(2)
		return
	var overlay:=OS.get_environment("TAROT_QA_OVERLAY")
	if not overlay.is_empty() and not ProjectSettings.load_resource_pack(overlay):quit(3);return
	render=DisplayServer.get_name()!="headless"
	run.call_deferred()
	watchdog.call_deferred()

func watchdog()->void:
	await create_timer(143).timeout
	if not finished:push_error("Tarot QA timed out");quit(8)

func check(ok:bool,description:String)->void:
	checks+=1
	print("CHECK ",ok," ",description)
	if not ok:failures.append(description)

func key(code:Key)->void:
	for down in [true,false]:
		var event:=InputEventKey.new()
		event.pressed=down
		event.keycode=code
		event.physical_keycode=code
		Input.parse_input_event(event)
		await process_frame

func click(button:Control, at:=Vector2(.5,.5))->void:
	var pos:=root.get_final_transform()*(button.get_global_transform_with_canvas()*(button.size*at))
	var move:=InputEventMouseMotion.new()
	move.position=pos
	move.global_position=pos
	Input.parse_input_event(move)
	await process_frame
	for down in [true,false]:
		var e:=InputEventMouseButton.new()
		e.position=pos
		e.global_position=pos
		e.pressed=down
		e.button_index=MOUSE_BUTTON_LEFT
		Input.parse_input_event(e)
		await process_frame

func pull(card:Control,offset:Vector2,cancel:=false,skip_motion:=false)->void:
	var start:Vector2=card.get_global_transform_with_canvas()*(card.size*Vector2(.06,.5))
	for step in 4:
		if step==2 and skip_motion:continue
		var p:=root.get_final_transform()*(start if step<2 else start+offset)
		var event:InputEventMouse
		if step==0 or step==2:
			var move:=InputEventMouseMotion.new()
			move.button_mask=MOUSE_BUTTON_MASK_LEFT if step==2 else 0
			event=move
		else:
			var button:=InputEventMouseButton.new()
			button.button_index=MOUSE_BUTTON_LEFT
			button.pressed=step==1
			event=button
		event.position=p
		event.global_position=p
		Input.parse_input_event(event)
		await process_frame
		if step==2:
			check(host.modal.sliding and host.modal.held>=0 and host.modal.fan[host.modal.held].position.distance_to(host.modal.origin)>20,"the held card follows the pointer")
			if host.modal.held>=0:
				var held_card:Control=host.modal.fan[host.modal.held]
				var held_point:Vector2=held_card.get_global_transform_with_canvas()*host.modal.grip_local
				check(held_point.distance_to(start+offset)<2.0,"the touched corner stays under the pointer as the card straightens")
			check(host.modal.drop_mark.visible and host.modal.ready_to_place==(offset.y<=-card.size.y*.45),"the drop mark follows the same threshold as release")
			if host.modal.held>=0:
				var card_in_hand:Control=host.modal.fan[host.modal.held]
				var before:=card_in_hand.position
				var hover:=InputEventMouseMotion.new()
				hover.position=p+Vector2(16,-90)
				hover.global_position=hover.position
				Input.parse_input_event(hover)
				await process_frame
				check(card_in_hand.position.is_equal_approx(before),"unpressed pointer motion leaves the held card in place")
			if offset.y < -100 and not cancel:await snap("pull")
			if cancel:await key(KEY_ESCAPE)

func snap(label:String)->void:
	if not render:return
	await RenderingServer.frame_post_draw
	var im:=root.get_texture().get_image()
	im.resize(mini(im.get_width(),1440),mini(im.get_width(),1440)*9/16,Image.INTERPOLATE_BILINEAR)
	im.save_jpg(out+"/"+label+"-"+locale+".jpg",.87)

func node(label:String)->Control:
	return host.modal.find_child(label,true,false) if is_instance_valid(host.modal) else null

func answer(id:String)->void:
	for i in 8:
		await create_timer(.17).timeout
		var choice:=node("Choice_"+id)
		if choice!=null:
			await click(choice)
			return
		await key(KEY_SPACE)
	check(false,"missing dialogue choice "+id)

func check_keeper_portrait(context:String)->void:
	var caption:Label = host.modal._speaker_label
	var font:=caption.get_theme_font("font")
	var points:=caption.get_theme_font_size("font_size")
	check(font.get_string_size(caption.text,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x<=caption.size.x-4,context+": the full speaker name fits the paper tag")
	var portrait:TextureRect = host.modal._right_portrait
	var source := "res://assets/authoring/cast_20261105/tarot_touming.png"
	check(FileAccess.get_sha256(source)=="f3a7c6c0d4553485f92ecea84befb3f1b3acfc69e605ef6a5f56e6165cc1fcae",context+": supplied dialogue cutout matches")
	if not is_instance_valid(portrait) or not portrait.texture is AtlasTexture:
		check(false,context+": the dialogue has the keeper portrait")
		return
	var drawn := portrait.texture.get_image()
	# Compare the separately hashed source PNG in both the editor and PCK.
	var expected := Image.new()
	if expected.load_png_from_buffer(FileAccess.get_file_as_bytes(source)) != OK:
		check(false,context+": could not decode the supplied keeper portrait")
		return
	expected.fix_alpha_edges()
	drawn.clear_mipmaps()
	check(drawn.get_size()==expected.get_size() and drawn.get_data()==expected.get_data(),context+": visible portrait pixels come from the original")
	check(portrait.is_visible_in_tree() and portrait.get_global_rect().intersects(host.get_global_rect()),context+": portrait is on screen")

func show_table()->void:
	await click(host.stage.get_node("ShopConversation"))
	await create_timer(.36).timeout
	check_keeper_portrait("shop invitation")
	check(host.stage.get_node("ShopResident").self_modulate.a < .02,"the seated figure yields during conversation")
	await snap("keeper")
	await answer("yes")
	await create_timer(.32).timeout
	check(is_instance_valid(host.modal) and host.modal.name=="TarotTable","accepting the keeper's invitation opens the table")

func wait_for_leaf(book: Control) -> void:
	# Deliver the queued input first. The settling tween finishes on an idle frame.
	await process_frame
	await process_frame
	var deadline := Time.get_ticks_msec()+4000
	while book.get("drag_side") != 0 and Time.get_ticks_msec()<deadline:
		await process_frame

func measure_book(book) -> Array[Dictionary]:
	# Use the same label, face and wrapping rules as the actual page.
	var measure:=book.answer.duplicate() as Label
	measure.hide()
	book.add_child(measure)
	var metrics:Array[Dictionary]=[]
	var line_counts:={}
	var missed:=[]
	var distinct:={}
	for i in book.entries.size():
		book._set_print(measure,i)
		var lines:=measure.get_line_count()
		var pts:=measure.get_theme_font_size("font_size")
		metrics.append({"width":measure.size.x,"points":pts,"lines":lines})
		line_counts[lines]=line_counts.get(lines,0)+1
		distinct[measure.text]=true
		var fits:bool=lines>=1 and lines<=(2 if locale=="en" else 1) and measure.get_minimum_size().y<=242
		if measure.text!=book.entries[i][int(locale=="en")] or not fits or measure.size.x>464 or pts<30 or pts>38:
			missed.append(i+1)
	print("BOOK_METRICS ",locale," lines ",line_counts," failed pages ",missed)
	check(missed.is_empty() and distinct.size()==400,"all replies fit the printed area")
	measure.queue_free()
	return metrics

func same_typesetting(label:Label, layout:Dictionary) -> bool:
	# A sliding Control stores floating-point offsets, even for an integral column.
	return absf(label.size.x-layout.width)<.001 and label.get_theme_font_size("font_size")==layout.points and label.get_line_count()==layout.lines

func book_and_portrait() -> void:
	var seated := host.stage.get_node("ShopResident") as Control
	var chair_at := seated.global_position
	var object := host.stage.get_node("ShopAnswerBook") as Button
	check(object != null and not object.disabled,"the painted book on the stack can be opened")
	await click(host.stage.get_node("ShopConversation"))
	check(seated.visible and seated.self_modulate.a > .05,"the seated resident remains in place as the portrait enters")
	await create_timer(.35).timeout
	check(seated.global_position == chair_at and seated.self_modulate.a < .02,"the seated figure yields by opacity at its original spot")
	check(host.modal._right_portrait != null and host.modal._right_portrait.texture != null and host.modal._right_art in ["cast/tarot_touming.png","supplied/xia_portrait"],"the reader uses the full-proportion conversation portrait")
	await snap("keeper")
	await answer("book")
	await create_timer(.32).timeout
	check(host.modal.get_meta("occasion","")=="answer_book","Anne can ask about the book")
	for turn in 8:
		if node("Choice_accept")!=null:break
		await key(KEY_SPACE)
		await create_timer(.17).timeout
	var offered:=node("OfferedAnswerBook")
	check(offered!=null and offered.cover_only and offered.mouse_filter==Control.MOUSE_FILTER_IGNORE and offered.boards.gui_disable_input and offered.find_children("*","BaseButton").is_empty(),"the painted book appears beside the choices without an interactive overlay")
	var accept:=node("Choice_accept") as Button
	check(accept!=null and accept.get_theme_color("font_focus_color")==Color("622d72") and accept.get_theme_color("font_hover_color")==Color("622d72") and accept.get_theme_color("font_pressed_color")==Color("371f46"),"tarot invitation uses plum focus, hover and deeper pressed ink")
	await snap("book-dialogue")
	await answer("accept")
	await create_timer(.25).timeout
	var book = host.modal
	check(book.name=="AnswerBook" and book.page==-1 and book.entries.size()==400,"the invitation puts the closed book in hand")
	var printed := {}
	for line in book.entries:printed[line[0]]=line[1]
	check(printed.size()==400 and not printed.values().has(""),"all four hundred leaves have distinct Chinese answers and English text")
	var metrics:=measure_book(book)
	check(book.guide.get_line_count()==1,"the cover prompt fits a single line")
	await snap("book-cover")
	var edge:Vector2 = root.get_final_transform()*book.get_global_transform_with_canvas()*Vector2(913,690)
	var down:=InputEventMouseButton.new()
	down.position=edge
	down.global_position=edge
	down.button_index=MOUSE_BUTTON_LEFT
	down.pressed=true
	Input.parse_input_event(down)
	await process_frame
	var to:Vector2=root.get_final_transform()*book.get_global_transform_with_canvas()*Vector2(970,690)
	var move:=InputEventMouseMotion.new()
	move.position=to
	move.global_position=to
	move.button_mask=MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(move)
	await process_frame
	var chosen:int=book.marked
	await snap("book-edge")
	check(book.thumbing and chosen>280 and book.page==-1,"sliding the page edges picks a depth without revealing the answer")
	var release:=InputEventMouseButton.new()
	release.position=to
	release.global_position=to
	release.button_index=MOUSE_BUTTON_LEFT
	Input.parse_input_event(release)
	var expire:=Time.get_ticks_msec()+2000
	while (not book.opening or book.turn<.53) and Time.get_ticks_msec()<expire:
		await process_frame
	check(book.opening and book._fan_time(book._fan_count(),book._fan_count())<book.turn-.075,"selected bundle follows the board with separate paper edges")
	await snap("book-fan")
	await wait_for_leaf(book)
	check(book.page==chosen and book.answer.text==book.entries[chosen][1 if locale=="en" else 0],"release opens the printed answer at the selected depth")
	await snap("book-open")
	var same:String=book.answer.text
	await click(book.answer)
	await create_timer(.50).timeout
	check(book.page==chosen and book.answer.text==same, "a tap on the printed answer keeps the same page open for reading")
	# The middle third of the page used to ignore the same pull as a corner.
	var page_transform:Transform2D=root.get_final_transform()*book.get_global_transform_with_canvas()
	down.position=page_transform*Vector2(1300,382)
	down.global_position=down.position
	Input.parse_input_event(down)
	await process_frame
	var fingertip:=Vector2(810,395)
	move.position=page_transform*fingertip
	move.global_position=move.position
	Input.parse_input_event(move)
	await process_frame
	check(book.drag_side==1 and book._sheet_point(book.grabbed_depth,book.grabbed_height).distance_to(fingertip)<2,"pull at middle edge keeps the index finger on the moving page")
	var continuous:=true
	for col in book.COLS:
		var first:float=book._sheet_point(float(col)/book.COLS,0).x
		var last:float=book._sheet_point(float(col)/book.COLS,1).x
		var next_top:float=book._sheet_point(float(col+1)/book.COLS,0).x
		var next_foot:float=book._sheet_point(float(col+1)/book.COLS,1).x
		if (first-next_top)*(last-next_foot)<0.0:continuous=false
	check(continuous,"perspective does not reverse the moving face between top and bottom")
	await snap("book-middle")
	var overpaint:=false
	for col in book.COLS:
		for row in book.ROWS:
			var index:int=(col*book.ROWS+row)*6
			if (int(book.faces[index]) % book.FACE_POINTS) % (book.COLS+1) != col:overpaint=true
	check(not overpaint,"the back of a raised leaf covers the front across every row")
	release.position=move.position
	release.global_position=move.position
	Input.parse_input_event(release)
	await wait_for_leaf(book)
	check(book.page==chosen+1,"a real middle-edge drag changes exactly one leaf")
	await key(KEY_LEFT)
	await wait_for_leaf(book)
	check(book.page==chosen and book.answer.text==same,"the middle-edge turn is reversible")
	var fold_from:Vector2=root.get_final_transform()*book.get_global_transform_with_canvas()*Vector2(1290,665)
	var held_at := Vector2(920,610)
	var fold_to:Vector2=root.get_final_transform()*book.get_global_transform_with_canvas()*held_at
	down.position=fold_from
	down.global_position=fold_from
	Input.parse_input_event(down)
	await process_frame
	move.position=fold_to
	move.global_position=fold_to
	Input.parse_input_event(move)
	await process_frame
	check(book.drag_side==1 and book.turn>.25 and book.page==chosen,"a held page corner bends with the pointer")
	check(book._sheet_point(book.grabbed_depth,book.grabbed_height).distance_to(held_at)<2,"the paper stays under the fingertip on both axes")
	check(book.sheet_words.text==same and book.sheet_atlas.get_texture()!=null,"the moving paper carries the printed answer")
	var flat:Vector2=book._sheet_point(.20,.40)
	check(absf(flat.x-906.4)<.2 and absf(flat.y-359.6)<.2,"paper still lying on the desk does not slide or stretch")
	var corner:Vector2=book._sheet_point(1,1)
	var top:Vector2=book._sheet_point(1,0)
	check(absf(corner.x-top.x)>36,"a lower-corner pull leaves the upper corner trailing")
	await snap("book-turn")
	await key(KEY_ESCAPE)
	release.position=fold_to
	release.global_position=fold_to
	Input.parse_input_event(release)
	await wait_for_leaf(book)
	check(book.page==chosen and book.answer.text==same,"a cancelled turn settles back on its printed answer")
	down.position=fold_from
	down.global_position=fold_from
	Input.parse_input_event(down)
	await process_frame
	move.position=fold_to
	move.global_position=fold_to
	Input.parse_input_event(move)
	await process_frame
	move.position=fold_from
	move.global_position=fold_from
	Input.parse_input_event(move)
	await process_frame
	release.position=fold_from
	release.global_position=fold_from
	Input.parse_input_event(release)
	await wait_for_leaf(book)
	check(book.page==chosen and book.drag_side==0,"drawing a lifted corner back and releasing leaves the page in place")
	Input.parse_input_event(down)
	await process_frame
	Input.parse_input_event(release)
	await wait_for_leaf(book)
	check(book.page==chosen+1,"tapping without a drag still turns a single page")
	await key(KEY_LEFT)
	await wait_for_leaf(book)
	Input.parse_input_event(down)
	await process_frame
	move.position=fold_to
	move.global_position=fold_to
	move.button_mask=0
	Input.parse_input_event(move)
	await process_frame
	check(book.turn==0,"unpressed motion cannot pull the paper")
	move.button_mask=MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(move)
	await process_frame
	release.position=fold_to
	release.global_position=fold_to
	Input.parse_input_event(release)
	await wait_for_leaf(book)
	check(book.page==chosen+1 and book.answer.text==book.entries[chosen+1][int(locale=="en")],"releasing a deliberate drag lands on the adjacent printed page")
	await key(KEY_LEFT)
	await wait_for_leaf(book)
	await key(KEY_RIGHT)
	await wait_for_leaf(book)
	check(book.page==chosen+1,"the adjacent leaf turns forward")
	await key(KEY_LEFT)
	await wait_for_leaf(book)
	check(book.page==chosen and book.answer.text==same,"turning back restores the printed words")
	var start_edge:Vector2=root.get_final_transform()*book.get_global_transform_with_canvas()*Vector2(1200,703)
	var end_edge:Vector2=root.get_final_transform()*book.get_global_transform_with_canvas()*Vector2(410,703)
	down.position=start_edge
	down.global_position=start_edge
	Input.parse_input_event(down)
	await process_frame
	move.position=end_edge
	move.global_position=end_edge
	Input.parse_input_event(move)
	await process_frame
	var new_mark:int=book.marked
	check(book.thumbing and book.page==chosen and chosen-new_mark>100,"thumb across a stack without revealing the answer")
	await snap("book-riffle")
	release.position=end_edge
	release.global_position=end_edge
	Input.parse_input_event(release)
	await create_timer(.64).timeout
	check(book.page==new_mark and book.answer.text==book.entries[new_mark][1 if locale=="en" else 0],"release lands on the selected distant answer")
	await key(KEY_PAGEDOWN)
	await create_timer(.52).timeout
	check(book.page==new_mark+20,"keyboard can move through a bundle of leaves")
	await click(node("CloseCover"))
	await wait_for_leaf(book)
	check(book.page==-1 and not book.opening and not book.closing and not book.answer.visible,"closing the boards hides the answer and returns the fore-edge")
	await snap("book-shut")
	for depth in [.04,.45,.78,185.0/399.0,261.0/399.0]:
		var wanted:=roundi(399*depth)+1
		var aim:Vector2=book.FORE_EDGE.position+book.FORE_EDGE.size*Vector2(.5 if wanted in [186,262] else .55,depth)
		down.position=root.get_final_transform()*book.get_global_transform_with_canvas()*aim
		down.global_position=down.position
		Input.parse_input_event(down)
		await process_frame
		var stop:int=book.marked
		check(book.thumbing and book.page==-1 and absi(stop-roundi(399*depth))<=3,"touch finds a depth before seeing its words")
		if depth==.45:await snap("book-touch")
		release.position=down.position
		release.global_position=down.position
		Input.parse_input_event(release)
		await wait_for_leaf(book)
		check(book.page==stop and book.answer.text==book.entries[stop][int(locale=="en")],"a tap opens that exact leaf")
		if wanted in [186,262]:
			var layout:Dictionary=metrics[wanted-1]
			var original:String=book.entries[wanted-1][int(locale=="en")]
			check(stop+1==wanted and book.page+1==wanted and book.answer.is_visible_in_tree(),"exact fore-edge depth "+str(wanted))
			print("PAPER_WIDTH ",wanted," actual %.9f measured %.9f" % [book.answer.size.x,layout.width]," lines ",book.answer.get_line_count())
			check(book.answer.get_line_count()==(2 if wanted==262 and locale=="en" else 1),"line count on open leaf "+str(wanted))
			check(same_typesetting(book.answer,layout),"width and font on open leaf "+str(wanted))
			await snap("fore-"+str(wanted))
			await key(KEY_RIGHT)
			await wait_for_leaf(book)
			var sheet:Label=book.sheet_words
			check(sheet.text==original and same_typesetting(sheet,layout),"same print on the turning sheet "+str(wanted))
			check(book.page==wanted and book.answer.text==book.entries[wanted][int(locale=="en")],"read next page after "+str(wanted))
			await key(KEY_LEFT)
			await wait_for_leaf(book)
			check(book.page+1==wanted and book.answer.text==original,"same line after returning to "+str(wanted))
		await click(node("CloseCover"))
		if depth==.45:
			await create_timer(.14).timeout
			await snap("book-close-motion")
	book.grab_focus()
	await key(KEY_END)
	await key(KEY_ENTER)
	await wait_for_leaf(book)
	await key(KEY_RIGHT)
	check(book.page==399,"the last printed leaf is accessible and does not wrap")
	await click(node("CloseCover"))
	book.grab_focus()
	await key(KEY_HOME)
	await key(KEY_ENTER)
	await wait_for_leaf(book)
	await key(KEY_LEFT)
	check(book.page==0,"the first leaf is accessible and does not wrap")
	await key(KEY_ESCAPE)
	await create_timer(.22).timeout
	check(seated.visible and seated.self_modulate.a>.99 and seated.global_position==chair_at,"the keeper returns to the same chair")
	await click(object)
	check(is_instance_valid(host.modal) and host.modal.name=="AnswerBook","the scene book also works without an invitation")
	await click(node("PutBookDown"))
	check(not is_instance_valid(host.modal) and host.stage.has_node("TarotDeck"),"putting the book down returns to the same room")

func shuffled_packs(engine) -> bool:
	var seen := {}
	var both := {}
	for i in 128:
		var pack:Dictionary=engine.shuffle_pack(i%2==0)
		if pack.deck.size()!=78 or pack.orient.size()!=78:return false
		var cards:Dictionary={}
		for id in pack.deck:
			if cards.has(id) or not engine.cards.has(id):return false
			cards[id]=true
			if i%2==1 and pack.orient[id]!="upright":return false
			if i%2==0:both[pack.orient[id]]=true
		seen[str(pack.deck)]=true
	return seen.size()==128 and both.size()==2

func whole_pack_reads(table)->bool:
	var texts := {}
	for id in 78:
		for reversed in [false,true]:
			for language in ["zh","en"]:
				var title:String=table.reading_engine.cards[str(id)].name_cn if language=="zh" else table.reading_engine.source[str(id)].name
				var page:String=table.Words.daily_page(id%3,id,title,reversed,language)
				var line:=page.get_slice("\n",1)
				if not page.contains(title) or line.is_empty() or texts.has(line):return false
				texts[line]=true
	return texts.size()==312

func pick_exposed_card()->void:
	while host.modal.busy:await process_frame
	for i in range(host.modal.fan.size()-1,-1,-1):
		var card:Button=host.modal.fan[i]
		if card.is_visible_in_tree():
			await click(card)
			break
	while host.modal.busy:await process_frame

func play_cross()->void:
	await click(node("ChangeSpread"))
	var table=host.modal
	check(table._count()==10 and node("ChangeSpread")!=null,"the ready paper offers an independent ten-card spread")
	await snap("cross-invite")
	await click(node("Reversals"))
	await click(node("Shuffle"))
	for i in 10:
		await pick_exposed_card()
		if table.session.order.size()!=i+1:
			check(false,"the draw reached slot "+str(i))
			return
	var small_width:float=table._cross_slot(0,false).size.x
	var available:float=small_width*.926-4
	var all_fit:=true
	for n in 78:
		var full_name:String=table._name_for(str(n))
		var lines:PackedStringArray=table.Card.caption_lines(full_name,available,10)
		if " ".join(lines)!=full_name or lines.size()>2:all_fit=false
		for line in lines:
			if table.Card.FONT.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,9).x>available:
				print("CAPTION OVERFLOW ",full_name)
				all_fit=false
	check(all_fit,"all 78 names fit the smallest ten-card spread without losing any words")
	var seen:={}
	for id in table.session.order:seen[id]=true
	check(seen.size()==10 and table.session.phase=="turning","ten different cards from the same shuffled deck")
	check(is_equal_approx(node("Laid1").rotation,PI*.5) and node("Laid0").position==node("Laid1").position,"the physical cross lies over the centre")
	await click(node("Laid1"))
	while table.busy:await process_frame
	await click(node("Laid1"))
	check(table.session.revealed==[1],"a second press on the obstacle never turns the card below")
	await click(node("Laid0"),Vector2(.5,.88))
	while table.busy:await process_frame
	check(table.session.revealed.has(0),"the lower card can be turned at the exposed edge")
	for i in range(2,10):
		if i==9:await snap("cross-turn")
		await click(node("Laid"+str(i)))
		while table.busy:await process_frame
	if table.session.phase!="result":
		check(false,"ten flips finish the cross")
		return
	check(table.pages.size()==10 and not node("Face1").reversed,"laying a card across never reverses its meaning")
	var backing:=node("SpokenPaper").get_global_rect()
	for idx in range(6,10):
		check(not node("Face"+str(idx)).get_global_rect().grow(12).intersects(backing),"the staff is clear of the dialogue paper "+str(idx))
	var sheet:=node("ReadingText") as RichTextLabel
	var font:=sheet.get_theme_font("normal_font")
	var points:=sheet.get_theme_font_size("normal_font_size")
	var fits:=true
	for index in 78:
		for flipped in [false,true]:
			var line:String=table.Words.DAILY[index][int(flipped)][int(locale=="en")]
			var size_here:=font.get_multiline_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,sheet.size.x-8,points)
			if size_here.y+sheet.get_theme_constant("line_separation")>sheet.size.y:
				fits=false
				print("CROSS OVERFLOW ",index," ",line," ",size_here)
	check(fits,"all 156 readings fit on the cross paper")
	await snap("cross-reading")
	for i in 10:
		await click(node("Face"+str(i)),Vector2(.5,.88) if i==0 else Vector2(.5,.5))
		var id:String=table.session.order[i]
		check(table.session.page==i and node("SelectedCard").face_index==int(id) and node("CrossPosition").text==table.Words.POSITIONS[i][int(locale=="en")],"turn to the position, print and reading "+str(i))
		var caption:Label=node("CrossContext")
		var ink:RichTextLabel=node("ReadingText")
		check(caption.get_line_count()<=caption.get_visible_line_count() and (ink.get_content_height()<=ink.size.y or (ink.scroll_active and ink.get_v_scroll_bar().visible)) and not ink.get_global_rect().intersects(node("CloseReading").get_global_rect()),"the spoken lines and the selected position fit "+str(i))
		if ink.get_content_height()>ink.size.y:
			await key(KEY_PAGEDOWN)
			check(ink.get_v_scroll_bar().value>0,"read the rest of a long passage")
		if i==1:await snap("cross-challenge")
	await snap("cross-outcome")
	await click(node("Gather"))
	while table.busy:await process_frame
	check(table.session.order.is_empty() and table._count()==3,"a fresh daily reading never inherits the cross")

func run()->void:
	change_scene_to_file("res://scenes/final_slice.tscn")
	await scene_changed
	host=current_scene
	host.allow_display_changes=false
	host.preferences.values.language=locale
	root.mode=Window.MODE_WINDOWED
	root.size=Vector2i(int(OS.get_environment("TAROT_QA_WIDTH")),int(OS.get_environment("TAROT_QA_WIDTH"))*9/16)
	host.core.new_game()
	host.campaign.journey.new_journey()
	host.campaign.journey.state.intro_seen=true
	host.campaign.journey.state.day=2
	host.campaign.journey.state.minute=780
	host.core.state.minute=780
	host.core.state.location="tarot_shop"
	host._world("tarot_shop")
	await create_timer(.5).timeout
	host.walker.foot=Vector2(float(host._shop_fronts.tarot_shop.x),872)
	host._refresh_shop_fronts()
	var keeper=host._street_road.world.get_node("Resident_"+host.SHOP_KEEPERS.tarot_shop)
	var feet:Vector2=keeper.foot
	var stop:Vector2=keeper._daily_stop
	keeper.hide()
	keeper.set_daily_stop(feet+Vector2(210,0),keeper.conversation_kind)
	check(keeper.foot==feet,"a routine update behind a close-up keeps the resident at the same spot")
	keeper.show()
	keeper._process(1.0/60.0)
	check(keeper.foot.distance_to(feet)>0 and keeper.foot.distance_to(feet)<8,"the visible resident steps toward the new stop")
	keeper.set_daily_stop(stop,keeper.conversation_kind)
	var anne_at:Vector2=host.walker.foot
	check(not host._shop_invited("tarot_shop"),"the shop starts without permission")
	host._offer_shop_entry("tarot_shop")
	await create_timer(.4).timeout
	check_keeper_portrait("street invitation")
	check(host.walker.foot==anne_at,"Anne stays put while the resident speaks")
	await answer("enter_shop")
	var door_deadline:=Time.get_ticks_msec()+12000
	while not host._shop_invited("tarot_shop") and Time.get_ticks_msec()<door_deadline:await process_frame
	check(host._shop_invited("tarot_shop"),"Xia reached the door before Anne entered")
	await key(KEY_E)
	while (host.view=="world" or host.busy) and Time.get_ticks_msec()<door_deadline:await process_frame
	await create_timer(.3).timeout
	check(host.view=="tarot_shop","coastal street E enters the authored shop")
	if host.view!="tarot_shop":quit(4);return
	check(host.stage.has_node("ShopConversation"),"resident conversation is still available")
	check(host.stage.get_node("ShopResident").visible,"the seated figure is present between conversations")
	await snap("shop")
	await book_and_portrait()
	check(host.stage.get_node("TarotDeck").disabled,"waits for Xia Touming's invitation")
	await show_table()
	if not is_instance_valid(host.modal) or host.modal.name!="TarotTable":quit(6);return
	check(host.modal.session.phase=="ready" and node("YourQuestion")==null and not node("Shuffle").disabled,"daily fortune opens ready to shuffle")
	var invitation:Label=host.modal.prompt
	check(invitation.get_theme_font("font").get_string_size(invitation.text,HORIZONTAL_ALIGNMENT_LEFT,-1,invitation.get_theme_font_size("font_size")).x<=invitation.size.x,"the full invitation fits without ellipsis")
	var note:=node("FortunePaper").get_global_rect()
	for id in ["FortuneTitle","Reversals","Shuffle"]:
		check(note.encloses(node(id).get_global_rect()),id+" fits on the fortune paper")
	check(whole_pack_reads(host.modal),"78 upright and reversed cards each have distinct bilingual readings")
	check(node("FortuneTitle").get_rect().end.y<=invitation.position.y,"title sits above the invitation")
	await snap("daily-fortune")
	await key(KEY_ESCAPE)
	await show_table()
	check(host.modal.session.phase=="ready","returning before a deal still offers today's fortune")
	check(shuffled_packs(host.modal.reading_engine),"128 independent full packs have unique orders and respect upright-only mode")
	await click(node("Reversals"))
	check(not host.modal.session.reversals,"upright-only remains available")
	await click(node("Reversals"))
	check(host.modal.session.reversals,"the next deal allows reversed cards")
	var heard:Array=[]
	var capture:=AudioEffectCapture.new()
	capture.buffer_length=1.0
	var foley_bus:=AudioServer.get_bus_index(host.sound.SFX_BUS)
	AudioServer.add_bus_effect(foley_bus,capture)
	host.sound.cue_played.connect(func(kind,file):
		if kind.begins_with("tarot_"):heard.append([kind,file]))
	await click(node("Shuffle"))
	await create_timer(.85).timeout
	await snap("shuffle")
	var peak:=0.0
	for frame:Vector2 in capture.get_buffer(capture.get_frames_available()):
		peak=maxf(peak,maxf(absf(frame.x),absf(frame.y)))
	check(peak>.001,"shuffle reaches the foley mixer")
	AudioServer.remove_bus_effect(foley_bus,AudioServer.get_bus_effect_count(foley_bus)-1)
	check(host.modal.session.phase=="drawing","shuffle deals without a question")
	if host.modal.session.phase!="drawing":print("Deal state: ",host.modal.session," focus: ",root.gui_get_focus_owner());quit(5);return
	while host.modal.busy:await process_frame
	check(host.modal.reading_engine.cards.size()==78 and host.modal.session.deck.size()==78,"the fan contains the complete pack")
	check(heard.filter(func(c):return c[0]=="tarot_shuffle").size()==3 and heard.any(func(c):return c[0]=="tarot_deal"),"three cuts and the fan played the original samples")
	var unique_fan:Dictionary={}
	for id in host.modal.session.deck:unique_fan[id]=true
	check(unique_fan.size()==78,"each offered card is distinct")
	await snap("fan")
	check(node("TarotReaderPortrait")==null,"the draw shows the cloth beside the fan")
	await pull(node("Fan77"),Vector2(36,8))
	await create_timer(.24).timeout
	check(host.modal.held==-1 and host.modal.session.order.is_empty(),"a sideways slip returns the card")
	check(not host.modal.drop_mark.visible and heard.any(func(c):return c[0]=="tarot_settle" and str(c[1]).begins_with("tarot/place-tight-")),"return to the deck ends with a soft recorded contact")
	await pull(node("Fan77"),Vector2(80,2),false,true)
	await create_timer(.24).timeout
	check(host.modal.session.order.is_empty(),"a fast sideways release cannot become a click-to-draw")
	await pull(node("Fan77"),Vector2(-55,-135),true)
	await create_timer(.24).timeout
	check(is_instance_valid(host.modal) and host.modal.session.order.is_empty(),"Escape returns the held card without leaving")
	await pull(node("Fan77"),Vector2(-122,-160))
	await click(node("Fan2"))
	await create_timer(.39).timeout
	check(host.modal.session.order.size()==1,"rapid input reserves one card")
	var fixed_deck: Array=host.modal.session.deck.duplicate()
	var fixed_orient:Dictionary=host.modal.session.orient.duplicate()
	check(fixed_orient.size()==78,"the orientation of every card is fixed before drawing")
	var reserved_cards:Array=host.modal.session.order.duplicate()
	var reserved_slots:Array=host.modal.session.used.duplicate()
	await key(KEY_ESCAPE)
	await create_timer(.25).timeout
	check(not is_instance_valid(host.modal),"Escape leaves mid-deal")
	await show_table()
	check(host.modal.session.deck==fixed_deck and host.modal.session.orient==fixed_orient,"resuming preserves every unturned card and its orientation")
	check(host.modal.session.order==reserved_cards and host.modal.session.used==reserved_slots and reserved_slots.size()==1 and not node("Fan"+str(reserved_slots[0])).visible,"return restores the same card and its gap")
	await pick_exposed_card()
	host.modal.cue.connect(func(kind):cues.append(kind))
	await pick_exposed_card()
	check(host.modal.session.phase=="turning" and host.modal.session.revealed.is_empty(),"three cards wait face down for the player")
	if host.modal.session.phase!="turning":quit(6);return
	check(node("TarotReaderPortrait")==null,"the turning spread keeps the right side clear")
	await snap("turning")
	var settled_before:int=heard.filter(func(c):return c[0]=="tarot_settle").size()
	var turning_card := node("Laid2") as Control
	var rest_size := turning_card.size
	var rest_scale := turning_card.scale
	var rest_corners := Rect2(Vector2.ZERO, rest_size)
	await click(turning_card)
	var rigid := true
	while host.modal.busy:
		rigid = rigid and turning_card.size == rest_size and turning_card.scale == rest_scale
		rigid = rigid and turning_card.call("_has_point",rest_corners.get_center())
		rigid = rigid and not turning_card.call("_has_point",Vector2(-1,rest_size.y*.5))
		await process_frame
	check(rigid,"turning and lifting preserve the card outline and hit area")
	check(host.modal.session.revealed==[2] and node("Laid2").face_index>=0,"the player turns the right card first")
	check(heard.filter(func(c):return c[0]=="tarot_settle").size()==settled_before+1,"the turned card sounds once when it settles onto the cloth")
	await key(KEY_ESCAPE)
	await create_timer(.2).timeout
	await show_table()
	check(host.modal.session.revealed==[2],"returning preserves the turned print")
	await click(node("Laid0"))
	while host.modal.busy:await process_frame
	node("Laid1").grab_focus()
	await key(KEY_ENTER)
	while host.modal.busy:await process_frame
	check(heard.any(func(c):return c[0]=="tarot_slide" and str(c[1]).begins_with("tarot/slide-tight-")) and heard.any(func(c):return c[0]=="tarot_place" and str(c[1]).begins_with("tarot/place-tight-")),"contact and turnover use the original recordings")
	check(host.modal.session.phase=="result" and host.modal.pages.size()==3,"each drawn card has its own reading")
	var order:Array=host.modal.session.order
	for i in range(3):
		var face=node("Face"+str(i))
		check(face.face_index==int(order[i]) and face.caption==host.modal._name_for(order[i]),"visible print matches the drawn card "+str(i))
		var rev:bool=host.modal.session.orient[order[i]]=="reversed"
		var expected:String=host.modal.Words.daily_page(i,int(order[i]),face.caption,rev,locale)
		check(face.reversed==rev and host.modal.pages[i]==expected,"the text matches the print, position and orientation "+str(i))
	var title=node("ReadingTitle")
	var words=node("ReadingText") as RichTextLabel
	check(title!=null and title.get_rect().end.y<=words.position.y,"reading title clears the handwritten line")
	check(node("CloseReading").is_visible_in_tree() and not node("CloseTable").visible,"one close mark on the dialogue paper")
	var exit_box:=node("CloseReading").get_global_rect()
	check(exit_box.size.x>=72 and exit_box.size.y>=72 and not exit_box.intersects(node("ReadingText").get_global_rect()) and not exit_box.intersects(node("ReadingTitle").get_global_rect()),"the enlarged close mark keeps clear of the reading")
	var fits:=true
	var font:=words.get_theme_font("normal_font")
	var points:=words.get_theme_font_size("normal_font_size")
	for id in 78:
		for reversed in [false,true]:
			var line:String=host.modal.Words.DAILY[id][int(reversed)][int(locale=="en")]
			var ink:=font.get_multiline_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,words.size.x-8,points)
			if ink.y+words.get_theme_constant("line_separation")>words.size.y:
				fits=false
				print("OVERFLOW ",id," ",line," ",ink)
	check(fits,"all upright and reversed lines fit the reading area")
	await click(node("ContinueReading"))
	check(host.modal.session.page==1,"next reaches the second card")
	await click(node("Previous"))
	check(host.modal.session.page==0,"previous returns to the first card")
	await click(node("Face2"))
	check(host.modal.session.page==2,"selecting the last print opens its interpretation")
	await snap("reading")
	check(node("TarotReaderPortrait")==null and node("ReadingText")!=null,"the reading appears on the paper with the cloth visible at the right")
	while node("ContinueReading")!=null:await click(node("ContinueReading"))
	var gather_cues:Array=[]
	host.modal.cue.connect(func(kind):gather_cues.append(kind))
	var first:Control=node("Face0")
	var last:Control=node("Face2")
	var spread_width:=first.position.distance_to(last.position)
	await click(node("Gather"))
	check(host.modal.session.phase=="ready" and not host.modal.session.has("question") and host.modal.session.order.is_empty(),"gathering starts a clean reading")
	await create_timer(.15).timeout
	if is_instance_valid(first) and is_instance_valid(last):
		check(first.position.distance_to(last.position)<spread_width,"printed cards slide into one stack")
		await snap("gather")
	while host.modal.busy:await process_frame
	check(node("FortuneTitle")!=null and gather_cues==["tarot_slide","tarot_settle"],"the pack settles once before the next daily reading")
	await play_cross()
	await click(node("CloseTable"))
	check(not is_instance_valid(host.modal),"visible close returns to the room")
	host.campaign.journey.state.events.tarot_damage.done=true
	host.campaign.journey.state.events.music_home.done=false
	await click(host.stage.get_node("ShopConversation"))
	await create_timer(.4).timeout
	check_keeper_portrait("return visit")
	var standing:Control=host.stage.get_node("ShopResident")
	var at:Vector2=standing.global_position
	await answer("later")
	check(standing.visible and standing.global_position==at,"resident stays at the chair during dismissal")
	await create_timer(.33).timeout
	check(standing.self_modulate.a>.99 and standing.global_position==at,"dismissal returns the same resident at the same spot")
	check(not is_instance_valid(host.modal),"deferred return invitation leaves the player in the room")
	await click(host.stage.get_node("ShopConversation"))
	await answer("accept")
	await create_timer(.32).timeout
	check(is_instance_valid(host.modal) and host.modal.name=="TarotTable" and node("FortuneTitle")!=null,"the saved return invitation opens the same reading")
	await key(KEY_ESCAPE)
	# Resume the authored damaged-parcel conversation in an isolated day-two save.
	var state:Dictionary=host.campaign.journey.state
	state.events.recipe.done=true
	state.events.tarot_damage.done=false
	state.events.tarot_damage.step=2
	state.selected="tarot_damage"
	await click(host.stage.get_node("ShopConversation"))
	await create_timer(.45).timeout
	check(host.modal.name=="CampaignConversation","the resident bubble opened the selected story")
	check_keeper_portrait("damaged parcel")
	await snap("parcel-conversation")
	await key(KEY_ESCAPE)
	await create_timer(.3).timeout
	check(host.stage.get_node("ShopResident").visible,"closing the story restores the seated figure")
	await click(host.stage.get_node("LeaveShop"))
	var deadline:=Time.get_ticks_msec()+15000
	while host.view!="world" and host.busy and Time.get_ticks_msec()<deadline:
		await process_frame
	check(host.view=="world","door returns to the coastal street")
	await snap("exit")
	print("TAROT_RESULT ",locale," checks=",checks," failures=",failures)
	finished=true
	# Use the normal mixer and street-audio retirement on both paths.
	await host._close_window_after_save()
	if not failures.is_empty():quit(1)
