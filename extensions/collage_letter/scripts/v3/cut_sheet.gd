extends Control
signal cut(region:Dictionary,index:int)
signal sound(event:String)
const Text=preload("res://extensions/collage_letter/scripts/v3/chinese.gd")
const Paper=preload("res://extensions/collage_letter/scripts/letter_paper.gd")
const FONT=preload("res://assets/fonts/grandma_20261205/Xiaolai-Regular.ttf")
const CutStyle=preload("res://extensions/collage_letter/scripts/v3/cutout_style.gd")
const Picture=preload("res://extensions/collage_letter/scripts/v3/folio_picture.gd")
const TEXT_SLOTS:=8
const PICTURE_SLOTS:=6
const SHORE=preload("res://modules/letter_office/studio/assets/open_pack/photos/lookout_approach.webp")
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
 if inline_folio:
  # The photographed leaf sits inside the spine and is narrower than
  # the rectangular Control. Leave the original edge visible on every page.
  rect=rect.intersection(Rect2(61,18,465,467))
  if rect.has_area():draw_texture_rect_region(paper_face.get_texture(),rect,rect,Color(1,1,1,.32))
  return
 draw_texture_rect_region(paper_face.get_texture(),rect,rect)

var scissors=false
var active=-1
var node_index=0
var tracing=false
var blade:=Vector2.ZERO
var sounded:=Vector2.ZERO
var page=0
var slots_per_page:=PICTURE_SLOTS

static func capacity(entry:Dictionary)->int:
 # The mixed souvenir page always keeps the same slots as new days unlock.
 if entry.get("id","")=="on_my_round":return PICTURE_SLOTS
 for cut:Dictionary in entry.get("cuts",[]):
  if cut.has("asset_path"):return PICTURE_SLOTS
 return TEXT_SLOTS

static func last_page(entry:Dictionary)->int:
 return maxi(0,ceili(float(entry.get("cuts",[]).size())/capacity(entry))-1)

func region_rect(index:int) -> Rect2:
 var local:int=index%slots_per_page
 if _book_page():
  if _short_lines():
   # Three narrow words on either side of a longer pair. The inside
   # margin follows the stitched spine of open_folio.webp.
   if local in [3,4]:return Rect2(85+(local-3)*210,248,192,82)
   var col:int=local if local<3 else local-5
   return Rect2(65+col*150,155 if local<3 else 340,138,82)
  return Rect2(62+(local%2)*227,126+(local/2)*78,218,72)
 if slots_per_page==TEXT_SLOTS:return Rect2(63+(local%2)*226,106+(local/2)*84,220,74)
 if inline_folio:return Rect2(63+(local%2)*226,112+(local/2)*111,220,96)
 return Rect2(30+(local%2)*254,198+(local/2)*86,241,62)
func visible_indices() -> Array:
 var first:int=page*slots_per_page
 return range(first,mini(data.get("cuts",[]).size(),first+slots_per_page))
func show_stock(entry:Dictionary, used:Array, at_page:int)->void:
 data=entry
 slots_per_page=capacity(entry) if inline_folio else PICTURE_SLOTS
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
 return maxi(1,ceili(float(data.get("cuts",[]).size())/slots_per_page))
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
 var r:=_paper_rect(index).grow(3) if _book_page() else region_rect(index)
 return [r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y),r.position]

func _book_page()->bool:
 return inline_folio and slots_per_page==TEXT_SLOTS and data.get("cuts",[]).size()>=8 and data.cuts[0].get("book_print",false)

func _short_lines()->bool:
 return Text.locale=="zh" and data.id in ["hometown","rush_days","common","neighbor","thanks","coast"]

func _word_size(index:int,face:Font,word:String)->int:
 var limit:=region_rect(index).size.x-28
 var point:int=[32,29,31,32,30,29,32,30][index%8]
 while point>13 and face.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,point).x>limit:point-=1
 return point

func _paper_rect(index:int)->Rect2:
 var slot:=region_rect(index)
 var clip:Dictionary=data.cuts[index]
 var word:=Text.show(str(clip.word))
 var face:=CutStyle.font_for(clip)
 var point:=_word_size(index,face,word)
 var span:=face.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,point).x
 var width:=minf(slot.size.x-12,maxf(56,span+[28,20,22,28,18,25,25,22][index%8]))
 var height:float=[51,45,48,50,43,46,52,47][index%8]
 var dx:float=[2,-9,1,13,-17,8,1,-5][index%8]
 var dy:float=[2,-5,4,0,5,4,-2,2][index%8]
 var room:float=(slot.size.x-width)*.5-6
 return Rect2(slot.get_center()+Vector2(clampf(dx,-room,room),dy)-Vector2(width,height)*.5,Vector2(width,height))

func _hit(index:int,at:Vector2)->bool:
 if _book_page():return _paper_rect(index).grow(6).has_point(at)
 return region_rect(index).has_point(at)

func _reader_title(title:String)->void:
 var cn:=Text.locale=="zh"
 var face:Font=CutStyle.BRUSH if cn else CutStyle.PEN
 var point:=40
 if data.has("source_url"):title=title.get_slice(" · ",0)
 while point>22 and face.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,point).x>347:point-=1
 draw_string(face,Vector2(68,56),title,HORIZONTAL_ALIGNMENT_LEFT,347,point,Color("39372d"))
 var note:=description().replace("\n","  ")
 var note_size:=18
 var end:=70+face.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,point).x
 var beside:=end+CutStyle.READER.get_string_size(note,HORIZONTAL_ALIGNMENT_LEFT,-1,note_size).x<407
 var note_pos:=Vector2(end+16,54) if beside else Vector2(70,80)
 while note_size>13 and CutStyle.READER.get_string_size(note,HORIZONTAL_ALIGNMENT_LEFT,-1,note_size).x>421:note_size-=1
 draw_string(CutStyle.READER,note_pos,note,HORIZONTAL_ALIGNMENT_LEFT,421,note_size,Color("77583f"))
 draw_string(FONT,Vector2(420,51),str(page+1)+" / "+str(page_count()),HORIZONTAL_ALIGNMENT_RIGHT,79,18,Color("84674f"))
 if data.has("source_url"):
  var top:=76 if beside else 89
  var height:=58 if _short_lines() else 113-top
  var source:=Rect2(0,0,SHORE.get_width(),SHORE.get_height()*.80)
  var shown:=Rect2(66,top,434,height)
  var crop_width:=minf(source.size.x,source.size.y*shown.size.aspect())
  source.position.x=source.size.x-crop_width
  source.size.x=crop_width
  source.size.y=crop_width/shown.size.aspect()
  draw_texture_rect_region(SHORE,shown,source,Color(1,.96,.84,.84))
 else:
  draw_line(Vector2(68,96),Vector2(501,96),Color("966b4366"),1,true)

func _caption_lines(note:String,point:int)->PackedStringArray:
 var fields:=note.split("\n",false)
 if fields.size()<2:return fields
 var best:=PackedStringArray()
 var width:=INF
 for split in range(1,fields.size()):
  var left:="  ·  ".join(fields.slice(0,split))
  var right:="  ·  ".join(fields.slice(split))
  var longest:=maxf(FONT.get_string_size(left,HORIZONTAL_ALIGNMENT_LEFT,-1,point).x,FONT.get_string_size(right,HORIZONTAL_ALIGNMENT_LEFT,-1,point).x)
  if longest<width:
   width=longest
   best=PackedStringArray([left,right])
 return best

func _folio_heading(title:String)->void:
 if data.has("source_url"):title=title.get_slice(" · ",0)
 var heading:Font=CutStyle.BRUSH if Text.locale=="zh" else CutStyle.PEN
 var point:=34
 var space:=344 if page_count()>1 else 430
 while point>18 and heading.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,point).x>space:point-=1
 draw_string(heading,Vector2(68,47),title,HORIZONTAL_ALIGNMENT_LEFT,space,point,Color("39372d"))
 if page_count()>1:
  draw_string(FONT,Vector2(420,47),str(page+1)+" / "+str(page_count()),HORIZONTAL_ALIGNMENT_RIGHT,79,18,Color("84674f"))
 var source:=description()
 var note:="  ·  ".join(source.split("\n",false))
 var small:=19
 while small>16 and FONT.get_string_size(note,HORIZONTAL_ALIGNMENT_LEFT,-1,small).x>416:small-=1
 if source.contains("\n") and FONT.get_string_size(note,HORIZONTAL_ALIGNMENT_LEFT,-1,small).x>416:
  var lines:=_caption_lines(source,small)
  for i in lines.size():
   draw_string(FONT,Vector2(68,67+20*i),lines[i],HORIZONTAL_ALIGNMENT_LEFT,416,small,Color("6c513e"))
 elif FONT.get_string_size(note,HORIZONTAL_ALIGNMENT_LEFT,-1,small).x>416:
  draw_multiline_string(FONT,Vector2(68,67),note,HORIZONTAL_ALIGNMENT_LEFT,416,small,TextServer.BREAK_MANDATORY|TextServer.BREAK_WORD_BOUND,Color("6c513e"),2)
 else:draw_string(FONT,Vector2(68,77),note,HORIZONTAL_ALIGNMENT_LEFT,416,small,Color("6c513e"))
 draw_line(Vector2(68,96),Vector2(501,96),Color("966b4366"),1,true)

func _draw() -> void:
 # Paint only the remaining strips: cut-outs really reveal the desk below.
 # Draw a perforated sheet as strips around each cut, leaving genuine holes.
 if not paper_face:return
 if not _book_page():_remaining_sheet()
 _draw_clippings()

func _remaining_sheet()->void:
 var row_rect:=region_rect(0)
 remaining_paper(Rect2(0,0,size.x,row_rect.position.y))
 var rows:=slots_per_page/2
 for row in rows:
  var left:=region_rect(row*2)
  var right:=region_rect(row*2+1)
  remaining_paper(Rect2(0,left.position.y,left.position.x,left.size.y))
  remaining_paper(Rect2(left.end.x,left.position.y,right.position.x-left.end.x,left.size.y))
  remaining_paper(Rect2(right.end.x,right.position.y,size.x-right.end.x,left.size.y))
  for col in 2:
   var idx:int=page*slots_per_page+row*2+col
   if not removed.has(idx):remaining_paper(region_rect(idx))
  var bottom:=region_rect((row+1)*2).position.y if row+1<rows else size.y
  remaining_paper(Rect2(0,left.end.y,size.x,bottom-left.end.y))

func _draw_clippings()->void:
 var title:=str(data.get("title_en",data.title)) if Text.locale=="en" else Text.show(str(data.title))
 if _book_page():_reader_title(title)
 elif inline_folio:_folio_heading(title)
 else:
  draw_string(FONT,Vector2(33,44),title,HORIZONTAL_ALIGNMENT_LEFT,size.x-66,24,Color("455c56"))
  draw_multiline_string(FONT,Vector2(34,76),description(),HORIZONTAL_ALIGNMENT_LEFT,size.x-70,18,3,Color("6a6657"),2)
 if not inline_folio and page_count()>1:
  var count:=str(page+1)+" / "+str(page_count())
  draw_string(FONT,Vector2(407,483),count,HORIZONTAL_ALIGNMENT_RIGHT,96,18,Color("6a6657"))
 for i in visible_indices():
  var r=region_rect(i)
  var selected:bool=browsing==i or (active==i and tracing)
  if selected and not _book_page():draw_rect(r,Color("bf8a4320"))
  if removed.has(i):
   if _book_page():
    var trace:=_paper_rect(i)
    draw_rect(trace,Color("a27e5010"))
    draw_line(trace.position,trace.position+Vector2(trace.size.x,0),Color("9c744639"),1,true)
    continue
   draw_rect(Rect2(r.position,Vector2(r.size.x,4)),Color("49291335"))
   draw_rect(Rect2(r.position+Vector2(0,4),Vector2(3,r.size.y-4)),Color("49291320"))
   continue
  var appearance=data.cuts[i].duplicate();appearance.id=data.id;appearance.print_variant=appearance.get("print_variant",CutStyle.variant(data))
  var art:=Picture.texture(appearance)
  if art:
   var window:=r.grow(-6)
   if appearance.get("kind")=="photo":
    window=Picture.fit(art,window.grow(-5))
    Paper.paint(self,window.grow(5),1,true)
   var drawn:=Picture.fit(art,window)
   draw_texture_rect(art,drawn,false)
  else:
   var word=Text.show(str(data.cuts[i].word))
   var face=CutStyle.font_for(appearance)
   var fs=32 if inline_folio else 27
   while fs>13 and face.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>r.size.x-28:fs-=1
   var stock:=r.grow(-6)
   if _book_page():
    fs=_word_size(i,face,word)
    stock=_paper_rect(i)
    r=Rect2(stock.get_center()-r.size*.5,r.size)
    var turn:float=[-.061,.038,-.012,-.025,.06,.021,-.047,-.018][i%8]
    var up:=Vector2(0,-3 if selected and not tracing else 0)
    draw_set_transform(up+stock.get_center()-stock.get_center().rotated(turn),turn)
   elif inline_folio:
    var angle:float=[-.033,.013,.005,-.017,-.014,.026,.02,-.006][i%8]
    var width:=clampf(face.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x+36,92,r.size.x-12)
    var height:float=[54,50,53,56][i%4]
    var shift:float=[-6,7,5,-8,4,1,-2,5][i%8]
    var offset:=Vector2(shift,-3 if selected and not tracing else 0)
    stock=Rect2(r.get_center()-Vector2(width,height)*.5,Vector2(width,height))
    draw_set_transform(offset+r.get_center()-r.get_center().rotated(angle),angle)
   CutStyle.paint(self,stock,appearance,6.0 if selected and not tracing and _book_page() else 0.0)
   draw_string(face,r.position+Vector2(14,(r.size.y-face.get_height(fs))*.5+face.get_ascent(fs)),word,HORIZONTAL_ALIGNMENT_CENTER,r.size.x-28,fs,CutStyle.ink(appearance))
   draw_set_transform(Vector2.ZERO)
  if scissors and (selected or not inline_folio):
   var p=path(i)
   for n in 4:draw_dashed_line(p[n],p[n+1],Color("73573594"),1,5)
   draw_line(p[0],p[0]+Vector2(9,0),Color("a1784b"),2,true)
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
 if (inline_folio or data.has("notes")) and not tracing and (e is InputEventMouseMotion or e is InputEventMouseButton):
  var slot:=-1
  for i:int in visible_indices():
   if _hit(i,e.position):
    slot=i
    break
  _browse(slot)
 if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
  if e.pressed:
   for i in visible_indices():
    if not removed.has(i) and e.position.distance_to(path(i)[0])<(14 if _book_page() else 26):
     active=i;node_index=0;tracing=true;blade=path(i)[0];sounded=blade;sound.emit("TOOL_PICK");queue_redraw();accept_event();return
    elif not removed.has(i) and _hit(i,e.position):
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
