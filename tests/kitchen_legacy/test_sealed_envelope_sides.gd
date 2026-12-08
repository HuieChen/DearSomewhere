extends SceneTree
const Handling=preload("res://scripts/campaign/letter_handling.gd")
var failures: Array[String]=[]
var checks:=0
var folder:=""
class SoundLog extends Node:
	var sounds: Array[String]=[]
	func play(value: String): sounds.append(value)
func _initialize():call_deferred("run")
func check(value:bool,description:String):
	checks+=1
	if not value:failures.append(description)
func run():
	root.size=Vector2i(1280,720);root.content_scale_size=Vector2i(1600,900)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--qa-out="):folder=arg.trim_prefix("--qa-out=")
	var sounds:=SoundLog.new();root.add_child(sounds)
	for event_id: String in Handling.WORK:
		for index:int in Handling.WORK[event_id].size():
			var handling=Handling.new();handling.size=Vector2(1040,470)
			handling.position=Vector2(200,180)
			root.add_child(handling)
			handling.configure(event_id,index,"",func(zh,_en):return zh,sounds)
			if not handling.inserting:handling.queue_free();await process_frame;continue
			var completed:=[0]
			handling.handled.connect(func():completed[0]+=1)
			check(handling._insert_paper_bounds().size.x<=handling.envelope_bounds.size.x,"visible paper fits between sealed seams: "+event_id+str(index))
			handling._pick()
			await create_timer(.22).timeout
			# Reproduce the supplied screenshot: paper over the left side, midway down.
			handling.from_piece.position=handling.envelope_mouth-Vector2(handling.from_piece.size.x*.95,handling.from_piece.size.y*.5)
			check(handling.from_piece.z_index>0,"paper outside the left seam stays fully in front")
			if DisplayServer.get_name()!="headless" and event_id=="somewhere":
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(folder+"/outside-sealed-left.png")
			var before:int=sounds.sounds.count("letter_slide")
			handling._place()
			var aligned:=true
			var cleared_before_mask:=false
			var saw_mask:=false
			var was_above:=false
			while completed[0]==0:
				await process_frame
				if handling.from_piece.z_index>0:
					if handling.from_piece.position.y+handling._insert_paper_bounds().end.y<handling.envelope_mouth.y:was_above=true
				else:
					if not saw_mask:cleared_before_mask=was_above
					saw_mask=true
					aligned=aligned and absf(handling.from_piece.position.x+handling._insert_paper_bounds().get_center().x-handling.envelope_mouth.x)<.1
			check(cleared_before_mask and saw_mask,"sheet clears the top before any front occlusion")
			check(aligned,"only a vertical centred entry passes behind the front")
			check(completed[0]==1 and sounds.sounds.count("letter_slide")==before+1,"one actual insertion contact and one completed action")
			handling.queue_free();await process_frame
	for failure in failures:push_error(failure)
	print("%s: sealed envelope sides, %d checks / %d failures" % ["PASS" if failures.is_empty() else "FAIL",checks,failures.size()])
	quit(0 if failures.is_empty() else 1)
