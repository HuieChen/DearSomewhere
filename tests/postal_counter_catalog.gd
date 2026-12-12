extends "res://tests/five_day_playthrough.gd"
## Render the incoming pile for each day and compare both sides of every registered cutout.
const Mail=preload("res://scripts/campaign/authored_mail.gd")
const Daily=preload("res://scripts/campaign/daily_mail_desk.gd")
func run() -> void:
    root.unfocusable=true
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.content_scale_size=Vector2i(1600,900)
    root.size=Vector2i(1920,1080)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    host.core.new_game()
    var j=host.campaign.journey
    j.path="user://qa/projection-audit.json"
    j.new_journey()
    for day in range(1,6):
        j.state.day=day
        j.state.intro_seen=true
        j.state.briefings={str(day):true}
        host._post_office_room(0)
        await settle(.85)
        var bar=host.find_child("AuthoredQuickbar",true,false)
        var last_x:float=-1
        for id in ["map","book","bag","camera","recorder","settings"]:
            var tool:Control=bar.buttons[id]
            if not tool.is_visible_in_tree():
                verify(id=="book","only the unearned notebook can be absent")
                continue
            verify(tool.position.x>last_x,"logical and visual tool order: "+id)
            last_x=tool.position.x
        var letters=host.find_children("DeskLetter_*","Button",true,false)
        verify(letters.size()==Daily.BATCHES[day-1].size(),"every incoming letter mounted on day "+str(day))
        for letter in letters:
            verify(letter.footprint.size()==4 and absf(Geometry2D.triangulate_polygon(letter.footprint).size())==6 and letter._has_point(letter.size*.5),"fitted physical paper and hit outline on "+letter.name)
        await shot("counter-day-"+str(day))
    var stage:=ColorRect.new()
    stage.size=Vector2(1600,900);stage.z_index=2048;host.add_child(stage)
    for dark in [false,true]:
        stage.color=Color("68452f") if not dark else Color("29434d")
        var i:=0
        for role:String in Mail.CATALOG.data:
            var slot:=i%6
            var item=Mail.place(stage,role,Rect2(12+(slot%3)*529,10+(slot/3)*445,504,415))
            if role=="music_open":
                verify(item is Mail.MusicPopUp and item.opening==1.0,"spread card uses the hinged illustration")
            else:
                var surface=item.get_child(0) if item.get_child_count()>0 else null
                verify(surface!=null and surface.texture!=null and surface.material!=null,role+" loads with filtered edges")
            i+=1
            if i%6==0 or i==Mail.CATALOG.data.size():
                await shot(("dark" if dark else "wood")+"-"+str(i))
                for child in stage.get_children():child.queue_free()
                await process_frame
    print("ART_COUNTER checks=",checks," failures=",errors.size())
    host.sound.shutdown()
    host.queue_free()
    await process_frame
    quit(0 if errors.is_empty() else 1)
