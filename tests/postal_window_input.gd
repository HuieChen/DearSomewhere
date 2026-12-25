extends "res://tests/five_day_playthrough.gd"

const Light=preload("res://scripts/rebuild/room_light.gd")
const DeskPaper=preload("res://scripts/campaign/campaign_paper.gd")

func run()->void:
    root.unfocusable=true
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.content_scale_size=Vector2i(1600,900)
    root.size=Vector2i(960,540) if "--english" in OS.get_cmdline_user_args() else Vector2i(1280,720)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    var j=host.campaign.journey
    j.path="user://qa/window/story.json"
    host.core.save_path="user://qa/window/world.json"
    host.preferences.path="user://qa/window/preferences.json"
    host.preferences.values.language="en" if "--english" in OS.get_cmdline_user_args() else "zh"
    host.core.new_game()
    verify(j.new_journey(),"isolated campaign")
    j.state.intro_seen=true
    for day in range(1,6):
        j.state.day=day
        j.state.briefings={str(day):true}
        for minute in [720,1050,1200] if day==4 else [1200]:
            j.state.minute=minute
            host.campaign.sync_time()
            var tag:="d%d-%d"%[day,minute]
            if day==4 and minute==1200:
                host.core.state.location="post_office"
                host._world("post_office")
                await settle(.55)
                verify(is_equal_approx(float(host._street_road.atmosphere_material.get_shader_parameter("night_lights")),Light.lamp_level(minute)),"outside lamps "+tag)
                await shot("street-"+tag)
            host._post_office_room(0)
            await settle(.40)
            var room=host.stage.get_node("PostOfficeInterior")
            lit(room.image,minute,tag+" panorama")
            if day==4:await shot("office-"+tag)
            host.campaign._show_pile()
            await settle(.26)
            var counter:=node("PostalCounter")
            if not verify(is_instance_valid(counter),"close counter "+tag):quit(1);return
            lit(counter,minute,tag+" pile")
            await sample_glass(minute,tag)
            await shot("pile-"+tag)
            host._close()
            await process_frame
            if day!=4:continue
            for i in [1,2]:
                j.state.events.rae.done=true
                j.state.selected="radio"
                j.state.events.radio.collected=true
                j.state.events.radio.step=i
                var paper:=DeskPaper.new()
                host.modal=paper
                host.add_child(paper)
                paper.size=Vector2(1600,900)
                paper.configure(host.campaign,j.current_step())
                await settle(.37)
                var background:=node("PostalCounter" if i==1 else "ParcelShelfBackdrop")
                if not verify(is_instance_valid(background),"radio surface "+str(i)):quit(1);return
                lit(background,minute,"radio "+str(i))
                if i==1:await sample_glass(minute,tag)
                await shot(("arthur-" if i==1 else "shelf-")+tag)
                host._close()
                await process_frame
    for place in ["bookstore","record_store","tarot_shop","postal_loft"]:
        if place=="postal_loft":
            j.state.evidence.attic_key="test"
            j.state.evidence.notebook="test"
            j.state.flags.last_letter_place="attic"
            for id in ["future_self","anonymous"]:
                for dependency in j.event(id).get("after",[]):j.state.events[dependency].done=true
            host.campaign._render_loft()
        else:host._shop_room(place)
        await settle(.45)
        var layers:=get_nodes_in_group("town_room_light").filter(func(n):return n.is_visible_in_tree() and host.stage.is_ancestor_of(n))
        verify(not layers.is_empty(),place+" has painted light")
        for layer in layers:lit(layer,1200,place)
        await shot(place+"-night")
        if place=="postal_loft":
            for key in ["PersonalStationery","AtticSelfLetters","AtticUnsignedLetters","AtticKeptLetter","AtticPast_1_0","AtticPast_4_0"]:
                var target=node(key)
                if not verify(is_instance_valid(target) and target.sheet!=null,"desk target "+key):continue
                var corners:PackedVector2Array=target.sheet.polygon
                verify((corners[0]+corners[2]).is_equal_approx(corners[1]+corners[3]),"no skewed corner "+key)
                verify(target._has_point(target.size*.5),"hit the drawn paper "+key)
                verify(not target._has_point(Vector2(target.size.x+6,-6)),"no ghost click "+key)
        if place=="record_store":
            host._open_workshop("records")
            await settle(.45)
            lit(host.modal.desk.room_art,1200,"record workbench")
            await shot("mixer-night")
            host._close()
            await settle(.25)
    host.sound.shutdown()
    host.queue_free()
    for i in 8:await process_frame
    print("WINDOW ",checks," / ",errors.size())
    quit(int(not errors.is_empty()))

func lit(layer:CanvasItem,minute:int,label:String)->void:
    verify(layer.is_in_group("town_room_light") and layer.get_meta("light_target",-1)==minute,label+" follows clock")
    var paint:=layer.material as ShaderMaterial
    verify(paint!=null and paint.shader==Light.PAINT and is_equal_approx(float(paint.get_shader_parameter("lamps")),Light.lamp_level(minute)),label+" lamp phase")

func sample_glass(minute:int,tag:String)->void:
    await RenderingServer.frame_post_draw
    var image:=root.get_texture().get_image()
    var sky:=image.get_pixelv(Vector2i(Vector2(image.get_size())*Vector2(.41,.031)))
    print("WINDOW ",tag," sky ",sky)
    if minute>=1200:verify(sky.b<.56 and sky.r<.32 and sky.b>sky.r,tag+" night sea")
    elif minute==720:verify(sky.b>.68 and sky.g>.68,tag+" daylight")
    else:verify(sky.b<.68 and sky.r>sky.b,tag+" dusk")
