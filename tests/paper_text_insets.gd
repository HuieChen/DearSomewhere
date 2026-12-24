extends "res://tests/five_day_playthrough.gd"

const UI = preload("res://scripts/ui/paper_ui.gd")
const Dialogue = preload("res://scripts/rebuild/scene_dialogue.gd")
const Tasks = preload("res://scripts/campaign/task_slip.gd")
const Receipt = preload("res://scripts/campaign/delivery_receipt.gd")
const State = preload("res://scripts/campaign/five_day_state.gd")

class LongTask extends "res://scripts/campaign/five_day_campaign.gd":
	var copy: String

	func _task_summary()->String: return copy

func run()->void:
	if not str(OS.get_cmdline_user_args()).contains("--final-save=user://qa/"):
		quit(2)
		return
	root.unfocusable=true
	root.content_scale_size=Vector2i(1600,900)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	DirAccess.make_dir_recursive_absolute(evidence)
	host=Host.new()
	host.allow_display_changes=false
	root.add_child(host)
	host.size=Vector2(1600,900)
	host.campaign.journey.new_journey()
	host.campaign.journey.state.intro_seen=true
	host._post_office_room(0)
	await _navigation()
	var fixture:=LongTask.new()
	host.add_child(fixture)
	fixture.host=host
	fixture.journey=host.campaign.journey
	for width:int in [1280,1920,2560]:
		root.size=Vector2i(width,width*9/16)
		for locale:String in ["zh","en"]:
			host.preferences.values.language=locale
			var tag:=locale+"-"+str(width)
			await _long_task(fixture,tag)
			await _choice_pages(tag)
			await _paper_prompt(tag)
			await _receipt(tag)
	print("PAPER_TEXT_INSETS checks=%d failures=%d" % [checks,errors.size()])
	FileAccess.open(evidence+"receipt.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"failures":errors},"  "))
	host.sound.shutdown()
	quit(0 if errors.is_empty() else 1)

func _navigation()->void:
	root.size=Vector2i(1280,720)
	await settle(.35)
	var arrow:=node("ToWorkroom") as Button
	verify(arrow.is_visible_in_tree() and arrow.size.x>=70.0,"the counter has a full-size room-switch target")
	await shot("counter-arrow")
	await click("ToWorkroom")
	await settle(.60)
	arrow=node("ToCounter") as Button
	verify(arrow.is_visible_in_tree() and not node("ToWorkroom").is_visible_in_tree(),"right arrow shows the workroom and its return arrow")
	await shot("workroom-arrow")
	await click("ToCounter")
	await settle(.60)
	verify(node("ToWorkroom").is_visible_in_tree() and not node("ToCounter").is_visible_in_tree(),"left arrow switches back to the counter")

func _long_task(fixture:LongTask,tag:String)->void:
	fixture.copy=host._tr(
		"等南星在社区中心签收后，再把有爪印的回执带回邮局。把回执留在书桌边，顺便看看外婆留在阁楼里的信。",
		"Wait for Nanxing at the community centre, then carry his paw-signed receipt back to the post office. Leave it by the writing desk, then look for Grandma’s letter upstairs.")
	Tasks.open(fixture)
	await settle(.3)
	var paper:=node("TaskSlip") as TextureRect
	var label:=node("CurrentTask") as Label
	verify(paper.get("stock_sheet")==Tasks.texture("clipped") and paper.size+Vector2(0,paper.get("fold"))==Tasks.REGIONS.clipped.size,tag+" a fold uses the same printed sheet at its original scale")
	verify(label.get_rect().end.y+18.0<node("TasksToBag").get_rect().position.y,tag+" the task leaves space above the bag action")
	_verify_action(node("TasksToBag") as Button,tag+" task")
	if tag.ends_with("1280"):await shot("task-"+tag)
	var ink:=label.text
	while true:
		for line in node("TaskSlip").find_children("TaskContinuation*","Label",false,false):
			ink+=line.text
			verify(line.size.y<=72 and line.get_line_count()==line.get_visible_line_count(),tag+" continuation ink remains legible")
		var next:=node("NextTaskPage")
		if next==null or next.disabled:break
		await key(KEY_PAGEDOWN)
	verify(ink.replace(" ","")==fixture.copy.replace(" ",""),tag+" the entire assignment remains readable")
	host._close()

func _choice_pages(tag:String)->void:
	var line:String=host._tr(
		"我先把今天的信和回执带回去，等忙完再过来。到时你有空的话，我们可以坐在窗边慢慢聊。",
		"I’ll take the last letters and the signed receipts back first. If you’re still here when I finish the round, I’d like to sit by the window and hear how you came here.")
	var options:Array[Dictionary]=[]
	for i:int in 5:
		options.append({"id":str(i),"text":line+" "+str(i+1)})
	var modal:=Dialogue.new()
	modal.authored_text_enabled=true
	modal.locale=host.preferences.values.language
	host.modal=modal
	UI.place(modal,host,Rect2(0,0,1600,900))
	modal.configure("Anne",host._tr("我想想。","Let me think."),options)
	var picked:Array[String]=[]
	modal.chosen.connect(func(id:String):picked.append(id))
	await settle(.6)
	modal.get_node("AdvanceDialogue").pressed.emit()
	await process_frame
	_verify_choice_ink(modal,tag)
	var next:=modal.get_node("ChoicePageNext") as Button
	verify(next.get_rect().position.y>=_choice_area(modal).end.y+4.0,tag+" navigation avoids the last line")
	if tag.ends_with("1280"):await shot("choices-"+tag)
	next.pressed.emit()
	await process_frame
	_verify_choice_ink(modal,tag)
	var keyboard_id:=str(modal._visible_choices.x)
	await key(KEY_1)
	verify(picked==[keyboard_id],tag+" numbered input uses the displayed page")
	host._close()

func _choice_area(modal:Control)->Rect2:
	var corner:Vector2=modal._paper_point(Vector2(317,220))
	return Rect2(corner,modal._paper_point(Vector2(2307,600))-corner)

func _verify_choice_ink(modal:Control,tag:String)->void:
	var area:=_choice_area(modal)
	var previous_end:float=area.position.y
	var rows:=0
	for button:Node in modal.find_children("Choice_*","Button",false,false):
		verify(area.encloses(button.get_rect()),tag+" option stays inside the choice area")
		verify(button.position.y>=previous_end,tag+" wrapped options cannot collide")
		_verify_action(button,tag+" dialogue")
		previous_end=button.get_rect().end.y+Dialogue.CHOICE_GAP
		rows+=1
	verify(rows>0,tag+" choice page paints text")

func _paper_prompt(tag:String)->void:
	var action:String=host._tr("先收好回执，再到阁楼看看外婆留下来的那封信","Keep the signed receipt, then look for Grandma’s old envelope upstairs")
	var paper:Control=host._sheet(host._tr("回到写字台","Back at the desk"),
		host._tr("把回执放在这里，明天再带走。","Leave the receipt here and take it with you tomorrow."),[[action,func():pass]])
	await settle(.3)
	var button:=paper.get_node("SheetAction_0") as Button
	_verify_action(button,tag+" long confirmation")
	verify(paper.get_rect().size.y-button.get_rect().end.y>=36.0,tag+" the footer leaves room after a wrapped action")
	host._close()

func _receipt(tag:String)->void:
	var record:Dictionary=State.DELIVERY_MILESTONES["mayor:4"].duplicate()
	record.token="mayor:4"
	var panel:=Receipt.new()
	host.modal=panel
	UI.place(panel,host,Rect2(0,0,1600,900))
	panel.configure(host,record)
	await settle(.28)
	var proof:=node("DeliveryNextStep") as RichTextLabel
	verify(proof.get_content_height()<=proof.size.y or proof.scroll_active,tag+" the proof fits or scrolls inside the slip")
	var stamp:=node("DeliveryCheck")
	verify(stamp.size.x>=54.0 and stamp.size.y>=42.0 and stamp.get_rect().end.x+12.0<=node("DeliveryHeading").position.x,tag+" the larger stamp has room beside the heading")
	var keep:=node("DeliveryContinue") as Button
	verify(keep.has_focus() and keep.get_theme_stylebox("focus") is StyleBoxTexture,tag+" keyboard focus uses the paper fill")
	_verify_action(keep,tag+" receipt")
	if tag.ends_with("1280"):await shot("receipt-"+tag)
	host._close()

func _verify_action(button:Button,tag:String)->void:
	var margins:=button.get_theme_stylebox("normal").get_minimum_size()
	for state:String in ["hover","focus","pressed","hover_pressed"]:
		var feedback:=button.get_theme_stylebox(state) as StyleBoxFlat
		verify(feedback==null or feedback.get_border_width(SIDE_BOTTOM)==0,tag+" "+state+" presents no underline")
	var available:=button.size-margins
	var font:=button.get_theme_font("font")
	var font_size:=button.get_theme_font_size("font_size")
	var ink:=font.get_multiline_string_size(button.text,HORIZONTAL_ALIGNMENT_LEFT,
		available.x if button.autowrap_mode!=TextServer.AUTOWRAP_OFF else -1.0,font_size)
	verify(margins.x>=24.0 and ink.x<=available.x+1.0 and ink.y+4.0<=available.y,tag+" text fits with padding")
