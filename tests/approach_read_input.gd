extends SceneTree

const Dialogue = preload("res://scripts/rebuild/scene_dialogue.gd")
class TestWalker extends "res://scripts/rebuild/final_walker.gd":
	var held:Dictionary = {}
	func _movement_key_pressed(code:Key)->bool:
		return held.has(code)

var failures:Array[String]=[]
var turns:=0
var flips:=0
var landed:=0
var user_args:=OS.get_cmdline_user_args()
func _initialize()->void:
	run.call_deferred()
func check(ok:bool,label:String)->void:
	print("CHECK ",ok," ",label)
	if not ok:failures.append(label)
func press(code:Key,echo:=false)->void:
	for down in [true,false]:
		var e:=InputEventKey.new()
		e.keycode=code
		e.physical_keycode=code
		e.pressed=down
		e.echo=echo and down
		root.push_input(e,true)
func run()->void:
	var walker:=TestWalker.new()
	root.add_child(walker)
	walker.configure(null,Rect2(0,0,1600,850),Vector2(200,600))
	walker.manual_enabled=true
	walker._window_focused=true
	walker.held[KEY_D]=true
	walker._process(.05)
	var door:=Button.new()
	root.add_child(door)
	door.position=Vector2(160,150)
	door.size=Vector2(120,90)
	door.pressed.connect(func():walker.walk_to(Vector2(270,600),func():landed+=1))
	for down in [true,false]:
		var click:=InputEventMouseButton.new()
		click.button_index=MOUSE_BUTTON_LEFT
		click.position=door.get_global_rect().get_center()
		click.global_position=click.position
		click.pressed=down
		root.push_input(click,true)
	for i in 160:walker._process(.016)
	await process_frame
	check(landed==1 and walker.foot.distance_to(Vector2(270,600))<1,"a door click completes once even while the previous direction remains held")
	walker.walk_to(Vector2(1200,600),func():landed+=1)
	walker.held[KEY_LEFT]=true
	walker._process(.06)
	check(not walker.walking and walker._manual_active and not walker._pending_action.is_valid(),"a fresh direction cancels the latest pointer approach")
	door.queue_free()
	walker.queue_free()
	await process_frame
	var d:=Dialogue.new()
	d.locale="en" if "--english" in user_args else "zh"
	d.authored_text_enabled=true
	d.size=Vector2(1600,900)
	root.add_child(d)
	d.advanced.connect(func():turns+=1)
	d.cue.connect(func(kind:String):if kind=="flip":flips+=1)
	var sentence:="The last ferry has gone." if d.locale=="en" else "最后一班渡轮已经开走了。"
	d.configure("夏透明",sentence,[],"courier_source.jpg","supplied/xia_portrait")
	d.set_text_rate(3)
	press(KEY_SPACE)
	check(d._spoken.visible_characters==-1 and turns==0 and flips==0,"press during entrance reveals this line without skipping or making a page sound")
	await create_timer(.5).timeout
	d.set_line_immediately("夏透明",(sentence+"\n").repeat(11)+sentence)
	await create_timer(.2).timeout
	var bar:VScrollBar=d._spoken.get_v_scroll_bar()
	check(bar.max_value>bar.page+1,"the long speech actually overflows the paper")
	press(KEY_SPACE)
	check(bar.value>0 and turns==0 and flips==0,"advance reads the next part on the same sheet")
	for i in 20:
		if bar.value>=bar.max_value-bar.page-1:break
		press(KEY_SPACE)
	check(bar.value>=bar.max_value-bar.page-1 and turns==0,"the last lines remain for reading")
	press(KEY_SPACE)
	check(turns==1 and flips==1,"a fresh press at the bottom advances the conversation once")
	print("INPUT_FEEL_RESULT ",failures)
	d.queue_free()
	await process_frame
	quit(int(not failures.is_empty()))
