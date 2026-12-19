extends SceneTree
var host:Control
var game:Node2D
var out:=OS.get_environment("RESPONSE_QA_OUT")
var failures:Array[String]=[]
var checks:=0
var english:=false
var native:=OS.get_environment("CUT_NATIVE")=="1"
var recorder:=AudioEffectRecord.new()
var entries:Array=[]
var monitor:Node
var finishing:=false
var recording_started_us:=0

func _initialize()->void:
    if out.is_empty():out=OS.get_environment("SHOP_QA_DIR")
    var patch:=OS.get_environment("SHOP_QA_PATCH")
    if not patch.is_empty() and not ProjectSettings.load_resource_pack(patch,true):quit(3);return
    DirAccess.make_dir_recursive_absolute(out)
    english="--english" in OS.get_cmdline_user_args()
    run.call_deferred()

func check(ok:bool,label:String)->void:
    checks+=1
    if not ok:failures.append(label);printerr("MISS ",label)

func mouse(view:Control,p:Vector2,down:bool)->void:
    var e:=InputEventMouseButton.new()
    e.button_index=MOUSE_BUTTON_LEFT;e.pressed=down
    e.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
    e.position=view.container.get_global_transform_with_canvas()*view.viewport.get_final_transform()*p
    e.global_position=e.position
    if down:
        # A real mouse reaches its press location before the down event. This
        # exposes the held-handle/blank-start ambiguity missed by bare clicks.
        var hover:=InputEventMouseMotion.new()
        hover.position=e.position;hover.global_position=e.position
        root.push_input(hover,true)
    root.push_input(e,true)

func click(view:Control,button:Control)->void:
    var p:=button.get_global_transform_with_canvas()*(button.size*.5)
    mouse(view,p,true);await process_frame;mouse(view,p,false)
    await create_timer(.25).timeout

func swipe(view:Control,a:Vector2,b:Vector2,cancel:=false)->void:
    mouse(view,a,true)
    var e:=InputEventMouseButton.new()
    e.button_index=MOUSE_BUTTON_LEFT;e.pressed=false;e.canceled=cancel
    e.position=view.container.get_global_transform_with_canvas()*view.viewport.get_final_transform()*b
    e.global_position=e.position
    root.push_input(e,true)

func snap(name:String)->void:
    await RenderingServer.frame_post_draw
    check(root.get_texture().get_image().save_png(out+"/"+name+".png")==OK,"screenshot "+name)

func run()->void:
    root.mode=Window.MODE_WINDOWED;root.size=Vector2i(960,540) if english and not native else Vector2i(1280,720)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.position=Vector2i(30,40) if native else Vector2i(-9800,-9800);root.unfocusable=not native
    Engine.max_fps=60
    host=load("res://scripts/rebuild/final_playable.gd").new()
    host.allow_display_changes=false;root.add_child(host);host.size=Vector2(1600,900);current_scene=host
    await create_timer(.4).timeout
    host.core.new_game();host.preferences.values.language="en" if english else "zh"
    host.campaign.journey.new_journey()
    host.campaign.journey.state.intro_seen=true
    host.campaign.journey.state.minute=780;host.core.state.minute=780
    host.campaign.journey.state.location="food_truck";host.core.state.location="food_truck"
    host._world("food_truck")
    await create_timer(.3).timeout
    host._open_food_truck_kitchen(true)
    var deadline:=Time.get_ticks_msec()+20000
    while Time.get_ticks_msec()<deadline:
        if is_instance_valid(host.modal) and str(host.modal.name)=="FoodTruckKitchen" and is_instance_valid(host.modal.kitchen.truck_room):break
        await process_frame
    if not is_instance_valid(host.modal):quit(2);return
    var view:Control=host.modal
    game=view.kitchen
    game._start_shift()
    await create_timer(.3).timeout
    if is_instance_valid(game.service):
        game.service.front.hide()
        game.service.phase="board"
        if game.modal.visible:game._close_modal()
    var board:Control=game.board_closeup
    board.enter();await create_timer(.4).timeout
    root.title="Dear Somewhere - Cutting review "+("EN" if english else "ZH")
    AudioServer.add_bus_effect(0,recorder);recorder.set_recording_active(true)
    recording_started_us=Time.get_ticks_usec()
    FileAccess.open(out+"/ready.txt",FileAccess.WRITE).store_string("cutting review")
    if native:
        # Only the isolated location/order is seeded. Selecting and cutting food are OS input.
        monitor=NativeMonitor.new()
        root.add_child(monitor)
        auto_accept_quit=false
        root.close_requested.connect(finish)
        while not FileAccess.file_exists(out+"/stop.txt"):
            await create_timer(.2).timeout
        await finish()
        return
    if OS.get_environment("CUT_QA_CLARITY")=="1":
        await stock_sizes(board)
        await finish()
        return
    var Cutting=load("res://modules/restaurant/domain/cutting_material.gd")
    var expected:={"mushroom":"mushroom","carrot":"root","potato":"root","onion":"crisp","cucumber":"crisp","zucchini":"crisp","tomato":"juicy","lettuce":"leaf","chicken":"protein","tofu":"delicate"}
    for id:String in expected:
        var profile:Dictionary=Cutting.profile(game._definition(id))
        check(profile.kind==expected[id],id+" material profile")
    check(Cutting.profile(game._definition("carrot"),{"softness":.9}).kind=="juicy","cooked root loses brittle snap")
    var hashes:={}
    for bank:String in Cutting.BANKS:
        for path:String in game.world.audio.banks[bank]:
            var stream:AudioStreamWAV=load(path)
            check(stream!=null and stream.mix_rate==48000 and stream.get_length()>.25,"load PCM "+path)
            var digest:=HashingContext.new();digest.start(HashingContext.HASH_SHA256);digest.update(stream.data)
            var hash:=digest.finish().hex_encode()
            check(not hashes.has(hash),"separate contact take "+path);hashes[hash]=true
    for direction:Vector2 in [Vector2.DOWN,Vector2.RIGHT,Vector2(1,1),Vector2(-1,1)]:
        var axis:Vector2=(board.EDGE_TIP-board.EDGE_HEEL).rotated(board.cut_angle(direction)).normalized()
        check(absf(axis.cross(direction.normalized()))<.001,"edge follows actual slice")
        check(absf(angle_difference(board.cut_angle(direction),board.cut_angle(-direction)))<.001,"reverse swipe keeps blade face")
    var materials:Array=["mushroom","carrot","cucumber","tomato","onion"]
    var selected:=OS.get_environment("CUT_QA_MATERIALS")
    if not selected.is_empty():materials=Array(selected.split(","))
    for id:String in materials:
        for body in game.world._foods.get_children():body.queue_free()
        await process_frame;await process_frame
        board.stop_gesture()
        check(game.world.spawn_ingredient(game._definition(id)),"isolated material checkpoint "+id)
        game.prep.place_held()
        await create_timer(.6).timeout
        check(board.visible and board.faces.size()==1,"material checkpoint places one "+id)
        if board.faces.size()!=1:continue
        var body:RigidBody2D=board.faces.values()[0].body
        var center:Vector2=board.project(body.position)
        var mass:float=body.mass
        var before:Dictionary=game.world.audio.last_cut_profile.duplicate(true)
        swipe(view,center+Vector2(0,-300),center+Vector2(0,300))
        await create_timer(.20).timeout
        check(board.faces.size()==1 and not board._armed and game.world.audio.last_cut_profile==before,"starting on bare wood cannot cut "+id)
        var grip:Vector2=board.handle_point()
        if id=="mushroom":
            var parked:Transform2D=board._knife_pose()
            var edge_length:float=(parked*board.EDGE_HEEL).distance_to(parked*board.EDGE_TIP)
            check(edge_length>392 and edge_length<395,"knife scaled uniformly at grip")
            check(board.get_rect().grow(-40).has_point(parked*board.EDGE_TIP),"resting tip clears screen edge")
            check((parked*board.EDGE_TIP).x>board.BOARD_AREA.end.x,"parked blade clears the board")
            check(grip.distance_to(Vector2(1448.46,597))<.2 and board._handle_hit(grip),"fixed grip")
            check(not board._handle_hit(parked*board.EDGE_TIP),"tip cannot pick up the knife")
            await snap("knife-rest")
        mouse(view,grip,true);await process_frame;mouse(view,grip,false)
        await create_timer(.12).timeout
        check(board._armed,"take handle persists after release "+id)
        swipe(view,center+Vector2(0,-220),center+Vector2(0,220),true)
        await create_timer(.1).timeout
        check(board.faces.size()==1 and not board._armed and game.world.audio.last_cut_profile==before,"cancel puts knife down without a cut")
        grip=board.handle_point()
        mouse(view,grip,true);await process_frame;mouse(view,grip,false)
        await create_timer(.12).timeout
        swipe(view,center+Vector2(-240,-240),center+Vector2(-170,-240))
        await create_timer(.1).timeout
        check(board.faces.size()==1,"empty board swipe does not slice")
        var intended:=Vector2.UP
        if id=="carrot":
            var put:=InputEventMouseButton.new()
            put.button_index=MOUSE_BUTTON_RIGHT;put.pressed=true
            put.position=view.container.get_global_transform_with_canvas()*view.viewport.get_final_transform()*center
            put.global_position=put.position;root.push_input(put,true)
            await process_frame
            put=put.duplicate();put.pressed=false;root.push_input(put,true)
            await process_frame
            grip=board.handle_point()
            mouse(view,grip,true)
            await process_frame
            intended=board._knife_pose().basis_xform(board.EDGE_TIP-board.EDGE_HEEL).normalized()
            var target:Vector2=center-board._knife_pose().basis_xform(board.EDGE_CENTRE-board.GRIP)
            mouse(view,target,false)
        else:swipe(view,center+Vector2(0,-220),center+Vector2(0,220))
        # The immediate post-draw captures real contact, not a forced pose.
        await snap(id+"-contact")
        # A down/up-only swipe can turn 90 degrees in one input frame.
        # Check its cutting direction now, then the painted edge at rest.
        var requested:Vector2=(board.EDGE_TIP-board.EDGE_HEEL).rotated(board._travel_angle).normalized()
        check(requested.dot(intended)>.99 if id=="carrot" else absf(requested.dot(intended))>.99,"immediate cut axis "+id)
        # Saving the contact PNG may stall the next frame. Budget 140 ms
        # of visible motion, with the same long-frame limit as the wrist.
        var drawn:=0.0
        var draws:=0
        var started:=Time.get_ticks_usec()
        var last_draw:=started
        while board._turning and drawn<.14 and draws<16:
            await RenderingServer.frame_post_draw
            var now:=Time.get_ticks_usec()
            drawn+=minf(float(now-last_draw)*.000001,1.0/24.0)
            last_draw=now
            draws+=1
        print("CUT_DRAW ",id," frames=",draws," drawn=",drawn," us=",Time.get_ticks_usec()-started)
        check(not board._turning,"visible cut reaches requested angle "+id)
        var axis:Vector2=board._knife_pose().basis_xform(board.EDGE_TIP-board.EDGE_HEEL).normalized()
        check(axis.dot(intended)>.99 if id=="carrot" else absf(axis.dot(intended))>.99,"knife edge points through "+id)
        await create_timer(.28).timeout
        await snap(id+"-cut")
        check(board.faces.size()==2 and board._armed,"real split retains held knife "+id)
        # A held tool may cover the fresh cut. Put it down through player input
        # for a clear material view; do not hide or reposition it for the shot.
        var rest:=InputEventMouseButton.new()
        rest.button_index=MOUSE_BUTTON_RIGHT
        rest.pressed=true
        rest.position=view.container.get_global_transform_with_canvas()*view.viewport.get_final_transform()*center
        rest.global_position=rest.position
        root.push_input(rest,true)
        await process_frame
        rest=rest.duplicate();rest.pressed=false
        root.push_input(rest,true)
        await create_timer(.16).timeout
        check(not board._armed,"put down real knife "+id)
        await create_timer(1.7).timeout
        check(board.hint.text.begins_with("Ready for the pan." if english else "切好了，可以下锅"),"parked cut pieces advertise the next cooking step "+id)
        await snap(id+"-section")
        var total:=0.0
        var side_area:=0.0
        for face in board.faces.values():
            total+=face.body.mass
            var art:Node=face.body.get_node("FoodArt")
            check(face.art._sections_ready and face.shadow._sections_ready,"board and shadow have cut sections "+id)
            check(face.art._sections.size()==art._sections.size() and face.shadow._sections.size()==art._sections.size(),"matching cut intervals "+id)
            check(not is_same(face.art._sections,art._sections) and not is_same(face.art._sections,face.shadow._sections),"independent rim state "+id)
            var sprites=load("res://modules/restaurant/assets/sprite_library.gd")
            if id in sprites.PAINT_WINDOWS:
                var mask:Texture2D=sprites.food(id)
                check(art._skin.texture!=mask and art._skin.texture==sprites.surface_paint(id,mask),"cut retains the original sheet detail "+id)
                check(face.art._skin.texture==art._skin.texture,"board and world share the cut paint "+id)
            check(art.has_method("volume_surfaces"),"cut owns material cross-section geometry "+id)
            check(art.get_node_or_null("FoodVolume")!=null,"side wall sits below original skin "+id)
            for section:Dictionary in art.volume_surfaces():
                side_area+=absf((section.b-section.a).cross(section.down))
                var boundary:PackedVector2Array=section.get("polygon",PackedVector2Array())
                check(boundary.size()>=8 and boundary[0].is_equal_approx(section.a) and boundary[section.rim_end].is_equal_approx(section.b),"rounded section meets original cut without end spurs "+id)
            for plane:Polygon2D in art.get_node("FoodVolume").get_children():
                if not plane.visible or plane.texture==null or plane.uv.size()<3:continue
                var texture_height:=0.0
                for uv_point:Vector2 in plane.uv:texture_height=maxf(texture_height,uv_point.y-plane.uv[0].y)
                var volume:Dictionary=art.volume_surfaces()[plane.get_index()]
                var edge:Vector2=plane.polygon[volume.rim_end]-plane.polygon[0]
                var material_height:float=volume.depth
                var along_density:float=absf(plane.uv[volume.rim_end].x-plane.uv[0].x)/maxf(edge.length(),.001)
                # Compare the two material axes. Do not squash a full seeded
                # texture into a thin edge; the projected wall may foreshorten.
                var side_density:float=texture_height/maxf(material_height,.001)
                check(side_density/ maxf(along_density,.001)<3.0,"interior is sampled as material, not flattened whole food "+id)
        check(absf(total-mass)<.00001,"mass conserved "+id)
        check(side_area>1.0,"finite visible cross-section "+id)
        check(game.world.audio.last_cut_profile.get("ingredient","")==id,"cut cue belongs to real contact "+id)
        entries.append({"ingredient":id,"profile":game.world.audio.last_cut_profile.duplicate(),"milliseconds":Time.get_ticks_msec()})
        if id=="mushroom":
            board.leave();await create_timer(.24).timeout;await snap("mushroom-normal-view")
            board.enter();await create_timer(.24).timeout
    await blade_end_contact(view,board)
    await stock_sizes(board)
    await full_board(view,board,["tomato","mushroom","carrot"],"basket-board")
    await full_board(view,board,["tomato","onion","mushroom","potato","carrot","cucumber"],"full-board")
    await finish()

# Measure both flanks away from the stem, specular flecks and bottom fold.
# With the black-backed source a few columns used to be almost black even
# when the sample was opaque. Keep the darker side of the fruit darker.
func pepper_edge(paint:Image)->void:
    var darkest:=255
    var left:=0
    var right:=0
    var count:=0
    for y in range(60,112):
        var a:=0
        var b:=paint.get_width()-1
        while a<b and paint.get_pixel(a,y).a<.5:a+=1
        while b>a and paint.get_pixel(b,y).a<.5:b-=1
        if b-a<90:continue
        var l:=paint.get_pixel(a,y).r8
        var r:=paint.get_pixel(b,y).r8
        darkest=mini(darkest,mini(l,r))
        left+=l;right+=r;count+=1
    print("PEPPER_EDGE ",count," rows, min red ",darkest,", mean left/right ",left/maxf(1,count)," ",right/maxf(1,count))
    check(count==52,"orange pepper silhouette remains full")
    check(darkest>=130,"no dark backing on either exposed flank")
    check(left>right and right>count*150,"orange pepper retains the red shaded flank")
    check(paint.get_pixel(90,10).g>paint.get_pixel(90,10).r,"green pepper stem retained")

# Check the lens against the art the counter actually unpacks. Bottles go to
# the seasoning rack and the cupboard props are outside this ingredient pass.
func stock_sizes(board:Control)->void:
    board.stop_gesture()
    var basket=load("res://modules/restaurant/ui/truck_basket.gd")
    var inspected:=0
    for item in game.session.active_ingredients():
        var id:String=item.id
        if id in basket.SHELF or not game.world.get_dispense_mode(item).is_empty():continue
        for old in game.world._foods.get_children():old.queue_free()
        await process_frame
        if not game.world.spawn_ingredient(item):
            check(false,"unpack "+id)
            continue
        if game.truck_room.buttons.has(id):
            game.world.fit_stock_ingredient(game.truck_room.stock_paint(id))
        game.prep.place_held()
        await process_frame
        await RenderingServer.frame_post_draw
        if board.faces.size()!=1:
            check(false,"one item on the board "+id)
            continue
        var face:Dictionary=board.faces.values()[0]
        var source:Node2D=face.body.get_node("FoodArt")
        var sx:float=face.art.transform.x.length()/source.transform.x.length()
        var sy:float=face.art.transform.y.length()/source.transform.y.length()
        var inside:=true
        for v in face.outline:
            if not board.BOARD_AREA.has_point(v):inside=false
        check(face.body.get_meta("id")==id and inside,"whole contour fits "+id)
        check(is_equal_approx(sx,sy) and sx>3.08,"larger without distortion "+id)
        print("STOCK_SIZE ",id," ",sx," ",sy)
        if OS.get_environment("CUT_QA_CLARITY")=="1":
            # Wait for the landing bounce so the two captures align.
            await create_timer(.42).timeout
            var library=load("res://modules/restaurant/assets/sprite_library.gd")
            var paint:Texture2D=library.food(library.art_id(face.art.definition))
            var detail:Texture2D=library.surface_paint(library.art_id(face.art.definition),paint)
            var dim:=detail.get_size()
            if id in library.PAINT_WINDOWS:
                check(dim.x>=paint.get_width()*1.8 and dim.y>=paint.get_height()*1.8,"native paint present "+id)
                check(detail==library.surface_paint(id,paint),"whole and cut paint share the cached crop "+id)
                var pixels:=detail.get_image()
                if id=="bell_pepper_orange":pepper_edge(pixels)
                check(pixels.has_mipmaps() and pixels.get_pixel(0,0).a==0.0,"transparent margins and mip levels "+id)
            var span:Vector2=library.fit(paint,Vector2.ZERO,Vector2(78,78)).size
            var drawn:Vector2=span*face.art.global_transform.get_scale().abs()
            var magnification:=maxf(drawn.x/dim.x,drawn.y/dim.y)
            print("NEAR ",id," ",dim," ",drawn," ",magnification)
            await snap("board-"+id)
        inspected+=1
    check(inspected>=basket.FIRST.size(),"at least the first fridge shelf was measured")

func full_board(view:Control,board:Control,ids:Array,tag:String)->void:
    for body in game.world._foods.get_children():body.queue_free()
    await process_frame;await process_frame
    board.stop_gesture()
    for id in ids:
        check(game.world.spawn_ingredient(game._definition(id)),"stock "+id)
        if game.truck_room.buttons.has(id):
            game.world.fit_stock_ingredient(game.truck_room.stock_paint(id))
        game.prep.place_held()
    await create_timer(.65).timeout
    await snap(tag)
    print("BOARD_LOAD ",tag," scale ",board._zoom)
    if ids.size()==3:check(board._zoom>3.08,"larger food with a full basket")
    check(board.faces.size()==ids.size(),"all selected ingredients visible "+tag)
    var bounds:Array[Rect2]=[]
    var positions:Dictionary={}
    var target:=Vector2.ZERO
    for face in board.faces.values():
        var body:RigidBody2D=face.body
        var id:String=body.get_meta("id")
        var box:=Rect2(face.outline[0],Vector2.ZERO)
        for v in face.outline:box=box.expand(v)
        check(board.BOARD_AREA.encloses(box),"inside wood "+id)
        for previous in bounds:check(not previous.intersects(box),"separate whole ingredients "+id)
        bounds.append(box)
        positions[id]=face.art.position
        if id=="tomato":target=board.project(body.position,body)
    # The parked handle is close enough to a full board that the lifted edge
    # passes over a cucumber. Exercise press, small jitter and a real carry.
    var before:Dictionary=game.world.audio.last_cut_profile.duplicate(true)
    for delta in [Vector2.ZERO,Vector2(1,0),Vector2(-2,2),Vector2(-160,-515)]:
        var handle:Vector2=board.handle_point()
        mouse(view,handle,true);await process_frame
        check(board._armed and board.faces.size()==ids.size(),"lifting is not a cut "+tag)
        if delta!=Vector2.ZERO:
            var move:=InputEventMouseMotion.new()
            move.position=view.container.get_global_transform_with_canvas()*view.viewport.get_final_transform()*(handle+delta)
            move.global_position=move.position
            move.button_mask=MOUSE_BUTTON_MASK_LEFT
            root.push_input(move,true)
            await process_frame
        mouse(view,handle+delta,false)
        await process_frame;await process_frame
        check(board._armed and not board._grip_mode and board.faces.size()==ids.size(),"lift or carry clear "+str(delta))
        check(game.world.audio.last_cut_profile==before,"lifting never plays a cut "+str(delta))
        if delta==Vector2(-160,-515):
            check(board.handle_point().distance_to(handle)>200,"blade follows after leaving the grip area")
        var rest:=InputEventMouseButton.new()
        rest.button_index=MOUSE_BUTTON_RIGHT;rest.pressed=true
        rest.position=view.container.get_global_transform_with_canvas()*view.viewport.get_final_transform()*handle
        rest.global_position=rest.position
        root.push_input(rest,true)
        await process_frame
        rest=rest.duplicate();rest.pressed=false
        root.push_input(rest,true)
        await process_frame
    var parked:Vector2=board.handle_point()
    mouse(view,parked,true);await process_frame
    if ids.size()==3:
        mouse(view,parked,false);await process_frame
        mouse(view,target,true);await process_frame;mouse(view,target,false)
    else:
        # Single fast drag, no intermediate move. Use the in-hand blade pose.
        var drop:Vector2=target-board._knife_pose().basis_xform(board.EDGE_CENTRE-board.GRIP)
        # Use the heel over the bottom row when centring the whole
        # blade would put the hand outside the window.
        drop.y=minf(drop.y,board.size.y-16)
        var edge_at_drop:Vector2=drop+board._knife_pose().basis_xform(board.EDGE_CENTRE-board.GRIP)
        var bearing:Vector2=board._knife_pose().basis_xform(board.EDGE_TIP-board.EDGE_HEEL).normalized()
        var half:float=board.EDGE_TIP.distance_to(board.EDGE_HEEL)*board.KNIFE_SCALE*.5
        var heel:Vector2=edge_at_drop-bearing*half
        var tip:Vector2=edge_at_drop+bearing*half
        var hit:Vector2=Geometry2D.get_closest_point_to_segment(target,heel,tip)
        for face in board.faces.values():
            if face.body.get_meta("id")=="tomato":
                var chord:PackedVector2Array=game.world._knife_chord(face.body,board.unproject(heel,face.body),board.unproject(tip,face.body))
                print("LOW_ROW target=",target," drop=",drop," heel=",heel," tip=",tip," chord=",chord)
                check(chord.size()==2,"both edges of the lower tomato are under real steel")
        check(board.size.y>drop.y and hit.distance_to(target)<8 and board._food_hit(hit),"lower row reachable with the visible blade")
        mouse(view,drop,false)
    await create_timer(.55).timeout
    var pieces:=0
    for face in board.faces.values():
        var id:String=face.body.get_meta("id")
        if id=="tomato" and face.body.get_meta("cut",false):pieces+=1
        elif id!="tomato":check(face.art.position.distance_to(positions[id])<1,"neighbour remains still "+id)
    check(pieces==2 and board.faces.size()==ids.size()+1,"only the touched tomato was cut")
    await snap(tag+"-cut")

func blade_end_contact(view:Control,board:Control)->void:
    for body in game.world._foods.get_children():body.queue_free()
    await process_frame;await process_frame
    board.stop_gesture()
    check(game.world.spawn_ingredient(game._definition("mushroom")),"finite blade mushroom checkpoint")
    game.prep.place_held()
    await create_timer(.6).timeout
    if not check_and_one(board):return
    var body:RigidBody2D=board.faces.values()[0].body
    var center:Vector2=board.project(body.position)
    var grip:Vector2=board.handle_point()
    mouse(view,grip,true);await process_frame
    var pose:Transform2D=board._knife_pose()
    var axis:Vector2=(pose*board.EDGE_TIP-pose*board.EDGE_HEEL).normalized()
    var half:float=(pose*board.EDGE_TIP).distance_to(pose*board.EDGE_HEEL)*.5
    var best:PackedVector2Array=PackedVector2Array()
    var widest:=0.0
    for y in range(-160,161,8):
        var p:Vector2=center+axis.orthogonal()*y
        var chord:PackedVector2Array=game.world._knife_chord(body,board.unproject(p-axis*800),board.unproject(p+axis*800))
        if chord.is_empty():continue
        var a:Vector2=board.project(game.world.to_local(chord[0]))
        var b:Vector2=board.project(game.world.to_local(chord[1]))
        var span:=a.distance_to(b)
        if span>widest and span<half-22 and board._food_hit((a+b)*.5):
            widest=span;best=PackedVector2Array([a,b])
    check(not best.is_empty(),"visible food fits near the finite blade end")
    if best.is_empty():return
    var contact:Vector2=best[1]+axis*10
    check(not board._food_hit(contact),"blade midpoint is outside visible food in regression")
    var target:Vector2=contact-pose.basis_xform(board.EDGE_CENTRE-board.GRIP)
    mouse(view,target,false)
    await process_frame
    check(board.handle_point().distance_to(target)<13,"tip contact keeps the actual hand on the handle")
    var adjust:=InputEventMouseMotion.new()
    adjust.position=view.container.get_global_transform_with_canvas()*view.viewport.get_final_transform()*(target+Vector2(2,0))
    adjust.global_position=adjust.position
    root.push_input(adjust,true)
    await process_frame
    check(board.handle_point().distance_to(target)<13,"two-pixel correction after dropping keeps grip steady")
    await create_timer(.45).timeout
    check(board.faces.size()==2,"full finite edge cuts when only its end crosses food")
    var rest:=InputEventMouseButton.new()
    rest.button_index=MOUSE_BUTTON_RIGHT;rest.pressed=true
    rest.position=view.container.get_global_transform_with_canvas()*view.viewport.get_final_transform()*center
    rest.global_position=rest.position;root.push_input(rest,true)
    await process_frame
    rest=rest.duplicate();rest.pressed=false;root.push_input(rest,true)
    await create_timer(1.8).timeout
    await snap("mushroom-blade-end-section")

func check_and_one(board:Control)->bool:
    var one:bool=board.faces.size()==1
    check(one,"finite blade starts from one whole ingredient")
    return one

func finish()->void:
    if finishing:return
    finishing=true
    recorder.set_recording_active(false)
    var clip:=recorder.get_recording()
    if clip!=null:clip.save_to_wav(out+"/cutting-mix.wav")
    if is_instance_valid(monitor):
        FileAccess.open(out+"/native-input.json",FileAccess.WRITE).store_string(JSON.stringify(monitor.entries,"  "))
    FileAccess.open(out+"/report.json",FileAccess.WRITE).store_string(JSON.stringify({"recording_started_us":recording_started_us,"checks":checks,"failures":failures,"native_seed_only":native,"language":"en" if english else "zh","contacts":entries},"  "))
    print("CUTTING_RESULT ",checks," ",failures)
    quit(0 if failures.is_empty() else 1)

class NativeMonitor extends Node:
    var entries:Array=[]
    func _input(event:InputEvent)->void:
        if event is InputEventMouseButton:
            entries.append({"kind":"pointer","position":str(event.position),"down":event.pressed,"button":event.button_index,"time_us":Time.get_ticks_usec()})
        elif event is InputEventMouseMotion and event.button_mask&MOUSE_BUTTON_MASK_LEFT:
            entries.append({"kind":"drag","position":str(event.position),"time_us":Time.get_ticks_usec()})
        elif event is InputEventKey and not event.echo:
            entries.append({"kind":"key","code":event.keycode,"down":event.pressed,"time_us":Time.get_ticks_usec()})
