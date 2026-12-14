extends Control
signal cut(region:Dictionary,index:int)
signal sound(event:String)
const Text=preload("res://extensions/collage_letter/scripts/v3/chinese.gd")
const Paper=preload("res://extensions/collage_letter/scripts/letter_paper.gd")
const FONT=preload("res://assets/fonts/grandma_20261205/Xiaolai-Regular.ttf")
const CutStyle=preload("res://extensions/collage_letter/scripts/v3/cutout_style.gd")
const Picture=preload("res://extensions/collage_letter/scripts/v3/folio_picture.gd")
var inline_folio:=false
var paper_background:Node2D
var data:Dictionary={}
var removed:Array=[]
var browsing:=-1
var paper_face:SubViewport
func _ready()->void:
 mouse_exited.connect(_browse.bind(-1))
 focus_exited.connect(_browse.bind(-1))
 paper_face=SubViewport.new()
 paper_face.size=Vector2i(size)
 paper_face.disable_3d=true
 paper_face.transparent_bg=true
 paper_face.render_target_update_mode=SubViewport.UPDATE_ONCE
 add_child(paper_face)
 paper_background=Node2D.new()
 paper_face.add_child(paper_background)
 paper_background.draw.connect(func():Paper.sheet(paper_background,Rect2(Vector2.ZERO,size),int(data.get("style",1)),false))

func remaining_paper(rect:Rect2)->void:
 draw_texture_rect_region(paper_face.get_texture(),rect,rect)

var scissors=false
var active=-1
var node_index=0
var tracing=false
var blade:=Vector2.ZERO
var sounded:=Vector2.ZERO
var page=0
func region_rect(index:int) -> Rect2:
 var local=index%6
 if inline_folio:return Rect2(27+(local%2)*254,104+(local/2)*112,244,96)
 return Rect2(30+(local%2)*254,198+(local/2)*86,241,62)
func visible_indices() -> Array:
 return range(page*6,mini(data.get("cuts",[]).size(),page*6+6))
func show_stock(entry:Dictionary, used:Array, at_page:int)->void:
 data=entry
 browsing=-1
 accessibility_description=description() if data.has("notes") else ""
 removed=used.duplicate()
 page=clampi(at_page,0,page_count()-1)
 active=-1
 tracing=false
 if is_instance_valid(paper_background):
  paper_background.queue_redraw()
  paper_face.render_target_update_mode=SubViewport.UPDATE_ONCE
 queue_redraw()
func page_count()->int:
 return maxi(1,ceili(data.get("cuts",[]).size()/6.0))
func turn_page(direction:int) -> void:
 var target=clampi(page+direction,0,page_count()-1)
 if target==page:return
 page=target;tracing=false;active=-1;_browse(-1);sound.emit("PAGE_TURN");queue_redraw()

func description()->String:
 if data.has("notes") and data.notes.has(browsing):return str(data.notes[browsing])
 return str(data.get("body_en",data.body)) if Text.locale=="en" else Text.show(str(data.body))

func _browse(index:int)->void:
 if browsing==index:return
 browsing=index
 accessibility_description=description()
 queue_redraw()

func browse_next(direction:int)->void:
 var slots:=visible_indices()
 if slots.is_empty():return
 var start:=slots.find(browsing)
 if start<0 and direction<0:start=0
 _browse(slots[posmod(start+direction,slots.size())])
func path(index:int) -> Array:
 var r=region_rect(index)
 return [r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y),r.position]
func _draw() -> void:
 # Paint only the remaining strips: cut-outs really reveal the desk below.
 # Draw a perforated sheet as strips around each cut, leaving genuine holes.
 if not paper_face:return
 var row_rect:=region_rect(0)
 remaining_paper(Rect2(0,0,size.x,row_rect.position.y))
 for row in 3:
  var left:=region_rect(row*2)
  var right:=region_rect(row*2+1)
  remaining_paper(Rect2(0,left.position.y,left.position.x,left.size.y))
  remaining_paper(Rect2(left.end.x,left.position.y,right.position.x-left.end.x,left.size.y))
  remaining_paper(Rect2(right.end.x,right.position.y,size.x-right.end.x,left.size.y))
  for col in 2:
   var idx:int=page*6+row*2+col
   if not removed.has(idx):remaining_paper(region_rect(idx))
  var bottom:=region_rect((row+1)*2).position.y if row<2 else size.y
  remaining_paper(Rect2(0,left.end.y,size.x,bottom-left.end.y))
 var title:=str(data.get("title_en",data.title)) if Text.locale=="en" else Text.show(str(data.title))
 var point:=32 if inline_folio else 24
 while point>19 and FONT.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,point).x>size.x-64:point-=1
 draw_string(FONT,Vector2(33,44),title,HORIZONTAL_ALIGNMENT_LEFT,size.x-66,point,Color("455c56"))
 draw_multiline_string(FONT,Vector2(34,76),description(),HORIZONTAL_ALIGNMENT_LEFT,size.x-70,18,3,Color("6a6657"),2)
 var count:=str(page+1)+" / "+str(page_count())
 draw_string(FONT,Vector2(407,448 if inline_folio else 483),count,HORIZONTAL_ALIGNMENT_RIGHT,96,18,Color("6a6657"))
 for i in visible_indices():
  if browsing==i:
   draw_rect(region_rect(i).grow(2),Color("54766a"),false,2,true)
  if removed.has(i):continue
  var r=region_rect(i)
  var appearance=data.cuts[i].duplicate();appearance.id=data.id;appearance.print_variant=appearance.get("print_variant",CutStyle.variant(data))
  var art:=Picture.texture(appearance)
  if art:
   var window:=r.grow(-7)
   if appearance.get("kind")=="photo":
    Paper.paint(self,window,1,true)
    window=window.grow(-6)
   var drawn:=Picture.fit(art,window)
   draw_texture_rect(art,drawn,false)
  else:
   CutStyle.paint(self,r.grow(-6),appearance)
   var word=Text.show(str(data.cuts[i].word))
   var face=CutStyle.font_for(appearance)
   var fs=43 if inline_folio else 27
   while fs>16 and face.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>r.size.x-28:fs-=1
   draw_string(face,r.position+Vector2(14,(r.size.y-face.get_height(fs))*.5+face.get_ascent(fs)),word,HORIZONTAL_ALIGNMENT_CENTER,r.size.x-28,fs,CutStyle.ink(appearance))
  if scissors:
   var p=path(i)
   for n in 4:draw_dashed_line(p[n],p[n+1],Color(0.30,0.39,0.35,0.28),1,6)
   draw_line(p[0],p[0]+Vector2(9,0),Color("947858"),2,true)
   if active==i and tracing:
    var score:=PackedVector2Array()
    for n in range(node_index+1):score.append(p[n])
    if score[-1].distance_to(blade)>0.1:score.append(blade)
    if score.size()>1:
     draw_set_transform(Vector2(0,1.8));draw_polyline(score,Color("f7e6c4"),2,true)
     draw_set_transform(Vector2.ZERO);draw_polyline(score,Color("735b48"),1.6,true)
 if tracing and active>=0:
  draw_set_transform(blade,-0.48)
  draw_texture_rect(preload("res://modules/letter_office/gripped_knife.png"),Rect2(-1,-4,94,15),false)
  draw_set_transform(Vector2.ZERO)
func take_region(index:int)->void:
 if index not in visible_indices() or index in removed:return
 removed.append(index)
 removed.sort()
 cut.emit(data.cuts[index].duplicate(true),index)
 sound.emit("PAPER_CUT")
 queue_redraw()
func _gui_input(e:InputEvent) -> void:
 if not scissors:return
 if data.has("notes") and not tracing and (e is InputEventMouseMotion or e is InputEventMouseButton):
  var slot:=-1
  for i:int in visible_indices():
   if region_rect(i).has_point(e.position):
    slot=i
    break
  _browse(slot)
 if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
  if e.pressed:
   for i in visible_indices():
    if not removed.has(i) and e.position.distance_to(path(i)[0])<26:
     active=i;node_index=0;tracing=true;blade=path(i)[0];sounded=blade;sound.emit("TOOL_PICK");queue_redraw();accept_event();return
    elif not removed.has(i) and region_rect(i).has_point(e.position):
     take_region(i);accept_event();return
  else:tracing=false;active=-1;queue_redraw()
 elif e is InputEventMouseMotion and tracing and active>=0:
  var points=path(active)
  var next:Vector2=points[node_index+1]
  var projected:=Geometry2D.get_closest_point_to_segment(e.position,points[node_index],next)
  if projected.distance_to(e.position)<25 and projected.distance_squared_to(next)<blade.distance_squared_to(next):
   blade=projected;queue_redraw()
   if blade.distance_to(sounded)>24:sound.emit("KNIFE_SLICE");sounded=blade
  if e.position.distance_to(next)<16:
   blade=next;node_index+=1;queue_redraw()
   if node_index==4:
    take_region(active)
    tracing=false;active=-1;queue_redraw();queue_redraw()
  accept_event()
