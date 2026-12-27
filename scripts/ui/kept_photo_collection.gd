extends Control
## Two generations of photographs. Membership follows this journey, never the
## contents of the Windows Pictures folder or a different playthrough.
const UI=preload("res://scripts/ui/paper_ui.gd")
const Photos=preload("res://scripts/campaign/grandma_photos.gd")
const View=preload("res://scripts/ui/kept_photo_view.gd")
const Ink=preload("res://scripts/rebuild/character_handwriting.gd")
const Camera=preload("res://scripts/ui/field_camera.gd")
const Print=preload("res://scripts/campaign/town_reply.gd")
const Folio=preload("res://modules/letter_office/atelier/folio.gd")
const Desk=preload("res://scripts/campaign/daily_mail_desk.gd")
const INK:=Color("45372e")
const LAKE:=Color("345955")
const RUST:=Color("894528")

var game:Control
var english:bool
var returning:=false
var owned:Array[String]
var pairs:Dictionary={}
var chosen:=""
var page:Control
var preview:Control
var index_sheet:Control
var turn:Button
var paired_index:=-1
var labels:Dictionary={}

class Binding extends Control:
    func _draw()->void:
        # Two sets of signatures meet under the linen thread.
        # The bands just inside the edges are embossed rules, not hit areas.
        for pad in [0,4]:
            draw_rect(Rect2(77,56,1446,777).grow(-pad),Color("eadba86e"),false,1.2)
        for side:int in [-1,1]:
            for i in 36:
                var x:float=800.0+side*(i+.5)
                draw_line(Vector2(x,66),Vector2(x,820),Color(.22,.12,.04,.24*pow(1.0-i/36.0,3)),1.1)
            draw_line(Vector2(800+side*4,76),Vector2(800+side*4,812),Color("fff3cd66"),1.5)
            var start:=Vector2(146 if side<0 else 867,151)
            draw_line(start,start+Vector2(592,0),Color("92643872"),1.2,true)
            for i in 10:
                var x:float=800.0+side*(704.0-i)
                draw_line(Vector2(x,82),Vector2(x,806),Color(.42,.23,.12,(10-i)*.006))
        for y in range(121,805,105):
            for dy in [0,34]:
                draw_circle(Vector2(800,y+dy),3.4,Color("603b25"),true,-1,true)
            draw_line(Vector2(800,y),Vector2(800,y+34),Color("ecce95"),2,true)

class Mount extends Control:
    func _draw()->void:
        # Only cover the unprinted mat, never a face or the actual image.
        for gap in [7,4,2]:
            draw_rect(Rect2(Vector2(1,3),size).grow(gap),Color("3c201310"))
        draw_rect(Rect2(Vector2.ZERO,size),Color("fff3d9"))
        for v in [Vector2.ZERO,size]:
            var d:float=1.0 if v==Vector2.ZERO else -1.0
            draw_colored_polygon(PackedVector2Array([v,v+Vector2(16*d,0),v+Vector2(0,16*d)]),Color("996b45"))
            draw_line(v+Vector2(15*d,0),v+Vector2(0,15*d),Color("e9c48e"),1.0,true)

static func show_collection(host:Control,on_dismiss:Callable=Callable(),remember:String="")->void:
    if not host.campaign.active():return
    var root:Control=host._overlay(true,.52,true)
    root.set_script(load("res://scripts/ui/kept_photo_collection.gd"))
    if on_dismiss.is_valid():root.set_meta("on_dismiss",on_dismiss)
    root.name="KeptPhotoCollection"
    root._open(host,remember)

func _find_pairs(state:Dictionary)->void:
    var files:Variant=state.get("closing_photos",[])
    if not files is Array:return
    var directory:String=game._photo_directory()
    for i in range(files.size()-1,-1,-1):
        var file:String=str(files[i])
        if not Print._allowed(file):continue
        var path:=directory.path_join(file)
        if not FileAccess.file_exists(path):continue
        var data:=Camera.photo_metadata(path)
        if data.get("telescope",false):continue
        var location:=Camera.Metadata.location_key(data)
        if not location.begins_with("place:"):continue
        var id:=Photos.print_at(state,location.trim_prefix("place:"))
        if id.is_empty():continue
        var shots:Array=pairs.get_or_add(id,[])
        shots.append({"file":file,"caption":str(data.get("caption","")),"star":data.get("favorite",false)==true})
    for shots:Array in pairs.values():
        # Keep favourite and recent order stable even when several share a place.
        var preferred:=shots.filter(func(shot):return shot.star)
        shots.assign(preferred+shots.filter(func(shot):return not shot.star))

func _open(host:Control,remember:String)->void:
    game=host
    english=game.preferences.values.language=="en"
    var state:Dictionary=game.campaign.journey.state
    owned=Photos.owned(state)
    _find_pairs(state)
    UI.paper_leaf(self,Rect2(66,47,1468,796),Color("426461"))
    for x:int in [87,800]:
        UI.paper_leaf(self,Rect2(x,73,713,755),Color("d7bb8b"))
        UI.paper_leaf(self,Rect2(x,64,713,755),Color("fef4e0"))
    _lay(Binding.new(),self,Rect2(0,0,1600,900))
    # Reuse the same printer's ornament as the paper cut-outs in the writing room.
    var mark:="cut_w_99134721"
    var ornament:=Folio.make_print(mark,Folio.library[mark])
    if ornament:
        var rose:=ImageTexture.create_from_image(ornament)
        for x in [120,1360]:
            var sprig:=TextureRect.new()
            sprig.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
            sprig.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
            sprig.texture=rose
            sprig.flip_h=x>800
            sprig.self_modulate=Color("86523c99")
            _lay(sprig,self,Rect2(x,735,112,60))
    UI.paper_close(self,Rect2(1440,75,64,58),request_close).name="ClosePhotoCollection"
    turn=UI.ink_action(self,game._tr("放回照片","Put the photographs back"),Rect2(952,743,390,52),request_close)
    turn.name="PhotoCollectionBack"
    if owned.is_empty():
        turn.grab_focus()
        return
    var selected:=Photos.beside_letter(state)
    if not pairs.is_empty():selected=pairs.keys()[0]
    if remember in owned:selected=remember
    _index(selected if selected in owned else owned[0])
    turn.grab_focus()

func _lay(item:Control,parent:Control,box:Rect2)->Control:
    item.mouse_filter=Control.MOUSE_FILTER_IGNORE
    return UI.place(item,parent,box)

func _line(parent:Control,words:String,box:Rect2,points:int,colour:Color,hand:=false)->Label:
    # Labels enter the tree at their final width, before shaping a wrapped
    # string. Otherwise their transient one-letter width also sets the height.
    var l:=Label.new()
    l.add_theme_color_override("font_color",colour)
    l.add_theme_font_size_override("font_size",points)
    l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    _lay(l,parent,box)
    l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    if hand:l.add_theme_font_override("font",Ink.font_for("外婆",english))
    l.text=words
    return l

func _clear_page()->void:
    if is_instance_valid(page):
        remove_child(page)
        page.queue_free()
    page=_lay(Control.new(),self,Rect2(0,0,1600,900))
    page.name="FacingPages"

func _index(id:String)->void:
    _clear_page()
    paired_index=-1
    turn.text=game._tr("放回照片","Put the photographs back")
    labels.clear()
    index_sheet=_lay(Control.new(),page,Rect2(0,0,1600,900))
    _line(index_sheet,game._tr("留在身边的照片","Photographs I keep"),Rect2(860,87,568,59),37,LAKE,true)
    var n:=owned.size()
    var cols:=mini(n,2) if n<=4 else 3
    var rows:=ceili(float(n)/cols)
    var step:=Vector2(624.0/cols,minf(342,552.0/rows))
    for i in n:
        var row:=floori(float(i)/cols)
        var count:=mini(cols,n-row*cols)
        var center:=Vector2(1151+(i%cols-(count-1)*.5)*step.x,450+(row-(rows-1)*.5)*step.y)
        _small(owned[i],center,step,i)
    _choose(id)

func _button(parent:Control,rect:Rect2,id:String)->Button:
    var b:=Desk.bare(Button.new())
    UI.place(b,parent,rect)
    b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
    b.accessibility_name=Photos.text(id,"title",english)
    b.set_meta("owns_interaction_feedback",true)
    b.add_theme_stylebox_override("focus",UI.ink_focus())
    b.pressed.connect(_open_old.bind(id))
    return b

func _small(id:String,center:Vector2,step:Vector2,i:int)->void:
    var dims:=Vector2(minf(357,step.x-12),step.y-4)
    var b:=_button(index_sheet,Rect2(center-dims*.5,dims),id)
    b.name="CollectedPhoto_"+id
    var art:=View.place(b,id,Rect2(13,9,dims.x-26,dims.y-61))
    art.pivot_offset=art.size*.5
    art.rotation=[-.036,.021,-.014,.033,-.024][i%5]
    if id in pairs:View.paper_clip(art,false,.45)
    var label:=_line(b,b.accessibility_name,Rect2(0,dims.y-45,dims.x,45),20,INK)
    var face:=Ink.font_for("外婆",english)
    label.add_theme_font_override("font",face)
    var point_size:=25 if english else 22
    while point_size>17 and face.get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,point_size).x>dims.x-5:
        point_size-=1
    label.add_theme_font_size_override("font_size",point_size)
    label.size.y=45
    labels[id]=label
    # Leave enough time to cross the facing page on the way to a paired
    # print. A pass over the next thumbnail should not turn the album.
    var dwell:=Timer.new()
    dwell.one_shot=true
    dwell.wait_time=.18
    b.add_child(dwell)
    b.mouse_entered.connect(func():dwell.start())
    b.mouse_exited.connect(dwell.stop)
    dwell.timeout.connect(_choose.bind(id))
    b.focus_entered.connect(_choose.bind(id))

func _choose(id:String)->void:
    if paired_index>=0 or (id==chosen and is_instance_valid(preview) and preview.get_parent()==page):return
    chosen=id
    if is_instance_valid(preview) and preview.get_parent()==page:
        page.remove_child(preview)
        preview.queue_free()
    for key:String in labels:
        labels[key].add_theme_color_override("font_color",RUST if key==id else INK)
    preview=_lay(Control.new(),page,Rect2(0,0,1600,900))
    _old_print(preview,id)
    if id in pairs:
        var compare:=UI.paper_action(preview,game._tr("同一处，并排看","Same place, side by side"),Rect2(264,742,354,54),_pair.bind(0))
        compare.name="SeeSideBySide"

func _old_print(parent:Control,id:String)->void:
    _line(parent,Photos.text(id,"title",english),Rect2(140,87,606,59),34,LAKE,true)
    var art:=View.place(parent,id,Rect2(169,186,549,410))
    var frame:=_lay(Mount.new(),parent,art.get_rect().grow(10))
    frame.pivot_offset=frame.size*.5
    frame.rotation=-.028
    art.reparent(frame,false)
    art.position=Vector2(10,10)
    if Photos.beside_letter(game.campaign.journey.state)==id:View.paper_clip(art,false,.88)
    var b:=_button(frame,Rect2(Vector2.ZERO,frame.size),id)
    b.name="TurnAlbumPrint"
    _line(parent,Photos.text(id,"note",english),Rect2(148,621,590,106),28,INK,true)

func _open_old(id:String)->void:
    var host:=game
    var back:Callable=get_meta("on_dismiss",Callable())
    var resume:=paired_index
    View.show_photo(host,id,func():
        show_collection(host,back,id)
        if resume>=0 and is_instance_valid(host.modal) and host.modal.name=="KeptPhotoCollection":
            host.modal._pair(resume))

func _pair(at:int)->void:
    var shots:Array=pairs.get(chosen,[])
    while not shots.is_empty():
        var idx:=posmod(at,shots.size())
        var texture:=Print._print_texture(game,shots[idx].file)
        if texture!=null:
            _spread(idx,texture,shots)
            return
        shots.remove_at(idx)
    # The player may move a file after opening the album.
    pairs.erase(chosen)
    _index(chosen)
    turn.grab_focus()

func _spread(idx:int,texture:Texture2D,shots:Array)->void:
    _clear_page()
    paired_index=idx
    _old_print(page,chosen)
    _line(page,game._tr("我也来过这里","I was here, too"),Rect2(860,87,568,59),37,LAKE,true)
    var print_art:=Camera.PhotoPaper.new()
    print_art.name="MyPrint"
    print_art.image=texture
    var dims:=Vector2(315,432) if texture.get_width()<=texture.get_height()*1.1 else Vector2(574,394)
    _lay(print_art,page,Rect2(Vector2(1150,391)-dims*.5,dims))
    print_art.pivot_offset=dims*.5
    print_art.rotation=.032
    var caption:=str(shots[idx].caption)
    if not caption.is_empty():
        var scroll:=ScrollContainer.new()
        scroll.name="MyWords"
        scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
        UI.place(scroll,page,Rect2(871,625,554,98))
        var words:=_line(scroll,caption,Rect2(0,0,540,96),26,INK)
        words.add_theme_font_override("font",Ink.font_for("Anne",english))
        words.size_flags_horizontal=Control.SIZE_EXPAND_FILL
        words.custom_minimum_size.y=96
    if shots.size()>1:
        UI.ink_action(page,"◀",Rect2(293,742,70,54),_pair.bind(idx-1)).name="EarlierPrint"
        _line(page,"%d / %d"%[idx+1,shots.size()],Rect2(366,741,148,54),23,LAKE)
        UI.ink_action(page,"▶",Rect2(519,742,70,54),_pair.bind(idx+1)).name="LaterPrint"
    turn.text=game._tr("翻回相册","Back to the album")
    turn.grab_focus()
    game.sound.play("paper",-7.0)

func request_close()->void:
    if returning:return
    if paired_index>=0:
        _index(chosen)
        turn.grab_focus()
        game.sound.play("paper",-7.0)
        return
    returning=true
    game._dismiss_modal(true)
