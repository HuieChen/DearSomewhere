extends RefCounted
## One colourless, soft falloff for light on paper, records and the eyepiece.
## The outer texels are transparent, including at sharp changes of scale.
static var _falloff:GradientTexture2D

static func pool(canvas:CanvasItem,at:Vector2,radii:Vector2,ink:Color)->void:
	if ink.a<.002:return
	if not _falloff:
		var ramp:=Gradient.new()
		ramp.offsets=PackedFloat32Array([0,.15,.32,.5,.68,.85,1])
		ramp.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.92),Color(1,1,1,.68),
			Color(1,1,1,.36),Color(1,1,1,.14),Color(1,1,1,.025),Color(1,1,1,0)])
		_falloff=GradientTexture2D.new()
		_falloff.width=128
		_falloff.height=128
		_falloff.fill=GradientTexture2D.FILL_RADIAL
		_falloff.fill_from=Vector2(.5,.5)
		_falloff.fill_to=Vector2(1,.5)
		_falloff.gradient=ramp
	canvas.draw_texture_rect(_falloff,Rect2(at-radii,2*radii),false,ink)
