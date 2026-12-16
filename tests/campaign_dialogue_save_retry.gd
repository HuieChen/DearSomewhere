extends SceneTree
## Real filesystem rejection and routed GUI input, with isolated save slots.
const Host = preload("res://scripts/rebuild/final_playable.gd")
var game:Control
var checks:=0
var failures:Array[String]=[]
var directory:=""

func _initialize()->void:
	create_timer(90).timeout.connect(func():push_error("Dialogue retry timed out");quit(1))
	_run.call_deferred()

func _run()->void:
	root.size=Vector2i(1280,720)
	root.content_scale_size=Vector2i(1600,900)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	directory="user://qa/dialogue-retry/"+str(Time.get_ticks_usec())
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory))
	game=Host.new();game.allow_display_changes=false
	game.preferences_path=directory+"/preferences.json"
	root.add_child(game);game.size=Vector2(1600,900)
	await process_frame;await process_frame
	game.core.save_path=directory+"/core.json"
	game.preferences.values.text_speed="instant"
	for language:String in ["zh","en"]:
		for briefing:bool in [false,true]:
			await _attempt(language,briefing)
	print("CAMPAIGN DIALOGUE SAVE RETRY: %d checks, %d failures"%[checks,failures.size()])
	game.sound.shutdown()
	var drain_until:=Time.get_ticks_msec()+1600
	while game.sound.has_pending_playbacks() and Time.get_ticks_msec()<drain_until:await process_frame
	game.queue_free();await process_frame;await process_frame
	quit(0 if failures.is_empty() else 1)

func _attempt(language:String,briefing:bool)->void:
	var label:=language+(" morning" if briefing else " conversation")
	game._close();game.core.new_game()
	game.preferences.values.language=language
	var journey=game.campaign.journey
	var good_path:=directory+"/"+language+str(briefing)+".json"
	journey.path=good_path
	_check(journey.new_journey(),label+" starts with an isolated save")
	journey.state.intro_seen=true
	if briefing:journey.state.day=2
	game.core.state.location="post_office";game.busy=false
	game._post_office_room();await process_frame;await process_frame
	game._close()
	if briefing:game.campaign._morning_handoff()
	else:
		game.campaign._talk(journey.current_step())
		var cue:=game.modal.get_node_or_null("TalkPrompt") as Control
		if not _check(is_instance_valid(cue),label+" opens the resident’s speech cue"):return
		# Project the cue after the new room has placed its actor and
		# committed the overlay. Still use exactly one down/up pair.
		await process_frame
		await process_frame
		if not _check(is_instance_valid(cue) and cue.is_visible_in_tree(),label+" cue remains visible"):return
		print("RETRY_CUE ",label," ",cue.get_global_rect()," ",game.modal.name)
		await _click(cue)
	await create_timer(.4).timeout
	var dialogue:Control=game.modal
	if not briefing:print("RETRY_OPEN ",label," ",dialogue.name if is_instance_valid(dialogue) else "none"," ",journey.token())
	if not _check(is_instance_valid(dialogue) and dialogue.has_meta("campaign_page"),label+" opens the authored conversation"):return
	var arrow:=dialogue.get_node_or_null(dialogue.advance_name) as Control
	if not _check(is_instance_valid(arrow),label+" has a visible advance arrow"):return
	var before:Dictionary=journey.state.duplicate(true)
	var bytes_before:=FileAccess.get_file_as_bytes(good_path)
	var blocker:=directory+"/blocked-"+language+str(briefing)
	var file:=FileAccess.open(blocker,FileAccess.WRITE)
	file.store_string("owned fixture: parent is a file");file.close()
	journey.path=blocker+"/journey.json"
	for page:int in 30:
		await _click(arrow)
		await create_timer(.2).timeout
		if not journey.last_error.is_empty():break
	_check(not journey.last_error.is_empty(),label+" reaches a real save failure")
	_check(game.modal==dialogue and journey.state==before,label+" preserves the page and progress")
	_check(FileAccess.get_file_as_bytes(good_path)==bytes_before,label+" preserves the saved bytes")
	var notice:Label=game.get_node_or_null("SaveFailureNotice")
	_check(notice!=null and not notice.text.is_empty(),label+" explains the failed save")
	var page_before:int=dialogue.get_meta("campaign_page")
	var ink_before:String=dialogue.get_node("SpokenLine").text
	await _click(arrow)
	_check(journey.state==before and dialogue.get_meta("campaign_page")==page_before,label+" repeated failed retry leaves progress unchanged")
	journey.path=good_path
	# A player can retry using the same visible arrow. The second quick press
	# must not deliver twice or eat a step belonging to the newly opened paper.
	var point:=arrow.get_global_rect().get_center()
	if language=="en":
		arrow.grab_focus()
		await _key(KEY_ENTER)
		await _key(KEY_ENTER)
	else:
		await _click_at(point)
		await _click_at(point)
	await create_timer(.45).timeout
	print("RETRY ",label," token=",journey.token()," modal=",game.modal.name if is_instance_valid(game.modal) else "none"," error=",journey.last_error)
	if briefing:
		_check(journey.state.get("briefings",{}).get("2",false),label+" retries the same page successfully")
		_check(is_instance_valid(game.modal) and game.modal.name=="DailyMailDesk",label+" hands over the mail once")
	else:
		_check(journey.token()=="grandmother:1",label+" retries exactly one story step")
		_check(int(journey.state.events.grandmother.step)==1,label+" quick repeat does not advance the next paper")
	_check(not is_instance_valid(dialogue) or (dialogue.get_meta("campaign_page")==page_before and dialogue.get_node("SpokenLine").text==ink_before),label+" does not invent or skip a dialogue page")
	_check(game.get_node_or_null("SaveFailureNotice")==null,label+" clears the old failure notice after saving")
	if is_instance_valid(game.modal) and game.modal.name=="DailyMailDesk":
		var first:Control=game.modal.get_node_or_null("DeskLetter_"+str(journey.current_id()))
		if first!=null:
			if language=="en":
				# The desk guards the triggering key for 180 ms of wall time.
				# Fixed-step tests can simulate half a second faster than that.
				var deliberate_pickup:=Time.get_ticks_msec()+210
				while Time.get_ticks_msec()<deliberate_pickup:await process_frame
				first.grab_focus()
				await _key(KEY_ENTER)
			else:await _click(first)
			await create_timer(.3).timeout
			_check(is_instance_valid(game.modal) and game.modal.name!="DailyMailDesk",label+" accepts deliberate collection after the handover")
	if is_instance_valid(game.modal):game._close()

func _click(control:Control)->void:await _click_at(control.get_global_rect().get_center())
func _key(code:Key)->void:
	for down:bool in [true,false]:
		var event:=InputEventKey.new();event.keycode=code;event.pressed=down
		root.push_input(event,true);await process_frame
func _click_at(point:Vector2)->void:
	for down:bool in [true,false]:
		var event:=InputEventMouseButton.new()
		event.position=point;event.global_position=point;event.button_index=MOUSE_BUTTON_LEFT;event.pressed=down
		root.push_input(event,true);await process_frame
func _check(ok:bool,label:String)->bool:
	checks+=1
	if not ok:failures.append(label);push_error(label)
	return ok
