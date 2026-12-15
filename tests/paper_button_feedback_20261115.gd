extends SceneTree
const UI=preload("res://scripts/ui/paper_ui.gd")
var failed:Array[String]=[]
var checks:=0
var callback_count:=0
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
	_check(art.position.y>10 and slot.position==Vector2.ZERO,"only the artwork moves at contact")
	root.focus_exited.emit()
	_check(art.position==Vector2(10,10),"window blur releases the bag item in place")
	host.queue_free()
	await process_frame
	print("PAPER_BUTTON_FEEDBACK: %d checks / %d failures"%[checks,failed.size()])
	quit(0 if failed.is_empty() else 1)
func _check(ok:bool,label:String)->void:
	checks+=1
	if not ok:failed.append(label);push_error(label)

