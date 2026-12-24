extends "res://tests/tarot_table_input.gd"

func choose(id:String)->bool:
	for i in 8:
		await create_timer(.16).timeout
		if not is_instance_valid(host.modal):return false
		var btn:=node("Choice_"+id)
		if btn!=null:
			if not btn.is_visible_in_tree() or btn.disabled:continue
			var dialogue:Control=host.modal
			await click(btn)
			for frame in 12:
				await process_frame
				if not is_instance_valid(dialogue) or host.modal!=dialogue:return true
			continue
		await key(KEY_SPACE)
	return false

func square(board:Control,i:int)->void:
	for phase in ["hover","down","up"]:
		await board_pointer(board,board.center(i),phase)

func board_pointer(board:Control,point:Vector2,phase:String)->void:
	var pos:=root.get_final_transform()*(board.get_global_transform_with_canvas()*point)
	var event:InputEventMouse
	if phase in ["move","hover"]:
		event=InputEventMouseMotion.new()
		event.button_mask=MOUSE_BUTTON_MASK_LEFT if phase=="move" else 0
	else:
		var button:=InputEventMouseButton.new()
		button.button_index=MOUSE_BUTTON_LEFT
		button.pressed=phase=="down"
		event=button
	event.position=pos
	event.global_position=pos
	Input.parse_input_event(event)
	await process_frame

func move_pawn(board:Control)->void:
	board.grab_focus()
	board.cursor=52
	await key(KEY_ENTER)
	check(board.selection==52 and 36 in board.allowed,"keyboard selects the pawn and shows legal squares")
	await key(KEY_UP)
	check(board.cursor==44,"keyboard cursor advances one square")
	await board_pointer(board,board.center(52),"down")
	await board_pointer(board,board.center(28),"move")
	check(board.dragging and board.model.moves.is_empty(),"held pawn leaves the start without recording a move")
	var grip:Vector2=board.held_position
	await board_pointer(board,board.center(0),"hover")
	check(board.held_position.is_equal_approx(grip),"a hover without the held button cannot carry the pawn")
	await key(KEY_ESCAPE)
	await board_pointer(board,board.center(28),"up")
	check(is_instance_valid(node("PlayingBoard")) and not board.dragging and board.model.moves.is_empty(),"Escape puts the held piece back and keeps the board open")
	for dest:Vector2 in [board.center(28),Vector2(-10,130)]:
		await board_pointer(board,board.center(52),"down")
		await board_pointer(board,dest,"move")
		await board_pointer(board,dest,"up")
		check(board.model.moves.is_empty() and board.model.cells[52]==1,"illegal and off-board drops keep the pawn")
	await board_pointer(board,board.center(52),"down")
	await board_pointer(board,board.center(36),"move")
	await board_pointer(board,board.center(36),"up")
	check(board.model.cells[36]==1 and board.travel_start.distance_to(board.center(36))<16,"the move settles from the hand")

func capture_foley(table:Control)->void:
	table.saved={"moves":[[52,36,5],[11,27,5]]}
	table.select("chess",false)
	var board:Control=table.board
	var bus:=AudioServer.get_bus_index("SolmereFoley")
	var meter:=AudioEffectCapture.new()
	meter.buffer_length=2.5
	AudioServer.add_bus_effect(bus,meter)
	var events:Array=[]
	var record:=func(kind:String,sample:String):
		if kind.begins_with("chess_"): events.append([kind,sample,board.t])
	host.sound.cue_played.connect(record)
	await board_pointer(board,board.center(36),"down")
	await board_pointer(board,board.center(36)+Vector2(12,-8),"move")
	check(board.dragging and 27 in board.allowed and board.model.cells[27]<0,"capture is marked around the occupied target")
	await snap("capture-target")
	await board_pointer(board,board.center(27),"move")
	await board_pointer(board,board.center(27),"up")
	await create_timer(.24).timeout
	host.sound.cue_played.disconnect(record)
	check(events.map(func(e):return e[0])==["chess_lift","chess_wood_take","chess_wood"],"pickup, removal and landing sound once in order")
	if events.size()==3:check(events[1][2]>=.45 and events[2][2]>=1.0,"wood contacts follow their animation frame")
	var samples:=meter.get_buffer(meter.get_frames_available())
	var bytes:=PackedByteArray()
	bytes.resize(samples.size()*4)
	var peak:=0.0
	for i in samples.size():
		var frame:=samples[i]
		peak=maxf(peak,maxf(absf(frame.x),absf(frame.y)))
		bytes.encode_s16(i*4,clampi(roundi(frame.x*32767),-32768,32767))
		bytes.encode_s16(i*4+2,clampi(roundi(frame.y*32767),-32768,32767))
	AudioServer.remove_bus_effect(bus,AudioServer.get_bus_effect_count(bus)-1)
	check(peak>.001,"the wood capture produces a measurable foley signal")
	if render and not samples.is_empty():
		var wav:=AudioStreamWAV.new()
		wav.format=AudioStreamWAV.FORMAT_16_BITS
		wav.stereo=true
		wav.mix_rate=roundi(AudioServer.get_mix_rate())
		wav.data=bytes
		wav.save_to_wav(out+"/wood-capture-"+locale+".wav")

func run()->void:
	change_scene_to_file("res://scenes/final_slice.tscn")
	await scene_changed
	host=current_scene
	host.allow_display_changes=false
	host.preferences.values.language=locale
	root.mode=Window.MODE_WINDOWED
	root.size=Vector2i(int(OS.get_environment("TAROT_QA_WIDTH")),int(OS.get_environment("TAROT_QA_WIDTH"))*9/16)
	root.title="Dear Somewhere · Chess corner review"
	host.core.new_game()
	host.campaign.journey.new_journey()
	host.campaign.journey.state.intro_seen=true
	host.core.state.location="chess_stall"
	host._world("chess_stall")
	await create_timer(.55).timeout
	host.sound.cue_played.connect(func(kind,sample):cues.append([kind,sample]))
	var visitor=host._street_road.world.get_node("ChessVisitor")
	check(visitor.guest=="resident" and visitor.figure.texture!=null,"Arthur by the board")
	check(not visitor.figure.z_as_relative and visitor.figure.z_index < host.walker.z_index and host.walker.z_index < visitor.z_index, "Anne walks in front of the uphill guest while the conversation bubble stays above both")
	var arrival: Vector2 = host.walker.foot
	host.walker.foot = Vector2(visitor.FOOT.x, arrival.y)
	await process_frame
	await snap("chess-street-overlap")
	host.walker.foot = arrival
	await process_frame
	await snap("street")
	for game in ["no","chess","go","gomoku","gomoku"]:
		await click(visitor.bubble)
		for step in 35:
			if is_instance_valid(host.modal):break
			await create_timer(.10).timeout
		if not is_instance_valid(host.modal):
			print("Invitation not opened at ",host.walker.foot,"; hovered ",root.gui_get_hovered_control(),"; window ",root.size)
			check(false,"bubble did not open")
			break
		await create_timer(.4).timeout
		check(host.modal.name=="ChessInvitation","bubble starts invitation")
		await snap("invite")
		if game=="no":
			check(await choose("no"),"decline")
			await create_timer(.3).timeout
			continue
		if not await choose("yes") or not await choose(game):
			check(false,"choose "+game)
			break
		await create_timer(.3).timeout
		var board=node("PlayingBoard")
		if board==null:
			check(false,"board opens")
			break
		if game=="chess":
			await move_pawn(board)
		elif board.model.moves.is_empty():await square(board,40 if game=="go" else 112)
		else:check(board.model.n==15 and board.model.moves.size()==2,"saved game resumes")
		await create_timer(1.1).timeout
		check(board.model.moves.size()==2,"player and opponent "+game)
		await snap(game)
		await check_score_paper(game)
		if game=="chess":
			await click(node("NewGame"))
			await process_frame
			await check_score_paper("restart")
			await click(node("MoveActions").get_child(1))
			var table:=board.get_parent()
			# Inspect the four promotion controls in both languages independently of the opponent's moves.
			table.pending=Vector2i(8,0)
			table._refresh()
			await check_score_paper("promotion")
			check(node("MoveActions").get_child_count()==4,"all four promotions visible")
			await snap("promotion")
			await capture_foley(table)
		elif game=="go":
			board.model.pass_turn()
			board.model.pass_turn()
			board.get_parent()._refresh()
			await check_score_paper("scoring")
			var score:String=node("Score").text
			check(score.contains(str(int(board.model.area[0]))) and score.contains(String.num(board.model.area[1],1)) and not score.contains("%"),"both area scores are printed")
			await snap("scoring")
		await click(node("LeaveTable"))
		await create_timer(.45).timeout
	check(cues.any(func(c):return c[0]=="chess_wood") and cues.any(func(c):return c[0]=="chess_stone"),"distinct material cues")
	host.campaign.journey.state.chess_corner.erase("resident/gomoku")
	host.campaign.journey.state.chess=[[2,2,1],[3,2,2]]
	visitor._sit("gomoku")
	var legacy=node("PlayingBoard")
	check(legacy.model.n==9 and legacy.model.cells[20]==1 and legacy.model.cells[21]==-1,"original nine-line save resumes")
	host._close()
	host.campaign.journey.state.day=2
	host.core.state.minute=780
	host.campaign.journey.state.minute=780
	host._shop_room("tarot_shop")
	await create_timer(.3).timeout
	var bubble:=host.stage.get_node_or_null("ShopConversation") as Control
	check(bubble!=null,"keeper present")
	if bubble!=null:
		await click(bubble)
		await create_timer(.45).timeout
		if await choose("yes"):
			var until := Time.get_ticks_msec()+2000
			while node("Shuffle")==null and Time.get_ticks_msec()<until: await process_frame
			var title:=node("FortuneTitle") as Label
			var shuffle:=node("Shuffle") as Button
			check(is_instance_valid(title) and title.text==("What’s on your mind?" if locale=="en" else "想问点什么？") and node("Questions")!=null,"Xia leaves the question open until the table")
			check(node("YourQuestion")==null and node("PlayingBoard")==null,"no obsolete question or board owns the next input")
			var ready:bool=is_instance_valid(host.modal) and host.modal.name=="TarotTable" and host.modal.session.phase=="ready"
			check(ready and is_instance_valid(shuffle) and not shuffle.disabled,"shuffle is ready after leaving the chess table")
			if ready and is_instance_valid(shuffle):
				await click(shuffle)
				await create_timer(.85).timeout
				check(host.modal.session.phase=="drawing","shuffle deals without an extra question")
			if node("CloseTable")!=null: await click(node("CloseTable"))
			await create_timer(.3).timeout
			check(not is_instance_valid(host.modal) and node("PlayingBoard")==null,"putting the deck away returns control to the shop")
		else:check(false,"accept the reading")
	print("CORNER_INPUT ",locale," ",checks," checks / ",failures)
	finished=true
	host.sound.shutdown()
	quit(1 if not failures.is_empty() else 0)

func check_score_paper(state:String)->void:
	await process_frame
	var sheet:=node("ScorePaper").get_global_rect()
	var heading:=node("GameTitle") as Label
	var end_of_ink:=heading.get_global_rect().position.x+heading.get_theme_font("font").get_string_size(heading.text,HORIZONTAL_ALIGNMENT_LEFT,-1,heading.get_theme_font_size("font_size")).x
	check(node("LeaveTable").get_theme_font_size("font_size")>=44 and end_of_ink+6<=node("LeaveTable").get_global_rect().position.x,"visible cross leaves the title clear in "+state)
	check(node("LeaveTable").size.x>=72 and node("LeaveTable").size.y>=72 and node("NewGame").size.y>=56,"room for a fingertip on exit and restart in "+state)
	check(node("Rules").get_theme_font_size("font_size")>=24 and node("Score").get_theme_font_size("font_size")>=24,"score and rule stay readable in "+state)
	var last_line:=0.0
	var separated:=true
	var whole_labels:=true
	for id in ["Turn","Score","Rules","MoveActions","NewGame"]:
		var control:=node(id)
		if not control.visible or control.size.y==0:continue
		var bounds:=control.get_global_rect()
		separated=separated and sheet.encloses(bounds) and bounds.position.y>=last_line
		last_line=bounds.end.y
		for child in control.get_children():
			if child is Button:
				separated=separated and sheet.encloses(child.get_global_rect())
				var label_width:float=child.get_theme_font("font").get_string_size(child.text,HORIZONTAL_ALIGNMENT_LEFT,-1,child.get_theme_font_size("font_size")).x
				whole_labels=whole_labels and child.size.x-child.get_theme_stylebox("normal").get_minimum_size().x>=ceilf(label_width)
	check(separated,"score paper fits text and actions in "+state)
	check(whole_labels,"button labels fit the ink area in "+state)
	if state in ["restart","promotion"]:
		check(not node("Rules").visible and not node("Score").visible,"only the current decision is shown for "+state)
