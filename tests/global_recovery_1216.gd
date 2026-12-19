extends SceneTree
## All writes go to the test profile. Drive release packets directly so the
## desktop compositor cannot coalesce them differently between runs.
const Journey=preload("res://scripts/campaign/five_day_state.gd")
const Fold=preload("res://scripts/campaign/foldout_view.gd")
const Trail=preload("res://scripts/campaign/letter_trail.gd")
const Leaf=preload("res://modules/letter_office/atelier/leaves.gd")
const Desk=preload("res://scripts/bookshop/desk.gd")
const Craft=preload("res://scripts/bookshop/craft.gd")
const Strip=preload("res://scripts/campaign/manuscript_stroke.gd")
const Album=preload("res://scripts/campaign/receipt_foldout.gd")
const Reply=preload("res://scripts/campaign/star_south_reply.gd")
class MailPage extends Control:
	var locked:=false
	var sound:=Quiet.new()
var errors:Array=[]
var checks:=0
class Quiet extends RefCounted:
	var muted:=true
	var presses:=0
	func play(id:String,_level:=0.0)->void:
		if id=="PAPER_PRESS":presses+=1
class Counter extends RefCounted:
	var review:=false
	var busy:=false
	var back
	var sound:=Quiet.new()
	var audio:=Quiet.new()
	var page:={"layers":[]}
	func leaf()->Dictionary:return page
	func refresh()->void:pass
	func edited()->void:pass
	func record()->void:pass
	func _tr(s:String,_en:String)->String:return s

func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:errors.append(label)

func mouse(at:Vector2,down:bool,cancel:=false)->InputEventMouseButton:
	var e:=InputEventMouseButton.new()
	e.position=at
	e.global_position=at
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=down
	e.canceled=cancel
	return e

func _initialize()->void:run.call_deferred()
func run()->void:
	if not OS.get_user_data_dir().contains("letter-office-qa"):
		quit(2)
		return
	test_save()
	var scene:=Control.new()
	root.add_child(scene)
	var counter:=Counter.new()
	test_folds(scene,counter)
	test_letter(scene,counter)
	test_drawing(scene,counter)
	test_replies(scene)
	test_pages(scene)
	scene.free()
	await process_frame
	await process_frame
	print("GLOBAL_RECOVERY ",checks," failures=",errors)
	quit(int(not errors.is_empty()))

func test_save()->void:
	var j=Journey.new()
	j.path="user://recovery-test.json"
	var morning:Dictionary=j._first_morning()
	check(j._valid_save(morning),"fresh")
	var bad:Dictionary=morning.duplicate(true)
	for day in range(1,6):
		bad=morning.duplicate(true)
		bad.day=day
		bad.events.grandmother.work["0"]={"answer":{"seen":null}}
		check(not j._valid_save(bad),"day %d null read pages"%day)
		bad.events.grandmother.work.clear()
		bad.attic[str(day)]=[0,null]
		check(not j._valid_save(bad),"day %d attic indices"%day)
		bad.attic.clear()
		bad.events.somewhere.choices["0"]=null
		check(not j._valid_save(bad),"day %d null letter"%day)
	var marks:Dictionary=morning.duplicate(true)
	marks.task_marks={"3":false}
	check(not j._valid_save(marks),"corrupt task checks")
	marks.task_marks={}
	marks.events.old_quarrel.step=3
	marks.events.old_quarrel.choices["2"]={"choice":null}
	check(not j._valid_save(marks),"invalid branch")
	if j._valid_save(bad):return
	var valid:=FileAccess.open(j.path+".bak",FileAccess.WRITE)
	valid.store_string(JSON.stringify(morning))
	valid.close()
	var file:=FileAccess.open(j.path,FileAccess.WRITE)
	file.store_string(JSON.stringify(bad))
	file.close()
	if j.has_method("archive_before_restart"):
		check(j.archive_before_restart(),"archive on restart")
		var intact:=false
		for name in DirAccess.get_files_at("user://"):
			if name.begins_with("recovery-test.json.bak.before-new-"):
				intact=FileAccess.get_sha256("user://"+name)==FileAccess.get_sha256(j.path+".bak")
		check(intact,"archive includes the readable copy")
	check(j.load_journey() and j.recovered_backup and j.state.day==1,"fall back to intact save")
	var original:=FileAccess.get_file_as_string(j.path+".bak")
	check(j.save() and FileAccess.get_file_as_string(j.path+".bak")==original,"keep known good backup")
	var old:Dictionary=j.state.duplicate(true)
	for name in [j.path,j.path+".bak"]:
		file=FileAccess.open(name,FileAccess.WRITE)
		file.store_string(JSON.stringify(bad))
		file.close()
	check(not j.load_journey() and j.state==old,"keep running state on double failure")

func test_folds(scene:Control,counter)->void:
	var a:=Vector2(12,120)
	var b:=Vector2(1100,120)
	for token:String in Fold.Strips.PRINTS:
		var view:=Fold.new()
		scene.add_child(view)
		view.size=Fold.PAGE
		var data=Fold.Strips.new(token)
		view.load_print(data,[1],counter.sound)
		var old:Array=data.order.duplicate()
		view._gui_input(mouse(a,true))
		view._gui_input(mouse(b,false,true))
		check(view.down<0 and view.picked<0 and data.order==old,token+" cancel")
		view._gui_input(mouse(a,true))
		view._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
		check(view.down<0,token+" focus")
		view._gui_input(mouse(a,true))
		view._gui_input(mouse(b,false))
		check(data.order!=old,token+" retry")
		view.free()

func test_letter(scene:Control,counter)->void:
	var trail:=Trail.new()
	scene.add_child(trail)
	trail.host=counter
	trail.voice=Trail.LandmarkVoice.new()
	trail.add_child(trail.voice)
	trail.lift=Button.new()
	trail.add_child(trail.lift)
	trail.letter=Control.new()
	trail.add_child(trail.letter)
	var a:=Vector2(12,12)
	trail._start(mouse(a,true))
	trail._input(mouse(a,false,true))
	check(not trail.held and not trail.latched,"map cancel")
	trail.letter.scale=Vector2.ONE*.34
	trail._return_home()
	trail._start(mouse(a,true))
	check(trail.held and trail.letter.scale==Vector2.ONE,"regrab returning letter")
	trail._input(mouse(a,false))
	check(trail.latched,"click to carry")
	trail._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(not trail.held,"map alt tab")
	trail.free()

func test_drawing(scene:Control,counter)->void:
	var a:=Vector2(40,60)
	var b:=Vector2(140,160)
	var craft:=Craft.new()
	scene.add_child(craft)
	craft.size=Vector2(180,540)
	craft.design=Craft.make(0)
	craft.tool="hole"
	craft._gui_input(mouse(a,true))
	craft._gui_input(mouse(b,false,true))
	check(craft.path.is_empty() and craft.design.hole.is_empty(),"cancel punch")
	craft._gui_input(mouse(a,true))
	craft._gui_input(mouse(a,false))
	check(craft.design.hole==[40,60],"retry punch")
	var front:=Leaf.new()
	scene.add_child(front)
	front.size=Vector2(300,300)
	front.office=counter
	counter.back=Leaf.new()
	scene.add_child(counter.back)
	for tool in ["ink","tape"]:
		front.tool=tool
		var before:int=counter.audio.presses
		counter.page.layers.clear()
		front._gui_input(mouse(a,true))
		front._gui_input(mouse(b,false,true))
		check(not front.active and counter.page.layers.is_empty(),tool+" cancel")
		check(counter.audio.presses==before,tool+" cancelled without a tape sound")
		counter.page.layers.clear()
		front._gui_input(mouse(a,true))
		front._gui_input(mouse(b,false))
		check(counter.page.layers.size()==1 and counter.page.layers[0].ink.size()==2,tool+" quick stroke")
		check(counter.audio.presses==before+int(tool=="tape"),tool+" tape sound only at contact")
		front.tool="move"
		var previous:Vector2=front.vec(counter.page.layers[0].at)
		front._gui_input(mouse(previous,true))
		front._gui_input(mouse(previous+Vector2(30,0),false))
		check(front.vec(counter.page.layers[0].at)==previous+Vector2(30,0),tool+" quick move")

func test_replies(scene:Control)->void:
	var a:=Vector2(8,30)
	var b:=Vector2(352,30)
	var hits:=[0]
	var strip:=Strip.new()
	scene.add_child(strip)
	strip.text="Keep the little details."
	strip.size=Vector2(360,60)
	strip.revised.connect(func(_mark):hits[0]+=1)
	strip._gui_input(mouse(a,true))
	strip._gui_input(mouse(b,false,true))
	check(not strip.tracking and hits[0]==0,"no ink after cancel")
	strip._gui_input(mouse(a,true))
	strip._gui_input(mouse(b,false))
	check(not strip.tracking and hits[0]==1,"fast proofreading swipe")
	strip._gui_input(mouse(a,true))
	strip._gui_input(mouse(a,false))
	strip._gui_input(mouse(b,true))
	strip._gui_input(mouse(b,false))
	check(hits[0]==2,"two tap alternative")
	var pocket:=Album.Pocket.new()
	scene.add_child(pocket)
	pocket.size=strip.size
	pocket.pressed.connect(func():hits[0]+=1)
	var before:int=hits[0]
	pocket._gui_input(mouse(b,true))
	pocket._gui_input(mouse(a,false,true))
	check(not pocket.holding and hits[0]==before,"cancel souvenir")
	pocket._gui_input(mouse(b,true))
	pocket._gui_input(mouse(a,false))
	check(hits[0]==before+1,"pull souvenir after cancellation")
	var post:=Reply.new()
	scene.add_child(post)
	post.page=MailPage.new()
	post.add_child(post.page)
	post.frame=Control.new()
	post.add_child(post.frame)
	var photo:=Button.new()
	post.add_child(photo)
	post.origin[photo]=photo.position
	post.prints["photo"]=photo
	post._handle(mouse(a,true),photo,"photo")
	post._handle(mouse(a,false,true),photo,"photo")
	check(not post.choosing and post.moving==null and photo.z_index==0,"cancel reply photo")

func test_pages(scene:Control)->void:
	var desk:=Desk.new()
	desk.en="--english" in OS.get_cmdline_user_args()
	scene.add_child(desk)
	var start:=Time.get_ticks_usec()
	var spreads:=desk.paginate_book("S06",20,5)
	check(not spreads.is_empty(),"reader layout")
	for i in 40:
		check(desk.paginate_book("S06",20,5)==spreads,"repeat page "+str(i))
	print("READER_LAYOUT_41_USEC ",Time.get_ticks_usec()-start)
	check(desk.paginate_book("S06",32,7)!=spreads,"different type size")
	desk.go("writing")
	desk.page_edit(2)
	check(desk.route.p==1 and desk.draft.pages.size()==2,"page 2")
	desk.draft.pages[1]="keep this"
	desk.changed()
	var original:Dictionary=desk.draft.duplicate(true)
	desk.lib.blocked=true
	desk.page_edit(4)
	desk.page_edit(4)
	check(desk.draft.pages==original.pages and desk.route.p==1 and desk.dirty,"failed delete restores edited page")
	desk.lib.blocked=false
	if desk.draft.pages.size()!=2:return
	check(desk.checkpoint_for_quit(),"retry save")
	desk.page_edit(4)
	desk.page_edit(4)
	check(desk.route.p==0 and desk.draft.pages.size()==1,"delete after retry")
