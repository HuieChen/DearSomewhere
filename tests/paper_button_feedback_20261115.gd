extends SceneTree
const UI=preload("res://scripts/ui/paper_ui.gd")
const Presentation=preload("res://scripts/ui/paper_presentation.gd")
const Grip=preload("res://scripts/campaign/held_post.gd")
const Transfer=preload("res://scripts/campaign/postal_object_transfer.gd")
var failed:Array[String]=[]
var checks:=0
var callback_count:=0
var dismissed:=0
class SoundProbe extends Node:
	var calls:Array[String]=[]
	func play(kind:String)->void:calls.append(kind)
class Surface extends Control:
	var sound:Node
func _initialize()->void:
	_run.call_deferred()
func _run()->void:
	root.unfocusable=true
	var window_connections:=root.focus_exited.get_connections().size()
	var host:=Surface.new();host.sound=SoundProbe.new();host.add_child(host.sound);root.add_child(host)
	var button:=UI.button(host,"Test",Rect2(0,0,180,50),func():callback_count+=1)
	var other:=Button.new();host.add_child(other)
	var feedback:=button.get_child(0)
	await create_timer(.15).timeout
	_check(not feedback.is_processing(),"idle feedback does not poll")
	var rest:=button.self_modulate
	var hitbox:=button.get_global_rect()
	var padding:=button.get_theme_stylebox("normal").get_minimum_size()
	var original:=Button.new()
	UI.Fittings.surface(original,"seal",Color("cee1cf"),UI.ACTION_INSET)
	UI.apply_button_style(button,false,true)
	for state:String in ["normal","hover","pressed","hover_pressed","disabled","focus"]:
		var stock:=button.get_theme_stylebox(state) as StyleBoxTexture
		_check(stock!=null and stock.texture==UI.CONTROL_PAPER,"same unlined cut on "+state)
		if state!="focus":_check(stock.get_minimum_size()==padding,"unchanged text inset on "+state)
		var reference:=original.get_theme_stylebox(state) as StyleBoxTexture
		_check(stock!=null and (stock.modulate_color*Color("fff4e9")).is_equal_approx(reference.modulate_color),"original green on "+state)
	original.free()
	_check(button.get_theme_color("font_focus_color")==UI.ACTION_INK and not button.has_meta("paper_rim"),"original ink and single focus outline")
	UI.apply_button_style(button)
	_check(not button.has_meta("paper_rim") and button.get_theme_color("font_color")==UI.ACTION_INK,"ordinary paper recovers its own ink")
	UI.apply_button_style(button,false,true)
	if DisplayServer.get_name()!="headless":
		# A disabled piece of stationery must neither invite a click nor make
		# the sound of an available action. Drive an actual drawn frame.
		button.disabled=true
		await RenderingServer.frame_post_draw
		var sounds_before:int=host.sound.calls.size()
		button.mouse_entered.emit()
		_check(host.sound.calls.size()==sounds_before,"disabled paper is silent")
		_check(button.mouse_default_cursor_shape==Control.CURSOR_ARROW,"disabled paper uses a neutral pointer")
		button.disabled=false
		await RenderingServer.frame_post_draw
		_check(button.mouse_default_cursor_shape==Control.CURSOR_POINTING_HAND,"re-enabled paper accepts interaction again")
		_check(feedback.get("_paper_stock")==button.get_theme_stylebox("normal"),"the shadow uses the button's actual cut")
		_check(button.get_global_rect()==hitbox and not feedback.is_processing(),"the painted edge never moves the hit area or polls")
		host.sound.calls.clear()
	button.button_down.emit();button.button_up.emit()
	_check(button.self_modulate.r<rest.r and button.get_global_rect()==hitbox,"same-frame tap leaves contact ink without shrinking the hit area")
	await create_timer(.18).timeout
	_check(button.self_modulate==rest,"same-frame tap releases")
	button.button_down.emit()
	var press_motion:Tween=feedback.get("_motion")
	await press_motion.finished
	_check(button.self_modulate.r<rest.r and button.get_global_rect()==hitbox,"press darkens the paper and preserves the lettering")
	button.button_up.emit()
	var old:Tween=feedback.get("_motion")
	for i in range(12):
		button.button_up.emit();button.button_down.emit()
	_check(not old.is_valid(),"rapid clicks cancel previous motion")
	button.button_up.emit()
	await create_timer(.15).timeout
	_check(button.self_modulate==rest and not feedback.is_processing(),"rapid release settles at rest")
	button.button_down.emit();button.disabled=true
	await process_frame
	await process_frame
	_check(button.self_modulate==rest and not feedback.is_processing(),"disable while held releases immediately")
	button.disabled=false;button.button_down.emit();host.hide()
	_check(button.self_modulate==rest and not feedback.is_processing(),"ancestor hide releases immediately")
	host.show();button.grab_focus();button.button_down.emit();other.grab_focus()
	_check(button.self_modulate==rest and not feedback.is_processing(),"focus transfer releases immediately")
	button.button_down.emit();root.focus_exited.emit()
	_check(button.self_modulate==rest and not feedback.is_processing(),"window blur releases immediately")
	button.mouse_entered.emit();button.pressed.emit()
	_check(callback_count==1 and host.sound.calls==["title_hover","paper"],"original callback and audio route preserved")
	button.button_down.emit();button.queue_free()
	await process_frame
	await process_frame
	_check(root.focus_exited.get_connections().size()==window_connections,"freed button auto-disconnects Window handler")
	root.focus_exited.emit()
	var tool:=preload("res://scripts/ui/hand_paper_button.gd").new()
	host.add_child(tool)
	tool.size=Vector2(126,74)
	var area:=tool.get_global_rect()
	tool.button_down.emit();tool.button_up.emit()
	_check(tool.lift>0 and tool.shade<1 and tool.get_global_rect()==area,"quick toolbar click is visible with a stable target")
	await create_timer(.18).timeout
	_check(tool.lift<=0 and tool.shade>=1,"toolbar releases after one click")
	tool.keyboard_press()
	await create_timer(.26).timeout
	_check(tool.lift<=0 and not tool.is_processing(),"keyboard activation releases without a mouse-up")
	tool.mouse_entered.emit()
	await create_timer(.16).timeout
	var raised:=tool.lift
	tool.button_down.emit()
	_check(raised<0.0 and tool.lift>raised and tool.lift-raised<1.0,"hover to press starts at the current tool height")
	tool.button_up.emit()
	await create_timer(.16).timeout
	_check(is_equal_approx(tool.lift,raised),"quick tap returns to hover")
	tool.button_down.emit();host.hide()
	_check(tool.lift==0 and tool.shade==1,"hiding an open tool clears its held pose")
	host.show()
	var slot:=preload("res://scripts/ui/bag_object_item.gd").new()
	host.add_child(slot)
	var art:=Control.new()
	slot.add_child(art)
	art.position=Vector2(10,10)
	slot.attach_art(art)
	slot.set_raised(true)
	await create_timer(.16).timeout
	_check(art.position.y==4,"selected mail rises out of the lining")
	slot.button_down.emit()
	_check(art.position.y>4 and art.position.y<5 and slot.position==Vector2.ZERO,"press starts from the current hover without a jump")
	await create_timer(.10).timeout
	_check(art.position.y==11 and slot.position==Vector2.ZERO,"only the artwork moves at contact")
	slot.button_up.emit()
	await create_timer(.16).timeout
	_check(art.position.y==4,"release restores the raised artwork")
	slot.button_down.emit()
	slot.disabled=true
	await process_frame
	await process_frame
	_check(art.position.y==10 and not slot.is_processing(),"a disabled slot cannot stay pressed")
	slot.disabled=false
	slot.button_down.emit()
	root.focus_exited.emit()
	_check(art.position==Vector2(10,10),"window blur releases the bag item in place")
	_check_fades(host)
	_check_lift(host)
	host.queue_free()
	await process_frame
	print("PAPER_BUTTON_FEEDBACK: %d checks / %d failures"%[checks,failed.size()])
	quit(0 if failed.is_empty() else 1)
func _check(ok:bool,label:String)->void:
	checks+=1
	if not ok:failed.append(label);push_error(label)

func _check_fades(host:Control)->void:
	var page:=Control.new()
	host.add_child(page)
	var done:=func():dismissed+=1
	Presentation.fade_in(page)
	var enter:Tween=page.get_meta(Presentation.MOTION)
	enter.pause()
	enter.custom_step(.08)
	_check(absf(page.modulate.a-.5)<.01,"ink reaches half opacity halfway into reveal")
	var partial:=page.modulate.a
	Presentation.leave(page,done)
	var interrupted:Tween=page.get_meta(Presentation.MOTION)
	interrupted.pause()
	interrupted.custom_step(.025)
	_check(page.modulate.a>0 and page.modulate.a<partial,"early close follows current opacity")
	partial=page.modulate.a
	Presentation.enter(page)
	_check(page.modulate.a==partial and not interrupted.is_valid(),"reopening does not flash clear")
	var resumed:Tween=page.get_meta(Presentation.MOTION)
	resumed.pause()
	resumed.custom_step(.25)
	_check(page.modulate.a==1 and dismissed==0 and not page.has_meta(Presentation.MOTION),"no stale exit after a reversal")
	Presentation.leave(page,done)
	var close:Tween=page.get_meta(Presentation.MOTION)
	close.pause()
	close.custom_step(.1)
	_check(page.modulate.a>0 and page.modulate.a<.10,"last twenty milliseconds have little ink left")
	close.custom_step(.05)
	_check(dismissed==1 and not page.has_meta(Presentation.MOTION),"dismissal completes exactly once")

func _check_lift(host:Control)->void:
	var checkpoints:Array[Vector2]=[]
	for fps:int in [30,60,120]:
		var item:=Transfer.Source.new()
		item.position=Vector2(360,280)
		host.add_child(item)
		var face:=Control.new()
		face.name="Face"
		face.size=Vector2(300,180)
		item.add_child(face)
		var pick:=Vector2(150,90)
		Grip.lift(item,pick,true)
		var grip:=host.get_node("HeldPost") as Grip
		grip.set_process(false)
		var art:=grip.get_child(0) as Control
		var start:=art.position
		var end:=Grip.offset_for(face.size)
		var worst:=0.0
		for i in int(fps*.1):
			grip._process(1.0/fps)
			var weight:float=(1.0-art.scale.x)/(1.0-Grip.CARRY_SCALE)
			worst=maxf(worst,art.position.distance_to(start.lerp(end,weight)))
		_check(worst<.01,"grip keeps scale and offset together at %d fps"%fps)
		checkpoints.append(art.position)
		grip.position=Vector2(170,30)
		grip._process(.2)
		_check(art.position.x>0,"hand clears the top left")
		for x in [177,186,178,187]:
			grip.position.x=x
			grip._process(1.0/fps)
		_check(art.position.x>0,"micro movements at the upper edge do not swap sides")
		grip.free()
		item.free()
	_check(checkpoints[0].distance_to(checkpoints[1])<.01 and checkpoints[1].distance_to(checkpoints[2])<.01,"same position after 100 ms at three frame rates")

