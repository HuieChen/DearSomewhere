extends RefCounted
## Landmarks measured against the unchanged panoramic paintings, in source pixels.
## Map aliases share a road, but each selection must arrive at its own landmark.
const SOURCE_X={
 "chess_stall":550.0,"bookstore":3860.0,
 "tarot_shop":650.0,"record_store":2360.0,"statue":4300.0,
 "community_center":2190.0,"grocery":4350.0,"market":6400.0,
 "residential":2200.0,"lookout":4470.0,"bus_stop":6500.0
}

static func place(road:Control,destination:String)->void:
 if not is_instance_valid(road.courier):return
 var x:float
 if destination=="post_office":
  # Use the same door anchor as the existing E-to-enter interaction.
  x=road.world.size.x*.376
 elif destination=="food_truck":
  # Stand beside the actual chef, within the existing conversation distance.
  x=12100.0
 elif SOURCE_X.has(destination):
  x=float(SOURCE_X[destination])*1.5-180.0
 else:return
 road.courier.foot=Vector2(clampf(x,100.0,road.world.size.x-100.0),872.0)
 road.courier.target=road.courier.foot
 road._follow_courier(road.courier.foot)

const PERSONAL_SPACE := 270.0
const ARRIVAL_RADIUS := 390

static func make_room(road:Control,entry_range:=Vector2(-INF,INF))->void:
 var occupied:Array[float]=[]
 for actor in road.world.get_children():
  if not actor is Control or not actor.is_visible_in_tree() or not actor.has_meta("campaign_resident"):continue
  if actor.has_method("set_daily_stop"):occupied.append(actor.foot.x)
  elif actor is TextureRect:occupied.append(actor.get_rect().get_center().x)
 for figure in road.get_tree().get_nodes_in_group("street_arrival_figure"):
  if road.world.is_ancestor_of(figure) and figure.is_visible_in_tree():
   var center:Vector2=figure.get_global_transform()*(figure.size*.5)
   occupied.append((road.world.get_global_transform().affine_inverse()*center).x)
 if occupied.is_empty():return
 var origin:Vector2=road.courier.foot
 var best_x:=origin.x
 var best_gap:=-1.0
 # Stay near the selected landmark. Prefer the shortest adjustment that
 # clears all visible neighbours, including a second figure on the other side.
 for offset in range(0,ARRIVAL_RADIUS+1,10):
  for side in [-1,1]:
   var x:=clampf(origin.x+offset*int(side),road.courier.walk_bounds.position.x,road.courier.walk_bounds.end.x)
   if x<=entry_range.x or x>=entry_range.y:continue
   var gap:=PERSONAL_SPACE
   for other in occupied:gap=minf(gap,absf(x-other))
   if gap>best_gap:
    best_gap=gap
    best_x=x
  if best_gap>=PERSONAL_SPACE:break
 if is_equal_approx(origin.x,best_x):return
 road.courier.foot=Vector2(best_x,origin.y)
 road.courier.target=road.courier.foot
 road.camera_director.frame_foot(best_x,road.world.size.x,true)
 road.world.position.x=-road.camera_director.scroll

static func checkpoint(road:Control)->Dictionary:
 if not is_instance_valid(road) or not is_instance_valid(road.courier):return {}
 return {"family":road.family,"x":road.courier.foot.x,"facing":road.courier._facing}

static func restore(road:Control,saved:Variant)->bool:
 # Older saves deliberately retain their landmark arrival. Reject a stale or
 # malformed checkpoint rather than moving Anne onto another street or off it.
 if not is_instance_valid(road) or not is_instance_valid(road.courier):return false
 if not saved is Dictionary or saved.get("family","")!=road.family:return false
 var x:Variant=saved.get("x")
 if not (x is float or x is int) or not is_finite(float(x)):return false
 var bounds:Rect2=road.courier.walk_bounds
 if float(x)<bounds.position.x or float(x)>bounds.end.x:return false
 var courier=road.courier
 courier.cancel()
 courier.foot=Vector2(float(x),bounds.position.y)
 courier.target=courier.foot
 var facing:Variant=saved.get("facing",1.0)
 if (facing is float or facing is int) and is_finite(float(facing)) and float(facing)!=0.0:
  courier.face_towards(courier.foot+Vector2(signf(float(facing))*10.0,0))
 # Finish framing while the transition still covers the scene; do not slide
 # from the nearby landmark after Continue reveals the player.
 road.camera_director.frame_foot(courier.foot.x,road.world.size.x,true)
 road.world.position.x=-road.camera_director.scroll
 return true
