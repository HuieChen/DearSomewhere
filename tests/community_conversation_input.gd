extends SceneTree
# Scripted input on a real street. Chapter starts are fixtures, not full playthroughs.
const Host=preload("res://scripts/rebuild/final_playable.gd")
var game:Control
var out:=""
var lang:="zh"
var errors:Array[String]=[]
var checks:=0
var captures:Array[Dictionary]=[]

func _initialize()->void:
    for arg:String in OS.get_cmdline_user_args():
        if arg.begins_with("--qa-out="):out=arg.trim_prefix("--qa-out=")
        if arg=="--english" or arg=="--qa-language=en":lang="en"
    if out.is_empty() or DisplayServer.get_name()=="headless":
        push_error("Community street QA requires --qa-out and a rendered window")
        quit(2)
        return
    DirAccess.make_dir_recursive_absolute(out)
    run.call_deferred()

func verify(ok:bool,what:String)->bool:
    checks+=1
    if not ok:
        errors.append(what)
        push_error(what)
    return ok

func node(id:String)->Control:
    return game.find_child(id,true,false) as Control

func body(control:Control)->Rect2:
    return control.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,control.size)

func stage(id:String,step:int)->void:
    game._close()
    var j=game.campaign.journey
    j.state.selected=id
    j.state.day=j.event(id).day
    j.state.minute=600
    game.core.state.minute=600
    for previous:String in j.event(id).get("after",[]):
        j.state.events[previous].done=true
    j.state.events[id].done=false
    j.state.events[id].collected=true
    j.state.events[id].step=step
    if not j.state.has("briefings"):j.state.briefings={}
    j.state.briefings[str(j.state.day)]=true
    verify(j.token()==id+":"+str(step),"fixture selected "+id+":"+str(step))
    game.core.state.location="community_center"
    if game.view=="world":
        game.campaign.mount()
    else:
        game._world("community_center")
    await create_timer(.24).timeout

func snap(tag:String)->void:
    await RenderingServer.frame_post_draw
    var image:=root.get_texture().get_image()
    var file:=lang+"-"+tag+".png"
    verify(image.save_png(out.path_join(file))==OK,"saved "+file)
    captures.append({"file":file,"width":image.get_width(),"height":image.get_height(),"token":game.campaign.journey.token()})

func point(at:Vector2)->void:
    var move:=InputEventMouseMotion.new()
    move.position=root.get_final_transform()*at
    move.global_position=move.position
    Input.parse_input_event(move)
    await process_frame
    await process_frame

func press(at:Vector2)->void:
    await point(at)
    for down:bool in [true,false]:
        var click:=InputEventMouseButton.new()
        click.position=root.get_final_transform()*at
        click.global_position=click.position
        click.button_index=MOUSE_BUTTON_LEFT
        click.pressed=down
        click.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
        Input.parse_input_event(click)
        await process_frame
    await create_timer(.28).timeout

func esc()->void:
    for down:bool in [true,false]:
        var e:=InputEventKey.new()
        e.keycode=KEY_ESCAPE
        e.physical_keycode=KEY_ESCAPE
        e.pressed=down
        Input.parse_input_event(e)
        await process_frame
    await create_timer(.35).timeout

func check_cue(tag:String,person:Control,keeper:bool)->bool:
    var hit:=node("CampaignInteract") as Button
    var cue:=node("CommunityConversation") as TextureButton
    if not verify(is_instance_valid(hit) and is_instance_valid(cue) and is_instance_valid(person),tag+" street actor and cue exist"):
        await snap(tag+"-missing")
        return false
    var b:=body(hit)
    var p:=body(person)
    var anne:Rect2=game.walker.get_global_transform_with_canvas()*game.walker._actor_rect()
    var marker:=cue.get_node_or_null("SpeechMark") as Label
    verify(hit.is_visible_in_tree() and cue.is_visible_in_tree(),tag+" visible")
    verify(hit.size.is_equal_approx(Vector2(104,69)) and b.is_equal_approx(body(cue)),tag+" regular 104x69 bubble fills hit box")
    verify(cue.material is ShaderMaterial and cue.material.shader==preload("res://scripts/rebuild/cat_bubble_rim.gdshader"),tag+" same street ink rim")
    verify(marker!=null and marker.text in ["…","!"] and marker.is_visible_in_tree(),tag+" visible speech mark")
    verify(hit.accessibility_name!="" and cue.focus_mode==Control.FOCUS_NONE and cue.mouse_filter==Control.MOUSE_FILTER_IGNORE,tag+" one named input owner")
    verify(p.position.y-b.end.y>=10 and p.position.x<b.end.x and p.end.x>b.position.x,tag+" above active resident")
    verify(not b.intersects(anne),tag+" clears Anne")
    verify(Rect2(0,0,1600,900).encloses(b),tag+" stays in frame")
    if keeper:
        var cici=node("Resident_community")
        verify(cici!=null and not cici.bubble.is_visible_in_tree() and b.position.is_equal_approx(body(cici.bubble).position),tag+" cici has one cue at her usual anchor")
        verify(not b.intersects(body(node("NanxingWorld"))),tag+" clears Star South")
    await point(b.get_center())
    verify(root.gui_get_hovered_control()==hit,tag+" pointer center lands on campaign button")
    print("CUE ",tag," actor=",p," hit=",b," Anne=",anne)
    await snap(tag)
    return true

func finish()->void:
    var report:={"checks":checks,"failures":errors,"locale":lang,"window":[root.size.x,root.size.y],"captures":captures}
    var f:=FileAccess.open(out.path_join("bubble-"+lang+".json"),FileAccess.WRITE)
    if f!=null:
        f.store_string(JSON.stringify(report,"  "))
        f.close()
    print("COMMUNITY_BUBBLE checks=%d failures=%d"%[checks,errors.size()])
    quit(0 if errors.is_empty() else 1)

func run()->void:
    root.size=Vector2i(960,540) if lang=="en" else Vector2i(1280,720)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    game=Host.new()
    game.allow_display_changes=false
    root.add_child(game)
    game.size=Vector2(1600,900)
    game.preferences.values.language=lang
    var folder:="user://qa/community-cue-%d/"%Time.get_ticks_usec()
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
    game.core.save_path=folder+"world.json"
    var j=game.campaign.journey
    j.path=folder+"campaign.json"
    if not verify(j.new_journey(),"isolated campaign"):finish();return
    j.state.intro_seen=true
    await stage("mayor",1)
    var cici=node("Resident_community")
    if not verify(cici!=null,"community street loaded"):finish();return
    if not await check_cue("d1-mayor",cici.portrait,true):finish();return
    var hit:=node("CampaignInteract")
    var old:=Vector2(game.campaign._anchor("community_center")+7,495.5)
    await point(game._street_road.world.get_global_transform_with_canvas()*old)
    verify(root.gui_get_hovered_control()!=hit,"the old empty gable is no longer a conversation target")
    await press(body(hit).get_center())
    var deadline:=Time.get_ticks_msec()+6000
    while node("PresentEnvelope")==null and Time.get_ticks_msec()<deadline:await process_frame
    if verify(node("PresentEnvelope")!=null,"one click presents the first letter"):
        verify(not hit.is_visible_in_tree() and not cici.bubble.is_visible_in_tree(),"no second invitation on the handoff")
        await snap("d1-handoff")
        await esc()
        verify(j.token()=="mayor:1" and j.delivery_record("mayor:4").is_empty(),"cancel preserves the letter without a receipt")
        verify(is_instance_valid(node("CampaignInteract")) and node("CampaignInteract").is_visible_in_tree(),"cancel restores input")
    game._close()
    game.walker.walk_to(cici.foot+Vector2(212,22))
    deadline=Time.get_ticks_msec()+7000
    while game.walker.walking and Time.get_ticks_msec()<deadline:await process_frame
    await create_timer(.32).timeout
    verify(cici.ready_to_talk,"inside the resident's normal invitation range")
    await check_cue("d1-near",cici.portrait,true)
    await press(body(node("CampaignInteract")).get_center())
    deadline=Time.get_ticks_msec()+6500
    while node("PresentEnvelope")==null and Time.get_ticks_msec()<deadline:await process_frame
    verify(node("PresentEnvelope")!=null,"approach from beyond the landmark and reoffer")
    if node("PresentEnvelope")!=null:await esc()
    await stage("mayor",2)
    await check_cue("d1-duty",cici.portrait,true)
    for row:Array in [["returned_mayor",1],["cici_forward",2],["visible",2],["dog_gift",0]]:
        await stage(row[0],row[1])
        await check_cue("d%d-%s"%[int(j.state.day),row[0]],cici.portrait,true)
    await press(body(node("CampaignInteract")).get_center())
    verify(node("ReadDialogue")!=null and node("TalkPrompt")==null,"direct greeting needs no second bubble")
    if node("ReadDialogue")!=null:await esc()
    await stage("anonymous",3)
    await check_cue("d3-table",game.campaign.supplied_actor,false)
    await stage("dog_gift",1)
    await check_cue("d5-photo",node("NanxingWorld"),false)
    await stage("mayor",4)
    verify(node("CommunityConversation")==null and body(node("CampaignInteract")).is_equal_approx(body(node("NanxingWorld"))),"bone handoff still targets Star South directly")
    finish()
