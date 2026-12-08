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
	var hit:=Control.new()
	hit.mouse_filter=Control.MOUSE_FILTER_IGNORE
	board.add_child(hit)
	hit.position=board.center(i)
	await click(hit)
	hit.queue_free()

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
			await square(board,52)
			await square(board,36)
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
			check(host.modal.name=="TarotTable" and node("YourQuestion")!=null,"the reader invites Anne to ask her question")
			await click(node("CloseTable"))
			await create_timer(.3).timeout
		else:check(false,"accept the reading")
	print("CORNER_INPUT ",locale," ",checks," checks / ",failures)
	finished=true
	host.sound.shutdown()
	quit(1 if not failures.is_empty() else 0)

func check_score_paper(state:String)->void:
	await process_frame
	var sheet:=node("ScorePaper").get_global_rect()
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
