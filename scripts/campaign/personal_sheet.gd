extends Control
## A private scrap on the upstairs desk. Only an explicit save changes the local journey.
const UI=preload("res://scripts/ui/paper_ui.gd")
const Ink=preload("res://scripts/campaign/letter_ink.gd")
const LIMIT=2000
var campaign:Node
var editor:TextEdit
var status:Label
var keep:Button
var heading:Label
var closing:=false

static func open(owner_campaign:Node)->void:
    var host:Control=owner_campaign.host
    if is_instance_valid(host.modal) or host.busy:return
    var page=load("res://scripts/campaign/personal_sheet.gd").new()
    host.modal=page
    UI.place(page,host,Rect2(0,0,1600,900))
    page.configure(owner_campaign)

func configure(owner_campaign:Node)->void:
    name="AnnePrivateSheet"
    campaign=owner_campaign
    var shade:=ColorRect.new()
    shade.color=Color(.09,.08,.05,.28)
    UI.place(shade,self,Rect2(0,0,1600,900))
    var sheet:=UI.paper_leaf(self,Rect2(428,85,744,722))
    heading=UI.paper_heading(sheet,"",Rect2(73,47,524,50),30)
    UI.paper_close(sheet,Rect2(621,45,56,54),request_close).name="CancelPrivateSheet"
    editor=TextEdit.new()
    editor.name="PrivateWords"
    editor.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY
    editor.add_theme_font_size_override("font_size",27)
    editor.add_theme_color_override("font_color",Color("504133"))
    editor.add_theme_color_override("caret_color",Color("504133"))
    for mode in ["normal","focus"]:editor.add_theme_stylebox_override(mode,StyleBoxEmpty.new())
    editor.text=str(campaign.journey.state.get("private_sheet",""))
    UI.place(editor,sheet,Rect2(73,124,590,440))
    status=UI.label(sheet,"",Rect2(73,593,355,58),21)
    keep=UI.paper_action(sheet,"",Rect2(439,593,225,58),_save,true)
    keep.name="KeepPrivateSheet"
    editor.text_changed.connect(_measure)
    refresh_language()
    campaign.host.sound.play("paper")
    editor.grab_focus()
    editor.set_caret_line(editor.get_line_count()-1)
    editor.set_caret_column(editor.get_line(editor.get_caret_line()).length())

func refresh_language()->void:
    heading.text=campaign.host._tr("Anne 的信纸","Anne’s stationery")
    editor.accessibility_name=heading.text
    editor.placeholder_text=campaign.host._tr("在这里写字…","Write here…")
    editor.add_theme_color_override("font_placeholder_color",Color("795c43"))
    var hand:=FontVariation.new()
    hand.base_font=Ink.Hand.LATIN if campaign.host.preferences.values.language=="en" else Ink.Hand.MARKER
    hand.fallbacks=[Ink.Hand.PEN,Ink.Hand.FALLBACK]
    editor.add_theme_font_override("font",hand)
    _measure()

func _measure()->void:
    var count:=editor.text.length()
    keep.disabled=count>LIMIT
    status.text=("%d / %d"%[count,LIMIT]) if count>LIMIT-100 else ""
    keep.text=campaign.host._tr("收好","Keep") if not editor.text.strip_edges().is_empty() or not campaign.journey.state.has("private_sheet") else campaign.host._tr("清空信纸","Clear page")
    UI.fit_action(keep,24)

func _save()->void:
    if closing or editor.has_ime_text() or editor.text.length()>LIMIT:return
    var state:Dictionary=campaign.journey.state
    var old:String=state.get("private_sheet","")
    if editor.text.strip_edges().is_empty():state.erase("private_sheet")
    else:state.private_sheet=editor.text
    if not campaign.journey.save():
        if old.is_empty():state.erase("private_sheet")
        else:state.private_sheet=old
        status.text=campaign.host._tr("没存好，再试一次。","Couldn’t save. Try again.")
        return
    request_close()

func request_close()->void:
    if closing or editor.has_ime_text():return
    closing=true
    campaign.host._close(true)

func _input(event:InputEvent)->void:
    if event.is_action_pressed("ui_cancel"):
        get_viewport().set_input_as_handled()
        request_close()
