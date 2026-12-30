extends Control
## One box in Anne's loft. A saved placement is never evidence or an unlock.
const P=preload("res://scripts/ui/town_stationery.gd")
const UI=preload("res://scripts/ui/paper_ui.gd")
const Spread=preload("res://scripts/campaign/photo_spread.gd")
const Photos=preload("res://scripts/campaign/grandma_photos.gd")
const Print=preload("res://scripts/ui/kept_photo_view.gd")
const Hand=preload("res://scripts/campaign/first_letter_sheet.gd")
const Copy=preload("res://data/campaign/inspection_pages.json")
const BoxArt=preload("res://assets/authoring/heirloom/open.png")
const Glass=preload("res://scripts/ui/inspection_loupe.gd")
var host
var journey
var en:=false
var entries:Array
var undo_stack:Array=[]
var prints:Dictionary={}
var chosen:=""
var dragging:=""
var hand:=Vector2.ZERO
var press_at:=Vector2.ZERO
var lifted:=false
var layer:Control
var viewer:Control
var note:Label
var prompt:Label
var turn:Button
var pack:Button
var pin:Button
var compare:Button
var together:Button
var neighbour:=""
var picking:=false
var pair:Array[Dictionary]=[]
var faces:Array[TextureRect]=[]
var glass:Glass
var detail:Label
var marks:Dictionary={}
var noticed:Dictionary={}
var zoom_side:=-1
var zoom_uv:=Vector2(.5,.5)
var actual_target:Dictionary={}
var checks_before_overlay:Array[Control]=[]
# Normalised positions in the supplied photographs, including their paper margins.
# A fingertip or a whole braid counts, not just a pixel at the centre.
const FEATURES=[
    {"young_photo":Rect2(.426,.386,.124,.109),"xanni_photo":Rect2(.535,.319,.195,.21),
     "ask":["外婆，到唱片店照相那天，你还梳辫子吗？","Grandma, did you still wear braids in the record shop photo?"],
     "seen":{"young_photo":["辫梢刚好搭在肩上。合照里呢？","The ends just brush your shoulders. What about the other photo?"],
             "xanni_photo":["这头短发我认得。以前有多长来着？","I know that short hair. How long was it before?"]}},
    {"theo_photo":Rect2(.644,.11,.14,.123),"rae_photo":Rect2(.558,.162,.081,.08),
     "ask":["外婆举着鼓槌的那只手，跳舞时放哪儿了？","Where’s the hand that held the drumstick when you’re dancing?"],
     "seen":{"theo_photo":["这一槌还没落下去……","Just before the stick comes down…"],
             "rae_photo":["外婆空着手，也像在打鼓。","Even empty-handed, you look like you’re playing the drums."]}},
    {"young_photo":Rect2(.469,.39,.047,.041),"last_photo":Rect2(.531,.336,.09,.03),
     "ask":["你在笑吗？我得凑近看看嘴角。","Are you smiling? Let me get a closer look."],
     "seen":{"young_photo":["年轻这张，笑得露出牙了。","I can see your teeth in the one with braids."],
             "last_photo":["这里，嘴角翘起来一点点。","There. Just the tiniest curl at the corner of your mouth."]}},
    {"young_photo":Rect2(.754,.465,.094,.132),"departure_photo":Rect2(.852,.52,.079,.168),
     "ask":["两扇窗边，都有一点橘色。","There’s a bit of orange by both windows."],
     "seen":{"young_photo":["这边的窗台上摆着花盆。","There’s a flowerpot on this sill."],
             "departure_photo":["隔着窗户，看得见屋顶。","I can see a rooftop through this window."]}},
    {"childhood_photo":Rect2(.576,.445,.114,.074),"young_photo":Rect2(.438,.342,.071,.066),
     "ask":["快门响的时候，我又闭眼了。外婆呢？","I blinked again. Did you, Grandma?"],
     "seen":{"childhood_photo":["我笑得连眼睛都找不到了。","I’m laughing so hard you can barely see my eyes."],
             "young_photo":["外婆只睁着一只眼。","You’ve got one eye open."]}},
    {"childhood_photo":Rect2(.576,.445,.114,.074),"food_truck_photo":Rect2(.362,.528,.10,.091),
     "heard":"recipe:3",
     "ask":["咸鱼说，站在外婆对面得先做什么来着？","What did Xianyu say I should do if I stood across from Grandma?"],
     "seen":{"childhood_photo":["眼睛闭好了。","Eyes shut."],
             "food_truck_photo":["真的只有两滴？","Are you sure that’s just two drops?"]}}
]
var undo_button:Button
var last_boxed:=""
var label:Label
var lid:TextureRect
var selected_note:Control
var collect_button:Button
const PRINT_SIZE=Vector2(438,339)
const BOX=Rect2(36,130,417,431)
const FIELD=Rect2(479,54,1072,623)
var quiet:=false
var tap_id:=""
var tap_index:=-1

static func open(game)->void:
    var root:Control=game._overlay(true,.42,true)
    root.set_script(load("res://scripts/campaign/loft_table.gd"))
    root.configure(game)

func configure(game)->void:
    name="LoftSorting"
    # The script is attached after the overlay enters the tree.
    set_process_input(true)
    host=game
    journey=game.campaign.journey
    en=game.preferences.values.language=="en"
    entries=Spread.layout(journey.state)
    chosen=entries.back().id
    quiet=game.preferences.values.get("reduced_motion",false)
    # Lay out a few prints only on the first unrecorded visit. No change to
    # the room, the evidence or the saved arrangement until the player acts.
    if not journey.state.has("loft_spread"):first_look()
    P.picture(self,preload("res://modules/letter_office/writing_table.webp"),Rect2(-2,-2,1604,976))
    lid=P.picture(self,BoxArt,BOX)
    lid.name="PhotoCase"
    var tag:=UI.paper_leaf(self,Rect2(99,159,289,72))
    tag.rotation=-.018
    label=P.text(tag,"",Rect2(5,4,279,62),32,P.INK,true,hand_font())
    label.name="PhotoCount"
    prompt=P.text(self,"",Rect2(460,4,1038,51),26,P.IVORY,true)
    layer=Control.new()
    P.quiet(layer,self,Rect2(0,0,1600,687))
    var catalog:=UI.paper_leaf(self,Rect2(42,602,411,217))
    catalog.rotation=-.022
    pack=P.ink_button(catalog,"BoxToggle","",Rect2(12,16,201,57),take_or_pack)
    collect_button=P.ink_button(catalog,"CollectPrints",tr2("全部收好","Pack all"),Rect2(215,16,184,57),collect)
    P.ink_button(catalog,"PreviousPrint",tr2("下一张","Next photo"),Rect2(12,78,201,57),cycle)
    undo_button=P.ink_button(catalog,"Unplace",tr2("撤销","Undo"),Rect2(215,78,184,57),undo)
    P.paint(catalog,Rect2(25,140,359,2),Color("94764a72"),0)
    pin=P.ink_button(catalog,"PinPrint","",Rect2(21,150,368,55),clip)
    Print.paper_clip(catalog,true,.57)
    selected_note=UI.paper_leaf(self,Rect2(489,692,1060,156))
    selected_note.rotation=.004
    note=P.text(selected_note,"",Rect2(30,6,1000,79),30,P.INK,true)
    note.name="AnneAtTable"
    P.paint(selected_note,Rect2(37,88,987,2),Color("9576456e"),0)
    turn=P.ink_button(selected_note,"TurnPrint","",Rect2(26,93,150,56),flip)
    P.ink_button(selected_note,"RotatePrint",tr2("转一转","Rotate"),Rect2(188,93,144,56),rotate_print)
    P.ink_button(selected_note,"InspectPrint",tr2("凑近看","Look closer"),Rect2(344,93,177,56),inspect)
    compare=P.ink_button(selected_note,"InterviewPages",tr2("重读两份稿子","Read both copies"),Rect2(530,94,246,53),read_copies)
    together=P.ink_button(selected_note,"PairPrints",tr2("两张一起看","Side by side"),Rect2(789,93,240,52),compare_prints,true)
    P.close_tab(self,Rect2(1507,8,70,64),request_close).name="LeaveTable"
    build()
    host.sound.play("flip",-6)

func first_look()->void:
    var count:=entries.size() if entries.size()<=2 else mini(4,entries.size()-1)
    var points:=[Vector2(753,223),Vector2(1197,217),Vector2(863,520),Vector2(1316,501)]
    if count==1:points=[Vector2(980,347)]
    if count==2:points=[Vector2(778,281),Vector2(1170,410)]
    for i in count:
        var row:Dictionary=entries[i]
        row.box=false
        row.x=points[i].x
        row.y=points[i].y
        row.r=[-1,1,1,-1][i]
    chosen=entries.back().id

func tr2(zh:String,english:String)->String:
    return english if en else zh

func hand_font()->Font:
    return Hand.EN_HAND if en else Hand.ZH_HAND

func current()->Dictionary:
    for row in entries:
        if row.id==chosen:return row
    return entries.back()

func print_art(parent:Control,row:Dictionary,rect:Rect2,large:bool)->TextureRect:
    var art:=Print.place(parent,row.id,rect)
    art.mouse_filter=MOUSE_FILTER_IGNORE
    art.pivot_offset=art.size*.5
    Print.turn_print(art,row.id,row.back)
    if row.back:
        var edge:=art.size*.104
        var extent:=art.size-edge*2
        if row.id=="xanni_photo":extent.x-=maxf(0.0,art.size.y*.20+6.0-edge.x)
        P.text(art,Photos.text(row.id,"note",en),Rect2(edge,extent),36 if large else 25,P.INK,true,hand_font())
    if row.id==Photos.beside_letter(journey.state):
        Print.paper_clip(art,row.back,1.0 if large else .56)
    return art

func build()->void:
    for item in layer.get_children():
        layer.remove_child(item)
        item.queue_free()
    prints.clear()
    for row in entries:
        var node:=Control.new()
        node.name="Loose_"+str(row.id)
        var art:=print_art(node,row,Rect2(Vector2.ZERO,PRINT_SIZE),false)
        var shadow:=P.paint(node,Rect2(Vector2(1,4),art.size),Color("31190f93"),3,6)
        var outline:=P.paint(node,Rect2(Vector2.ZERO,art.size).grow(4),Color("edc07f"),3)
        outline.name="SelectedPrint"
        node.move_child(outline,0)
        shadow.name="Shade"
        node.move_child(shadow,0)
        art.position=Vector2.ZERO
        P.quiet(node,layer,Rect2(Vector2.ZERO,art.size))
        node.pivot_offset=node.size*.5
        prints[row.id]=node
    settle(false)

func within(node:Control,where:Vector2)->Vector2:
    var half:=(node.size*absf(cos(node.rotation))+Vector2(node.size.y,node.size.x)*absf(sin(node.rotation)))*.5
    return where.clamp(FIELD.position+half,FIELD.end-half)

func settle(motion:=true)->void:
    var stack:=0
    last_boxed=""
    lid.self_modulate=Color.WHITE
    for row in entries:
        var node:Control=prints[row.id]
        var middle:=Vector2(row.x,row.y)
        node.rotation=row.r*.071
        if row.box:
            last_boxed=row.id
            middle=BOX.get_center()+Vector2((stack%3-1)*9,64-stack*5)
            node.rotation=[-.052,.057,-.018,.032][stack%4]
            stack+=1
        else:
            middle=within(node,middle)
            row.x=middle.x
            row.y=middle.y
        var goal:=middle-node.size*.5
        stop(node)
        var size_factor:=.765 if row.box else 1.0
        node.move_to_front()
        node.get_node("Shade").position=Vector2(1,4)
        if motion and not quiet and goal.distance_to(node.position)>2:
            var tween:=node.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
            tween.tween_property(node,"position",goal,.18)
            tween.parallel().tween_property(node,"scale",Vector2.ONE*size_factor,.18)
            node.set_meta("t",tween)
        else:
            node.position=goal
            node.scale=Vector2.ONE*size_factor
    update_text()

func stop(node:Control)->void:
    if node.has_meta("t"):
        var t:Tween=node.get_meta("t")
        if t.is_valid():t.kill()
        node.remove_meta("t")

func entry(id:String)->Dictionary:
    for row in entries:
        if row.id==id:return row
    return {}

func touching(centre:Vector2)->String:
    var active:Control=prints[chosen]
    var best:=""
    var coverage:=0.0
    var moving:=Rect2(centre-active.size*.5,active.size)
    # Let both a centre drop and a slight overlap count, even on a portrait.
    for i in range(entries.size()-1,-1,-1):
        var other:Dictionary=entries[i]
        if other.id==chosen or other.box:continue
        var peer:Control=prints[other.id]
        var edge:=Rect2(Vector2(other.x,other.y)-peer.size*.5,peer.size)
        var shared:=moving.intersection(edge).get_area()
        if shared>coverage:
            best=other.id
            coverage=shared
    return best

func common_detail(first:String,second:String)->Dictionary:
    for feature:Dictionary in FEATURES:
        if not feature.has(first) or not feature.has(second):continue
        if feature.has("heard") and not Spread.Chat.asked(journey.state,feature.heard):continue
        return feature
    return {}

func show_pair(id:String)->void:
    neighbour=id
    for photo_id in prints:
        var node:Control=prints[photo_id]
        var border:=node.get_node("SelectedPrint") as Control
        border.visible=photo_id==id or (photo_id==chosen and (not current().box or picking or lifted))
        border.modulate.a=1.0 if photo_id==chosen else .78
    together.text=tr2("并排看","Side by side")
    if picking:
        prompt.text=tr2("再挑一张","Pick another photo")
    elif not id.is_empty():
        prompt.text=tr2("松手后可以并排看","Let go to compare these prints") if lifted else tr2("并排看这两张","Look at these two side by side")
    elif entries.size()>1:
        prompt.text=tr2("把两张相片叠个角，就能并排看","Overlap two corners to compare the prints")
    else:
        prompt.text=tr2("轻点翻面，双击细看","Click to turn over, double-click to look closer")
    if not picking:
        note.text=Photos.text(chosen,"note" if current().back else "title",en)
        if not id.is_empty() and not current().back and not entry(id).back:
            var feature:=common_detail(chosen,id)
            if not feature.is_empty():note.text=feature.ask[int(en)]
        P.fit(note,30)

func update_text()->void:
    var row:=current()
    var id:=chosen
    picking=false
    pack.get_parent().show()
    selected_note.show()
    together.visible=entries.size()>1
    show_pair("" if row.box else touching(Vector2(row.x,row.y)))
    var packed:=entries.filter(func(item):return item.box).size()
    label.text=tr2("盒里还有 %d 张","%d in the box")%packed if packed else tr2("旧相片","Photographs")
    P.fit(label,32)
    collect_button.disabled=packed==entries.size()
    for photo_id in prints:
        var print_node:Control=prints[photo_id]
        print_node.get_node("Shade").self_modulate=Color.WHITE if photo_id==id else Color(1,1,1,.55)
    compare.visible=Spread.can_compare(journey.state,id)
    turn.position.x=26 if compare.visible else 60
    selected_note.get_node("RotatePrint").position.x=188 if compare.visible else 283
    selected_note.get_node("InspectPrint").position.x=344 if compare.visible else 500
    turn.text=tr2("看正面","Front") if row.back else tr2("翻过来","Flip")
    pack.text=tr2("取出这张","Take out") if row.box else tr2("放回盒里","Put back")
    pin.text=tr2("从信纸边取下","Unclip from letter") if id==Photos.beside_letter(journey.state) else tr2("留在写信的地方","Keep by my letter")
    undo_button.disabled=undo_stack.is_empty()
    for b in [turn,pack,pin]:UI.fit_action(b,25,17)

func commit(before:Array,rebuild:=false,remember_edit:=true)->bool:
    tap_id=""
    var had:bool=journey.state.has("loft_spread")
    var previous:Variant=journey.state.get("loft_spread")
    journey.state.loft_spread=entries.duplicate(true)
    if not journey.save():
        if had:journey.state.loft_spread=previous
        else:journey.state.erase("loft_spread")
        entries=before
        build()
        note.text=tr2("刚才那一步没存上。照片还在原处。","That move didn’t save. The prints are where you left them.")
        return false
    if remember_edit:
        undo_stack.append(before)
        if undo_stack.size()>36:undo_stack.pop_front()
    if rebuild:build()
    else:settle()
    host.sound.play("sheet_turn" if rebuild else "paper_stop",-7.0)
    return true

func bring_forward(row:Dictionary)->void:
    entries.erase(row)
    entries.append(row)
    chosen=row.id

func undo()->void:
    if undo_stack.is_empty():return
    var before:=entries
    var saved:Array=undo_stack.pop_back()
    entries=saved
    if not commit(before,true,false):undo_stack.append(saved)
    update_text()

func collect()->void:
    if entries.all(func(row):return row.box):return
    var before:=entries.duplicate(true)
    for row in entries:row.box=true
    bring_forward(current())
    commit(before)

func clip()->void:
    var next:="" if chosen==Photos.beside_letter(journey.state) else chosen
    if not Photos.place_beside_letter(journey,next):
        note.text=tr2("没夹好。再试一次吧。","The clip didn’t hold. Please try again.")
        return
    build()
    host.sound.play("paper",-5)
    note.text=tr2("回形针取下来了。","I took the clip off.") if next=="" else tr2("就夹这张。","This one.")

func cycle()->void:
    var before:=entries.duplicate(true)
    var row:Dictionary=entries.front()
    bring_forward(row)
    commit(before)

func take_or_pack()->void:
    var before:=entries.duplicate(true)
    var row:=current()
    if row.box:
        var best:=-1.0
        var point:=Vector2.ZERO
        for pos in [Vector2(717,243),Vector2(1312,236),Vector2(722,501),Vector2(1310,490),Vector2(1012,365),Vector2(1030,508)]:
            var gap:=900.0
            for other in entries:
                if not other.box:gap=minf(gap,pos.distance_to(Vector2(other.x,other.y)))
            if gap>best:
                point=pos
                best=gap
        if best<45.0:
            point+=Vector2(51,23)
        row.x=point.x
        row.y=point.y
        row.r=[-1,1,0][entries.find(row)%3]
    row.box=not row.box
    bring_forward(row)
    commit(before)

func flip()->void:
    var before:=entries.duplicate(true)
    var row:=current()
    row.back=not row.back
    bring_forward(row)
    if not commit(before,true) or quiet:return
    var node:Control=prints[chosen]
    var width:=node.scale.x
    node.scale.x=.035
    node.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).tween_property(node,"scale:x",width,.22)

func rotate_print()->void:
    var row:=current()
    if row.box:
        take_or_pack()
        return
    var before:=entries.duplicate(true)
    row.r=wrapi(int(row.r)+1,-3,4)
    bring_forward(row)
    commit(before)

func compare_prints()->void:
    if entries.size()<2:return
    if picking:
        settle()
    elif neighbour.is_empty():
        pick_partner()
    else:
        unfold_pair(neighbour)

func pick_partner()->void:
    # Fan out even the bottom of the stack. These temporary positions are
    # deliberately never copied into entries, the wall or the save.
    picking=true
    tap_id=""
    pack.get_parent().hide()
    selected_note.hide()
    label.text=Photos.text(chosen,"title",en)
    P.fit(label,32)
    show_pair("")
    var count:=entries.size()-1
    var columns:=mini(count,2 if count<5 else 3)
    var rows:=ceili(float(count)/columns)
    var cell:=Vector2(FIELD.size.x/columns,765.0/rows)
    var i:=0
    for row:Dictionary in entries:
        var photo:Control=prints[row.id]
        stop(photo)
        if row.id==chosen:
            photo.rotation=-.035
            photo.position=BOX.get_center()+Vector2(0,64)-photo.size*.5
            photo.scale=Vector2.ONE*.77
            continue
        var line:=floori(float(i)/columns)
        var length:=mini(columns,count-line*columns)
        var middle:=Vector2(FIELD.get_center().x+cell.x*(i%columns-(length-1)*.5),73.0+cell.y*(line+.5))
        var factor:=minf(1.0,minf((cell.x-26)/photo.size.x,(cell.y-26)/photo.size.y))
        photo.rotation=[-.028,.036,-.014,.023][i%4]
        var goal:=middle-photo.size*.5
        if quiet:
            photo.position=goal
            photo.scale=Vector2.ONE*factor
        else:
            var tween:=photo.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
            tween.tween_property(photo,"position",goal,.19)
            tween.parallel().tween_property(photo,"scale",Vector2.ONE*factor,.19)
            photo.set_meta("t",tween)
        i+=1
    host.sound.play("flip",-8.0)

func pair_key()->String:
    var ids:=[pair[0].id,pair[1].id]
    ids.sort()
    return str(ids[0])+"+"+str(ids[1])

func unfold_pair(other:String)->void:
    if other==chosen or entry(other).is_empty():return
    if picking:settle(false)
    tap_id=""
    # The two sheets are a temporary study. Peeking at a back or going away
    # does not reorder a saved stack, turn a wall print, or earn an object.
    pair=[current().duplicate(true),entry(other).duplicate(true)]
    if (pair[1].box and not pair[0].box) or (not pair[0].box and not pair[1].box and pair[0].x>pair[1].x):pair.reverse()
    actual_target=common_detail(pair[0].id,pair[1].id)
    marks=noticed.get(pair_key(),{}).duplicate()
    overlay()
    viewer.name="PhotoPair"
    P.picture(viewer,preload("res://modules/letter_office/writing_table.webp"),Rect2(-2,-2,1604,976))
    viewer.get_node("BackToSpread").move_to_front()
    var guide:=P.text(viewer,tr2("在照片上点按或拖动放大镜","Click or drag the glass across the prints"),Rect2(123,12,1330,58),25,P.IVORY,true)
    guide.name="GlassHint"
    faces.clear()
    for side in 2:
        var x:=420+760*side
        var slip:=UI.paper_leaf(viewer,Rect2(x-266,625,532,76))
        P.ink_button(slip,"PairFlip"+str(side),"",Rect2(12,9,151,56),turn_member.bind(side))
        P.ink_button(slip,"PairClip"+str(side),"",Rect2(175,9,340,56),pin_member.bind(side))
        faces.append(null)
        lay_member(side)
    detail=P.text(viewer,"",Rect2(130,716,1340,81),32,P.IVORY,true)
    detail.name="DetailFound"
    UI.paper_action(viewer,tr2("挂在床头，其余收好","Hang these, box the rest"),Rect2(596,806,408,67),leave_pair).name="KeepPair"
    UI.paper_action(viewer,tr2("放回原处","Put them back"),Rect2(1030,806,318,67),request_close).name="ReturnPair"
    if entries.size()>2:
        UI.paper_action(viewer,tr2("换一张","Try another"),Rect2(252,806,318,67),func():
            request_close()
            pick_partner()).name="ReplacePair"
    glass=Glass.new()
    glass.name="PhotoGlass"
    UI.place(glass,viewer,Rect2(673,304,224,224))
    zoom_side=-1
    glass.visible=false
    refresh_pair()
    (viewer.find_child("PairFlip0",true,false) as Button).grab_focus()

func lay_member(side:int)->void:
    if is_instance_valid(faces[side]):
        viewer.remove_child(faces[side])
        faces[side].queue_free()
    var row:=pair[side]
    var sheet:=print_art(viewer,row,Rect2(64+760*side,79,712,523),true)
    sheet.rotation=-.021 if side==0 else .015
    faces[side]=sheet
    var flip_btn:=viewer.find_child("PairFlip"+str(side),true,false) as Button
    flip_btn.text=tr2("看正面","Front") if row.back else tr2("翻过来","Flip")
    var clip_btn:=viewer.find_child("PairClip"+str(side),true,false) as Button
    clip_btn.text=tr2("取下回形针","Unclip") if row.id==Photos.beside_letter(journey.state) else tr2("夹在信边","Keep by my letter")
    for b:Button in [flip_btn,clip_btn]:
        b.accessibility_name=b.text+" "+Photos.text(row.id,"title",en)
        UI.fit_action(b,25,18)

func turn_member(side:int)->void:
    glass.hide()
    zoom_side=-1
    pair[side].back=not pair[side].back
    lay_member(side)
    refresh_pair()
    host.sound.play("sheet_turn",-7.0)
    if not quiet:
        var face:=faces[side]
        face.scale.x=.08
        face.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).tween_property(face,"scale:x",1.0,.19)

func pin_member(side:int)->void:
    var id:String=pair[side].id
    var next:="" if Photos.beside_letter(journey.state)==id else id
    if not Photos.place_beside_letter(journey,next):
        detail.text=tr2("没夹好。再试一次吧。","The clip didn’t hold. Please try again.")
        return
    build()
    glass.hide()
    zoom_side=-1
    for i in 2:lay_member(i)
    refresh_pair()
    host.sound.play("paper",-6.0)

func leave_pair()->void:
    # The room shows the top two face-up prints. The childhood photo already
    # has its own hook. Put the rest away in one undoable change.
    var before:=entries.duplicate(true)
    var old:=chosen
    for row in entries:row.box=true
    for side in 2:
        var row:=entry(pair[side].id)
        row.box=false
        row.back=false
        row.r=-1 if side==0 else 1
        row.x=769 if side==0 else 1256
        row.y=330 if side==0 else 388
        bring_forward(row)
    if not commit(before,true):
        chosen=old
        update_text()
        detail.text=tr2("没放好。照片还在原处。","That didn’t save. Both prints are where you left them.")
        return
    request_close()
    note.text=tr2("挂好了。","They’re up.")
    prompt.text=""

func refresh_pair()->void:
    var words:=""
    var guide:=viewer.get_node("GlassHint") as Label
    if pair_key()=="maya_photo+xanni_photo" and 1 in journey.state.attic.get("3",[]):
        # The programme remains pinned in the loft. Quote the page Anne has
        # already read, then leave it to the player to turn over Xanni's print.
        var programme:Dictionary=Copy.data["maya_fracture:0"].pages[0]
        guide.text=programme.header[int(en)]+"    "+programme.ink[int(en)]
        P.fit(guide,27)
        var stamped:bool=pair[0].back if pair[0].id=="xanni_photo" else pair[1].back
        if stamped:words=Spread.remember(journey.state,{"id":pair[0].id},{"id":pair[1].id},en)
        else:words=tr2("唱片店盖的章在哪张背面来着？","Which print had the record shop stamp on the back?")
    elif pair[0].back or pair[1].back:
        words=Photos.text(pair[0].id,"title",en)+"     ·     "+Photos.text(pair[1].id,"title",en)
    elif not actual_target.is_empty() and marks.size()<2:
        words=actual_target.ask[int(en)] if marks.is_empty() else actual_target.seen[marks.keys()[0]][int(en)]
    else:
        words=Spread.remember(journey.state,pair[0],pair[1],en)
    if words.is_empty():words=Photos.text(pair[0].id,"title",en)+"     ·     "+Photos.text(pair[1].id,"title",en)
    detail.text=words
    P.fit(detail,32)

func examine(side:int,uv:Vector2,touch:bool)->void:
    var sheet:=faces[side]
    var row:=pair[side]
    if row.back or sheet.scale.x<.95:
        glass.hide()
        zoom_side=-1
        return
    zoom_side=side
    zoom_uv=uv.clamp(Vector2.ZERO,Vector2.ONE)
    glass.move_to_front()
    glass.show()
    glass.position=sheet.get_transform()*(zoom_uv*sheet.size)-glass.size*Glass.CENTER
    if not is_instance_valid(glass.print_source) or glass.print_source!=sheet:
        glass.focus_on_print(sheet)
        glass.print_copy.material=sheet.material
    var distance:=Vector2.ZERO
    if actual_target.has(row.id) and not marks.has(row.id):
        var zone:Rect2=actual_target[row.id]
        distance=(zoom_uv.clamp(zone.position,zone.end)-zoom_uv)*sheet.size
        if touch and row.id=="xanni_photo" and Rect2(.337,.488,.108,.442).has_point(zoom_uv):
            detail.text=tr2("这条辫子是 Xanni 的。外婆在她旁边。","That braid is Xanni’s. Grandma’s standing right beside her.")
            P.fit(detail,32)
        elif touch and distance.length()<27:
            marks[row.id]=true
            noticed[pair_key()]=marks.duplicate()
            refresh_pair()
            glass.confirm_reading()
            host.sound.play("paper_stop" if marks.size()==1 else "paper",-6.0)
        glass.set_search_feedback(distance.normalized(),0.0 if marks.has(row.id) else clampf(1.0-distance.length()/126.0,0.0,1.0))
    else:glass.set_search_feedback(Vector2.ZERO,0.0)

func pair_input(event:InputEvent,point:Vector2)->void:
    if event is InputEventMouse:
        for side in 2:
            var face:=faces[side]
            var uv:Vector2=(face.get_transform().affine_inverse()*point)/face.size
            if not Rect2(0,0,1,1).has_point(uv):continue
            if event is InputEventMouseButton and event.pressed and (event.button_index==2 or (pair[side].back and event.button_index==1)):
                turn_member(side)
            else:
                var down:bool=event.pressed and event.button_index==1 if event is InputEventMouseButton else bool(event.button_mask&MOUSE_BUTTON_MASK_LEFT)
                examine(side,uv,down)
            get_viewport().set_input_as_handled()
            return
        glass.hide()
    elif event is InputEventKey and event.pressed:
        if event.keycode in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:
            var step:=Vector2(int(event.keycode==KEY_RIGHT)-int(event.keycode==KEY_LEFT),int(event.keycode==KEY_DOWN)-int(event.keycode==KEY_UP))
            var side:=maxi(0,zoom_side)
            var uv:=(zoom_uv if zoom_side>=0 else Vector2(.5,.5))+step*32.0/faces[side].size
            if uv.x>1 and side==0:side=1;uv.x=.03
            elif uv.x<0 and side==1:side=0;uv.x=.97
            if pair[side].back:turn_member(side)
            else:examine(side,uv,true)
        elif event.keycode in [KEY_1,KEY_2]:
            var side:=int(event.keycode==KEY_2)
            if pair[side].back:turn_member(side)
            else:examine(side,Vector2(.5,.5),false)
        else:return
        get_viewport().set_input_as_handled()

func overlay()->void:
    if is_instance_valid(viewer):
        remove_child(viewer)
        viewer.queue_free()
    else:
        for control:Control in find_children("*","BaseButton",true,false):
            if control.focus_mode==FOCUS_ALL:
                checks_before_overlay.append(control)
                control.focus_mode=FOCUS_NONE
    viewer=Control.new()
    viewer.name="Detail"
    viewer.mouse_filter=MOUSE_FILTER_STOP
    UI.place(viewer,self,Rect2(0,0,1600,900))
    P.paint(viewer,Rect2(0,0,1600,900),Color("1c1411c5"))
    P.close_tab(viewer,Rect2(1486,20,71,68),request_close).name="BackToSpread"
    host.sound.play("flip",-7)

func inspect()->void:
    overlay()
    var art:=print_art(viewer,current(),Rect2(210,35,1180,711),true)
    if not quiet:P.arrive(art)
    UI.paper_action(viewer,tr2("翻面","Turn over"),Rect2(460,775,306,70),func():
        flip()
        inspect()).name="TurnLarge"
    UI.paper_action(viewer,tr2("放回原处","Put it back"),Rect2(814,775,327,70),request_close).name="PutDownLarge"

func read_copies()->void:
    if not Spread.can_compare(journey.state,chosen):return
    overlay()
    viewer.name="InterviewSpread"
    var pages:Array=Copy.data["maya_truth:1"].pages
    for i in 2:
        var sheet:=P.paper(viewer,Rect2(92+i*722,135,695,581),-.034 if not i else .021)
        P.text(sheet,pages[i].header[int(en)],Rect2(59,49,578,65),34,P.TEAL)
        P.paint(sheet,Rect2(58,125,570,2),Color("a59c7a"),0)
        var body:=P.text(sheet,pages[i].ink[int(en)],Rect2(59,151,578,379),30,P.INK)
        body.vertical_alignment=VERTICAL_ALIGNMENT_TOP
        body.name="Original" if not i else "InPrint"
        if not quiet:P.arrive(sheet,Vector2(-49 if not i else 49,21))
    UI.paper_action(viewer,tr2("放回原处","Put them back"),Rect2(633,773,334,69),request_close).name="CloseCopies"

func request_close()->void:
    if is_instance_valid(viewer):
        remove_child(viewer)
        viewer.queue_free()
        viewer=null
        for control in checks_before_overlay:
            if is_instance_valid(control):control.focus_mode=FOCUS_ALL
        checks_before_overlay.clear()
        faces.clear()
        pair.clear()
        update_text()
    elif dragging!="":cancel_lift()
    elif picking:settle()
    else:
        set_process_input(false)
        host._dismiss_modal(true)

func cancel_lift()->void:
    tap_id=""
    dragging=""
    lifted=false
    settle()

func _notification(what:int)->void:
    if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_WINDOW_FOCUS_OUT] and dragging!="":cancel_lift()

func _input(event:InputEvent)->void:
    if not is_visible_in_tree() or host==null or host.modal!=self:return
    var point:Vector2=get_global_transform_with_canvas().affine_inverse()*event.position if event is InputEventMouse else Vector2.ZERO
    if is_instance_valid(viewer):
        if viewer.name=="PhotoPair":pair_input(event,point)
        return
    if event is InputEventMouseMotion and dragging!="":
        if not (event.button_mask&MOUSE_BUTTON_MASK_LEFT):
            cancel_lift()
        elif lifted or point.distance_to(press_at)>6:
            lifted=true
            var paper:Control=prints[dragging]
            paper.position=(point-hand).clamp(-paper.size*.45,Vector2(1600,694)-paper.size*.55)
            paper.get_node("Shade").position=Vector2(5,17)
            lid.self_modulate=Color(1.16,1.12,1.04) if BOX.has_point(point) else Color.WHITE
            var over:="" if BOX.has_point(point) else touching(paper.position+paper.size*.5)
            if over!=neighbour:show_pair(over)
        get_viewport().set_input_as_handled()
        return
    if event is InputEventMouseButton:
        if event.pressed and dragging=="" and event.button_index in [1,2]:
            # During a flip the visible print is almost edge-on. Resolve the
            # second tap against its first contact before hit-testing the stack.
            if event.button_index==1 and event.double_click and tap_id!="" and tap_id==chosen and tap_index==undo_stack.size() and point.distance_to(press_at)<18:
                get_viewport().set_input_as_handled()
                undo()
                tap_id=""
                inspect()
                return
            for i in range(entries.size()-1,-1,-1):
                var node:Control=prints[entries[i].id]
                if not Rect2(Vector2.ZERO,node.size).has_point(node.get_global_transform_with_canvas().affine_inverse()*event.position):continue
                get_viewport().set_input_as_handled()
                if picking:
                    if chosen==entries[i].id or event.button_index==2:settle()
                    else:unfold_pair(entries[i].id)
                    return
                chosen=entries[i].id
                update_text()
                if event.button_index==2 or event.double_click:
                    tap_id=""
                    inspect()
                    return
                stop(node)
                dragging=chosen
                node.move_to_front()
                press_at=point
                hand=point-node.position
                lifted=false
                host.sound.play("letter_lift",-12)
                return
        elif not event.pressed and event.button_index==1 and dragging!="":
            get_viewport().set_input_as_handled()
            dragging=""
            if event.canceled:
                tap_id=""
                cancel_lift()
                return
            if not lifted:
                var previous:bool=current().back
                flip()
                if previous!=current().back:
                    tap_id=chosen
                    tap_index=undo_stack.size()
                return
            lifted=false
            var before:=entries.duplicate(true)
            var row:=current()
            var node:Control=prints[chosen]
            var middle:=point-hand+node.size*.5
            if not Rect2(0,0,1600,692).has_point(point):
                cancel_lift()
                return
            row.box=BOX.grow(14).has_point(middle) or BOX.has_point(point)
            if not row.box:
                node.rotation=row.r*.071
                middle=within(node,middle)
                row.x=middle.x
                row.y=middle.y
            bring_forward(row)
            commit(before)
        return
    if not event is InputEventKey or not event.pressed or event.echo or dragging!="":return
    if picking and event.keycode in [KEY_N,KEY_LEFT,KEY_RIGHT,KEY_C,KEY_ENTER,KEY_SPACE]:
        var step:=-1 if event.keycode==KEY_LEFT else 1
        var index:=entries.find(entry(neighbour)) if not neighbour.is_empty() else entries.find(current())
        if event.keycode in [KEY_C,KEY_ENTER,KEY_SPACE] and not neighbour.is_empty():
            unfold_pair(neighbour)
        else:
            index=wrapi(index+step,0,entries.size())
            if entries[index].id==chosen:index=wrapi(index+step,0,entries.size())
            show_pair(entries[index].id)
            prompt.text=Photos.text(neighbour,"title",en)+tr2("    按回车并排看","    Press Enter to compare")
        get_viewport().set_input_as_handled()
        return
    if picking:return
    match event.keycode:
        KEY_C:compare_prints()
        KEY_F:flip()
        KEY_R:rotate_print()
        KEY_N:cycle()
        KEY_Z:
            if not event.ctrl_pressed:return
            undo()
        KEY_I:inspect()
        KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN:
            if current().box or not event.shift_pressed:return
            var before:=entries.duplicate(true)
            var row:=current()
            var node:Control=prints[chosen]
            var delta:=Vector2(int(event.keycode==KEY_RIGHT)-int(event.keycode==KEY_LEFT),int(event.keycode==KEY_DOWN)-int(event.keycode==KEY_UP))
            var shifted:=within(node,Vector2(row.x,row.y)+delta*32)
            row.x=shifted.x
            row.y=shifted.y
            bring_forward(row)
            commit(before)
        _:return
    get_viewport().set_input_as_handled()
