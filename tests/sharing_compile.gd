extends SceneTree
## A missing dependant can be reported as a script error even with an exit code of 0.
func _initialize()->void:
	_run.call_deferred()

func _run()->void:
	var bad:=_check_all()
	await process_frame
	await process_frame
	print("SHARING_COMPILE bad=",bad)
	quit(bad)

func _check_all()->int:
	var bad:=0
	# Compile the game entry first, exactly as a normal boot would do.
	var game=load("res://scripts/rebuild/final_playable.gd")
	if game==null or not game.can_instantiate():bad+=1
	for dir in ["res://scripts/sharing/","res://tests/"]:
		for file:String in DirAccess.get_files_at(dir):
			if not file.ends_with(".gd") or (dir.ends_with("tests/") and not file.begins_with("sharing_")):continue
			if file=="sharing_compile.gd":continue
			var module=load(dir+file)
			if module==null or not module.can_instantiate():
				print("BROKEN ",file)
				bad+=1
	for file in ["campaign/five_day_state","campaign/five_day_campaign"]:
		var script=load("res://scripts/"+file+".gd")
		if script==null or not script.can_instantiate():bad+=1
	var route=load("res://tests/five_day_draw_intervals.gd")
	if route==null or not route.can_instantiate():bad+=1
	var art=load("res://scripts/sharing/art.gd")
	for k:String in art.ATLAS.data:
		var item:Texture2D=art.texture(k)
		if item==null or item.get_width()<1:bad+=1
	return bad

