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
const OPEN_ANGLE := .10
const CARD_EDGE := Color("d4c5a9")

var opening := 0.0:
	set(value):
		opening = value
		queue_redraw()
var ground_pose := false
var _turn: Tween
var _unit: float
var _anchor: Vector2
var _deck_pitch: float
var _spread: float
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
		return

	var turning := sin(PI * opening)
	_unit = minf(size.x / 2.21, size.y / 1.72) * (1.0 - .14 * turning)
	_depth_view = smoothstep(.02,.75,opening)
	_anchor = size * Vector2(.50,lerpf(.53,.65,_depth_view)+.103*turning) - Vector2(lerpf(.50,0.0,opening) * _unit,0)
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
	_printed_quad(left_top,spine_top,spine_foot,left_foot,SKY,Color("d8e7f2"))
	var lift := smoothstep(.53,1.0,opening)
	_spread = lerpf(.28,1.0,smoothstep(.54,.93,opening))
	if lift < .004:
		return

	# The figure stage rises later than the small backdrop. The two side folds
	# end on their respective leaves and carry its weight back to the crease.
	var stage_lift := smoothstep(.56,.97,opening)
	_bracket(-1.0,.39,.15,stage_lift,angle)
	_bracket(1.0,.39,.15,stage_lift,angle)
	_piece(CLOUD_SMALL, Vector2(.25,-.36), .41, .62, lift, false)
	_piece(CLOUD_RIGHT, Vector2(.65,-.17), .49, .31, lift, true)
	_piece(NOTES_HIGH, Vector2(.19,-.36), .28, .66, lift, false)
	_piece(NOTES_SIDE, Vector2(.59,-.17), .26, .46, lift, false)
	_piece(PERFORMERS, Vector2(-.17,.01), .64, .24, stage_lift, true)
	_piece(CLOUD_LEFT, Vector2(-.54,.24), .62, .23, lift, true)
	_piece(EARTH, Vector2(.06,.43), 1.53, .12, stage_lift, false)

func _bracket(side: float, depth: float, height: float, lift: float, angle: float) -> void:
	var leaf := Vector3(.52,0,depth+.13) if side>0 else Vector3(-cos(angle)*.52,sin(angle)*.52,depth+.13)
	var rim := Vector3(side*.36*_spread,height*lift,depth)
	var middle := leaf.lerp(rim,.54) + Vector3(0,-.036*lift,.02)
	var width := Vector3(0,0,.105)
	var surface := Vector3(0,-.017,0)
	_quad(leaf-width+surface,leaf+width+surface,rim+width+surface,rim-width+surface,Color(.1,.24,.33,.14))
	_quad(leaf-width,leaf+width,middle+width,middle-width,Color("5b92bd"))
	_quad(middle-width,middle+width,rim+width,rim-width,Color("a6ccde"))

func _piece(art: Texture2D, at: Vector2, width: float, rise: float, lift: float, show_brace: bool) -> void:
	var span := Vector3(width*.5*_spread,0,0)
	var pivot := Vector3(at.x*_spread, rise * lift + .025, at.y)
	var height := width * art.get_height() / art.get_width()
	var face_angle := lift * 1.42
	var edge := Vector3(0,height*sin(face_angle),-height*cos(face_angle))
	if rise <= .13:
		var foot := pivot + Vector3(0,-.013,0)
		_quad(foot-span,foot+span,pivot+span,pivot-span,Color("9ca58f"))
	if show_brace:
		var tab := minf(width*.09,.063)
		var fold := pivot + Vector3(0,-pivot.y*.43,-.075*lift)
		var foot := Vector3(pivot.x,0,at.y-.11*lift)
		var half_tab := Vector3(tab*_spread,0,0)
		_quad(foot-half_tab,foot+half_tab,fold+half_tab,fold-half_tab,Color("4280aa"))
		_quad(fold-half_tab,fold+half_tab,pivot+half_tab,pivot-half_tab,Color("67a6d1"))
	_printed_quad(pivot-span+edge,pivot+span+edge,pivot+span,pivot-span,art,Color.WHITE)
