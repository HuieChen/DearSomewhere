extends Control
## Page-local geometry. Saved masks stay in the unrotated source coordinate system.
var office
var selected:=-1
var tool:="move"
var stroke:=PackedVector2Array()
var origin:=Vector2.ZERO
var travel:=Vector2.ZERO
var active:=false
var pending:Dictionary={}
# A clipping taken with the scissors stays loose until the player picks a side.
# It must not leak into an autosave, the undo stack or a different page.
var loose:Dictionary={}
var preview_sheet:ImageTexture
var cache:Dictionary={}
# CanvasItem keeps the texture RID in its drawing commands, not the resource.
# The album can evict its thumbnails while this page is still on screen.
# Each side retains just its last draw list until Godot replaces those commands.
var displayed:Dictionary={}
var hit_masks:Dictionary={}
var used_bounds:Dictionary={}
var color:="364556"
var width:=3
var before_text:=false
const Ribbon=preload("res://modules/letter_office/tape_ribbon.gd")
var samples:=PackedVector2Array()
var pressed_end:=0.0
var last_strip:Dictionary={}
var settle_tip:Tween

# Personal drafts written before the ribbon had its own flag used a single
# brush colour and width that were never offered in the pen palette.
func is_tape(d:Dictionary)->bool:
	return d.get("tape",false) or (d.get("color","")=="e8c26788" and d.get("width",0)==20)

func centerline(d:Dictionary)->PackedVector2Array:
	var line:=points(d.ink)
	if not d.has("tape") and is_tape(d):return Ribbon.relax(line)
	return line

func track_tape(at:Vector2)->void:
	var margin:=Vector2.ONE*(Ribbon.WIDTH*.5+2.5)
	if samples.size()>=520:samples=Ribbon.relax(samples)
	Ribbon.feed(samples,at.clamp(margin,size-margin))
	stroke=Ribbon.relax(samples)
	queue_redraw()

func press_end(f:float)->void:
	pressed_end=f
	if f==0.0:last_strip={}
	queue_redraw()

# Recenter without moving either half, even after the player scaled or
# rotated the tape. Old drafts keep their original ink until an actual edit.
func tape_piece(line:PackedVector2Array,source:Dictionary)->Dictionary:
	var bounds:=Rect2(line[0],Vector2.ZERO)
	for p in line:bounds=bounds.expand(p)
	var mid:=bounds.get_center()
	var local:=PackedVector2Array()
	for p in line:local.append(p-mid)
	var piece:=source.duplicate()
	piece.ink=stored(local)
	piece.tape=true
	piece.color="d3ae6780"
	piece.width=Ribbon.WIDTH
	piece.dims=pair(bounds.size+Vector2.ONE*(Ribbon.WIDTH+6))
	piece.at=pair(pose(source)*mid)
	return piece

func separate()->bool:
	var d:=item()
	if d.is_empty() or d.get("locked",false) or stroke.size()<2:return false
	var line:=centerline(d)
	var inverse:=pose(d).affine_inverse()
	var a:=inverse*stroke[0]
	var b:=inverse*stroke[-1]
	if a.distance_to(b)<5:return false
	for i in range(1,line.size()):
		var cross=Geometry2D.segment_intersects_segment(a,b,line[i-1],line[i])
		if cross==null:continue
		if cross.distance_to(line[0])<6 or cross.distance_to(line[-1])<6:continue
		var first:=line.slice(0,i)
		var second:=line.slice(i)
		if first[-1].distance_to(cross)>.1:first.append(cross)
		else:first[-1]=cross
		if second[0].distance_to(cross)>.1:second.insert(0,cross)
		else:second[0]=cross
		office.record()
		layers()[selected]=tape_piece(first,d)
		layers().insert(selected+1,tape_piece(second,d))
		selected=-1
		office.pick_tool("move")
		office.audio.play("PAPER_CUT")
		office.edited()
		return true
	return false

func place_strip()->void:
	if stroke.size()<2:return
	var bounds:=Rect2(stroke[0],Vector2.ZERO)
	for p in stroke:bounds=bounds.expand(p)
	if bounds.size.length()<6:return
	office.record()
	last_strip=tape_piece(stroke,{"at":[0,0],"angle":0.0,"zoom":1.0})
	layers().append(last_strip)
	if is_instance_valid(settle_tip):settle_tip.kill()
	pressed_end=1.0
	settle_tip=create_tween()
	settle_tip.tween_method(press_end,1.0,0.0,.14)
	office.audio.play("PAPER_PRESS")
	office.edited()


func layers()->Array:return office.leaf().layers
func item()->Dictionary:
	if not loose.is_empty():return loose
	return layers()[selected] if selected>=0 and selected<layers().size() else {}
func vec(a:Array)->Vector2:return Vector2(a[0],a[1])
func pair(p:Vector2)->Array:return [p.x,p.y]
func points(a:Array)->PackedVector2Array:
	var out:=PackedVector2Array()
	for p in a:out.append(vec(p))
	return out
func stored(a:PackedVector2Array)->Array:
	var out:=[]
	for p in a:out.append(pair(p))
	return out
func pose(d:Dictionary)->Transform2D:
	return Transform2D(d.angle,Vector2.ONE*d.zoom,0,vec(d.at))
func rect(d:Dictionary)->Rect2:
	var dims:=vec(d.dims)
	return Rect2(-dims*.5,dims)

func cut_key(d:Dictionary)->String:
	return d.id+str(d.dims)+JSON.stringify(d.masks)

func picture_key(d:Dictionary)->String:
	return d.id if d.masks.is_empty() else cut_key(d)

func texture(d:Dictionary)->Texture2D:
	if not office.folio.eligible(d.id):return null
	var key:=picture_key(d)
	if displayed.has(key):return displayed[key]
	if d.masks.is_empty():return office.folio.texture(d.id)
	if cache.has(key):return cache[key]
	var im:=cut_source(d)
	if im==null:return null
	for mask in d.masks:apply_cut(im,mask,vec(d.dims))
	return cache_cut(key,im)

func cut_source(d:Dictionary)->Image:
	var source:Texture2D=office.folio.texture(d.id)
	if not source:return null
	var im:=source.get_image()
	if not im:return null
	if im.is_compressed() and im.decompress()!=OK:return null
	im.clear_mipmaps()
	im.convert(Image.FORMAT_RGBA8)
	var sz:=Vector2(im.get_size())
	if maxf(sz.x,sz.y)>480:
		sz=(sz*480/maxf(sz.x,sz.y)).round()
		im.resize(int(sz.x),int(sz.y),Image.INTERPOLATE_LANCZOS)
	return im

func apply_cut(im:Image,mask:Dictionary,dims:Vector2,inverse:Image=null)->void:
	var size_px:=im.get_size()
	var poly:=points(mask.path)
	for i in poly.size():poly[i]=(poly[i]/dims+Vector2(.5,.5))*Vector2(size_px)
	# Visit only the scanlines each edge crosses. The upper end belongs
	# to the next edge, including when a vertex is on a pixel centre.
	var rows:Array[Array]=[]
	rows.resize(size_px.y)
	for y in size_px.y:rows[y]=[]
	for i in poly.size():
		var a:=poly[i-1]
		var b:=poly[i]
		var start_y:=clampi(ceili(minf(a.y,b.y)-.5),0,size_px.y)
		var end_y:=clampi(ceili(maxf(a.y,b.y)-.5),0,size_px.y)
		for y in range(start_y,end_y):
			rows[y].append(a.x+(y+.5-a.y)*(b.x-a.x)/(b.y-a.y))
	for y in size_px.y:
		var edges:=rows[y]
		edges.sort()
		var erase:bool=not mask.outside
		var start:=0
		edges.append(size_px.x)
		for edge in edges:
			var end:=clampi(roundi(edge),0,size_px.x)
			var target:=im if erase else inverse
			if target and end>start:target.fill_rect(Rect2i(start,y,end-start,1),Color.TRANSPARENT)
			start=end;erase=not erase

func cache_cut(key:String,im:Image)->Texture2D:
	if not im.get_used_rect().has_area():return null
	# Transparent pixels sampled next to the new edge should inherit the
	# adjacent print colour. The original alpha still defines the hit mask.
	im.fix_alpha_edges()
	if cache.size()>=32:cache.erase(cache.keys()[0])
	cache[key]=ImageTexture.create_from_image(im)
	remember_alpha(cache[key].get_instance_id(),im)
	return cache[key]

func remember_alpha(key:int,pixels:Image)->void:
	var mask:=BitMap.new()
	mask.create_from_image_alpha(pixels,.08)
	if hit_masks.size()>=32:
		var oldest:int=hit_masks.keys()[0]
		hit_masks.erase(oldest)
		used_bounds.erase(oldest)
	hit_masks[key]=mask
	used_bounds[key]=Rect2(pixels.get_used_rect())

func visible_mask(tex:Texture2D)->BitMap:
	if not tex:return null
	var key:=tex.get_instance_id()
	if not hit_masks.has(key):
		var pixels:=tex.get_image()
		if not pixels:return null
		if pixels.is_compressed() and pixels.decompress()!=OK:return null
		remember_alpha(key,pixels)
	return hit_masks[key]

func grouped(d:Dictionary)->bool:
	return is_same(d,item()) or (d.get("group",0)!=0 and d.get("group",0)==item().get("group",0))

func _draw()->void:
	# While the hand is moving, draw its contents once, above the writing.
	# The saved layer order and the player's behind-text choices stay intact.
	var next_display:Dictionary={}
	var order:=range(layers().size())
	if active and tool=="move":
		var carried:Array=[]
		var over_text:Array=[]
		var resting:Array=[]
		for i in order:
			var layer:Dictionary=layers()[i]
			if grouped(layer) and not layer.get("locked",false):
				if layer.get("back",false):carried.append(i)
				else:over_text.append(i)
			else:resting.append(i)
		order=resting if before_text else resting+carried+over_text
	for i in order:
		var d:Dictionary=layers()[i]
		var moving:bool=active and tool=="move" and grouped(d) and not d.get("locked",false)
		if not moving and d.get("back",false)!=before_text:continue
		var tr:=pose(d)
		if moving:tr.origin+=travel
		draw_set_transform_matrix(tr)
		if is_tape(d):
			var path:=centerline(d)
			if path.size()>1:Ribbon.paint(self,path,1.0,false,pressed_end if is_same(d,last_strip) else 0.0,d.get("opacity",1.0))
			elif not path.is_empty():draw_circle(path[0],8.5,Color(d.color))
		elif d.has("ink"):
			var path:=points(d.ink)
			var tint:=Color(d.color)
			if path.size()>1:draw_polyline(path,tint,d.width,true)
			for p in path:draw_circle(p,d.width*.5,tint,true,-1,true)
		else:
			var tex:=texture(d)
			if tex:
				next_display[picture_key(d)]=tex
				draw_texture_rect(tex,rect(d),false,Color(1,1,1,d.get("opacity",1)))
		if i==selected and not office.review and pending.is_empty():
			var edge:=(rect(d) if d.get("masks",[]).is_empty() else paper_bounds(d)).grow(3)
			var hue:=Color("ae5637") if d.get("locked",false) else Color("45766a")
			draw_rect(edge,Color(hue,.55),false,1.4,true)
			for p in [edge.position,edge.end]:draw_circle(p,4,hue)
	displayed=next_display
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if before_text:return
	if not loose.is_empty():
		var sample:=texture(loose)
		if sample:
			displayed[picture_key(loose)]=sample
			draw_set_transform_matrix(pose(loose))
			draw_texture_rect(sample,rect(loose),false)
			draw_set_transform_matrix(Transform2D.IDENTITY)
	if not pending.is_empty() and preview_sheet:
		var d:=item()
		draw_set_transform_matrix(pose(d))
		draw_texture_rect(preview_sheet,rect(d),false,Color(1,1,1,d.get("opacity",1)))
	elif tool=="box" and not item().is_empty():
		var d:=item()
		var tr:=pose(d)
		var r:=crop_frame(d)
		if stroke.size()>1 and stroke[0].distance_to(stroke[-1])>=5:
			var inv:=tr.affine_inverse()
			var a:=inv*stroke[0]
			r=Rect2(a,inv*stroke[-1]-a).abs().intersection(paper_bounds(d))
		if not r.has_area():return
		draw_set_transform_matrix(tr)
		var px:float=1.0/d.zoom
		draw_rect(r,Color("ffedc8"),false,3*px,true)
		draw_rect(r,Color("395c50"),false,1.5*px,true)
		for corner in [r.position,r.end,Vector2(r.end.x,r.position.y),Vector2(r.position.x,r.end.y)]:
			var arm:Vector2=(r.get_center()-corner).sign()*minf(10*px,minf(r.size.x,r.size.y)*.33)
			draw_polyline(PackedVector2Array([corner+Vector2(arm.x,0),corner,corner+Vector2(0,arm.y)]),Color("844227"),3.5*px,true)
	elif stroke.size()>1:
		if tool=="tape":Ribbon.paint(self,stroke,1.0,false,1.0)
		elif tool=="free":trace_line(self,stroke)
		else:draw_polyline(stroke,Color(color) if tool=="ink" else Color("aa493d"),width if tool=="ink" else 2,true)

static func trace_line(surface:Control,line:PackedVector2Array)->void:
	if line.size()<2:return
	surface.draw_polyline(line,Color("fff2d4"),4,true)
	surface.draw_polyline(line,Color("803c30"),1.8,true)
	surface.draw_circle(line[0],4,Color("fff2d4"))
	surface.draw_circle(line[0],2.5,Color("395c50"))
	if line.size()>=4 and line[0].distance_to(line[-1])<24:
		surface.draw_dashed_line(line[-1],line[0],Color("395c50"),1.8,4)

# Let TextEdit handle the actual mouse drag, caret, selection and IME on
# bare paper. Only visible scraps above the writing can intercept that click.
func _has_point(at:Vector2)->bool:
	if not Rect2(Vector2.ZERO,size).has_point(at):return false
	if tool!="type" or active:return true
	if not office.editor.get_rect().has_point(at):return true
	var index:=pick_plane(at,false)
	return index>=0 and not layers()[index].get("locked",false)

func pick(at:Vector2)->int:
	# The two paint passes straddle the text editor. A later back layer
	# cannot intercept a click on an opaque print above it.
	var top:=pick_plane(at,false)
	return top if top>=0 else pick_plane(at,true)

func pick_plane(at:Vector2,behind:bool)->int:
	for i in range(layers().size()-1,-1,-1):
		var d:Dictionary=layers()[i]
		if d.get("back",false)!=behind:continue
		var p:=pose(d).affine_inverse()*at
		var r:=rect(d)
		if not r.grow(7 if is_tape(d) else 0).has_point(p):continue
		if d.has("ink"):
			var line:=centerline(d)
			for j in line.size():
				if Geometry2D.get_closest_point_to_segment(p,line[maxi(0,j-1)],line[j]).distance_to(p)<=d.width*.5+3:return i
			continue
		var bits:=visible_mask(texture(d))
		if not bits:continue
		var uv:=(p-r.position)/r.size
		var cell:=Vector2i(uv*Vector2(bits.get_size())).clamp(Vector2i.ZERO,bits.get_size()-Vector2i.ONE)
		if bits.get_bitv(cell):return i
	return -1

func release_hand()->void:
	active=false;stroke.clear();samples.clear();travel=Vector2.ZERO
	queue_redraw()
	if is_instance_valid(office.back):
		office.back.active=false
		office.back.travel=Vector2.ZERO
		office.back.queue_redraw()

func cancel()->void:
	release_hand()
	pending={}
	preview_sheet=null
	office.refresh()

func use(next:String)->void:
	tool=next
	if not cutting():loose={}
	mouse_default_cursor_shape=CURSOR_CROSS if next in ["box","line","tear","free"] else CURSOR_ARROW
	if next in ["box","line","tear","free"]:office.status.hide()
	if next in ["ink","tape","type"]:selected=-1
	cancel()

func cutting()->bool:
	return tool in ["box","line","tear","free"]

func reset_page()->void:
	release_hand()
	loose={}
	selected=-1
	pending={}
	preview_sheet=null
	if cutting():tool="move"
	mouse_default_cursor_shape=CURSOR_ARROW

# A no-op must not take an undo slot or clear the player's redo stack.
func can_change(op:String)->bool:
	var d:=item()
	if not loose.is_empty() or d.is_empty() or (d.get("locked",false) and op!="lock"):return false
	if d.has("ink") and (op=="reset" or (op=="opacity" and not is_tape(d))):return false
	match op:
		"up":return selected<layers().size()-1
		"down":return selected>0
		"group":return selected>0 or d.get("group",0)!=0
		"larger":return d.zoom<3.0
		"smaller":return d.zoom>.24
		"reset":return not d.get("masks",[]).is_empty()
	return true

func change(op:String)->void:
	if not can_change(op):return
	var d:=item()
	office.record()
	match op:
		"larger","smaller":d.zoom=clampf(d.zoom*(1.15 if op=="larger" else .87),.24,3.0)
		"left","right":d.angle+=.15 if op=="right" else -.15
		"opacity":d.opacity=1.0 if d.get("opacity",1.0)<.6 else float(d.get("opacity",1))-.25
		"reset":d.masks=[];office.menu="main"
		"lock":d.locked=not d.get("locked",false)
		"back":d.back=not d.get("back",false)
		"group":
			if d.get("group",0)!=0:d.group=0
			elif selected>0:
				d.group=Time.get_ticks_usec()
				layers()[selected-1].group=d.group
		"copy":
			var copied:=d.duplicate(true)
			copied.at=pair((vec(d.at)+Vector2(15,15)).clamp(Vector2.ZERO,size))
			layers().append(copied);selected=layers().size()-1
		"up","down":
			layers().remove_at(selected)
			selected=clampi(selected+(1 if op=="up" else -1),0,layers().size())
			layers().insert(selected,d)
		"delete":layers().remove_at(selected);selected=-1
	office.edited()
	use("move")

# Keep selection, preview and scissors in the visible part of the same print.
func paper_bounds(d:Dictionary)->Rect2:
	var bounds:=rect(d)
	if d.has("ink"):return bounds
	var tex:=texture(d)
	var bits:=visible_mask(tex)
	if not bits:return bounds
	var used:Rect2=used_bounds[tex.get_instance_id()]
	var scale_xy:=bounds.size/Vector2(bits.get_size())
	return Rect2(bounds.position+used.position*scale_xy,used.size*scale_xy)

func crop_frame(d:Dictionary)->Rect2:
	var bounds:=paper_bounds(d)
	return bounds.grow(-minf(bounds.size.x,bounds.size.y)*.12)

# Test only the player's segment, before extending it to split the sheet.
# Clip to texture space first so a tiny rotated scrap never means a long loop.
func touched_paper(d:Dictionary,a:Vector2,b:Vector2)->bool:
	var bits:=visible_mask(texture(d))
	if not bits:return false
	var extent:=Vector2(bits.get_size())
	var r:=rect(d)
	var start:=(a-r.position)*extent/r.size
	var delta:=(b-a)*extent/r.size
	var lo:=0.0
	var hi:=1.0
	for axis in 2:
		if is_zero_approx(delta[axis]):
			if start[axis]<0 or start[axis]>=extent[axis]:return false
			continue
		var enter:float=-start[axis]/delta[axis]
		var leave:float=(extent[axis]-start[axis])/delta[axis]
		lo=maxf(lo,minf(enter,leave))
		hi=minf(hi,maxf(enter,leave))
		if lo>hi:return false
	var steps:=maxi(1,ceili((hi-lo)*delta.length()*1.5))
	for i in steps+1:
		var pixel:=Vector2i((start+delta*lerpf(lo,hi,float(i)/steps)).floor())
		if Rect2i(Vector2i.ZERO,bits.get_size()).has_point(pixel) and bits.get_bitv(pixel):return true
	return false

func outline(path:PackedVector2Array,zoom:float)->PackedVector2Array:
	if path.size()<3:return PackedVector2Array()
	# Closing the last edge is implicit. A repeated start becomes a zero-length edge.
	while path.size()>2 and path[0].distance_to(path[-1])*zoom<2.8:path.remove_at(path.size()-1)
	if path.size()<=384:return path
	# Keep corners when tracing slowly. Preserve the existing on-disk path limit.
	# Measure deviation against each whole retained span, so many small
	# movements around a smooth arc cannot flatten it into a chord.
	var keep:=PackedByteArray()
	keep.resize(path.size())
	keep[0]=1
	keep[-1]=1
	var spans:Array[Vector2i]=[Vector2i(0,path.size()-1)]
	var tolerance:=pow(.55/zoom,2.0)
	while not spans.is_empty():
		var span:Vector2i=spans.pop_back()
		var farthest:float=tolerance
		var corner:=-1
		for i in range(span.x+1,span.y):
			var nearest:=Geometry2D.get_closest_point_to_segment(path[i],path[span.x],path[span.y])
			var error:=path[i].distance_squared_to(nearest)
			if error>farthest:
				corner=i
				farthest=error
		if corner>=0:
			keep[corner]=1
			spans.append(Vector2i(span.x,corner))
			spans.append(Vector2i(corner,span.y))
	var reduced:=PackedVector2Array()
	for i in path.size():
		if keep[i]:reduced.append(path[i])
	if reduced.size()<=384:return reduced
	var sampled:=PackedVector2Array()
	for i in 384:sampled.append(reduced[roundi(i*(reduced.size()-1)/383.0)])
	return sampled

func cut_shape(kind:String,path:PackedVector2Array,d:Dictionary)->PackedVector2Array:
	var empty:=PackedVector2Array()
	if path.size()<2:return empty
	var a:=path[0]
	var b:=path[-1]
	var zoom:=float(d.zoom)
	if kind=="box":
		var r:=Rect2(a,b-a).abs().intersection(rect(d))
		if minf(r.size.x,r.size.y)*zoom<3:return empty
		return PackedVector2Array([r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)])
	# The mask rasterizer clips against the real alpha and uses odd/even
	# intersections. Overshoot at the notch of a heart is a valid contour.
	var gap:=a.distance_to(b)
	if is_loop(path,zoom):
		return outline(path,zoom)
	# An open stroke separates the two sides of the curve. Continue the
	# ends outside the print and close out there, never across the picture.
	var line:=outline(path,zoom) if path.size()>=3 else path.duplicate()
	if line.size()<2 or gap*zoom<5:return empty
	var reach:=vec(d.dims).length()+maxf(a.length(),b.length())+2
	var along:=a.direction_to(b)*reach
	var normal:=along.orthogonal()*2.0
	line.insert(0,a-along)
	line.append(b+along)
	line.append(b+along+normal)
	line.append(a-along+normal)
	return outline(line,zoom)

func is_loop(path:PackedVector2Array,zoom:float)->bool:
	if path.size()<3:return false
	var length:=0.0
	for i in range(1,path.size()):length+=path[i].distance_to(path[i-1])
	var gap:=path[0].distance_to(path[-1])
	return length*zoom>=8 and (gap<=length*.27 or gap*zoom<=minf(length*zoom*.6,25))

func prepare_cut()->void:
	var d:=item()
	if d.is_empty() or d.has("ink") or d.get("locked",false) or stroke.size()<2:return
	var local:=PackedVector2Array()
	var inverse:=pose(d).affine_inverse()
	for p in stroke:local.append(inverse*p)
	var a:=local[0]
	var b:=local[-1]
	if tool in ["line","tear"]:
		# A short slice across the print is enough. Both halves still have
		# to contain visible paper before the player can commit the cut.
		if a.distance_to(b)*d.zoom<9:return
		if not touched_paper(d,a,b):return
		var direction:=a.direction_to(b)
		var normal:=direction.orthogonal()
		var mid:=normal*normal.dot(a)
		local=PackedVector2Array([mid-direction*700])
		if tool=="tear":
			for i in range(-40,41):local.append(mid+direction*i*5+normal*3*sin(i*12.71))
		local.append(mid+direction*700)
		local.append(local[-1]+normal*700)
		local.append(local[0]+normal*700)
	else:
		if tool=="box" and a.distance_to(b)*d.zoom<5 and touched_paper(d,a,a):
			var frame:=crop_frame(d)
			local=PackedVector2Array([frame.position,frame.end])
		var shape:=cut_shape(tool,local,d)
		if shape.size()<3:return
		if tool=="free" and not is_loop(local,d.zoom):
			var hit:=false
			for i in range(1,local.size()):
				if touched_paper(d,local[i-1],local[i]):
					hit=true
					break
			if not hit:return
		local=shape
	var path:=stored(local)
	# Read the sheet once. Both halves use exactly the same cut boundary.
	var inside:=cut_source(d)
	if not inside:return
	for mask in d.masks:apply_cut(inside,mask,vec(d.dims))
	var outside:=inside.duplicate() as Image
	var trial:=d.duplicate(true)
	var cut:={"path":path,"outside":false}
	trial.masks.append(cut)
	apply_cut(inside,cut,vec(d.dims),outside)
	if cache_cut(cut_key(trial),inside)==null:return
	cut.outside=true
	if cache_cut(cut_key(trial),outside)==null:return
	preview_sheet=preview_cut(inside,vec(d.dims)*d.zoom)
	pending={"path":path,"outside":false}

# Use the actual retained pixels, including earlier cuts and gaps in a print.
# Keep both the tint and the inner rim on the paper. Build once at mouse-up.
func preview_cut(inside:Image,display_size:Vector2)->ImageTexture:
	var sz:=inside.get_size()
	var bounds:=inside.get_used_rect()
	var pixels:=inside.get_data()
	var dx:=maxi(1,roundi(1.6*sz.x/display_size.x))
	var dy:=maxi(1,roundi(1.6*sz.y/display_size.y))
	var tint:=Color("5497804d")
	var rim:=Color("944f39")
	var overlay:=Image.create_empty(sz.x,sz.y,false,Image.FORMAT_RGBA8)
	for y in range(bounds.position.y,bounds.end.y):
		for x in range(bounds.position.x,bounds.end.x):
			var i:=(y*sz.x+x)*4+3
			if pixels[i]<=20:continue
			var at_edge:=(x<dx or y<dy or x+dx>=sz.x or y+dy>=sz.y
				or pixels[i-4*dx]<=20 or pixels[i+4*dx]<=20
				or pixels[i-4*sz.x*dy]<=20 or pixels[i+4*sz.x*dy]<=20)
			var ink:=rim if at_edge else tint
			ink.a*=pixels[i]/255.0
			overlay.set_pixel(x,y,ink)
	return ImageTexture.create_from_image(overlay)

func confirm(outside:bool,both:bool)->void:
	var d:=item()
	if pending.is_empty() or d.is_empty():return
	office.record()
	if not loose.is_empty():
		layers().append(d)
		selected=layers().size()-1
		office.remember_material(d.id)
		loose={}
	pending.outside=outside
	if both:
		var other:=d.duplicate(true)
		other.masks.append({"path":pending.path,"outside":not outside})
		other.at=pair((vec(d.at)+Vector2(19,16)).clamp(Vector2.ZERO,size))
		layers().append(other)
	d.masks.append(pending)
	office.menu="main"
	office.audio.play("PAPER_CUT")
	office.edited()
	use("move")

func track(at:Vector2)->void:
	at=at.clamp(Vector2.ONE,size-Vector2.ONE)
	if tool=="tape":
		track_tape(at)
		return
	if tool=="move":
		travel=at-origin
		# Use one displacement for all members, both in hand and at release.
		# Include edge positions from older drafts without snapping them.
		for layer:Dictionary in layers():
			if not grouped(layer) or layer.get("locked",false):continue
			var pivot:=vec(layer.at)
			travel=travel.clamp((Vector2.ONE-pivot).min(Vector2.ZERO),(size-Vector2.ONE-pivot).max(Vector2.ZERO))
	elif tool in ["box","line","tear"]:stroke=PackedVector2Array([origin,at])
	elif not stroke.is_empty() and stroke[-1].distance_to(at)>(1.1 if tool=="free" else 2.8):
		if tool=="free" and stroke.size()>=1600:
			var shorter:=PackedVector2Array()
			for i in range(0,stroke.size(),2):shorter.append(stroke[i])
			stroke=shorter
		if stroke.size()<1600:stroke.append(at)
	if tool=="move":
		office.back.travel=travel
		office.back.queue_redraw()
	queue_redraw()

func start_cut(at:Vector2)->void:
	var previous:=selected
	if loose.is_empty() and not is_tape(item()):
		var hit:=pick(at)
		if hit>=0 and not layers()[hit].has("ink"):
			if layers()[hit].get("locked",false):
				office.message(office.t("先解锁这层。","Unlock this layer first."))
				return
			selected=hit
	var d:=item()
	var old:=pending
	pending={}
	preview_sheet=null
	# Dragging a printed corner resizes the box from the opposite corner.
	# Starting elsewhere draws a fresh rectangle, even after a preview.
	if tool=="box" and not d.is_empty():
		var frame:=crop_frame(d)
		if previous==selected and not old.is_empty():frame=Rect2(vec(old.path[0]),vec(old.path[2])-vec(old.path[0]))
		var tr:=pose(d)
		for corner in [frame.position,frame.end,Vector2(frame.end.x,frame.position.y),Vector2(frame.position.x,frame.end.y)]:
			if at.distance_to(tr*corner)<=8:
				origin=tr*(2*frame.get_center()-corner)
				break
	if not office.is_story_job():
		if previous!=selected or not old.is_empty():office.refresh()
		office.status.hide()
	stroke=PackedVector2Array([origin])
	active=true
	queue_redraw()

func finish_cut()->void:
	if item().is_empty():
		# A rectangle may start on the margin of the letter, outside the image.
		if stroke.size()>1:
			for p in [stroke[0].lerp(stroke[-1],.5),stroke[-1]]:
				var hit:=pick(p)
				if hit>=0 and not layers()[hit].has("ink") and not layers()[hit].get("locked",false):
					selected=hit
					break
	prepare_cut()
	release_hand()
	office.refresh()
	if not pending.is_empty():office.status.hide()
	elif item().is_empty():office.message(office.t("先选一张图，或在素材夹里直接裁。","Pick a print or cut in the album."))
	elif tool=="free":office.message(office.t("圈住想留下的部分，或划过画片。","Trace a shape or slice across the print."))
	elif tool=="box":office.message(office.t("在画片上拖出一个框。","Drag a box on the print."))
	else:office.message(office.t("从画片中间划过。","Slice across the print."))

func _gui_input(e:InputEvent)->void:
	if office.review:return
	if not active and cutting() and e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_RIGHT and e.pressed:
		office.pick_tool("move")
		accept_event()
		return
	if active and e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_RIGHT and e.pressed:
		release_hand()
		accept_event()
		return
	if e is InputEventMouseMotion and active:
		if not (e.button_mask & MOUSE_BUTTON_MASK_LEFT):
			release_hand()
			return
		track(e.position)
	if not e is InputEventMouseButton or e.button_index!=MOUSE_BUTTON_LEFT:return
	if e.canceled:
		release_hand()
		return
	if e.pressed:
		if office.editor.has_ime_text() or office.address.has_ime_text():return
		origin=e.position;travel=Vector2.ZERO
		if tool in ["type","move"]:
			var previous:=selected
			selected=pick_plane(origin,false) if tool=="type" else pick(origin)
			if selected<0:
				office.use_quill(office.PAGE.position+origin)
				accept_event()
				return
			tool="move"
			active=selected>=0 and not item().get("locked",false)
			if previous!=selected:
				office.refresh()
			else:
				# A move changes the transform. Keep the quill, controls and focus.
				office.back.active=active
				office.back.travel=Vector2.ZERO
				office.back.queue_redraw()
				queue_redraw()
		elif tool=="tape":
			samples.clear();track_tape(origin);active=true
		elif cutting():start_cut(origin)
		else:
			stroke=PackedVector2Array([origin]);active=true
	elif active:
		track(e.position)
		active=false
		if tool=="move" and travel.length()>1:
			office.record()
			for d in layers():
				if grouped(d) and not d.get("locked",false):d.at=pair(vec(d.at)+travel)
			office.edited()
		elif tool=="tape":place_strip()
		elif tool=="ink":
			var r:=Rect2(stroke[0],Vector2.ONE)
			for p in stroke:r=r.expand(p)
			var center:=r.get_center()
			for i in stroke.size():stroke[i]-=center
			office.record()
			layers().append({"ink":stored(stroke),"dims":pair(r.size+Vector2.ONE*12),"at":pair(center),"angle":0.0,"zoom":1.0,"color":color,"width":width})
			office.edited()
		elif tool in ["tear","line"] and is_tape(item()):
			if not separate():office.message(office.t("横着划过胶带。","Draw across the tape."))
		elif cutting():
			finish_cut()
			return
		release_hand()
