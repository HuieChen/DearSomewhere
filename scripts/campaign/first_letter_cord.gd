extends RefCounted
## The moving ribbons use the lifted thread pixels of the supplied envelope.
const PATCH := Rect2(720, 737, 334, 212)
const TAIL := [Vector2(832,747), Vector2(941,760), Vector2(1046,824)]
const LEFT := [Vector2(737,797), Vector2(731,856), Vector2(737,941)]
const RIGHT := [Vector2(800,794), Vector2(818,868), Vector2(804,944)]
const SEGMENTS := 18

static func draw_on(canvas:Control, atlas:Texture2D, angle:float, tension:float, slip:float, opacity:float)->void:
    if not atlas or opacity <= 0.0:
        return
    var tint:=Color(1,1,1,opacity)
    canvas.draw_texture_rect_region(atlas,PATCH,Rect2(Vector2.ZERO,PATCH.size),tint)
    for strand:Array in [LEFT,RIGHT,TAIL]:
        _ribbon(canvas,atlas,strand,angle,tension,slip,tint)

static func _ribbon(canvas:Control, atlas:Texture2D, strand:Array, angle:float, tension:float, slip:float, tint:Color)->void:
    var a:Vector2=strand[0]
    var b:Vector2=strand[1]
    var c:Vector2=strand[2]
    var tail:bool=strand==TAIL
    var last_source:=a
    var last_drawn:=a
    var vertices:=PackedVector2Array()
    var uvs:=PackedVector2Array()
    var previous_cross:=PackedVector2Array()
    var previous_uv:=PackedVector2Array()
    for i in range(SEGMENTS+1):
        var t:=float(i)/SEGMENTS
        var source:=a.lerp(b,t).lerp(b.lerp(c,t),t)
        var tangent:Vector2=(b-a).lerp(c-b,t).normalized()
        var drawn:=source
        var normal:=tangent.orthogonal()
        if tail:
            # Rotate each short length instead of scaling it toward the cursor.
            var turn:=angle*lerpf(.64,1.12,t)
            drawn=last_drawn+(source-last_source).rotated(turn)
            normal=normal.rotated(turn)
        else:
            var side:=1.0 if strand==RIGHT else -1.0
            drawn.x+=sin(PI*t)*(side*8.0*tension+13.0*slip)
            drawn.y-=slip*99.0*t
            drawn.x+=slip*t*t*42.0
        var half_width:=10.0
        var cross:=PackedVector2Array([drawn-normal*half_width,drawn+normal*half_width])
        var src_normal:=tangent.orthogonal()*half_width
        var uv_origin:=source-PATCH.position+Vector2(PATCH.size.x,0)
        var uv:=PackedVector2Array([(uv_origin-src_normal)/atlas.get_size(),(uv_origin+src_normal)/atlas.get_size()])
        if i>0:
            vertices=PackedVector2Array([previous_cross[0],previous_cross[1],cross[1],cross[0]])
            uvs=PackedVector2Array([previous_uv[0],previous_uv[1],uv[1],uv[0]])
            canvas.draw_primitive(vertices,PackedColorArray([tint]),uvs,atlas)
        previous_cross=cross
        previous_uv=uv
        last_source=source
        last_drawn=drawn

