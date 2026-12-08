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
const OPEN_ANGLE := .17

var opening := 0.0:
	set(value):
		opening = value
		queue_redraw()
var _turn: Tween
var _unit: float
var _anchor: Vector2
var _deck_pitch: float
var _spread: float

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
	var depth := 1.0 + .10 * point.z - .045 * point.y
	var xy := Vector2(point.x + .115 * point.z, point.z * _deck_pitch - .80 * point.y - .06 * point.x)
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
	var turning := sin(PI * opening)
	_unit = minf(size.x / 2.25, size.y / 1.88) * (1.0 - .10 * turning)
	_anchor = size * Vector2(.50, .60 + .13 * turning) - Vector2(lerpf(.51,0.0,opening) * _unit,0)
	_deck_pitch = lerpf(.95,.64,opening)
	var angle := lerpf(PI, OPEN_ANGLE, opening)
	var rim := Vector3(-cos(angle), sin(angle), 0)
	var spine_top := Vector3(0,0,-HALF_LENGTH)
	var spine_foot := Vector3(0,0,HALF_LENGTH)
	var far_edge := spine_top + Vector3.RIGHT
	var front_edge := spine_foot + Vector3.RIGHT
	var left_top := spine_top + rim
	var left_foot := spine_foot + rim
	var stock := Color("d3d1bf")
	var below := Vector3(0,-.018,0)
	for i in 3:
		var offset := Vector3(.015+i*.018,-.031-i*.014,.035+i*.012)
		var left := Vector3(minf(0.0,rim.x),0,0)
		_quad(spine_top+left+offset,far_edge+offset,front_edge+offset,spine_foot+left+offset,
			Color(.09,.07,.06,.09))
	_quad(spine_foot+below,front_edge+below,front_edge,spine_foot,stock)
	_printed_quad(spine_top,far_edge,front_edge,spine_foot,SKY,Color("b4cbd9") if opening < .15 else Color.WHITE)
	if angle > PI/2.0:
		# The front is facing up. Its left edge is the card's spine.
		_quad(spine_foot, left_foot, left_foot+below, spine_foot+below,stock)
		_printed_quad(spine_top+Vector3.UP*.012,left_top+Vector3.UP*.012,
			left_foot+Vector3.UP*.012,spine_foot+Vector3.UP*.012,COVER,Color.WHITE)
		return
	_quad(left_foot+below,spine_foot+below,spine_foot,left_foot,stock)
	_printed_quad(left_top,spine_top,spine_foot,left_foot,SKY,Color("c6dce9").lerp(Color.WHITE,opening*.6))
	draw_line(_project(spine_top),_project(spine_foot),Color("#152a5461"),maxf(1.0,_unit*.010),true)
	var lift := smoothstep(.51,.98,opening)
	_spread = lerpf(.22,1.0,smoothstep(.52,.94,opening))
	if lift < .004:
		return
	# Back to front. The low left cloud tucks in between the performers and Earth.
	_piece(CLOUD_SMALL, Vector2(.27,-.37), .40, .53, lift, false)
	_piece(CLOUD_RIGHT, Vector2(.65,-.17), .49, .21, lift, true)
	_piece(NOTES_HIGH, Vector2(.18,-.37), .28, .57, lift, false)
	_piece(NOTES_SIDE, Vector2(.59,-.17), .26, .36, lift, false)
	_piece(PERFORMERS, Vector2(-.18,.03), .61, .14, lift, true)
	_piece(CLOUD_LEFT, Vector2(-.53,.26), .62, .16, lift, true)
	_piece(EARTH, Vector2(.06,.40), 1.54, .0, lift, true)

func _piece(art: Texture2D, at: Vector2, width: float, rise: float, lift: float, show_brace: bool) -> void:
	var span := Vector3(width*.5*_spread,0,0)
	var pivot := Vector3(at.x*_spread, rise * lift + .025, at.y)
	var height := width * art.get_height() / art.get_width()
	var edge := Vector3(0, height * lift, -height * (1.0-lift) * .32)
	if show_brace:
		var tab := minf(width*.09,.063)
		var fold := pivot + Vector3(0,-pivot.y*.43,-.075*lift)
		var foot := Vector3(pivot.x,0,at.y-.11*lift)
		var half_tab := Vector3(tab*_spread,0,0)
		_quad(foot-half_tab,foot+half_tab,fold+half_tab,fold-half_tab,Color("2d73a6"))
		_quad(fold-half_tab,fold+half_tab,pivot+half_tab,pivot-half_tab,Color("67a6d1"))
	_printed_quad(pivot-span+edge,pivot+span+edge,pivot+span,pivot-span,art,Color.WHITE)
