extends Control
signal changed
signal fragment_released(piece,release_at:Vector2)
signal picked
const Piece=preload("res://extensions/collage_letter/scripts/v3/paper_object.gd")
const Paper=preload("res://extensions/collage_letter/scripts/letter_paper.gd")
const Desk=preload("res://modules/letter_office/desk_view.gd")
const PAGE=Rect2(568,154,414,585)
var fragments:Array=[]
var mode="HELP"
var owner_name="Mara"
var selected
var read_only=false
var paper_style=1
var custom_stock:=-1
var studio_texture: Texture2D
var studio_overlay:TextureRect
var typed_body := ""
var typed_styles := ""
var writer:TextEdit
var handwritten:=false
var _typewritten:=""
var _old_styles:=""
const CutStyle=preload("res://extensions/collage_letter/scripts/v3/cutout_style.gd")
func _ready() -> void:
 mouse_filter=Control.MOUSE_FILTER_IGNORE;size=Vector2(1440,810)
 texture_filter=TEXTURE_FILTER_LINEAR
func _draw() -> void:
 if custom_stock>=0:preload("res://modules/letter_office/studio/letter_paper.gd").paint(self,PAGE,custom_stock,true)
 elif paper_style in [1,3]:Desk.sheet(self,PAGE,paper_style==3)
 else:Paper.sheet(self,PAGE,paper_style)
 if not writer or writer.self_modulate.a==0:
  preload("res://modules/letter_office/type_slugs.gd").paint_mixed(self,typed_body,typed_styles,PAGE.position+Vector2(20,32),Vector2(15,24))

# One sheet, with the same shaped text below the movable scraps and in the fold.
# A legacy typewritten draft keeps its original stops until its text changes.
func install_writer(written:bool)->void:
 handwritten=written
 if not written:
  _typewritten=typed_body
  _old_styles=typed_styles
 if read_only and not written:return
 writer=TextEdit.new()
 writer.name="CommissionText"
 writer.position=PAGE.position
 writer.size=PAGE.size
 writer.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY
 var margins:=StyleBoxEmpty.new()
 margins.content_margin_left=25
 margins.content_margin_right=25
 margins.content_margin_top=27
 margins.content_margin_bottom=27
 for key in ["normal","focus","read_only"]:writer.add_theme_stylebox_override(key,margins)
 writer.add_theme_font_override("font",Piece.FONT)
 writer.add_theme_font_size_override("font_size",21)
 writer.add_theme_constant_override("line_spacing",4)
 for key in ["font_color","font_readonly_color"]:writer.add_theme_color_override(key,Color("46372d"))
 writer.add_theme_color_override("caret_color",Color("944f39"))
 writer.add_theme_color_override("selection_color",Color("b88c7555"))
 writer.text=typed_body
 writer.editable=not read_only
 if read_only:
  writer.mouse_filter=Control.MOUSE_FILTER_IGNORE
  writer.focus_mode=Control.FOCUS_NONE
 else:
  writer.focus_entered.connect(_show_ink)
  writer.focus_exited.connect(_show_ink)
  writer.text_changed.connect(sync_writing)
 add_child(writer)
 move_child(writer,0)
 if not read_only:_show_ink()

func _show_ink()->void:
 var focused:=writer.is_inside_tree() and writer.has_focus()
 if focused:selected=null
 writer.self_modulate.a=1.0 if handwritten or typed_body.is_empty() or focused else 0.0
 queue_redraw()

# The native text undo stack can take a draft all the way back to its old type.
func sync_writing()->void:
 if read_only or not writer or writer.has_ime_text() or typed_body==writer.text:return
 typed_body=writer.text
 handwritten=typed_body!=_typewritten
 typed_styles="" if handwritten else _old_styles
 _show_ink()
 changed.emit()

func _select_fragment(piece)->void:
 if writer and writer.has_focus():writer.release_focus()
 selected=piece

func install_studio(encoded:String)->void:
 studio_texture=null
 if not encoded.is_empty():
  var sheet:=Image.new()
  if sheet.load_png_from_buffer(Marshalls.base64_to_raw(encoded))==OK:studio_texture=ImageTexture.create_from_image(sheet)
 set_studio_texture(studio_texture)

func set_studio_texture(tex:Texture2D)->void:
 studio_texture=tex
 if not is_instance_valid(studio_overlay) and tex:
  studio_overlay=TextureRect.new()
  studio_overlay.position=PAGE.position
  studio_overlay.size=PAGE.size
  studio_overlay.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
  studio_overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE
  studio_overlay.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
  studio_overlay.z_index=1
  add_child(studio_overlay)
 if is_instance_valid(studio_overlay):studio_overlay.texture=tex

static func fragment_dimensions(d:Dictionary) -> Vector2:
 var word=str(d.get("word",""))
 var shown=preload("res://extensions/collage_letter/scripts/v3/chinese.gd").show(word)
 var text_width=CutStyle.font_for(d).get_string_size(shown,HORIZONTAL_ALIGNMENT_LEFT,-1,27).x
 var dimensions=Vector2(clampf(text_width+16,36,340),43)
 if d.has("asset_path"):
  if d.kind=="photo":dimensions=Vector2(153,128)
  elif d.kind=="ornament":
   var art:=preload("res://extensions/collage_letter/scripts/v3/folio_picture.gd").texture(d)
   if art:
    var native:=art.get_size()
    dimensions=native*minf(164/native.x,101/native.y)
  else:dimensions=Vector2(78,96)
 if d.get("kind","")=="tape":
  var ext:Array=d.get("extent",[128,34]);dimensions=Vector2(ext[0],ext[1])
 return dimensions
func add_fragment(d:Dictionary,at:Vector2=Vector2(545,355)):
 var p=Piece.new()
 var dimensions:=fragment_dimensions(d)
 p.setup(d,at,dimensions);p.data.fragment=true;p.resizable=true;p.movable=not read_only
 if read_only:p.mouse_filter=Control.MOUSE_FILTER_IGNORE
 p.picked.connect(func(paper):_select_fragment(paper);picked.emit())
 p.changed.connect(func(_p):changed.emit())
 p.examined.connect(_select_fragment)
 p.dropped.connect(func(piece,release_at:Vector2):fragment_released.emit(piece,release_at);changed.emit())
 add_child(p);fragments.append(p);changed.emit();return p
func placed() -> Array:
 var result=[]
 for p in fragments:
  if is_instance_valid(p) and PAGE.has_point(p.get_transform()*(p.size/2)):result.append(p.data)
 return result
func serialize() -> Array:
 var out=[]
 for p in get_children():
  if not p in fragments or not is_instance_valid(p):continue
  # An autosave may run between press and release. Save only committed poses.
  var at:Vector2=p.held_position if p.in_hand() else p.position
  var angle:float=p.held_rotation if p.in_hand() else p.rotation
  var zoom:Vector2=p.held_scale if p.in_hand() else p.scale
  out.append({"data":p.data.duplicate(true),"position":[at.x,at.y],"rotation":angle,"scale":[zoom.x,zoom.y]})
 return out
func restore(saved:Array) -> void:
 for p in fragments:if is_instance_valid(p):p.queue_free()
 fragments.clear()
 for d in saved:
  var p=add_fragment(d.data,Vector2(d.position[0],d.position[1]));p.rotation=float(d.rotation);p.scale=Vector2(d.scale[0],d.scale[1])
func remove_selected() -> void:
 if not is_instance_valid(selected):return
 fragments.erase(selected);selected.hide();selected.queue_free();selected=null;changed.emit()
func lower_selected() -> void:
 if is_instance_valid(selected):move_child(selected,1 if writer else 0);changed.emit()

func split_selected() -> bool:
 if not is_instance_valid(selected) or selected.data.has("asset_path") or selected.data.get("kind","")=="tape":return false
 var old=selected;var word=preload("res://extensions/collage_letter/scripts/v3/chinese.gd").show(str(old.data.word))
 if word.length()<2:return false
 var at=old.position;var angle=old.rotation;var zoom=old.scale;var base=old.data.duplicate(true)
 var parent_id=str(base.get("instance_id",base.id))
 fragments.erase(old);old.queue_free();selected=null
 var offset_x=0.0
 for i in word.length():
  var part=base.duplicate(true);part.word=word[i];part.id=parent_id+"_char_"+str(i);part.instance_id=part.id
  part.phrase_id=parent_id;part.segment_index=i;part.segment_count=word.length();part.original_tags=base.get("tags",{});part.tags={}
  var piece=add_fragment(part,at+Vector2(offset_x,0).rotated(angle));piece.scale=zoom;piece.rotation=angle
  offset_x+=(piece.size.x+3)*zoom.x
 changed.emit();return true

func add_tape_path(points:PackedVector2Array):
 if points.size()<2:return
 var bounds:=Rect2(points[0],Vector2.ZERO)
 for pt in points:bounds=bounds.expand(pt)
 bounds=bounds.grow(9)
 var local:Array=[]
 for pt in points:
  var offset:=pt-bounds.position
  local.append([offset.x,offset.y])
 var tape=add_fragment({"kind":"tape","id":"tape","word":"","fragment":true,"fitted_tape":true,"path":local,"extent":[bounds.size.x,bounds.size.y]},bounds.position)
 selected=tape
 return tape

func slice_tape_at(a:Vector2,b:Vector2)->bool:
 if a.is_equal_approx(b):return false
 # Encounter order along the blade matters on fast swipes. Where strips
 # overlap, the visible stack (also used by serialize) decides which to cut.
 var chosen
 var nearest:=INF
 var line:=PackedVector2Array()
 var index:=0
 var seam:=Vector2.ZERO
 for part in fragments:
  if not is_instance_valid(part) or not part.visible or part.data.get("kind","")!="tape":continue
  var coords:PackedVector2Array=part.get_transform()*part.tape_line
  for j in range(1,coords.size()):
   var cross=Geometry2D.segment_intersects_segment(a,b,coords[j-1],coords[j])
   if cross==null:continue
   if cross.distance_to(coords[0])<8 or cross.distance_to(coords[-1])<8:continue
   var distance:=a.distance_to(cross)
   if distance>nearest+.01:continue
   if chosen!=null and absf(distance-nearest)<=.01 and part.get_index()<=chosen.get_index():continue
   chosen=part;nearest=distance;line=coords;index=j;seam=cross
 if chosen==null:return false
 var first:=line.slice(0,index)
 var second:=line.slice(index)
 if first[-1].distance_to(seam)>.1:first.append(seam)
 else:first[-1]=seam
 if second[0].distance_to(seam)>.1:second.insert(0,seam)
 else:second[0]=seam
 var depth:int=chosen.get_index()
 fragments.erase(chosen);chosen.hide();chosen.queue_free()
 move_child(add_tape_path(first),depth)
 move_child(add_tape_path(second),depth+1)
 changed.emit()
 return true
