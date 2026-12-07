extends Control
## The exposed edge of each sheet remains reachable in the pile.
signal changed(index:int)
const UI=preload("res://scripts/ui/paper_ui.gd")
const Mail=preload("res://scripts/campaign/authored_mail.gd")
const Sheet=preload("res://scripts/campaign/first_letter_sheet.gd")
const PAGE:=Vector2(628,812)
const REST:=Vector2(486,44)
var leaves:Array[Control]=[]
var current:=0
var held:Control
var start:=Vector2.ZERO
var at_rest:=Vector2.ZERO
var direction:=0
var motion:Tween
var returning:Control
var documents:Array[RichTextLabel]=[]
var active_document:StringName

func configure(pages:Array,id:String,role:String,english:bool,index:int,document_name:StringName=&"KeptLetterDocument")->void:
    active_document=document_name
    mouse_filter=MOUSE_FILTER_IGNORE
    for i in pages.size():
        var leaf:=Control.new()
        leaf.name="Leaf_"+str(i)
        UI.place(leaf,self,Rect2(REST,PAGE))
        leaf.focus_mode=FOCUS_ALL
        leaf.mouse_default_cursor_shape=CURSOR_DRAG
        var bounds:=Rect2(Vector2.ZERO,PAGE)
        if id=="grandmother":
            var paper:=TextureRect.new()
            var atlas:=AtlasTexture.new()
            atlas.atlas=Sheet.Seal.Art.texture("grandmother_sheet")
            atlas.region=Sheet.PAPER
            paper.texture=atlas
            paper.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
            paper.stretch_mode=TextureRect.STRETCH_SCALE
            UI.place(paper,leaf,bounds)
            Mail.filter_paper(paper)
            paper.mouse_filter=MOUSE_FILTER_IGNORE
        else:
            bounds=Mail.place_reading_sheet(leaf,role,bounds,Mail.letter_tint(id,i))
        var words:=UI.body(leaf,str(pages[i]),bounds.grow_individual(-32,-35,-32,-69),25 if english else 26)
        words.name="LetterText"
        words.mouse_filter=MOUSE_FILTER_IGNORE
        words.scroll_active=false
        words.add_theme_font_override("normal_font",Sheet.EN_HAND if english else Sheet.ZH_HAND)
        words.add_theme_color_override("default_color",Color("423a34"))
        words.add_theme_constant_override("line_separation",2)
        if id=="last_letter":
            preload("res://scripts/campaign/letter_ink.gd").apply(words,leaf,bounds,id,str(pages[i]),english,i)
        var mark:=Label.new()
        mark.name="PageNumber"
        mark.text="%d / %d"%[i+1,pages.size()]
        mark.add_theme_font_override("font",Sheet.EN_HAND)
        mark.add_theme_font_size_override("font_size",23)
        mark.add_theme_color_override("font_color",UI.INK)
        mark.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
        mark.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
        mark.mouse_filter=MOUSE_FILTER_IGNORE
        UI.place(mark,leaf,Rect2(bounds.position.x,bounds.end.y-60,bounds.size.x,37))
        leaf.accessibility_name=("Sheet %d of %d" if english else "第 %d 张，共 %d 张")%[i+1,pages.size()]
        documents.append(words)
        leaves.append(leaf)
        leaf.gui_input.connect(_handle.bind(i))
    current=clampi(index,0,leaves.size()-1)
    _arrange()

func _arrange()->void:
    for i in leaves.size():
        var leaf:=leaves[i]
        var read_already:=i<current
        leaf.position=REST+Vector2(-235+(i-current+1)*14,24+(i-current+1)*4) if read_already else REST+Vector2(18,6)*(i-current)
        leaf.rotation=deg_to_rad(-4.0) if read_already else deg_to_rad(0.8*(i-current))
        leaf.mouse_filter=MOUSE_FILTER_STOP if i==current or i==current-1 else MOUSE_FILTER_IGNORE
        leaf.focus_mode=FOCUS_ALL if i==current or i==current-1 else FOCUS_NONE
        documents[i].name=active_document if i==current else &"LetterText"
    _stack_in_order()
    leaves[current].grab_focus()

func _stack_in_order()->void:
    # Sibling order governs both painting and pointer hits within this stack.
    for index in current:
        move_child(leaves[index],-1)
    for index in range(leaves.size()-1,current-1,-1):
        move_child(leaves[index],-1)

func _finish_return()->void:
    if motion and motion.is_valid():
        motion.kill()
    if is_instance_valid(returning):
        returning.position=at_rest
        returning=null

func turn(step:int)->void:
    var next:=clampi(current+step,0,leaves.size()-1)
    if next==current:return
    _finish_return()
    held=null
    current=next
    _arrange()
    changed.emit(current)

func _handle(event:InputEvent,index:int)->void:
    if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
        if event.pressed:
            _finish_return()
            held=leaves[index]
            move_child(held,-1)
            direction=1 if index==current else -1
            start=event.global_position
            at_rest=held.position
        elif held!=null:
            accept_event()
            var travel:float=(start.x-event.global_position.x)*direction
            var card:=held
            held=null
            if not event.canceled and travel>77 and current+direction>=0 and current+direction<leaves.size():
                turn(direction)
            else:
                _stack_in_order()
                returning=card
                motion=create_tween()
                motion.tween_property(card,"position",at_rest,.16)
            return
        accept_event()
    elif event is InputEventMouseMotion and held!=null:
        held.position=at_rest+Vector2(clampf(event.global_position.x-start.x,-260,260),clampf(event.global_position.y-start.y,-38,38))
        accept_event()
    elif event.is_action_pressed("ui_accept"):
        accept_event()
        turn(1 if index==current else -1)

func _notification(what:int)->void:
    if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT and held!=null:
        held.position=at_rest
        held=null
        _arrange()
