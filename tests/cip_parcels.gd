extends "res://tests/choice_branches.gd"
const Job=preload("res://scripts/campaign/parcel_puzzles.gd")

func geometry()->void:
    var sum:=0.0
    for i in 20:
        var p:=Job.shape(i)
        sum+=Job.area(p)
        verify(not Geometry2D.triangulate_polygon(p).is_empty(),"valid mask "+str(i))
        for prev in i:
            for overlap in Geometry2D.intersect_polygons(p,Job.shape(prev)):
                verify(Job.area(overlap)<.2,"no overlap")
    verify(absf(sum-Job.SIZE.x*Job.SIZE.y)<1,"complete rectangle")
    for n in 64:
        var puzzle:=Job.new()
        puzzle.tray=Rect2(117,159,680,544)
        puzzle.photo=true
        puzzle.number=n
        puzzle.generate()
        verify(not puzzle.fits(),"scrambled seed "+str(n))
        var original:=puzzle.snapshot()
        puzzle.restore(JSON.parse_string(JSON.stringify(original,"",false)))
        verify(puzzle.snapshot()==original,"exact seeded piece positions after reload "+str(n))
        for i in 20:
            for pt in puzzle.polygon(i):
                if not puzzle.tray.grow(.1).has_point(pt):verify(false,"outside lid "+str(n))
            puzzle.tiles[i].lean=0
            puzzle.tiles[i].angle=0
            puzzle.tiles[i].p=Vector2(836,159)+puzzle.pivot[i]
            puzzle.snap(i)
        verify(not puzzle.fits() and puzzle.members(0).size()==1,"right side never auto-solves")
        for i in 20:
            puzzle.tiles[i].p=puzzle.tray.position+puzzle.pivot[i]+Vector2(-6,9)
            puzzle.snap(i)
        verify(puzzle.fits() and puzzle.members(0).size()==20,"restore inside box")
        puzzle.free()
    var wood:=Job.new()
    wood.number=2026
    wood.tray=Rect2(139,167,544,544)
    wood.generate()
    sum=0
    for i in 7:
        for j in i:
            verify(Geometry2D.intersect_polygons(wood.polygon(i),wood.polygon(j)).is_empty(),"initial separation %d %d"%[i,j])
    for i in 7:
        sum+=Job.area(wood.shapes[i])
        wood.tiles[i].p=wood.tray.position+wood.pivot[i]
        wood.tiles[i].angle=0
        wood.tiles[i].flip=false
    verify(absf(sum-wood.tray.get_area())<.1 and wood.fits(),"seven pieces fill box")
    for i in 7:
        wood.tiles[i].p=wood.tray.get_center()+(wood.tiles[i].p-wood.tray.get_center()).rotated(PI*.5)
        wood.tiles[i].angle=2
    verify(wood.fits(),"second legal arrangement")
    for i in 7:
        var point:Vector2=wood.tiles[i].p
        for d in [Vector2(11,-4),Vector2(-8,12),Vector2(6,5)]:
            wood.tiles[i].p=point+d
            wood.snap(i)
            verify(wood.tiles[i].p.distance_to(point)<.2,"seat rotated wood on the edge "+str(i))
            wood.tiles[i].p=point
    var other:Vector2=wood.tiles[1].p
    wood.tiles[1].p=wood.tiles[0].p
    verify(wood.wood_rest(1)==Vector2.INF,"never magnetise over an occupied space")
    wood.tiles[1].p=other
    wood.tiles[0].p+=Vector2.ONE*30
    verify(not wood.fits(),"outside")
    wood.tiles[1].p=wood.tiles[2].p
    verify(not wood.fits(),"overlap")
    wood.free()

func run()->void:
    geometry()
    if "--logic" in OS.get_cmdline_user_args():
        print("GEOMETRY ",checks," ",errors)
        quit(int(not errors.is_empty()))
        return
    root.unfocusable=true
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    english="--english" in OS.get_cmdline_user_args()
    en_locale="en" if english else "zh"
    root.size=Vector2i(1280,720) if english else Vector2i(1920,1080)
    DirAccess.make_dir_recursive_absolute(evidence)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    host.core.save_path="user://qa/cip/p-world.json"
    host.preferences.path="user://qa/cip/p-prefs.json"
    host.preferences.values.language=en_locale
    journey=host.campaign.journey
    journey.path="user://qa/cip/parcels.json"
    var recipient:="Star South" if english else "南星"
    for photo in [false,true]:
        var tag:=("photo-" if photo else "wood-")+en_locale
        await start_route("dog_gift" if photo else "solmere",0 if photo else 2,5 if photo else 4)
        var token:String=journey.token()
        host._post_office_room(1)
        await settle(.5)
        await shot("room-"+tag)
        if not await click("ParcelJob"):break
        await settle(.6)
        var box:Job=node("PackingPuzzle")
        if not verify(box!=null,"reach "+tag):break
        var counter:=box.get_node_or_null("PostalCounter") as TextureRect
        if not verify(counter!=null and counter.texture==Job.Desk.COUNTER,"regular sorting counter "+tag):break
        verify(counter.get_global_rect()==Rect2(0,0,1600,900) and counter.stretch_mode==TextureRect.STRETCH_KEEP_ASPECT_COVERED,"same camera as incoming letters")
        verify(counter.is_in_group("town_room_light") and counter.get_meta("light_target")==int(host.core.state.minute),"counter follows office daylight")
        verify(journey.state.get(box.key(),{}).get("seed")==box.number,"seed saved before first move")
        if photo:
            verify(not box.inscription.text.contains(recipient) and node("PresentPuzzle")==null,"no recipient or handoff before assembling the address")
            for i in box.tiles.size():
                verify(not box.polygon(i).is_empty() and Array(box.polygon(i)).all(func(v):return box.tray.grow(.1).has_point(v)),"piece under lid")
        await shot("start-"+tag)
        if photo:
            var middle:Vector2=box.table.get_global_transform()*box.tray.get_center()
            verify(middle.distance_to(Vector2(800,476))<1.0 and not box.notice.visible,"closed case at the first letter position")
            if english:await click_at(middle)
            else:await click("BoxLid")
        else:await click("BoxLid")
        await settle(.34)
        await shot("loose-"+tag)
        if not verify(box.phase=="play","lid "+tag):break
        var desk:=box.table.get_global_transform()
        var rim:=desk*box.tray.grow(19)
        verify(rim.position.x>=145 and rim.position.y>=201 and rim.end.y<box.notice.position.y,"tray clears the parcel, window and actions")
        verify(not rim.intersects(box.inscription.get_global_rect()) and not rim.intersects(box.clue.get_global_rect()),"unobstructed box "+tag)
        verify(box.inscription.position.x>=270 and box.inscription.get_rect().end.x<=1020 and box.inscription.get_visible_line_count()==box.inscription.get_line_count(),"heading stays on dark wood and clears the hint")
        if photo:
            var lid:=desk*Rect2(Vector2(836,159),Job.SIZE).grow(10)
            verify(lid.position.y>=201 and lid.end.x<=Job.Desk.MAIL_SURFACE.end.x and not lid.intersects(rim),"lid clears the telephone and the box")
        await click("BoxLid")
        verify(box.phase=="play","reject incomplete")
        if photo:verify(not (box.inscription.text+box.notice.text).contains(recipient),"an incomplete address stays unread")
        var last:int=box.stack.back()
        var spot:Vector2=box.tiles[last].p
        await slide_on_desk(desk*spot,desk*Vector2(1070,341))
        verify(box.picked==last and box.tiles[last].p.distance_to(spot)>5,"drag")
        var unassisted:=box.snapshot()
        for level in range(1,5):
            await click("EdgeHint")
            verify(box.hint_level==level and box.snapshot()==unassisted,"clues never move a piece")
        await shot("hint-"+tag)
        await click("EdgeHint")
        await key(KEY_R)
        if not photo:await key(KEY_F)
        var snap:=box.snapshot()
        await key(KEY_ESCAPE)
        await settle(.4)
        verify(journey.load_journey() and journey.token()==token,"main unchanged")
        await click("ParcelJob")
        await settle(.4)
        box=node("PackingPuzzle")
        if not verify(box!=null,"resume"):break
        verify(box.table.get_global_transform().is_equal_approx(desk),"same camera on return "+tag)
        for n in box.tiles.size():
            var resumed:Array=box.snapshot().tiles[n]
            if resumed!=snap.tiles[n]:print("MISMATCH ",n,resumed," ",snap.tiles[n])
        verify(box.snapshot()==snap,"positions and angle restored")
        box.undo()
        verify(box.snapshot()!=snap,"undo after reload")
        for i in box.tiles.size():
            await key(KEY_TAB)
            if not verify(box.picked==i,"select piece "+str(i)):break
            if box.tiles[i].flip:await key(KEY_F)
            for t in (4 if photo else 8):
                if box.tiles[i].angle==0:break
                await key(KEY_R)
            var target:Vector2=box.tray.position+box.pivot[i]
            await slide_on_desk(desk*box.tiles[i].p,desk*target)
            verify(box.picked==i,"drag selected "+str(i))
            if i==3:await shot("building-"+tag)
        if photo:
            verify(box.members(0).size()==20,"all edges connect")
            await key(KEY_F)
            verify(box.members(0).size()==1,"separate")
            box.undo()
        verify(box.fits(),"accept "+tag)
        await click("BoxLid")
        if photo:verify(box.phase=="read" and box.inscription.text.contains(recipient),"only the aligned pieces identify the addressee")
        await shot("restored-"+tag)
        await click("BoxLid")
        verify(box.phase==("sealed" if photo else "sent"),"close and store")
        await shot("sealed-"+tag)
        await click("BoxLid")
        await settle(.4)
        if photo:
            host._bag("south_box",false,true)
            await settle(.4)
            await click("BagPuzzleCase")
            verify(node("CheckClearCase")!=null,"address in bag")
            await click("ReturnClearCase")
            await settle(.5)
            await key(KEY_ESCAPE)
            await settle(.4)
            await visit("community_center")
            await settle(.7)
            for actor:Control in [node("NanxingWorld"),host.resident_portrait("cici","community")]:
                if not verify(is_instance_valid(actor) and actor.is_visible_in_tree(),"a real recipient is present"):break
                # The person could have left between the last timer tick
                # and a queued press. No invisible delivery may consume it.
                actor.hide()
                Job.deliver(host)
                verify(journey.state.south_box.phase=="sealed" and node("SouthThanks")==null,"hold the case until both are present")
                actor.show()
            if await click("PresentPuzzle"):
                await shot("delivery-"+tag)
                verify(journey.load_journey() and journey.state.south_box.phase=="sent","delivery saved")
                verify(journey.token()==token,"preserve gift")
                verify(node("DisplayedPuzzle")!=null,"the print stays at the centre")
                verify(not node("PresentPuzzle").visible,"one saved delivery removes the offer")
    print("CIP PARCELS ",checks," ",errors)
    await retire_fixture()
    quit(int(not errors.is_empty()))
