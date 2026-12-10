extends SceneTree
const Host=preload("res://scripts/rebuild/final_playable.gd")
const Bag=preload("res://scripts/ui/bag_item_view.gd")
const Recorder=preload("res://scripts/ui/field_recorder.gd")
var host:Control
var checks:=0
var failures:Array[String]=[]
var out:=""
func _initialize():
	for arg:String in OS.get_cmdline_user_args():
		if arg.begins_with("--qa-out="):out=arg.trim_prefix("--qa-out=")
	if out.is_empty() or not str(OS.get_cmdline_user_args()).contains("--final-save=user://qa/"):quit(2);return
	create_timer(120).timeout.connect(func():printerr("Mailbag audit timed out");quit(2))
	run.call_deferred()
func check(ok:bool,label:String):
	checks+=1
	if not ok:failures.append(label);printerr(label)
func key(code:Key):
	for down:bool in [true,false]:
		var e:=InputEventKey.new();e.keycode=code;e.pressed=down;root.push_input(e,true);await process_frame
func settle():await create_timer(.25).timeout
func index_of(id:String)->int:
	for i:int in host._bag_entries.size():
		if str(host._bag_entries[i].id)==id:return i
	return -1
func run():
	root.unfocusable=true;root.size=Vector2i(1280,720);root.content_scale_size=Vector2i(1600,900);root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	host=Host.new();host.allow_display_changes=false;root.add_child(host);host.size=Vector2(1600,900)
	host.core.new_game();host.campaign.journey.new_journey();host.campaign.journey.state.intro_seen=true
	for event:Dictionary in host.campaign.journey.catalog.events:
		for step:Dictionary in event.steps:host.campaign.journey.state.evidence.merge(step.get("gives",{}),true)
	host._post_office_room()
	var token:String=host.campaign.journey.token()
	var keys:Array=host.campaign.journey.state.evidence.keys()
	for locale:String in ["zh","en"]:
		host.preferences.values.language=locale
		for evidence:Variant in keys:
			var id:="bone" if str(evidence)=="bone" else "campaign:"+str(evidence)
			host._bag(id,false,true);await settle()
			var index:=index_of(id);check(index>=0,locale+" available item: "+id)
			if index<0:continue
			var entry:Dictionary=host._bag_entries[index].duplicate(true)
			host._bag_slots[index].grab_focus();await process_frame;await key(KEY_ENTER);await settle()
			if not is_instance_valid(host.modal):check(false,"activation left no surface: "+id);continue
			if id=="campaign:notebook":
				check(host.modal.name=="GrandmaNotebook",locale+" original clasp notebook")
				await key(KEY_ESCAPE);await settle()
				check(is_instance_valid(host.modal) and host.modal.name=="CampaignSatchel" and str(host._bag_entries[host._bag_selected_index].id)==id,locale+" reselects the notebook in the bag")
				continue
			if str(evidence)=="performance":
				check(host.modal.name=="SavedRaeRecording",locale+" opens Rae's own recording")
			else:
				check(host.modal.name in ["BagItemInspection","BagEvidenceDetail","KeptPhotoViewer"],locale+" dedicated surface: "+id)
				check(str(host.modal.get_meta("bag_entry_id",""))==id,locale+" correct item content: "+id)
			check(host.campaign.journey.token()==token,locale+" no mail advancement: "+id)
			if preload("res://scripts/campaign/grandma_photos.gd").has(str(evidence)):
				var print_art:Control=host.modal.find_child("KeptPhoto_*",true,false)
				check(print_art!=null,locale+" actual photo: "+id)
				var pictures:Array=[print_art] if print_art is TextureRect else print_art.find_children("*","TextureRect",true,false)
				for picture:TextureRect in pictures:check(picture.texture!=null and picture.texture.get_width()>100,locale+" bound picture decodes: "+id)
				if DisplayServer.get_name()!="headless":
					await RenderingServer.frame_post_draw;root.get_texture().get_image().save_png(out.path_join(locale+"_"+str(evidence)+".png"))
			elif str(evidence)=="bone":
				check(host.modal.find_child("InspectedBone",true,false)!=null and host.modal.find_child("BoneQuantity",true,false).text=="× %d"%host.campaign.journey.bone_count(),locale+" bone art and actual count")
			elif str(evidence)=="performance":
				var player=host.modal.find_child("StoryRecording",true,false)
				check(player.player.stream!=null and player.player.stream.get_length()>0,locale+" concert stream decodes")
				player.button.pressed.emit();await create_timer(.5).timeout
				check(player.player.playing,locale+" concert playback begins")
			elif str(evidence)=="music_card":
				host.modal.find_child("KeptCardFold",true,false).pressed.emit();await create_timer(.2).timeout
				check(not host.modal._folded and host.modal._music.playing,locale+" card opens and plays")
				host.modal.find_child("KeptCardFold",true,false).pressed.emit();await settle()
				check(host.modal._folded and not host.modal._music.playing,locale+" card closes and stops")
			else:
				var text:=""
				for label:RichTextLabel in host.modal.find_children("*","RichTextLabel",true,false):text+=label.get_parsed_text()
				check(not str(entry.get("description","")).is_empty() and text.contains(str(entry.description)),locale+" matching record is readable: "+id)
			await key(KEY_ESCAPE);await settle()
			check(is_instance_valid(host.modal) and host.modal.name=="CampaignSatchel" and str(host._bag_entries[host._bag_selected_index].id)==id,locale+" returns to original item")
		for width:int in [1280,1920,2560]:
			root.size=Vector2i(width,width*9/16);host._bag("campaign:rae_photo",false,true);await settle()
			var contents := host.modal.find_child("BagContents",true,false) as Control
			var bag_rect:Rect2=contents.get_global_transform()*Bag.BAG_VISIBLE_ART
			check(bag_rect.get_center().distance_to(Vector2(800,450))<2 and bag_rect.size.x>=800,"the bag artwork is centered on both axes")
			check(Rect2(0,0,1600,900).grow(-20).encloses(bag_rect),"the whole bag including the feather stays within the window")
			check(Rect2(0,0,1600,900).encloses(host.modal.find_child("CloseBag",true,false).get_global_rect()),"close stays onscreen")
			if DisplayServer.get_name()!="headless":
				await RenderingServer.frame_post_draw;root.get_texture().get_image().save_png(out.path_join(locale+"_"+str(width)+".png"))
	var folder:String=host.core.save_path.get_base_dir()+"/recordings";DirAccess.make_dir_recursive_absolute(folder)
	var wave:=AudioStreamWAV.new();wave.format=AudioStreamWAV.FORMAT_16_BITS;wave.mix_rate=8000
	var samples:=PackedByteArray();samples.resize(8000)
	for i:int in 4000:samples.encode_s16(i*2,roundi(sin(i*.17)*2500))
	wave.data=samples
	for name:String in ["Recording_A","Recording_Z"]:
		wave.save_to_wav(folder.path_join(name+".wav"));Recorder.Metadata.write(folder.path_join(name+".wav.json"),{"name":name+" named","seconds":.5})
	FileAccess.open(folder.path_join("Recording_incomplete.pending.wav"),FileAccess.WRITE).store_string("incomplete")
	host._bag("",false,true);await settle()
	check(Recorder.saved_paths(folder).size()==2,"unfinished audio not listed")
	var chosen:=folder.path_join("Recording_A.wav")
	var index:=index_of(chosen);check(index>=0,"older recording is in bag")
	if index>=0:
		host._bag_slots[index].grab_focus();await process_frame;await key(KEY_ENTER);await settle()
		check(host.modal.selected_path==chosen,"clicked recording stays selected")
		check(host.modal.title_edit.text=="Recording_A named","correct recording title")
		host.modal.toggle_playback();await create_timer(.25).timeout;check(host.modal.playback.stream!=null,"selected file decodes")
		host.modal.stop_playback();check(not host.modal.open_library(folder.path_join("missing.wav")) and host.modal.selected_path.is_empty(),"missing file never substitutes another recording")
	host._close();host.sound.shutdown();await create_timer(.6).timeout;host.queue_free();await process_frame;await process_frame
	FileAccess.open(out.path_join("receipt.json"),FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"failures":failures},"  "))
	print("MAILBAG_CONNECTED_ITEMS ",checks," checks / ",failures.size()," failures");quit(0 if failures.is_empty() else 1)
