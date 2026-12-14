extends Control
## A print for the children who asked about the sea. Local to this journey.
const UI=preload("res://scripts/ui/paper_ui.gd")
const Camera=preload("res://scripts/ui/field_camera.gd")
const Ink=preload("res://scripts/campaign/first_letter_sheet.gd")
const Prints=preload("res://scripts/ui/kept_photo_view.gd")
const KEY:="town_reply_photo"
var host:Control
var choices:Array[String]=[]
var index:=0
var paper:Camera.PhotoPaper
var caption:Label
var action:Button
var previous:Button
var next:Button
var camera:Button
var problem:Control
var clip:Control
var motion:Tween
var cached:Texture2D
var last_path:=""

# Only allow a camera basename in the game's own album. Never open an arbitrary save path.
static func _allowed(file:String)->bool:
    return file.begins_with("DearSomewhere_") and file.ends_with(".png") and file.is_valid_filename() and file.get_file()==file

static func _print_texture(game:Control,file:String)->Texture2D:
    if not _allowed(file):return null
    var path:String=game._photo_directory().path_join(file)
    if not FileAccess.file_exists(path):return null
    # Read a pinned print at most once per version across visits to the counter.
    var stamp:=FileAccess.get_modified_time(path)
    var last:Dictionary=game.get_meta("town_print",{})
    if last.get("path","")==path and last.get("time",-1)==stamp:return last.texture
    var bytes:=FileAccess.get_file_as_bytes(path)
    if bytes.size()<24 or bytes.slice(0,8)!=PackedByteArray([137,80,78,71,13,10,26,10]):return null
    var image:=Image.new()
    if image.load_png_from_buffer(bytes)!=OK or image.is_empty():return null
    if image.get_width()>720:image.resize(720,maxi(1,roundi(image.get_height()*720.0/image.get_width())),Image.INTERPOLATE_BILINEAR)
    image.generate_mipmaps()
    var texture:=ImageTexture.create_from_image(image)
    game.set_meta("town_print",{"path":path,"time":stamp,"texture":texture})
    return texture

static func update_wall(game:Control,pin:Control,texture:Texture2D=null)->void:
    var old:=pin.get_node_or_null("PinnedPrint")
    if old:
        pin.remove_child(old)
        old.queue_free()
    var file:=str(game.campaign.journey.state.flags.get(KEY,""))
    pin.size.y=167
    if file.is_empty():return
    if texture==null:texture=_print_texture(game,file)
    if texture==null:return
    var mini:=Camera.PhotoPaper.new()
    mini.name="PinnedPrint"
    mini.mouse_filter=MOUSE_FILTER_IGNORE
    mini.image=texture
    mini.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    var height:=85 if texture.get_width()<=texture.get_height()*1.1 else 56
    UI.place(mini,pin,Rect2(21,137,76,height))
    mini.rotation=.055
    Prints.paper_clip(mini,false,.29)
    pin.size.y=137+height+4

# Drop a local print onto the actual last sheet. The clip appears as the
# pointer crosses the page edge, but nothing is saved until a valid release.
var page:Control
var holding:=false
var start_point:=Vector2.ZERO
var rest:=Vector2.ZERO
var return_motion:Tween
var moving:=false

func _on_sheet(point:Vector2)->bool:
    return is_instance_valid(page) and page.is_visible_in_tree() and Rect2(Vector2.ZERO,page.size).has_point(page.get_global_transform().affine_inverse()*point)

func _put_back(animate:bool)->void:
    holding=false
    moving=false
    if not choices.is_empty():clip.visible=choices[index]==host.campaign.journey.state.flags.get(KEY,"")
    if return_motion and return_motion.is_valid():return_motion.kill()
    if animate:
        return_motion=paper.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
        return_motion.tween_property(paper,"position",rest,.18)
    else:
        paper.position=rest

func _notification(what:int)->void:
    if holding and what==NOTIFICATION_WM_WINDOW_FOCUS_OUT:_put_back(false)

func _handle_print(event:InputEvent)->void:
    if choices.is_empty() or not is_visible_in_tree():return
    if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
        if event.pressed:
            if return_motion and return_motion.is_running():return
            start_point=event.global_position
            rest=paper.position
            holding=true
            moving=false
        elif holding:
            var drop:bool=moving and not event.canceled and _on_sheet(event.global_position)
            _put_back(true)
            if drop and choices[index]!=host.campaign.journey.state.flags.get(KEY,""):_toggle()
        paper.accept_event()
    elif holding and event is InputEventMouseMotion:
        var delta:Vector2=event.global_position-start_point
        if not moving and delta.length()<6.0:return
        moving=true
        paper.position=rest+delta
        clip.visible=_on_sheet(event.global_position) or choices[index]==host.campaign.journey.state.flags.get(KEY,"")
        paper.accept_event()

func configure(game:Control,last_sheet:Control)->void:
    page=last_sheet
    host=game
    name="TownReply"
    mouse_filter=MOUSE_FILTER_IGNORE
    var data:Dictionary=host.campaign.journey.state
    var saved:=str(data.flags.get(KEY,""))
    var album:Variant=data.get("closing_photos",[])
    var recent:Array=album.duplicate() if album is Array else []
    recent.reverse()
    recent.push_front(saved)
    var overlay:Control=host.modal
    if overlay.has_meta("new_print"):
        var offered:String=overlay.get_meta("new_print")
        if offered in recent:recent.push_front(offered)
        overlay.remove_meta("new_print")
    for file in recent:
        if file is String and _allowed(file) and file not in choices and FileAccess.file_exists(host._photo_directory().path_join(file)):
            choices.append(file)
    paper=Camera.PhotoPaper.new()
    paper.name="ReplyPrint"
    paper.mouse_filter=MOUSE_FILTER_STOP
    paper.mouse_default_cursor_shape=CURSOR_DRAG
    paper.gui_input.connect(_handle_print)
    paper.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    UI.place(paper,self,Rect2(0,0,348,249))
    paper.rotation=.047
    clip=Prints.paper_clip(paper,false,.79)
    caption=UI.label(paper,"",Rect2(16,201,316,40),23,Color("584634"))
    caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    previous=UI.paper_action(self,"◀",Rect2(0,0,55,53),_browse.bind(-1))
    previous.name="PreviousTownPrint"
    next=UI.paper_action(self,"▶",Rect2(292,0,55,53),_browse.bind(1))
    next.name="NextTownPrint"
    action=UI.paper_action(self,"",Rect2(60,0,226,53),_toggle)
    action.name="PinTownPrint"
    camera=UI.paper_action(self,"",Rect2(54,0,239,52),_take)
    camera.name="TakeTownPrint"
    camera.icon=preload("res://assets/authoring/quickbar_20261106/camera.png")
    camera.add_theme_constant_override("icon_max_width",38)
    camera.add_theme_constant_override("h_separation",7)
    camera.icon_alignment=HORIZONTAL_ALIGNMENT_LEFT
    camera.expand_icon=true
    # Keep a rejected choice beside the print. It must never cover the
    # children's words or travel to another room with Anne.
    problem=UI.paper_leaf(self,Rect2(34,-76,316,56))
    problem.name="PhotoSaveProblem"
    var ink:=Control.new()
    ink.name="PhotoSaveMessage"
    ink.mouse_filter=MOUSE_FILTER_IGNORE
    ink.accessibility_name=host._tr("没存上，再试一次。","Couldn’t save. Try again.")
    UI.place(ink,problem,Rect2(8,0,300,56))
    ink.draw.connect(_draw_problem.bind(ink))
    problem.hide()
    camera.size.x=275
    camera.position.x=36
    visible=false

func _draw_problem(ink:Control)->void:
    var face:=action.get_theme_font("font")
    var text:=ink.accessibility_name
    var pt:=20
    var baseline:=roundf((ink.size.y-face.get_height(pt))*.5+face.get_ascent(pt))
    ink.draw_string(face,Vector2(0,baseline),text,HORIZONTAL_ALIGNMENT_CENTER,ink.size.x,pt,Color("753c2b"))

func reveal(on_last_page:bool)->void:
    if holding and not on_last_page:_put_back(false)
    visible=on_last_page
    if visible:_refresh()
    else:problem.hide()

func _browse(direction:int)->void:
    if choices.size()<2 or holding:return
    problem.hide()
    index=posmod(index+direction,choices.size())
    _refresh()
    _settle_print(.975)

func _refresh()->void:
    var saved:=str(host.campaign.journey.state.flags.get(KEY,""))
    var en:bool=host.preferences.values.language=="en"
    previous.accessibility_name=host._tr("上一张照片","Previous photograph")
    next.accessibility_name=host._tr("下一张照片","Next photograph")
    while not choices.is_empty():
        index=posmod(index,choices.size())
        var candidate:=choices[index]
        if candidate!=last_path:
            if return_motion and return_motion.is_running():return_motion.kill()
            cached=_print_texture(host,candidate)
            last_path=candidate
        if cached!=null:break
        choices.remove_at(index)
    var available:=not choices.is_empty()
    paper.visible=available
    previous.visible=choices.size()>1
    next.visible=previous.visible
    action.visible=available
    camera.text=host._tr("拍一张","Take a photo") if available else host._tr("拍给孩子们看","A photo for the kids")
    camera.position.y=193 if not available else 400
    camera.accessibility_name=camera.text
    camera.add_theme_font_size_override("font_size",21)
    if not available:return
    var file:=choices[index]
    clip.visible=file==saved
    var square:=cached.get_width()<=cached.get_height()*1.1
    var h:=387 if square else 250
    paper.size.y=h
    paper.pivot_offset=paper.size*.5
    if not (return_motion and return_motion.is_running()):paper.position=Vector2(0,0 if square else 72)
    paper.image=cached
    paper.queue_redraw()
    caption.position.y=h-48
    caption.add_theme_font_override("font",Ink.EN_HAND if en else Ink.ZH_HAND)
    var meta:=Camera.photo_metadata(host._photo_directory().path_join(file))
    caption.text=Camera.Metadata.location_label(meta,host.preferences.values.language) if not meta.is_empty() else ""
    if caption.text.is_empty():caption.text="Solmere"
    caption.clip_text=true
    caption.autowrap_mode=TextServer.AUTOWRAP_OFF
    caption.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
    var y:=paper.position.y+h+30
    for button:Button in [previous,next,action]:button.position.y=y
    camera.position.y=y+63
    action.text=host._tr("取下照片","Unpin photo") if saved==file else (host._tr("换成这张","Use this one") if not saved.is_empty() else host._tr("夹在信旁","Pin by the letter"))
    action.accessibility_name=action.text
    UI.fit_action(action,22)

func _toggle()->void:
    if holding or choices.is_empty() or not is_visible_in_tree():return
    var journey=host.campaign.journey
    if not journey.active() or not journey.state.events.solmere.done:return
    var old:=str(journey.state.flags.get(KEY,""))
    var file:=choices[index]
    if old!=file and not FileAccess.file_exists(host._photo_directory().path_join(file)):
        choices.remove_at(index)
        _refresh()
        return
    if old==file:journey.state.flags.erase(KEY)
    else:journey.state.flags[KEY]=file
    if not journey.save():
        if old.is_empty():journey.state.flags.erase(KEY)
        else:journey.state.flags[KEY]=old
        host.set_meta("last_save_diagnostic",journey.last_error)
        problem.show()
        return
    problem.hide()
    var pin:=host.stage.find_child("TownLetter",true,false) as Control
    if pin:update_wall(host,pin,cached)
    if old!=file:host.sound.play("snap",-6.0)
    _refresh()
    _settle_print(.95)

func _settle_print(factor:float)->void:
    if motion and motion.is_valid():motion.kill()
    motion=paper.create_tween()
    paper.scale=Vector2.ONE*factor
    motion.tween_property(paper,"scale",Vector2.ONE,.22).set_trans(Tween.TRANS_SINE)

func _take()->void:
    if holding or not is_visible_in_tree() or host.busy:return
    var game:=host
    var pin:=game.stage.find_child("TownLetter",true,false) as Button
    if not is_instance_valid(pin):return
    game._close()
    game._camera()
    if game.modal is Camera:
        # A camera opens on the last print in the entire album, which may belong
        # to another journey. Only a new shutter event may override this selection.
        var selected:={"file":choices[index] if not choices.is_empty() else ""}
        game.modal.photo_saved.connect(func(path:String):selected.file=path.get_file())
        game.modal.closed.connect(_return_to_letter.bind(game,pin,selected),CONNECT_ONE_SHOT)
    else:
        _return_to_letter(game,pin,{"file":""})

# The old viewer has already been released. Keep callbacks independent of its lifetime.
static func _return_to_letter(game:Control,pin:Button,selected:Dictionary)->void:
    if not is_instance_valid(game) or not is_instance_valid(pin) or not pin.is_visible_in_tree():return
    if game.busy or is_instance_valid(game.modal):return
    pin.set_meta("reply_page",selected.file)
    pin.call_deferred("emit_signal","pressed")
