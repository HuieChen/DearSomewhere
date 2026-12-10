extends SceneTree
const Seal=preload("res://scripts/campaign/first_letter_seal.gd")
var seal:Control
var checks:=0
var failures:Array[String]=[]
var out:=""
var opened:=0
var traces:Array=[]
var factor:=0.0
var focus_losses:=0
func _initialize():
 for a:String in OS.get_cmdline_user_args():
  if a.begins_with("--qa-out="):out=a.trim_prefix("--qa-out=")
 create_timer(60).timeout.connect(func():printerr("timeout");quit(2))
 run.call_deferred()
func check(ok:bool,label:String):
 checks+=1
 if not ok:failures.append(label);printerr(label)
func screen(p:Vector2)->Vector2:return seal.get_global_transform()*((p-Seal.BODY.position)/Seal.BODY.size*seal.size)
func mouse(p:Vector2,down:bool):
 var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=down;e.position=screen(p);e.global_position=e.position;root.push_input(e,true);await process_frame
func move(p:Vector2):
 var e:=InputEventMouseMotion.new();e.position=screen(p);e.global_position=e.position;e.button_mask=MOUSE_BUTTON_MASK_LEFT;root.push_input(e,true);await process_frame
 traces.append({"factor":factor,"target":[p.x,p.y],"end":[seal.end_point.x,seal.end_point.y],"paid":seal.unwound,"pulling":seal.pulling,"focus_losses":focus_losses,"viewport":[root.size.x,root.size.y],"screen":[e.position.x,e.position.y]})
func trace(start:Vector2,angle:float):
 for i in range(1,41):await move(Seal.WINDING_CENTER+(start-Seal.WINDING_CENTER).rotated(-angle*i/40.0))
func run():
 root.focus_exited.connect(func():focus_losses+=1)
 root.unfocusable=true;root.size=Vector2i(1280,1100);root.content_scale_size=Vector2i(1280,1100)
 for scale_value:float in [.7,1.0,1.25]:
  factor=scale_value
  seal=Seal.new();root.add_child(seal);seal.position=Vector2(210,410);seal.size=Vector2(628,407)*scale_value;seal.focus_mode=Control.FOCUS_ALL;seal.opened.connect(func():opened+=1);await process_frame
  await mouse(Seal.STRING_END,true)
  await trace(Seal.STRING_END,1.6)
  var paid:float=seal.unwound
  var arrival:Vector2=seal.end_point
  var opposite:Vector2=Seal.WINDING_CENTER-seal.previous_hand
  # The pointer goes through the button and keeps moving. Never regenerate
  # the next user target from a potentially clamped game endpoint.
  await move(Seal.WINDING_CENTER)
  check(seal.end_point.is_equal_approx(arrival),"the cord stays in place when the hand crosses the pivot "+str(scale_value))
  await move(opposite)
  check(seal.end_point.is_equal_approx(arrival),"the cord does not jump to the far side "+str(scale_value))
  check(absf(seal.unwound-paid)<.01,"crossing preserves progress without granting a turn "+str(scale_value))
  var next:Vector2=Seal.WINDING_CENTER+(opposite-Seal.WINDING_CENTER).rotated(-.24)
  await move(next)
  check(seal.end_point.distance_to(arrival)>1,"the next valid turn moves the cord again "+str(scale_value))
  check(absf(seal.unwound-paid-.24)<.02,"continued pointer arc resumes exact progress "+str(scale_value))
  await trace(next,Seal.UNWIND_ANGLE-seal.unwound+.03)
  check(seal.armed and seal.opening,"both turns finished while held "+str(scale_value))
  await mouse(seal.end_point,false);await create_timer(.5).timeout
  check(seal.flap==1.0,"continuous drag opens the letter "+str(scale_value))
  seal.queue_free();await process_frame
 check(opened==3,"one opened signal per successful grip")
 for scale_value:float in [.7,1.0,1.25]:
  factor=scale_value
  seal=Seal.new();root.add_child(seal);seal.position=Vector2(210,410);seal.size=Vector2(628,407)*scale_value;seal.focus_mode=Control.FOCUS_ALL;seal.opened.connect(func():opened+=1);await process_frame
  await mouse(Seal.STRING_END,true);await trace(Seal.STRING_END,2.25)
  var paid:float=seal.unwound
  var before_pull:Vector2=seal.end_point
  var ray:Vector2=seal.previous_hand.normalized()
  for reach:float in [640.0,720.0,760.0]:
   var target:=Seal.WINDING_CENTER+ray*reach
   check(Rect2(Vector2.ZERO,Vector2(root.size)).has_point(screen(target)),"upper-left reach remains inside the viewport")
   await move(target)
   check(seal.end_point.distance_to(before_pull)<.02,"fixed-length tail during long upper-left pull "+str(reach)+" scale "+str(scale_value))
   check(absf(seal.unwound-paid)<.01 and not seal.armed,"distance cannot finish the remaining winding")
  var resumed:=Seal.WINDING_CENTER+ray*240.0
  await move(resumed);await trace(resumed,Seal.UNWIND_ANGLE-paid+.03)
  await mouse(seal.end_point,false);await create_timer(.5).timeout
  check(seal.flap==1.0,"upper-left route resumes and opens after the full remaining turn")
  seal.queue_free();await process_frame
 check(opened==6,"crossing and long-reach gestures each open exactly once")
 if not out.is_empty():FileAccess.open(out.path_join("receipt.json"),FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"failures":failures},"  "))
 if not out.is_empty():FileAccess.open(out.path_join("trace.json"),FileAccess.WRITE).store_string(JSON.stringify(traces))
 print("CORD_CONTINUOUS_POINTER ",checks," checks / ",failures.size()," failures")
 quit(0 if failures.is_empty() else 1)
