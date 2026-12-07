extends "res://tests/tarot_table_input.gd"

func choose(id:String)->bool:
	for i in 8:
		await create_timer(.16).timeout
		if not is_instance_valid(host.modal):return false
		var btn:=node("Choice_"+id)
		if btn!=null:
			await click(btn)
			return true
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
		await create_timer(.85).timeout
		if not is_instance_valid(host.modal):
			check(false,"bubble did not open")
			break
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
		for activity in ["reading","story"]:
			await click(bubble)
			await create_timer(.45).timeout
			if not await choose("yes") or not await choose(activity):
				check(false,"tarot "+activity)
				break
			check(host.modal.name=="TarotTable" and host.modal.session.mode==activity,"keeper starts "+activity)
			await click(node("CloseTable"))
			await create_timer(.3).timeout
	print("CORNER_INPUT ",locale," ",checks," checks / ",failures)
	finished=true
	host.sound.shutdown()
	quit(1 if not failures.is_empty() else 0)
