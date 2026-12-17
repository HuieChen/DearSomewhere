extends SceneTree
const Knob=preload("res://modules/restaurant/ui/stove_knob.gd")
const Grip=preload("res://modules/letter_office/studio/piece_handles.gd")
const Feedback=preload("res://scripts/ui/button_press_feedback.gd")
class Plate extends "res://scripts/rebuild/field_observation.gd":
	func _ready()->void:
		focus_mode=Control.FOCUS_ALL
		_spec={"kind":"plate"}
	func _record()->void:_recorded=true
	func _draw()->void:pass
class Studio extends "res://modules/letter_office/studio/editor.gd":
	func _ready()->void:pass
	func _process(_dt:float)->void:pass
	func _draw()->void:pass
	func changed()->void:pass
	func refresh_paper_stack()->void:pass
class Scrap extends Node2D:
	var lifted:=true
	func release_lift()->void:lifted=false
class Walker extends "res://scripts/rebuild/final_walker.gd":
	func _ready()->void:pass
	func _draw()->void:pass
var errors:Array=[]
var checks:=0
func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:errors.append(label)
func mouse(at:Vector2,down:bool,cancel:=false)->InputEventMouseButton:
	var e:=InputEventMouseButton.new()
	e.position=at
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=down
	e.canceled=cancel
	return e
func _initialize()->void:run.call_deferred()
func run()->void:
	var scene:=Control.new()
	root.add_child(scene)
	var knob:=Knob.new()
	scene.add_child(knob)
	knob.size=Vector2(114,110)
	knob.english="--english" in OS.get_cmdline_user_args()
	knob.heat_selected.connect(func(value):knob.sync_heat(value,20,true))
	knob._gui_input(mouse(knob.CENTER,true))
	knob._gui_input(mouse(knob.CENTER+Vector2(24,-8),false))
	check(knob.level_index==3,"fast turn")
	knob.sync_heat("low",20,true)
	knob._gui_input(mouse(knob.CENTER,true))
	knob._gui_input(mouse(knob.CENTER+Vector2(24,-8),false,true))
	check(knob.level_index==1,"cancel turn")
	knob._gui_input(mouse(knob.CENTER,true))
	knob._gui_input(mouse(knob.CENTER+Vector2(220,-8),false))
	check(knob.level_index==1 and not knob.turning,"outside knob")
	var plate:=Plate.new()
	scene.add_child(plate)
	plate.size=Vector2(1600,900)
	plate._factor=1
	plate._origin=Vector2.ZERO
	plate._gui_input(mouse(Vector2(600,390),true))
	plate._gui_input(mouse(Vector2(910,390),false))
	check(plate._recorded and plate._plate_offset==310,"fast plate")
	plate._dragging=true
	plate._plate_start=30
	plate._plate_offset=180
	plate.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	check(not plate._dragging and plate._plate_offset==30,"plate focus")
	plate._dragging=true
	plate._plate_offset=350
	plate._recorded=false
	plate._gui_input(mouse(Vector2(955,390),false,true))
	check(not plate._recorded and not plate._dragging and plate._plate_offset==30,"plate abort")
	var move:=InputEventMouseMotion.new()
	move.position=Vector2(790,390)
	move.button_mask=MOUSE_BUTTON_MASK_LEFT
	plate._gui_input(mouse(Vector2(600,390),true))
	plate._gui_input(move)
	check(plate._dragging and plate._plate_offset==220,"held plate follows")
	move.button_mask=0
	plate._gui_input(move)
	check(not plate._dragging and plate._plate_offset==30,"plate missed release")
	plate._gui_input(mouse(Vector2(600,390),true))
	plate._gui_input(mouse(Vector2(890,390),false))
	check(plate._recorded and plate._plate_offset==320,"plate retry")
	var desk:=Studio.new()
	scene.add_child(desk)
	var paper:=Scrap.new()
	desk.add_child(paper)
	desk.selected=paper
	desk.dragging=true
	desk.tape_drawing=true
	desk.doodle_drawing=true
	desk.cutting_source=1
	desk.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	check(not desk.dragging and not paper.lifted and not desk.tape_drawing and not desk.doodle_drawing and desk.cutting_source<0,"desk focus")
	if desk.get("_pickup_position")!=null:
		desk._pickup_position=Vector2(740,390)
		desk.dragging=true
		paper.position=Vector2(990,460)
		desk._input(mouse(Vector2(1000,550),false,true))
		check(paper.position==Vector2(740,390) and not desk.dragging,"recover original pickup position")
	desk.dragging=true
	paper.position=Vector2(950,490)
	desk._input(move)
	check(not desk.dragging and paper.position==Vector2(740,390),"desk missed release")
	desk.dragging=false
	move.button_mask=MOUSE_BUTTON_MASK_LEFT
	desk.dragging=true
	desk._input(move)
	check(desk.dragging,"held scrap survives motion")
	move.button_mask=0
	desk._input(move)
	check(not desk.dragging,"second interrupted pickup")
	var grip:=Grip.new()
	grip.game=desk
	desk.add_child(grip)
	grip.active="rotate"
	paper.rotation=.75
	grip.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	check(grip.active=="" and paper.rotation==0,"handle focus")
	grip.active="rotate"
	paper.rotation=.65
	grip._input(move)
	check(grip.active=="" and paper.rotation==0,"rotation missed release")
	grip.active="rotate"
	move.button_mask=MOUSE_BUTTON_MASK_LEFT
	grip._input(move)
	check(grip.active=="rotate" and absf(paper.rotation)>.01,"rotation retry")
	move.button_mask=0
	grip._input(move)
	check(grip.active=="" and paper.rotation==0,"second rotation recovery")
	desk.free()
	var b:=Button.new()
	scene.add_child(b)
	var fx:=Feedback.new()
	b.add_child(fx)
	Input.parse_input_event(mouse(Vector2(5,5),true))
	Input.flush_buffered_events()
	b.button_down.emit()
	b.mouse_exited.emit()
	check(b.self_modulate==Color.WHITE,"drag off button")
	b.button_up.emit()
	Input.parse_input_event(mouse(Vector2(5,5),false))
	Input.flush_buffered_events()
	var w:=Walker.new()
	scene.add_child(w)
	w.manual_enabled=true
	w.walking=true
	w._pending_action=func():pass
	var stop:=mouse(Vector2(5,5),true)
	stop.button_index=MOUSE_BUTTON_RIGHT
	if w.has_method("_unhandled_input"):w.call("_unhandled_input",stop)
	check(not w.walking and not w._pending_action.is_valid(),"cancel approach")
	w.manual_enabled=false
	w.walking=true
	if w.has_method("_unhandled_input"):w.call("_unhandled_input",stop)
	check(w.walking,"scripted walk protected")
	scene.free()
	print("FACE_CHECK ",checks," passed=",errors.is_empty()," ",errors)
	quit(0 if errors.is_empty() else 1)
