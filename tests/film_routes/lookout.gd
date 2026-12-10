extends RefCounted
## Any daytime after the opening. Start on the street or in the post office,
## with the map and bag available and a film profile with no photo filters.
## Ends back on the lookout street, with all three celestial prints in the bag.
const Photos = preload("camera.gd")
const TARGETS := ["pillars","eta_carinae","crab"]

static func aim(d, id:String)->bool:
    if not await d.click("FindStarChart"):return false
    var row:="ChooseNebula_"+id
    for page in 32:
        if Photos.visible(d,row):break
        var prev:Button=d.node("PreviousStarChart")
        if not is_instance_valid(prev) or prev.disabled:return Photos.expect(false,"target not found on first chart page: "+id)
        if not await d.click("PreviousStarChart"):return false
    if not await d.click(row):return false
    var view:Control=d.node("TelescopeObservation")
    return Photos.expect(is_instance_valid(view) and view.entries[view.selected].id==id,"chart did not set "+id)

static func fly(d, view:Control, id:String)->bool:
    var start:float=view.station
    var forward:=InputEventKey.new()
    forward.keycode=KEY_W
    forward.physical_keycode=KEY_W
    forward.pressed=true
    d.root.push_input(forward)
    await d.settle(1.9)
    var stop:=forward.duplicate() as InputEventKey
    stop.pressed=false
    d.root.push_input(stop)
    if not await Photos.wait_until(d,func():return view.station>start+.5,"view did not move into "+id):return false
    await d.settle(.55)
    await Photos.record(d,"film-nebula-"+id+"-travel")
    if not await look_around(d,view):return false
    if not await d.click("ExplainNebula"):return false
    var note:RichTextLabel=d.node("NebulaStory")
    var key:="fact_en" if d.host.preferences.values.language=="en" else "fact_zh"
    if not Photos.expect(is_instance_valid(note) and not note.text.is_empty() and str(view.entries[view.selected][key]) in note.text,"wrong explanation for "+id):return false
    await Photos.record(d,"film-nebula-"+id+"-explanation")
    await d.settle(1.45)
    return await d.click("CloseNebulaExplanation")

static func look_around(d, view:Control)->bool:
    var yaw:float=view.yaw
    var transform:Transform2D=d.root.get_final_transform()
    var start:=Vector2(493,438)
    var end:=start+Vector2(58,14)
    var press:=InputEventMouseButton.new()
    press.position=transform*start
    press.global_position=press.position
    press.button_index=MOUSE_BUTTON_LEFT
    press.pressed=true
    var hover:=InputEventMouseMotion.new()
    hover.position=press.position
    hover.global_position=hover.position
    d.root.push_input(hover,true)
    await d.root.get_tree().process_frame
    d.root.push_input(press,true)
    var previous:=press.position
    for step in range(1,9):
        var motion:=InputEventMouseMotion.new()
        motion.position=transform*start.lerp(end,float(step)/8)
        motion.global_position=motion.position
        motion.relative=motion.position-previous
        motion.button_mask=MOUSE_BUTTON_MASK_LEFT
        previous=motion.position
        d.root.push_input(motion,true)
        await d.settle(.045)
    var release:=press.duplicate() as InputEventMouseButton
    release.pressed=false
    release.position=previous
    release.global_position=previous
    d.root.push_input(release,true)
    await d.settle(.25)
    return Photos.expect(absf(angle_difference(yaw,view.yaw))>.05,"drag did not change the sky angle")

static func play(d)->bool:
    if not await d.travel("lookout"):return false
    var street:Control=d.host.stage
    if not await d.click("TelescopeLens"):return false
    if not await Photos.wait_until(d,func():return Photos.visible(d,"TelescopeObservation"),"could not enter the lookout telescope",18):return false
    var view:Control=d.node("TelescopeObservation")
    var lens_foot:Vector2=d.host.walker.foot
    var files:Array[String]=[]
    for id:String in TARGETS:
        if not await aim(d,id) or not await fly(d,view,id):return false
        var path:=await Photos.take(d,true)
        if path.is_empty():return false
        var metadata:=Photos.Camera.photo_metadata(path)
        if not Photos.expect(metadata.get("telescope",false) and metadata.get("object","")==id and is_equal_approx(float(metadata.get("station",-999.0)),view.station) and not str(metadata.get("credit","")).is_empty(),"print does not record telescope position, target and credit for "+id):return false
        var photo:=Image.load_from_file(path)
        if not Photos.expect(not photo.is_empty() and photo.get_size()==Vector2i(3840,2160),"telescope print is not a 4K landscape for "+id):return false
        photo=null
        if not await Photos.close_camera(d,false):return false
        if not Photos.expect(d.node("TelescopeObservation")==view,"closing camera did not return to the same sky"):return false
        files.append(path)
    if not await d.click("LeaveTelescope"):return false
    if not await Photos.wait_until(d,func():return d.host.view=="world" and d.node("TelescopeObservation")==null,"telescope did not return to the lookout street"):return false
    for index in range(files.size()-1,-1,-1):
        if not await Photos.reopen_from_bag(d,files[index]):return false
        await Photos.record(d,"film-nebula-"+TARGETS[index]+"-reopened")
        await d.settle(.8)
        if not await d.click("BackToCamera"):return false
        if not await d.click("CloseBag"):return false
    if not await Photos.wait_until(d,func():return not is_instance_valid(d.host.modal),"the final photo bag did not close"):return false
    return Photos.expect(d.host.view=="world" and d.host.stage==street and d.host.walker.manual_enabled and d.host.walker.foot.distance_to(lens_foot)<1.0,"lookout did not return Anne to the same spot with movement restored")
