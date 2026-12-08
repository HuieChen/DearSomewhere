extends "res://tests/five_day_playthrough.gd"

const Light=preload("res://scripts/rebuild/room_light.gd")
const TruckArt=preload("res://modules/restaurant/assets/truck_art.gd")

func run()->void:
    root.unfocusable=true
    root.size=Vector2i(1280,720)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.content_scale_size=Vector2i(1600,900)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    await settle()
    var j=host.campaign.journey
    var profile:="user://qa/story-town-%d/"%Time.get_ticks_usec()
    j.path=profile+"round.json"
    host.core.save_path=profile+"world.json"
    host.core.new_game()
    verify(j.new_journey(),"new post round")
    j.state.intro_seen=true
    host.preferences.values.text_speed="instant"
    host.preferences.values.language="en" if "--english" in OS.get_cmdline_user_args() else "zh"
    verify(j.collect_mail("offer",["offer"]) and not j.available("offer") and j.current_id()=="grandmother","holding a later envelope preserves the first delivery")
    var fresh:Dictionary=j.state.duplicate(true)
    for day in range(1,6):
        j.state=fresh.duplicate(true)
        j.state.day=day
        var previous:int=j.progress_minute()
        verify(previous==540,"day %d opens in the morning"%day)
        for item:Dictionary in j.catalog.events:
            if int(item.day)!=day:continue
            if item.get("optional",false):
                var before:int=j.progress_minute()
                j.state.events[item.id].done=true
                verify(before==j.progress_minute(),"optional visit preserves the time")
                continue
            for step in item.steps.size():
                j.state.events[item.id].step=step
                var minute:int=j.progress_minute()
                verify(minute>=previous,"%s step %d never reverses the light"%[item.id,step])
                previous=minute
            j.state.events[item.id].done=true
        verify(j.progress_minute()==1200,"day %d closes in lamplight"%day)
    j.state=fresh.duplicate(true)
    host.core.state.location="post_office"
    for stop in [[720,"day"],[1080,"dusk"],[1200,"night"]]:
        var minute:=int(stop[0])
        j.state.minute=minute
        host.campaign.sync_time()
        host._shop_room("bookstore")
        await settle(.4)
        var art:=node("AuthoredShopInterior") as TextureRect
        verify(is_instance_valid(art) and art.texture.get_size()==Vector2(2560,1440),"registered supplied painting")
        verify(is_equal_approx(float(art.material.get_shader_parameter("lamps")),Light.lamp_level(minute)),"bookshop lamp "+str(stop[1]))
        verify(is_equal_approx(Light.lamp_level(minute),{720:0.0,1080:0.5,1200:1.0}[minute]),"day dusk night intensity")
        await shot("bookshop-"+str(stop[1]))
    j.state.minute=720
    host.campaign.sync_time()
    host._shop_room("bookstore")
    await settle()
    verify(host.campaign.resident_cue("bookseller")=="news" and node("ShopConversation").visible,"unheard bookshop observation has a bubble")
    var news_lamp:=node("ShopConversation").get_node_or_null("InteractionLight") as Control
    verify(news_lamp!=null and news_lamp.is_visible_in_tree(),"an available resident message carries the light")
    await click("TalkToMaya")
    verify(node("ReadDialogue")!=null,"a direct click starts her conversation")
    await key(KEY_ESCAPE)
    verify(host.campaign.resident_cue("bookseller")=="news","interrupted news remains available")
    await click("TalkToMaya")
    for page in 15:
        if node("ReadDialogue")==null:break
        await click(host.modal.advance_name)
    await settle(.3)
    verify(host.campaign.resident_cue("bookseller")=="" and not node("ShopConversation").visible and node("TalkToMaya").visible,"read news goes quiet and Maya remains approachable")
    verify(not news_lamp.is_visible_in_tree(),"heard news extinguishes the lamp")
    await click("TalkToMaya")
    verify(node("ReadDialogue")!=null,"quiet resident can still speak")
    await key(KEY_ESCAPE)
    verify(j.save() and j.load_journey() and host.campaign.resident_cue("bookseller")=="","save retains the heard observation")
    j.state=fresh.duplicate(true)
    j.state.day=2
    j.state.events.returned_mayor.done=true
    j.state.events.cat_letter.done=true
    j.state.minute=j.progress_minute()
    host.core.state.location="community_center"
    host._world("market")
    await settle(.5)
    var resident:=node("Resident_community")
    verify(is_instance_valid(resident) and resident.foot==host.campaign.resident_foot("community") and resident.foot.x!=3450,"cici visits the market during her errand")
    verify(host.campaign.chess_guest()!="community","a market errand reserves cici away from the chess table")
    j.state.day=1
    j.state.minute=540
    host.campaign.sync_time()
    verify(host.campaign.chess_guest()=="resident" and not host.campaign.resident_present("resident"),"Arthur cannot be at home and at the board")
    var original:int=j.state.minute
    host._process(120.0)
    verify(host.core.state.minute==original and j.state.minute==original,"waiting in the street preserves the story hour")
    for minute in [720,1080,1200]:
        j.state.minute=minute
        host.campaign.sync_time()
        host._post_office_room(0)
        await settle(.4)
        verify(get_nodes_in_group("town_room_light").size()>0,"panorama is lit")
        if minute!=1080:await shot("post-office-%d"%minute)
        host.core.state.location="food_truck"
        host._world("food_truck")
        await settle(.3)
        verify(is_equal_approx(float(host._street_road.atmosphere_material.get_shader_parameter("night_lights")),Light.lamp_level(minute)),"street and room lamps share the checkpoint")
        if minute!=1080:await shot("street-%d"%minute)
        host._open_food_truck_kitchen(true)
        await settle(.4)
        var game=host.modal.kitchen
        for choice:Button in game.modal_body.find_children("*","Button",true,false):
            if choice.text in ["先在厨房练习","Practise first"]:
                choice.pressed.emit()
                break
        await settle(.25)
        var window:=node("TruckWindowPainting")
        verify(window!=null and window.material!=null,"the working truck room has lighting")
        var sky:=TruckArt.sky_layers(minute)
        var blend:=Light.Atmosphere.time_pair(minute)
        verify(sky[0]!=null and sky[1]!=null and is_equal_approx(float(sky[2]),blend.z),"window follows the street sky")
        if minute!=1080:await shot("truck-%d"%minute)
        host._close()
    for place in ["tarot_shop","record_store","postal_loft"]:
        j.state.minute=1200
        host.campaign.sync_time()
        if place=="postal_loft":host.campaign._build_loft()
        else:host._shop_room(place)
        await settle(.35)
        var surfaces:=get_nodes_in_group("town_room_light").filter(func(n):return n.is_visible_in_tree() and host.stage.is_ancestor_of(n))
        verify(not surfaces.is_empty(),place+" paints the nighttime interior")
        for surface:CanvasItem in surfaces:
            verify(is_equal_approx(float(surface.material.get_shader_parameter("lamps")),1.0),place+" keeps the lamps on")
        await shot(place+"-night")
    print("STORY_LIGHT ",checks," checks / ",errors.size()," failures: ",errors)
    quit(1 if not errors.is_empty() else 0)
