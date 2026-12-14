extends SceneTree
## Run the actual, paginated Saturday lines. Review is silent. Interrupt one
## transition and check the settled portrait in the exported renderer.
const Dialogue = preload("res://scripts/rebuild/scene_dialogue.gd")
const Direction = preload("res://scripts/campaign/conversation_direction.gd")
const Campaign = preload("res://scripts/campaign/five_day_campaign.gd")
const Faces = preload("res://scripts/rebuild/dialogue_expression.gd")
var checks := 0
var failures: Array[String] = []
var out := ""
var faces := {}

func _initialize() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--qa-out="):out=arg.trim_prefix("--qa-out=")
    run.call_deferred()

func verify(ok:bool, detail:String)->void:
    checks+=1
    if not ok: failures.append(detail)

func run() -> void:
    var lang:="en" if "--english" in OS.get_cmdline_user_args() else "zh"
    var source:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/campaign/five_days.json"))
    var step:Dictionary
    for mail in source.events:
        if mail.id=="offer":step=mail.steps[1]
    Direction.prepare(step,"offer:1")
    var flow:=Campaign.new()
    var list:=flow._dialogue_pages(step.turns,lang)
    flow.free()
    var lines:Dictionary={}
    for row in list:
        if row.part==0:lines[row.line_id]=row
    var dialogue:=Dialogue.new()
    dialogue.locale=lang
    dialogue.authored_text_enabled=true
    dialogue.size=Vector2(1600,900)
    root.add_child(dialogue)
    var first:Dictionary=lines["offer:1/0"]
    dialogue.configure(first.speaker,first.text,[],"courier_source.jpg","supplied/zhou_portrait")
    await create_timer(.8).timeout
    for i in [0,2,14,0,2]:
        var row:Dictionary=lines["offer:1/"+str(i)]
        var key:String={0:"hopeful",2:"disappointed",14:"wry"}[i]
        dialogue.set_line_immediately(row.speaker,row.text)
        dialogue.direct_page(row,null,true)
        verify(dialogue._acting_mood==key and dialogue._pending_sound=="","review mood and silence "+key)
        if i==0 and faces.has(key):
            await create_timer(.055).timeout
            continue
        await create_timer(.45).timeout
        await RenderingServer.frame_post_draw
        var portrait:=dialogue._right_portrait
        verify(is_instance_valid(portrait) and portrait.is_visible_in_tree(),"Saturday visible")
        if not is_instance_valid(portrait) or not portrait.material:
            failures.append("missing portrait material")
            break
        var pose:Vector4=portrait.material.get_shader_parameter("pose")
        verify(pose.is_equal_approx(Faces.POSE[key]),"settled "+key)
        var frame:=root.get_texture().get_image()
        var ratio:=Vector2(frame.get_size())/Vector2(1600,900)
        var rect:=Rect2i(Vector2i(Vector2(1240,350)*ratio),Vector2i(Vector2(95,90)*ratio))
        var face:=frame.get_region(rect).get_data()
        if faces.has(key):
            verify(face==faces[key],"return to the same expression after skipping a transition")
            key="review"
        else:
            for previous in faces:
                verify(faces[previous]!=face,"visible change "+previous+" to "+key)
            faces[key]=face
        verify(frame.save_png(out.path_join("saturday-"+key+".png"))==OK,"render proof "+key)
    verify(faces.size()==3,"three expressions")
    dialogue.queue_free()
    await process_frame
    print("SATURDAY checks=",checks," failures=",failures)
    quit(0 if failures.is_empty() else 1)
