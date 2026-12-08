extends Control
signal cut(region:Dictionary,index:int)
signal sound(event:String)
const Text=preload("res://extensions/collage_letter/scripts/v3/chinese.gd")
const Paper=preload("res://extensions/collage_letter/scripts/letter_paper.gd")
const FONT=preload("res://assets/fonts/grandma_20261205/Xiaolai-Regular.ttf")
const CutStyle=preload("res://extensions/collage_letter/scripts/v3/cutout_style.gd")
var data:Dictionary={}
var removed:Array=[]
var paper_face:SubViewport
func _ready()->void:
 paper_face=SubViewport.new()
 paper_face.size=Vector2i(size)
 paper_face.disable_3d=true
 paper_face.transparent_bg=true
 paper_face.render_target_update_mode=SubViewport.UPDATE_ONCE
 add_child(paper_face)
 var face:=Node2D.new()
 paper_face.add_child(face)
 face.draw.connect(func():Paper.sheet(face,Rect2(Vector2.ZERO,size),int(data.get("style",1)),false))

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
 return Rect2(30+(local%2)*254,198+(local/2)*86,241,62)
func visible_indices() -> Array:
 return range(page*6,mini(data.get("cuts",[]).size(),page*6+6))
func turn_page(direction:int) -> void:
 var target=clampi(page+direction,0,maxi(0,(data.get("cuts",[]).size()-1)/6))
 if target==page:return
 page=target;tracing=false;active=-1;sound.emit("PAGE_TURN");queue_redraw()
func path(index:int) -> Array:
 var r=region_rect(index)
 return [r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y),r.position]
func _draw() -> void:
 # Paint only the remaining strips: cut-outs really reveal the desk below.
 # Draw a perforated sheet as strips around each cut, leaving genuine holes.
 if not paper_face:return
 remaining_paper(Rect2(0,0,size.x,198))
 for row in 3:
  var top=198+row*86
  remaining_paper(Rect2(0,top,30,62))
  remaining_paper(Rect2(271,top,13,62))
  remaining_paper(Rect2(525,top,30,62))
  for col in 2:
   var idx=page*6+row*2+col
   if not removed.has(idx):remaining_paper(region_rect(idx))
  remaining_paper(Rect2(0,top+62,size.x,24))
 remaining_paper(Rect2(0,456,size.x,size.y-456))
 draw_string(FONT,Vector2(36,40),Text.show(str(data.title)),HORIZONTAL_ALIGNMENT_LEFT,size.x-72,24,Color("455c56"))
 draw_multiline_string(FONT,Vector2(36,77),Text.show(str(data.body)),HORIZONTAL_ALIGNMENT_LEFT,size.x-72,18,4,Color("6a6657"))
 draw_string(FONT,Vector2(442,483),str(page+1)+" / "+str(maxi(1,ceili(data.get("cuts",[]).size()/6.0))),HORIZONTAL_ALIGNMENT_RIGHT,80,16,Color("6a6657"))
 for i in visible_indices():
  if removed.has(i):continue
  var r=region_rect(i)
  var appearance=data.cuts[i].duplicate();appearance.id=data.id;appearance.print_variant=appearance.get("print_variant",CutStyle.variant(data))
  CutStyle.paint(self,r.grow(-6),appearance)
  var word=Text.show(str(data.cuts[i].word));var face=CutStyle.font_for(appearance);var fs=27
  while fs>16 and face.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>r.size.x-28:fs-=1
  draw_string(face,r.position+Vector2(14,(r.size.y-face.get_height(fs))*0.5+face.get_ascent(fs)),word,HORIZONTAL_ALIGNMENT_CENTER,r.size.x-28,fs,CutStyle.ink(appearance))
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
func _gui_input(e:InputEvent) -> void:
 if not scissors:return
 if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
  if e.pressed:
   for i in visible_indices():
    if not removed.has(i) and e.position.distance_to(path(i)[0])<26:
     active=i;node_index=0;tracing=true;blade=path(i)[0];sounded=blade;sound.emit("TOOL_PICK");queue_redraw();accept_event();return
    elif not removed.has(i) and region_rect(i).has_point(e.position):
     removed.append(i);removed.sort();cut.emit(data.cuts[i].duplicate(true),i);sound.emit("PAPER_CUT");queue_redraw();accept_event();return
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
    sound.emit("PAPER_CUT")
    removed.append(active);removed.sort();cut.emit(data.cuts[active].duplicate(true),active);tracing=false;active=-1;queue_redraw()
  accept_event()
