extends SceneTree
## Production host, routed mouse/key events, isolated saves. Not OS/human acceptance.
const Host=preload("res://scripts/rebuild/final_playable.gd")
var host:Control
var checks:=0
var errors:Array[String]=[]
var evidence:=""
func _initialize()->void:
    for arg:String in OS.get_cmdline_user_args():
        if arg.begins_with("--qa-out="):evidence=arg.trim_prefix("--qa-out=")+"/"
    run.call_deferred()
func verify(value:bool,label:String)->bool:
    checks+=1
    if not value:errors.append(label);push_error(label)
    return value
func node(id:String)->Control:return root.find_child(id,true,false) as Control
func settle(seconds:float=.25)->void:await create_timer(seconds).timeout
func click_at(point:Vector2)->void:
    var window_point:Vector2=root.get_final_transform()*point
    var move:=InputEventMouseMotion.new();move.position=window_point;move.global_position=window_point;Input.parse_input_event(move)
    var down:=InputEventMouseButton.new();down.position=window_point;down.global_position=window_point;down.button_index=MOUSE_BUTTON_LEFT;down.pressed=true;Input.parse_input_event(down)
    await process_frame
    var up:=InputEventMouseButton.new();up.position=window_point;up.global_position=window_point;up.button_index=MOUSE_BUTTON_LEFT;up.pressed=false;Input.parse_input_event(up)
    await settle()
func click(id:String)->bool:
    if DisplayServer.get_name() != "headless":await RenderingServer.frame_post_draw
    var button:=node(id)
    for attempt in 8:
        if is_instance_valid(button) and button.is_visible_in_tree():break
        await settle(.25)
        button=node(id)
    if not verify(is_instance_valid(button) and button.is_visible_in_tree(),"visible control "+id):return false
    await click_at(button.get_global_rect().get_center())
    return true

func key(code:Key)->void:
    var event:=InputEventKey.new();event.keycode=code;event.physical_keycode=code;event.pressed=true;Input.parse_input_event(event)
    await process_frame
    event=InputEventKey.new();event.keycode=code;event.physical_keycode=code;event.pressed=false;Input.parse_input_event(event)
    await settle()

func run()->void:
    if not OS.get_user_data_dir().replace("\\","/").contains("/isolated/"):
        push_error("Use an isolated APPDATA")
        quit(1)
        return
    var args:=OS.get_cmdline_user_args()
    var en:bool="--english" in args
    root.unfocusable=true
    root.content_scale_size=Vector2i(1600,900)
    root.size=Vector2i(1280,720)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.preferences.values.language="en" if en else "zh"
    host.preferences.path="user://qa/shop-settings.json"
    host.core.save_path="user://qa/shop-core.json"
    host.core.new_game()
    var j=host.campaign.journey
    j.path="user://qa/shop-turn.json"
    j.new_journey()
    j.state.intro_seen=true
    host.core.state.minute=610
    host._shop_room("bookstore")
    await settle(.65)
    await still("room")
    var tag:=node("ShelfTag") as Label
    if not verify(tag!=null and tag.get_visible_line_count()==1,"small shelf label"):quit(2);return
    verify(shelf_visible(),"shelf is painted above the counter")
    pointer(node("BookshopPress").get_global_rect().get_center())
    await settle(.2)
    await still("hover")
    if not await click("BookshopPress"):quit(2);return
    var desk=host.modal
    if not verify(desk.route.screen=="indie" and node("PullHint")!=null,"direct stack"):quit(3);return
    await still("pile")
    var spine:=node("SpineS06")
    var pos:=spine.get_global_rect().get_center()
    pointer(pos)
    pointer(pos,1)
    pointer(pos+Vector2(0,23),0,true)
    await still("hold")
    pointer(pos+Vector2(0,23),-1)
    await settle(.2)
    verify(not desk.lib.data.seen.has("shelf_pull") and node("PullHint").text==desk.w("hint.pull"),"short pull restores help")
    pointer(pos,1)
    pointer(pos+Vector2(-40,64),0,true)
    await still("let-go")
    verify(node("PullHint").text==("Let go to see the cover." if en else "松手，看看封面。"),"let go prompt")
    pointer(pos+Vector2(-40,64),-1)
    await settle(.55)
    if not verify(desk.route.screen=="inspect" and desk.lib.data.seen.shelf_pull,"opened from stack"):quit(4);return
    await still("cover")
    await click("ReadSolmereEdition")
    if not verify(desk.route.screen=="reader" and not desk.lib.data.seen.has("turn"),"entering does not count as turning"):quit(5);return
    await still("first")
    verify(node("Next").text.contains("Next" if en else "翻页"),"hint on corner")
    await key(KEY_ESCAPE)
    await click("ReadTab")
    verify(node("Next").text.contains("Next" if en else "翻页"),"unlearned tip remains")
    await click("Next")
    await settle(.4)
    verify(desk.route.p==1 and desk.lib.data.seen.get("turn",false),"learn on turn")
    await still("second")
    await key(KEY_ESCAPE)
    await click("PutBack")
    await settle(.32)
    verify(desk.route.screen=="indie" and node("PullHint")==null,"quiet after successful pull")
    await still("quiet")
    await click("OpenGuide")
    verify(desk.route.screen=="guide" and desk.route.topic==8,"local help")
    await settle(.72)
    await still("lesson")
    var copy:=node("ShelfInstructions") as Label
    verify(copy.get_visible_line_count()==copy.get_line_count() and copy.get_combined_minimum_size().y<=copy.size.y+1,"intro fits")
    await click("TryPress")
    verify(desk.route.screen=="indie" and node("PullHint")!=null and desk.history.is_empty(),"replay without looping")
    await key(KEY_ESCAPE)
    if not await click("ShopGuide"):quit(6);return
    desk=host.modal
    await still("guide")
    var shelves:=["left","right","rear","high"]
    for index in shelves.size():
        var destination:String=shelves[index]
        var visit:="Visit"+destination+str(index)
        var subjects:=node(visit).get_node("Subjects") as Label
        verify(subjects.get_visible_line_count()==subjects.get_line_count() and subjects.get_line_count()<=2,"subjects fit "+destination)
        if not en:
            var face:=subjects.get_theme_font("font")
            var extent:=face.get_string_size(subjects.text,HORIZONTAL_ALIGNMENT_LEFT,-1,subjects.get_theme_font_size("font_size"))
            verify(subjects.get_line_count()==1 and extent.x<=subjects.size.x,"full category names on one line "+destination)
        for group:String in desk.GROUPS[destination]:
            verify(subjects.text.contains(desk.w("cat."+group)),"subject "+group)
        await click(visit)
        verify(desk.route.screen==destination,"visited "+destination)
        await key(KEY_ESCAPE)
        verify(desk.route.screen=="guide" and desk.route.get("topic",0)==0,"back from "+destination)
    await click("GuideTopic8")
    await click("TryPress")
    verify(desk.route.screen=="indie" and node("PullHint")!=null,"from counter")
    await key(KEY_ESCAPE)
    verify(desk.route.screen=="guide" and desk.route.topic==8,"back to help")
    await key(KEY_ESCAPE)
    await click("BookshopDisplay")
    await click("Press")
    verify(node("PullHint")==null,"help state after reopening")
    await click("SpineS06")
    await settle(.32)
    await click("ReadTab")
    verify(host.modal.route.p==1 and not node("Next").text.contains("Next" if en else "翻页"),"resume without nag")
    while is_instance_valid(host.modal):await key(KEY_ESCAPE)
    root.size=Vector2i(1920,1080)
    await settle(.18)
    for day in [1,2,3,4,5]:
        j.state.day=day
        host.core.state.minute=610
        print("DAY ",day," ",host.campaign.can_enter_shop("bookstore"))
        if not host.campaign.can_enter_shop("bookstore"):continue
        host._shop_room("bookstore")
        await settle(.25)
        await RenderingServer.frame_post_draw
        verify(shelf_visible(),"shelf is visible on day "+str(day))
        var snapshot:=JSON.stringify(j.state)
        await click("BookshopPress")
        verify(host.modal.route.screen=="indie" and not node("PullHint"),"returning day "+str(day))
        await key(KEY_ESCAPE)
        await click("ShopGuide")
        await click("GuideTopic8")
        if day==1:await still("wide")
        await key(KEY_ESCAPE)
        verify(snapshot==JSON.stringify(j.state) and not host.modal,"day unchanged "+str(day))
    print("GUIDE_RESULT ",checks," ",errors)
    if errors.is_empty():root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
    else:quit(1)

func shelf_visible()->bool:
    var frame:=root.get_texture().get_image()
    var factor:=Vector2(frame.get_size())/Vector2(1600,900)
    var tag_area:=Rect2i(Rect2(Vector2(771,706)*factor,Vector2(132,30)*factor))
    var paper:=0
    for y in range(tag_area.position.y,tag_area.end.y):
        for x in range(tag_area.position.x,tag_area.end.x):
            var pixel:=frame.get_pixel(x,y)
            if pixel.r>.68 and pixel.g>.55 and pixel.b<.78:paper+=1
    return paper>tag_area.get_area()*.35

func pointer(point:Vector2,button:=0,held:=false)->void:
    var event:InputEventMouse
    if button==0:
        event=InputEventMouseMotion.new()
    else:
        var click_event:=InputEventMouseButton.new()
        click_event.button_index=MOUSE_BUTTON_LEFT
        click_event.pressed=button>0
        event=click_event
    event.position=point
    event.global_position=point
    event.button_mask=MOUSE_BUTTON_MASK_LEFT if held or button>0 else 0
    root.push_input(event,true)

func still(label:String)->void:
    await RenderingServer.frame_post_draw
    var pic:=root.get_texture().get_image()
    verify(pic.save_png(evidence+label+".png")==OK,label)
    print("FRAME ",label," ",Engine.get_process_frames())
