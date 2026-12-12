extends "res://tests/five_day_playthrough.gd"
const Transfer=preload("res://scripts/campaign/postal_object_transfer.gd")
var counts:=[0,0]
func run()->void:
    var table:=Control.new()
    root.add_child(table)
    table.size=Vector2(1600,900)
    for i in 2:
        var item:=Transfer.Source.new()
        table.add_child(item)
        item.station=table
        item.size=Vector2(280,140)
        item.position=Vector2(200+350*i,200)
        var face:=Label.new()
        face.name="Face"
        face.text="P"+str(i)
        face.mouse_filter=Control.MOUSE_FILTER_IGNORE
        item.add_child(face)
        item.returned.connect(func():counts[i]+=1)
    await settle()
    if "--sample" in OS.get_cmdline_user_args():
        var intervals:Array[int]=[]
        var last:=Time.get_ticks_usec()
        for frame in 121:
            await RenderingServer.frame_post_draw
            var now:=Time.get_ticks_usec()
            if frame>0:intervals.append(now-last)
            last=now
        intervals.sort()
        print("SAMPLE us median/p95/p99/max ",intervals[59]," ",intervals[113]," ",intervals[118]," ",intervals[119]," memory ",OS.get_static_memory_usage())
    for p:Vector2 in [Vector2(260,240),Vector2(320,240),Vector2(1000,630)]:
        var m:=InputEventMouseMotion.new()
        m.position=root.get_final_transform()*p
        m.global_position=m.position
        m.relative=Vector2(60,0)
        if p.x>260:m.button_mask=MOUSE_BUTTON_MASK_LEFT
        Input.parse_input_event(m)
        await process_frame
        if p.x==260:await press_at(p,true)
    verify(root.gui_is_dragging(),"real viewport drag")
    await press_at(Vector2(1000,630),false)
    await settle()
    print("CANCEL source, neighbor ",counts)
    verify(counts==[1,0],"only active mail returned")
    print("SOURCE CHECK ",checks," failures ",errors)
    quit(0 if errors.is_empty() else 1)

func press_at(point:Vector2,down:bool)->void:
    var e:=InputEventMouseButton.new()
    e.position=root.get_final_transform()*point
    e.global_position=e.position
    e.pressed=down
    e.button_index=MOUSE_BUTTON_LEFT
    Input.parse_input_event(e)
    await process_frame
