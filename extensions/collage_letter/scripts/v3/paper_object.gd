extends Control
## A single physical paper surface, shared by clues and all composer modes.
signal picked(paper)
signal dropped(paper,release_at:Vector2)
signal examined(paper)
signal changed(paper)
enum State { FLAT, HOVERED, HELD, DRAGGING, SNAPPED, FIXED }
const Text=preload("res://extensions/collage_letter/scripts/v3/chinese.gd")
const Paper = preload("res://extensions/collage_letter/scripts/letter_paper.gd")
const FONT = preload("res://assets/fonts/grandma_20261205/Xiaolai-Regular.ttf")
const FolioPicture=preload("res://extensions/collage_letter/scripts/v3/folio_picture.gd")
const Leaves=preload("res://modules/letter_office/atelier/leaves.gd")
const CutStyle=preload("res://extensions/collage_letter/scripts/v3/cutout_style.gd")
var data:Dictionary={}
var state=State.FLAT
var reverse=false
var start=Vector2.ZERO
var source_ids:Array=[]
var movable=true
var resizable=false
var resizing=false
var lift=0.0
var held_scale=Vector2.ONE
var held_position:=Vector2.ZERO
var held_rotation:=0.0
var held_depth:=0
var cut_indices:Array=[]
var turn=0.0
var artwork:Texture2D
var visible_art:BitMap
var crop_grip:=Vector2.INF
var tape_line:=PackedVector2Array()
func setup(d:Dictionary,at:Vector2,dimensions:Vector2=Vector2(162,128)) -> void:
 data=d.duplicate(true);position=at;size=dimensions;pivot_offset=size/2
 if data.get("kind","")=="tape" and data.has("path"):
  for v:Array in data.path:tape_line.append(Vector2(v[0],v[1]))
  # Old saves contain raw pointer samples. Keep the authored arrays intact.
  if not data.get("fitted_tape",false):
   tape_line=preload("res://modules/letter_office/tape_ribbon.gd").relax(tape_line)
 if data.has("asset_path"):_load_picture()
 source_ids=d.get("source_ids",[d.id]).duplicate()
 mouse_filter=Control.MOUSE_FILTER_STOP

# Restore from the uncut source each time, including in the scrap drawer and
# seal preview. Numbered commission fragments retain their original identity.
func _load_picture()->void:
 artwork=FolioPicture.texture(data)
 visible_art=null
 crop_grip=Vector2.INF
 if not artwork or data.get("masks",[]).is_empty():return
 var pixels:=artwork.get_image()
 if not pixels or pixels.is_compressed() and pixels.decompress()!=OK:return
 pixels.clear_mipmaps()
 pixels.convert(Image.FORMAT_RGBA8)
 var cutter:=Leaves.new()
 for mask:Dictionary in data.masks:cutter.apply_cut(pixels,mask,artwork.get_size())
 cutter.free()
 visible_art=BitMap.new()
 visible_art.create_from_image_alpha(pixels,.08)
 crop_grip=_picture_grip(pixels.get_used_rect())
 pixels.fix_alpha_edges()
 pixels.generate_mipmaps()
 artwork=ImageTexture.create_from_image(pixels)

func set_picture_masks(masks:Array)->void:
 if masks.is_empty():data.erase("masks")
 else:data.masks=masks.duplicate(true)
 _load_picture()
 changed.emit(self)
 queue_redraw()

func _image_bounds()->Rect2:
 var area:=Rect2(Vector2.ZERO,size)
 if data.kind=="photo":area=Rect2(Vector2(7,7),size-Vector2(14,24))
 return FolioPicture.fit(artwork,area)

# The old rectangular handle can sit entirely outside a heart or a narrow
# strip. Keep it on a visible edge without turning clear pixels into targets.
func _picture_grip(bounds:Rect2i)->Vector2:
 var area:=_image_bounds()
 var unit:=area.size/Vector2(visible_art.get_size())
 var visible_size:=Vector2(bounds.size)*unit
 if minf(visible_size.x,visible_size.y)<18:return Vector2.INF
 var best:=-1
 var at:=Vector2.INF
 for y in range(bounds.end.y-1,bounds.position.y-1,-2):
  for x in range(bounds.end.x-1,bounds.position.x-1,-2):
   if x+y<=best:break
   if visible_art.get_bit(x,y):
    best=x+y
    at=area.position+(Vector2(x,y)+Vector2(.5,.5))*unit
    break
 return at

func _ready() -> void:
 mouse_entered.connect(func():
  if state==State.FLAT:state=State.HOVERED;lift=0 if data.get("fragment",false) else 3;queue_redraw())
 mouse_exited.connect(func():
  if state==State.HOVERED:state=State.FLAT;lift=0;queue_redraw())
func _gui_input(e:InputEvent) -> void:
 if e is InputEventMouseButton:
  if e.button_index==MOUSE_BUTTON_LEFT and e.pressed:
   if e.double_click:examined.emit(self);accept_event();return
   if not movable:return
   if e.canceled:return
   state=State.HELD;start=get_global_transform()*e.position;held_scale=scale
   held_position=position;held_rotation=rotation;held_depth=z_index
   resizing=data.get("kind","")!="tape" and resizable and e.position.x>size.x-minf(14,size.x*0.25) and e.position.y>size.y-minf(14,size.y*0.25)
   if visible_art:resizing=resizable and e.position.distance_to(crop_grip)<8
   lift=0 if data.get("fragment",false) else 8
   z_index=maxi(held_depth,3);picked.emit(self);queue_redraw();accept_event()
  elif e.button_index==MOUSE_BUTTON_RIGHT and e.pressed and not data.get("fragment",false):
   flip();accept_event()
  elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
   if movable:rotation_degrees+=2 if e.button_index==MOUSE_BUTTON_WHEEL_UP else -2;changed.emit(self);queue_redraw()
   accept_event()
func in_hand()->bool:
 return state in [State.HELD,State.DRAGGING]
func cancel_drag()->bool:
 if not in_hand():return false
 state=State.FLAT;resizing=false;lift=0;z_index=held_depth
 position=held_position;rotation=held_rotation;scale=held_scale
 queue_redraw()
 return true
func _notification(what:int)->void:
 if what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_APPLICATION_FOCUS_OUT]:cancel_drag()
func _track(at:Vector2)->void:
 var inv:Transform2D=get_parent().get_global_transform().affine_inverse()
 var delta:Vector2=inv.basis_xform(at-start)
 if resizing:
  delta=delta.rotated(-rotation)
  scale=(held_scale+delta/size).clamp(Vector2.ONE*.35,Vector2.ONE*2.2)
 else:
  position=held_position+delta
  position.x=clampf(position.x,-size.x*0.25,1400-size.x*0.35);position.y=clampf(position.y,133,790-size.y*0.3)
 queue_redraw()
func _input(e:InputEvent) -> void:
 if not in_hand():return
 if (e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE
   or e is InputEventMouseButton and (e.canceled or (e.pressed and e.button_index==MOUSE_BUTTON_RIGHT))
   or e is InputEventMouseMotion and not (e.button_mask & MOUSE_BUTTON_MASK_LEFT)):
  cancel_drag()
 elif e is InputEventMouseMotion:
  state=State.DRAGGING
  _track(e.position)
 elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and not e.pressed:
  var moved:bool=state==State.DRAGGING or start.distance_to(e.position)>1.0
  if moved:_track(e.position)
  var can_store:bool=moved and not resizing
  state=State.FLAT;resizing=false;lift=0;z_index=held_depth
  move_to_front()
  if can_store:dropped.emit(self,e.position)
  changed.emit(self);queue_redraw()
 else:return
 get_viewport().set_input_as_handled()
func flip() -> void:
 if turn>0:return
 turn=1;var tw=create_tween();var original=scale.x
 tw.tween_property(self,"scale:x",0.02,0.16)
 tw.tween_callback(func():reverse=not reverse;queue_redraw();changed.emit(self))
 tw.tween_property(self,"scale:x",original,0.18);tw.tween_callback(func():turn=0)
func _draw() -> void:
 if data.is_empty():return
 var r=Rect2(Vector2(0,-lift),size)
 if lift>0:draw_rect(Rect2(Vector2(4,6+lift),size),Color(0.22,0.15,0.1,0.16))
 if artwork:
  var art_box:=_image_bounds()
  art_box.position+=r.position
  if data.kind=="photo" and visible_art==null:
   Paper.paint(self,r,1,true);draw_texture_rect(artwork,art_box,false)
  else:
   draw_texture_rect(artwork,Rect2(art_box.position+Vector2(3,4+lift*.3),art_box.size),false,Color(.25,.19,.12,.18))
   draw_texture_rect(artwork,art_box,false)
  draw_held_outline(r);return
 if data.get("kind","")=="tape":
  if data.has("path"):
   draw_set_transform(Vector2(0,-lift))
   preload("res://modules/letter_office/tape_ribbon.gd").paint(self,tape_line)
   draw_set_transform(Vector2.ZERO)
   return
  draw_rect(r,Color("d1ad665f"))
  draw_line(r.position,Vector2(r.end.x,r.position.y),Color("fff3cf94"),1)
  draw_held_outline(r);return
 if str(data.get("kind","")).begins_with("tear") and not reverse:
  var poly=PackedVector2Array();var edge=[]
  for n in 18:
   var y=float(n)/17*size.y-lift
   var jag=(sin(n*2.4)+sin(n*0.9))*4.0*sin(float(n)/17*PI)
   edge.append(Vector2(jag,y))
  if data.kind=="tear_left":
   poly.append(Vector2(0,-lift))
   for p in edge:poly.append(p+Vector2(size.x,0))
   poly.append(Vector2(0,size.y-lift))
  else:
   poly.append(Vector2(size.x,-lift));poly.append(Vector2(size.x,size.y-lift))
   for n in range(edge.size()-1,-1,-1):poly.append(edge[n])
  var shadow=PackedVector2Array();var uv=PackedVector2Array()
  for p in poly:shadow.append(p+Vector2(3,5));uv.append((p+Vector2(0,lift))/size)
  draw_colored_polygon(shadow,Color(0.25,0.18,0.1,0.18));draw_colored_polygon(poly,Color("f5ebce"))
 elif data.get("fragment",false):CutStyle.paint(self,r,data,lift)
 else:Paper.paint(self,r,int(data.get("style",1)),true)
 var ink=Color("405b63") if str(data.id).begins_with("mara") else Color("4c493f")
 if str(data.id).begins_with("june") or data.id=="literature":ink=Color("98584c")
 if reverse:
  draw_multiline_string(FONT,Vector2(12,25-lift),Text.show(str(data.get("back","纸背的纤维，透出浅浅的墨迹。"))),HORIZONTAL_ALIGNMENT_LEFT,size.x-24,19,7,ink)
  return
 if data.get("fragment",false):
  var f=CutStyle.font_for(data)
  var fs=27
  var word=Text.show(str(data.get("word","")))
  while fs>13 and f.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>size.x-14:fs-=1
  draw_string(f,Vector2(7,(size.y-f.get_height(fs))*0.5+f.get_ascent(fs)-lift),word,HORIZONTAL_ALIGNMENT_CENTER,size.x-14,fs,CutStyle.ink(data))
 else:
  draw_string(FONT,Vector2(12,20-lift),Text.show(str(data.get("title",""))),HORIZONTAL_ALIGNMENT_LEFT,size.x-24,12,ink)
  draw_line(Vector2(12,28-lift),Vector2(size.x-12,28-lift),Color(0.36,0.36,0.30,0.25),1)
  var lines=str(data.get("body","")).count("\n")+1
  var fs=mini(15 if size.x<210 else 21,maxi(10,int((size.y-53)/maxi(1,lines)*0.78)))
  draw_multiline_string(FONT,Vector2(12,49-lift),Text.show(str(data.get("body",""))),HORIZONTAL_ALIGNMENT_LEFT,size.x-24,fs,9,ink)
  if data.get("kind","")=="receipt":
   for x in range(8,int(size.x-8),7):draw_line(Vector2(x,size.y-6-lift),Vector2(x+3,size.y-6-lift),Color("b7aa89"),1)
  if data.get("kind","").begins_with("tear"):
   var x= size.x-2 if data.kind=="tear_left" else 2
   for y in range(4,int(size.y-5),8):draw_line(Vector2(x,y-lift),Vector2(x+(-4 if x>5 else 4),y+4-lift),Color("b3a98f"),1)
 draw_held_outline(r)
func draw_held_outline(r:Rect2) -> void:
 if visible_art:
  if resizable and crop_grip.is_finite() and state in [State.HOVERED,State.HELD,State.DRAGGING]:
   draw_circle(crop_grip,5,Color("fff4d8"))
   draw_circle(crop_grip,3.5,Color("57746d"))
  return
 if state in [State.HELD,State.DRAGGING]:
  draw_rect(r.grow(3),Color(0.28,0.39,0.37,0.45),false,1)
  if resizable:draw_circle(size-Vector2(5,5),4,Color("57746d"))

func _has_point(point:Vector2)->bool:
 if visible_art:
  var area:=_image_bounds()
  if not area.has_point(point):return false
  var dims:=visible_art.get_size()
  var cell:=Vector2i((point-area.position)/area.size*Vector2(dims))
  return visible_art.get_bitv(cell.clamp(Vector2i.ZERO,dims-Vector2i.ONE))
 if data.get("kind","")=="tape" and data.has("path"):
  for i in range(1,tape_line.size()):
   var a:=tape_line[i-1]
   var b:=tape_line[i]
   if a!=b and Geometry2D.get_closest_point_to_segment(point,a,b).distance_to(point)<=10:return true
  return false
 return Rect2(Vector2.ZERO,size).has_point(point)
