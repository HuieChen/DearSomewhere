extends Node
# Isolated release-template autoload. Build each day's scenes at the same clock
# checkpoint without changing the playable schedule or manufacturing a save.
const Light = preload("res://scripts/rebuild/room_light.gd")
var host
var out := OS.get_environment("NIGHT_OUT")
var lang := OS.get_environment("NIGHT_LANG")
var day := int(OS.get_environment("NIGHT_DAY"))
var failures := []
var checks := 0

func check(ok:bool, label:String) -> void:
    checks += 1
    print("CHECK ",ok," ",label)
    if not ok: failures.append(label)

func snap(label:String) -> void:
    await get_tree().process_frame
    await RenderingServer.frame_post_draw
    var image := get_viewport().get_texture().get_image()
    if image.save_png(out+"/"+label+".png") != OK: failures.append("capture "+label)
    print("FRAME ",label)

func inspect_art(art:CanvasItem,room:String,minute:int) -> void:
    var mat := art.material as ShaderMaterial
    check(mat!=null and mat.shader==Light.PAINT,room+" material")
    if mat==null:return
    check(is_equal_approx(float(mat.get_shader_parameter("lamps")), Light.lamp_level(minute)),room+" lamp level "+str(minute))
    var lamps:Array=Light.BULBS.get(room,[])
    for i in lamps.size():
        check(mat.get_shader_parameter("bulb_a" if i==0 else "bulb_b")==lamps[i],room+" fixture "+str(i))
    if room=="bookstore":
        check(mat.get_shader_parameter("daylight_dim")==Vector2(0,1),"only the reading lamp dims by day")
    check(mat.get_shader_parameter("loft_windows")==(room=="postal_loft"),room+" loft treatment")
    check(mat.get_shader_parameter("postal_windows")==(room=="post_office"),room+" counter treatment")

func click(button:Control) -> void:
    var at:Vector2=get_viewport().get_final_transform()*(button.get_global_transform_with_canvas()*(button.size*.5))
    for down in [true,false]:
        var e:=InputEventMouseButton.new()
        e.position=at
        e.global_position=at
        e.button_index=MOUSE_BUTTON_LEFT
        e.pressed=down
        Input.parse_input_event(e)
        await get_tree().process_frame

func _ready() -> void:
    if out.is_empty() or not OS.get_cmdline_user_args().has("--final-save=user://qa/night.json"):
        get_tree().quit(2)
        return
    run.call_deferred()

func run() -> void:
    while get_tree().current_scene==null:await get_tree().process_frame
    host=get_tree().current_scene
    host.allow_display_changes=false
    host.preferences.values.language=lang
    var win:=get_window()
    win.mode=Window.MODE_WINDOWED
    win.size=Vector2i(1280,720) if lang=="zh" else Vector2i(1600,900)
    host.core.new_game()
    var j=host.campaign.journey
    j.new_journey()
    j.state.intro_seen=true
    j.state.day=day
    for event in j.catalog.events:
        if int(event.day)<=day:j.state.events[event.id].done=true
    j.state.evidence["attic_key"]="QA"
    j.state.minute=1200
    host.campaign.sync_time()
    host._post_office_room(0)
    await get_tree().create_timer(.45).timeout
    var post=host.stage.get_node("PostOfficeInterior")
    inspect_art(post.image,"post_office",1200)
    inspect_art(post.counter_foreground,"post_office",1200)
    await snap("counter")
    await click(post.next_arrow)
    await get_tree().create_timer(.36).timeout
    check(post.room_index==1 and not post.transitioning,"workroom input")
    await snap("workroom")
    await click(post.previous_arrow)
    await get_tree().create_timer(.36).timeout
    check(post.room_index==0 and not post.transitioning,"counter return")
    await snap("return")
    host.campaign._build_loft()
    await get_tree().create_timer(.35).timeout
    var loft=host.stage.find_child("LoftArtwork",true,false)
    inspect_art(loft,"postal_loft",1200)
    await snap("loft")
    if day<=4:
        var detail=host.stage.find_child("AtticObject_1",true,false)
        if detail!=null:
            await click(detail)
            await get_tree().create_timer(.55).timeout
            if is_instance_valid(host.modal):
                await snap("detail")
                var put_back=host.modal.find_child("SheetAction_0",true,false)
                if put_back!=null and host.modal.name=="LoftObjectView":
                    check(put_back.get_theme_stylebox("focus") is StyleBoxEmpty and put_back.has_meta("feedback_light"),"no solid put-back rectangle")
                    await click(put_back)
                    await get_tree().create_timer(.3).timeout
                    check(not is_instance_valid(host.modal) and host.view=="postal_loft","put back and return")
                else:
                    host._close()
                await get_tree().create_timer(.2).timeout
    if day==4:
        for at in [720,1080,1200]:
            Light.set_minute(loft,at,true)
            await get_tree().create_timer(1.55).timeout
            inspect_art(loft,"postal_loft",at)
            await snap("time_loft_"+str(at))
        for index in [0,1]:
            host._post_office_room(index)
            var room=host.stage.get_node("PostOfficeInterior")
            for at in [720,1080,1200]:
                for target in [room.image,room.counter_foreground]:
                    Light.set_minute(target,at,false)
                await get_tree().create_timer(.18).timeout
                inspect_art(room.image,"post_office",at)
                await snap("time_room"+str(index)+"_"+str(at))
    if day==5:
        var memories=load("res://scripts/campaign/closing_memories.gd")
        for side in ["LoftLeft","LoftRight"]:
            var frame=memories.room_view(host,side)
            await snap("closing_"+side)
            frame.queue_free()
    for place in ["bookstore","record_store","tarot_shop"]:
        host._shop_room(place)
        await get_tree().create_timer(.24).timeout
        inspect_art(host.stage.get_node("AuthoredShopInterior"),place,1200)
        await snap(place)
    for place in ["post_office","residential","tarot_shop","community_center"]:
        host.core.state.location=place
        host._world(place)
        await get_tree().create_timer(.3).timeout
        var road=host._street_road
        check(is_equal_approx(float(road.atmosphere_material.get_shader_parameter("night_lights")),1.0),road.family+" lamps")
        check(road.art.texture==road.period_textures[3],road.family+" original night painting")
        var span:float=road.world.size.x-1600.0
        var n:=ceili(span/1470.0)
        for i in n+1:
            var x:float=650.0+span*i/n
            road.courier.foot=Vector2(x,872)
            road.courier.target=road.courier.foot
            road.camera_director.frame_foot(x,road.world.size.x,true)
            road._follow_courier(road.courier.foot)
            check(absf(road.world.position.x+span*i/n)<1.0,road.family+" frame "+str(i))
            await snap(road.family+"-%02d"%i)
    await host._open_food_truck_kitchen(true)
    await get_tree().create_timer(.5).timeout
    var game=host.modal.kitchen
    for choice:Button in game.modal_body.find_children("*","Button",true,false):
        if choice.text in ["先在厨房练习","Practise first"]:
            choice.pressed.emit()
            break
    await get_tree().create_timer(.5).timeout
    var truck=host.modal.find_child("TruckWindowPainting",true,false)
    check(truck!=null,"truck window")
    if truck!=null:inspect_art(truck,"food_truck",1200)
    await snap("truck")
    host._close()
    await get_tree().create_timer(.25).timeout
    print("NIGHT_RESULT ",lang," day=",day," checks=",checks," failures=",failures)
    get_tree().quit(0 if failures.is_empty() else 1)
