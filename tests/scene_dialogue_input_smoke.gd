extends SceneTree
const Dialogue=preload("res://scripts/rebuild/scene_dialogue.gd")
var dialogue:Control
var checks:=0
var failures:Array[String]=[]
var selected:Array[String]=[]
var advanced:=0
var closed:=0
func _initialize()->void:_run.call_deferred()
func _run()->void:
	root.size=Vector2i(1280,720)
	root.content_scale_size=Vector2i(1600,900)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	dialogue=Dialogue.new();root.add_child(dialogue);dialogue.size=Vector2(1600,900);dialogue.set_text_rate(0)
	dialogue.chosen.connect(func(id:String):selected.append(id))
	dialogue.advanced.connect(func():advanced+=1)
	dialogue.closed.connect(func():closed+=1)
	var choices:Array=[]
	for i in range(9):choices.append({"id":"topic_"+str(i),"text":"现场核对话题 "+str(i)})
	dialogue.configure("测试住户","这是现场人物的一句话。",choices)
	await create_timer(.4).timeout
	_check(dialogue.find_child("Choice_topic_0",true,false)==null,"choices are absent until the line is advanced")
	await _click("AdvanceDialogue")
	_check(selected.is_empty(),"revealing topics cannot emit an answer")
	_check(dialogue.find_child("Choice_topic_4",true,false)==null,"the first page respects the four-topic limit")
	await _click("ChoicePageNext")
	_check(dialogue.find_child("Choice_topic_4",true,false)!=null,"actual next-page input reveals later topic")
	await _click("ChoicePagePrevious")
	_check(dialogue.find_child("Choice_topic_0",true,false)!=null,"actual previous-page input returns without a choice")
	await _click("ChoicePageNext")
	await _click("ChoicePageNext")
	_check(dialogue.find_child("ChoicePageNext",true,false)==null,"last topic page has no empty next page")
	for child in dialogue.get_children():
		if child is Button:_check(child.position.y>=630 and child.get_rect().end.y<=900,"every topic control stays in the lower thirty percent")
	var first_visible: Button
	for child in dialogue.get_children():
		if child is Button and str(child.name).begins_with("Choice_topic_"):
			if first_visible == null or child.position.y < first_visible.position.y:
				first_visible = child
	_check(first_visible != null and dialogue.has_node("Choice_topic_8"),"the last original topic is reachable")
	var first_id := str(first_visible.name).trim_prefix("Choice_") if first_visible != null else ""
	await _key(KEY_1)
	_check(selected == [first_id], "numeric key chooses the first printed topic on this page: " + first_id)
	await _key(KEY_1)
	_check(selected.size()==1,"repeat input cannot submit a second topic")
	dialogue.configure("测试住户","回答完成。")
	await create_timer(.4).timeout
	await _key(KEY_SPACE)
	await _key(KEY_SPACE)
	_check(advanced==1,"a line advances once through actual keyboard input")
	dialogue.authored_text_enabled=true
	for dimensions in [Vector2i(1280,720),Vector2i(1920,1080),Vector2i(2560,1440)]:
		root.size=dimensions
		for language in ["zh","en"]:
			dialogue.locale=language
			dialogue.set_text_rate(1.0)
			dialogue.configure("Mossner","你来了？这是你外婆写给你的信。" if language=="zh" else "This letter is from your grandmother.")
			await create_timer(.25).timeout
			var reading:Button=dialogue.get_node("ReadDialogue")
			var ink:RichTextLabel=dialogue.get_node("SpokenLine")
			var leaf:=dialogue.get_node("DialogueLeaf") as TextureRect
			var frame:=leaf.get_rect()
			var close_point:Vector2=dialogue.get_node("CloseDialogue").position
			_check(frame.is_equal_approx(Dialogue.PAPER_RECT) and leaf.stretch_mode==TextureRect.STRETCH_KEEP_ASPECT_CENTERED,"every language and window uses the original paper ratio")
			_check(reading.visible and reading.get_rect()==ink.get_rect(),"reading target follows printed text "+language+str(dimensions))
			var before:=advanced
			await _click("ReadDialogue")
			_check(ink.visible_characters==-1 and advanced==before,"first press reveals this line only")
			await _click("ReadDialogue")
			_check(advanced==before+1,"next press turns exactly one page")
			dialogue.set_line_immediately("Anne","你记得那座邮局吗？\n".repeat(24) if language=="zh" else "Do you remember the old post office?\n".repeat(24))
			await create_timer(.18).timeout
			_check(leaf.get_rect().is_equal_approx(frame) and dialogue.get_node("CloseDialogue").position.is_equal_approx(close_point),"a longer line and another speaker keep the paper and close mark in place")
			_check(ink.scroll_active and not reading.visible and frame.encloses(ink.get_rect()),"long text scrolls within the same paper")
			dialogue.set_line_immediately("Mossner","记得。" if language=="zh" else "I do.")
			await create_timer(.18).timeout
			_check(not ink.scroll_active and reading.visible,"the next short line restores the page input")
	dialogue.set_text_rate(0)
	dialogue.configure("Mossner","A long letter.\n".repeat(80))
	await create_timer(.25).timeout
	_check(dialogue.get_node("SpokenLine").scroll_active and not dialogue.get_node("ReadDialogue").visible,"overflowing text keeps its scroll input")
	dialogue.locale="zh"
	dialogue.configure("测试住户","仍在现场。",choices)
	await create_timer(.4).timeout
	await _key(KEY_ESCAPE)
	await _key(KEY_ESCAPE)
	await create_timer(.4).timeout
	_check(closed==1,"escape emits a single close signal after the authored close transition")
	_check(selected.size()==1,"cancel never chooses an unseen topic")
	print("SCENE DIALOGUE INPUT: %d checks, %d failures"%[checks,failures.size()])
	dialogue.queue_free();await process_frame
	quit(0 if failures.is_empty() else 1)
func _click(name:String)->void:
	var c:Control=dialogue.find_child(name,true,false)
	_check(c!=null,"real button exists "+name)
	if c==null:return
	var point:=c.get_global_rect().get_center()
	for down in [true,false]:
		var e:=InputEventMouseButton.new();e.position=point;e.global_position=point;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=down
		root.push_input(e,true);await process_frame
func _key(code:Key)->void:
	for down in [true,false]:
		var e:=InputEventKey.new();e.keycode=code;e.pressed=down
		root.push_input(e,true);await process_frame
func _check(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures.append(label);push_error(label)
