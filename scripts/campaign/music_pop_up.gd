extends Control
## A double-leaf card. The front pivots at the spine, and paper braces tied
## to the leaves lift the original cut-outs when the two leaves spread.
const COVER = preload("res://assets/authoring/music_card_20261208/cover.webp")
const SKY = preload("res://assets/authoring/music_card_20261208/sky.webp")
const EARTH = preload("res://assets/authoring/music_card_20261208/earth.webp")
const PERFORMERS = preload("res://assets/authoring/music_card_20261208/performers.webp")
const CLOUD_SMALL = preload("res://assets/authoring/music_card_20261208/cloud_small.webp")
const CLOUD_LEFT = preload("res://assets/authoring/music_card_20261208/cloud_left.webp")
const CLOUD_RIGHT = preload("res://assets/authoring/music_card_20261208/cloud_right.webp")
const NOTES_HIGH = preload("res://assets/authoring/music_card_20261208/notes_high.webp")
const NOTES_SIDE = preload("res://assets/authoring/music_card_20261208/notes_side.webp")
const HALF_LENGTH := 3508.0 / 2480.0 * .5
const OPEN_ANGLE := .57
const CARD_EDGE := Color("d4c5a9")
const FOLD_LIGHT := Color("a8d1e0")
const FOLD_SHADE := Color("5b90ba")

var opening := 0.0:
	set(value):
		opening = value
		queue_redraw()
var ground_pose := false
var _turn: Tween
var _unit: float
var _anchor: Vector2
var _deck_pitch: float
var _depth_view: float

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	resized.connect(queue_redraw)

func set_open(opened: bool, animate := false) -> void:
	if _turn and _turn.is_valid():
		_turn.kill()
	var goal := 1.0 if opened else 0.0
	if not animate or is_equal_approx(opening, goal):
		opening = goal
		return
	var duration := .68 if opened else .50
	_turn = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_turn.tween_property(self, "opening", goal, duration * absf(goal - opening))

func _project(point: Vector3) -> Vector2:
	var depth := 1.0 + _depth_view * (.085 * point.z - .037 * point.y)
	var xy := Vector2(point.x + .081 * point.z * _depth_view,
		point.z * _deck_pitch - .83 * point.y - .039 * point.x * _depth_view)
	return _anchor + xy * (_unit / depth)

func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([_project(a), _project(b), _project(c), _project(d)]), color)

func _printed_quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, art: Texture2D, tone: Color) -> void:
	# Subdivide the print so the diagonal inside a projected quad is invisible.
	for row in 5:
		var top := float(row) / 5.0
		var bottom := float(row + 1) / 5.0
		var vertices := PackedVector2Array([_project(a.lerp(d, top)), _project(b.lerp(c, top)),
			_project(b.lerp(c, bottom)), _project(a.lerp(d, bottom))])
		var uv := PackedVector2Array([Vector2(0,top), Vector2(1,top), Vector2(1,bottom), Vector2(0,bottom)])
		draw_polygon(vertices, PackedColorArray([tone]), uv, art)
		if art==SKY or art==COVER:
			preload("res://scripts/ui/paper_fibre.gd").polygon(self,vertices,uv)

func _draw() -> void:
	if ground_pose:
		var points := PackedVector2Array([Vector2(.13,.20),Vector2(.84,.08),Vector2(.94,.72),Vector2(.20,.88)])
		for i in points.size():
			points[i] *= size
		var uv := PackedVector2Array([Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN])
		var shadow := points.duplicate()
		for i in shadow.size():
			shadow[i] += Vector2(0,2)
		draw_colored_polygon(shadow,Color(.14,.10,.07,.48))
		draw_polygon(points,PackedColorArray([Color.WHITE]),uv,COVER)
		preload("res://scripts/ui/paper_fibre.gd").polygon(self,points,uv)
		return

	var turning := sin(PI * opening)
	_unit = minf(size.x / 2.21, size.y / 1.72) * (1.0 - .14 * turning)
	_depth_view = smoothstep(.02,.75,opening)
	_anchor = size * Vector2(.50,lerpf(.53,.71,_depth_view)+.06*turning) - Vector2(lerpf(.50,0.0,opening) * _unit,0)
	_deck_pitch = lerpf(1.0,.66,_depth_view)
	var angle := lerpf(PI,OPEN_ANGLE,opening)
	var rim := Vector3(-cos(angle),sin(angle),0)
	var spine_top := Vector3(0,0,-HALF_LENGTH)
	var spine_foot := Vector3(0,0,HALF_LENGTH)
	var far_edge := spine_top + Vector3.RIGHT
	var front_edge := spine_foot + Vector3.RIGHT
	var left_top := spine_top + rim
	var left_foot := spine_foot + rim
	var below := Vector3(0,-.025,0)
	for i in 3:
		var offset := Vector3(.01+i*.018,-.04-i*.014,.018+i*.012)
		var left := Vector3(minf(0.0,rim.x),0,0)
		_quad(spine_top+left+offset,far_edge+offset,front_edge+offset,spine_foot+left+offset,
			Color(.09,.065,.05,.075))
	_quad(spine_foot+below,front_edge+below,front_edge,spine_foot,CARD_EDGE)
	_printed_quad(spine_top,far_edge,front_edge,spine_foot,SKY,Color("c5dce9") if opening < .15 else Color.WHITE)
	if angle > PI/2.0:
		var face := Vector3.UP*.016
		_quad(spine_foot,left_foot,left_foot+below,spine_foot+below,CARD_EDGE)
		_printed_quad(spine_top+face,left_top+face,left_foot+face,spine_foot+face,COVER,Color.WHITE)
		return

	_quad(left_foot+below,spine_foot+below,spine_foot,left_foot,CARD_EDGE)
	_printed_quad(left_top,spine_top,spine_foot,left_foot,SKY,Color("c6dceb"))
	_decal(rim, CLOUD_LEFT, .68, .26, .45)
	_decal(rim, CLOUD_SMALL, .57, -.43, .27)
	_decal(Vector3.RIGHT, CLOUD_RIGHT, .66, -.07, .46)
	_decal(Vector3.RIGHT, NOTES_SIDE, .71, -.23, .17)
	_decal(rim, NOTES_HIGH, .70, -.38, .17)

	# Two paper folds are glued to both leaves. Opening the spine pulls the
	# feet apart, so the cut-outs follow the ridge instead of rising on a timer.
	var back := _ridge(rim,.26,.40,-.13)
	var front := _ridge(rim,.34,.39,.38)
	var lift := smoothstep(.55,1.0,opening)
	_draw_fold(rim,back,.26,.13)
	_draw_fold(rim,front,.34,.16)
	var face_angle := 1.27 * smoothstep(.50,1.0,opening)
	var planet_rise := _cutout_rise(EARTH,1.38,face_angle)
	# The performers' feet tuck behind the crest of the globe at every angle.
	var join := front+planet_rise*.88-Vector3(.12*lift,0,.024)
	_cutout(PERFORMERS,join,.49,face_angle,lift)
	_cutout(EARTH,front,1.38,face_angle,lift)

func _ridge(leaf: Vector3, foot: float, arm: float, depth: float) -> Vector3:
	var right := Vector3.RIGHT * foot
	var left := leaf * foot
	var half_span := left.distance_to(right) * .5
	var height := sqrt(maxf(0.0, arm * arm - half_span * half_span))
	return (left+right)*.5 + (leaf+Vector3.RIGHT).normalized()*height + Vector3(0,0,depth)

func _draw_fold(leaf: Vector3, ridge: Vector3, anchor: float, half_depth: float) -> void:
	var left := leaf*anchor + Vector3(0,0,ridge.z)
	var right := Vector3.RIGHT*anchor + Vector3(0,0,ridge.z)
	var end := Vector3(0,0,half_depth)
	var drop := Vector3(0,-.02,.07)
	_quad(Vector3(0,0,ridge.z)-end+drop,right-end+drop,right+end+drop,
		Vector3(0,0,ridge.z)+end+drop,Color(.10,.27,.39,.28))
	_quad(left-end,ridge-end,ridge+end,left+end,FOLD_SHADE)
	_quad(ridge-end,right-end,right+end,ridge+end,FOLD_LIGHT)
	var bent_edge := Vector3(0,-.013,0)
	_quad(left+end,ridge+end,ridge+end+bent_edge,left+end+bent_edge,Color("47759a"))
	_quad(ridge+end,right+end,right+end+bent_edge,ridge+end+bent_edge,Color("739eb4"))

func _decal(axis: Vector3, art: Texture2D, horizontal: float, depth: float, width: float) -> void:
	var center := axis*horizontal + Vector3(0,.006,depth)
	var span := axis * width*.5
	var height := Vector3(0,0,width*.5 * art.get_height()/art.get_width())
	if axis.x < 0.0:span = -span
	_printed_quad(center-span-height,center+span-height,center+span+height,center-span+height,art,Color.WHITE)

func _cutout(art: Texture2D, base: Vector3, width: float, tilt: float, lift: float) -> void:
	if lift <= 0.0:return
	var yaw := lerpf(1.46,0.0,lift)
	var span := Vector3(cos(yaw),0,sin(yaw))*width*.5
	var rise := _cutout_rise(art,width,tilt)
	_printed_quad(base-span+rise,base+span+rise,base+span,base-span,art,Color.WHITE)

func _cutout_rise(art: Texture2D, width: float, tilt: float) -> Vector3:
	var height := width * art.get_height() / art.get_width()
	return Vector3(0,height*sin(tilt),-height*cos(tilt))
