extends "res://tests/choice_branches.gd"
## Run in isolated QA user data. The fixture owns the prints, never the answers.
const Photos=preload("res://scripts/campaign/grandma_photos.gd")
const Table=preload("res://scripts/campaign/loft_table.gd")
var table:Table

func run()->void:
    root.unfocusable=true
    english="--english" in OS.get_cmdline_user_args()
    en_locale="en" if english else "zh"
    root.size=Vector2i(1280,800) if english else Vector2i(960,540)
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    DirAccess.make_dir_recursive_absolute(evidence)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.size=Vector2(1600,900)
    host.core.save_path="user://qa/loft-pair/world.json"
    host.preferences.path="user://qa/loft-pair/settings.json"
    host.preferences.values.language=en_locale
    host.preferences.values.text_speed="instant"
    host.preferences.values.reduced_motion=english
    journey=host.campaign.journey
    journey.path="user://qa/loft-pair/campaign.json"
    await first_pair()
    if errors.is_empty():await other_pairs()
    await retire_fixture()
    print("LOFT PAIR ",checks," checks ",errors)
    quit(0 if errors.is_empty() else 1)

func first_pair()->void:
    await start_route("music_found",2,1)
    var state:Dictionary=journey.state
    state.evidence.attic_key="key"
    state.evidence.young_photo="portrait"
    state.evidence.xanni_photo="record shop"
    state.attic["1"]=[0,1]
    journey.save()
    host.campaign._render_loft()
    await settle(.7)
    if not await click("SortPrints"):return
    table=host.modal as Table
    if not verify(is_instance_valid(table) and table.chosen=="xanni_photo","first night starts with the print in the box"):return
    var original:=table.entries.duplicate(true)
    await key(KEY_C)
    verify(table.picking,"pick a second print without a drag")
    await shot("loft-choose-"+en_locale)
    await key(KEY_ESCAPE)
    verify(not table.picking and not state.has("loft_spread") and table.entries==original,"a cancelled comparison cannot save")
    var held:Control=table.prints[table.chosen]
    await slide_on_desk(held.get_global_transform()*(held.size*.5),Vector2(1322,241))
    verify(table.neighbour=="young_photo","an actual corner overlap identifies the second print")
    await shot("loft-overlap-"+en_locale)
    var desk_before:=table.entries.duplicate(true)
    if not await click("PairPrints"):return
    if not verify(node("PhotoPair")!=null and table.pair[0].id=="young_photo","the actual subjects, arranged in desk order"):return
    await click("PairFlip0")
    verify(table.pair[0].back and not table.pair[1].back and table.entries==desk_before,"back inscription without changing the desk")
    await shot("loft-pair-back-"+en_locale)
    await click("PairFlip0")
    await click_at(on_print(0,Vector2(.81,.72)))
    verify(table.marks.is_empty(),"wrong corner does not disclose the detail")
    await click_at(on_print(0,Vector2(.54,.44)))
    verify(table.marks.size()==1 and table.marks.has("young_photo"),"first portrait shows the braids")
    await shot("loft-lens-"+en_locale)
    await slide_on_desk(on_print(1,Vector2(.27,.66)),on_print(1,Vector2(.39,.66)))
    verify(table.marks.size()==1 and table.detail.text.contains("Xanni"),"the dark braid is Xanni's, never a match for Grandma")
    await shot("loft-xanni-"+en_locale)
    await slide_on_desk(on_print(1,Vector2(.52,.29)),on_print(1,Vector2(.666,.38)))
    verify(table.marks.size()==2 and table.detail.text.contains("Xanni") and table.detail.text.contains("age" if english else "差不多大"),"recognise Grandma with short hair beside Xanni")
    await shot("loft-braids-"+en_locale)
    var save_path:String=journey.path
    journey.path=save_path.path_join("unwritable")
    await click("PairClip1")
    verify(Photos.beside_letter(state)=="childhood_photo","failed pin restores the letter")
    await click("KeepPair")
    verify(table.entries==desk_before and is_instance_valid(table.viewer),"failed arrangement leaves both sheets open")
    journey.path=save_path
    await click("PairClip1")
    verify(Photos.beside_letter(state)=="xanni_photo","one selected print goes to Anne's writing desk")
    await key(KEY_ESCAPE)
    verify(table.entries==desk_before and table.viewer==null,"dismissing the study preserves positions")
    await key(KEY_C)
    verify(table.marks.size()==2,"no need to search the same prints twice")
    await click("ReplacePair")
    verify(table.picking and not is_instance_valid(table.viewer),"can swap the second print")
    var young:Control=table.prints.young_photo
    await click_at(young.get_global_transform()*(young.size*.5))
    if not verify(is_instance_valid(table.viewer) and table.marks.size()==2,"choose a print from the temporary spread"):return
    await click("KeepPair")
    verify(table.entries.filter(func(row):return not row.box).size()==2 and table.entry("childhood_photo").box,"only these remain out")
    await shot("loft-kept-pair-"+en_locale)
    await click("Unplace")
    verify(table.entries==desk_before,"undo the pair in one step")
    await click("PairPrints")
    await click("KeepPair")
    await key(KEY_ESCAPE)
    await settle(.4)
    var wall:=node("PrintsAboveBed")
    verify(wall!=null and wall.has_node("KeptPhoto_xanni_photo") and wall.has_node("KeptPhoto_young_photo"),"actual pair on the wall")
    if wall!=null:check_wall(wall)
    await shot("loft-pair-wall-"+en_locale)
    verify(journey.load_journey() and Photos.beside_letter(journey.state)=="xanni_photo","saved mail choice")
    verify(not journey.state.evidence.has("last_photo") and not journey.state.evidence.has("departure_photo"),"no future photo")

func check_wall(wall:Control)->void:
    var regions:Array[Rect2]=[]
    for id:String in ["OpenRecorder","OpenCamera","AtticChildhoodPhoto"]:
        var control:=node(id)
        if verify(is_instance_valid(control) and control.is_visible_in_tree(),"visible "+id):
            regions.append(control.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,control.size))
    for photo:Control in wall.get_children():
        var bounds:=photo.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,photo.size)
        verify(photo.is_visible_in_tree() and bounds.size.x>40 and bounds.size.y>30,"legible wall print "+str(photo.name))
        for other in regions:
            verify(not other.grow(3).intersects(bounds),"wall prints clear the toolbar and other photographs")
        regions.append(bounds)

func on_print(side:int,uv:Vector2)->Vector2:
    var sheet:=table.faces[side]
    return sheet.get_global_transform()*(uv*sheet.size)

func other_pairs()->void:
    await start_route("performance",0,5)
    var state:Dictionary=journey.state
    state.evidence.attic_key="key"
    for id in Photos.all():state.evidence[id]="print"
    journey.save()
    host.campaign._render_loft()
    await settle(.55)
    if not await click("SortPrints"):return
    table=host.modal as Table
    var original:=table.entries.duplicate(true)
    await key(KEY_C)
    if not verify(table.picking,"all nine photographs are available for study"):return
    await shot("loft-nine-"+en_locale)
    for row:Dictionary in table.entries:
        var sheet:Control=table.prints[row.id]
        var centre:=sheet.get_global_transform()*(sheet.size*.5)
        for other:Dictionary in table.entries:
            if row==other:continue
            var peer:Control=table.prints[other.id]
            verify(not Rect2(Vector2.ZERO,peer.size).has_point(peer.get_global_transform().affine_inverse()*centre),"offset to reach "+row.id)
    await key(KEY_LEFT)
    await key(KEY_ENTER)
    verify(is_instance_valid(table.viewer),"keyboard chooses a second photograph")
    await key(KEY_ESCAPE)
    verify(original==table.entries,"cancel leaves every print in place")
    table.chosen="childhood_photo"
    table.unfold_pair("food_truck_photo")
    verify(table.actual_target.is_empty() and not table.detail.text.contains("Xianyu" if english else "咸鱼"),"no lemon game without hearing the joke")
    await key(KEY_ESCAPE)
    state.events.recipe.choices["3"]={"stayed_to_talk":true}
    for test in [
        ["theo_photo",Vector2(.72,.18),"rae_photo",Vector2(.61,.20)],
        ["young_photo",Vector2(.49,.41),"last_photo",Vector2(.57,.35)],
        ["young_photo",Vector2(.795,.562),"departure_photo",Vector2(.88,.58)],
        ["childhood_photo",Vector2(.66,.45),"young_photo",Vector2(.48,.38)],
        ["childhood_photo",Vector2(.66,.45),"food_truck_photo",Vector2(.42,.584)]
    ]:
        table.chosen=test[0]
        table.unfold_pair(test[2])
        await settle(.1)
        var side:=int(table.pair[0].id!=test[0])
        await click_at(on_print(side,test[1]))
        await click_at(on_print(1-side,test[3]))
        verify(table.marks.size()==2 and not table.detail.text.is_empty(),"actual shared detail "+test[0]+" + "+test[2])
        verify(table.detail.get_visible_line_count()==table.detail.get_line_count(),"fits both languages")
        if test[0]=="theo_photo":await shot("loft-gesture-"+en_locale)
        if test[2]=="departure_photo":await shot("loft-window-"+en_locale)
        if test[2]=="last_photo":await shot("loft-smile-"+en_locale)
        if test[2]=="young_photo":await shot("loft-blink-"+en_locale)
        if test[2]=="food_truck_photo":await shot("loft-lemon-"+en_locale)
        await key(KEY_ESCAPE)
    table.chosen="rae_photo"
    table.unfold_pair("theo_photo")
    verify(not table.detail.text.contains("Rae"),"no counting story before Rae tells it")
    await key(KEY_ESCAPE)
    state.events.rae.choices["2"]={"stayed_to_talk":true}
    table.unfold_pair("theo_photo")
    verify(table.detail.text.contains("Rae") and table.marks.size()==2,"Rae's extra step and reverse order after listening")
    await key(KEY_ESCAPE)
    table.chosen="xanni_photo"
    table.unfold_pair("maya_photo")
    var day:="Thursday" if english else "周四"
    verify(not table.detail.text.contains(day) and not (node("GlassHint") as Label).text.contains(day),"no unseen programme")
    await key(KEY_ESCAPE)
    state.attic["3"]=[0,1]
    table.unfold_pair("maya_photo")
    verify(not table.detail.text.contains(day) and (node("GlassHint") as Label).text.contains(day),"read programme is available before checking the stamp")
    var record_side:=int(table.pair[0].id!="xanni_photo")
    verify(not table.faces[record_side].has_node("IndexStamp"),"the shop stamp is on the back only")
    await click("PairFlip"+str(record_side))
    var back:Control=table.faces[record_side]
    var mark:=back.get_node_or_null("IndexStamp") as Control
    if verify(is_instance_valid(mark) and mark.is_visible_in_tree(),"the shop stamp stays visible beside the programme"):
        for writing in back.find_children("*","Label",false,false):
            verify(not mark.get_rect().intersects(writing.get_rect()),"the stamp has its own margin")
    verify(not table.faces[1-record_side].has_node("IndexStamp"),"no index stamp on Maya's print")
    verify(table.detail.text.contains(day),"the stamp on the reverse matches the actual programme")
    await shot("loft-programme-"+en_locale)
    await key(KEY_ESCAPE)
    table.chosen="maya_photo"
    table.unfold_pair("food_truck_photo")
    await key(KEY_1)
    await key(KEY_RIGHT)
    verify(table.glass.visible and table.zoom_side==0 and table.zoom_uv.x>.5,"arrows move the glass")
    await key(KEY_2)
    verify(table.zoom_side==1 and table.marks.is_empty(),"free inspection does not invent a connection")
    await click("ReturnPair")
    verify(table.entries==original,"no hidden rearrangement while comparing")
    await key(KEY_ESCAPE)
