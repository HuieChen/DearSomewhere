extends RefCounted

const ATLAS = preload("res://modules/letter_office/type_slugs.png")
const ALPHABET := "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"
const COLUMNS := 24
const ROWS := 14
const INK_SCALE := 1.12

static func lines(text: String) -> PackedStringArray:
	var result := PackedStringArray([""])
	for character in text:
		var row := result.size() - 1
		if character == "\n":
			result.append("")
		elif character == " " or ALPHABET.contains(character):
			if result[row].length() == COLUMNS:
				result.append(character)
			else:
				result[row] += character
	return result

static func append(current: String, input: String) -> String:
	var result := current
	for character in input:
		if character != " " and character != "\n" and not ALPHABET.contains(character):
			continue
		if lines(result + character).size() > ROWS:
			break
		result += character
	return result

static func paint(canvas: CanvasItem, text: String, origin: Vector2, pitch: Vector2, min_y: float = -INF) -> void:
	var rows := lines(text)
	for row in rows.size():
		var top := origin.y + row * pitch.y
		if top < min_y:
			continue
		for col in rows[row].length():
			var index := ALPHABET.find(rows[row][col])
			if index < 0:
				continue
			var source := Rect2((index % 13) * 16, (index / 13) * 16, 16, 16)
			var side := pitch.x * INK_SCALE
			var dest := Rect2(Vector2(origin.x + col * pitch.x + (pitch.x - side) * .5, top), Vector2.ONE * side)
			canvas.draw_texture_rect_region(ATLAS, dest, source)


static func wrap_all(value:String)->PackedStringArray:
	var rows:=PackedStringArray([""])
	for c in value:
		var last:=rows.size()-1
		if c=="\n":rows.append("")
		elif rows[last].length()==COLUMNS:rows.append(c)
		else:rows[last]+=c
	return rows

static func paint_mixed(canvas:CanvasItem,value:String,styles:String,origin:Vector2,pitch:Vector2,min_y:float=-INF)->void:
	var row:=0
	var col:=0
	var face:=preload("res://assets/fonts/grandma_20261205/Xiaolai-Regular.ttf")
	for i in value.length():
		var c:=value[i]
		if c=="\n":row+=1;col=0;continue
		if col>=COLUMNS:row+=1;col=0
		var at:=origin+Vector2(col*pitch.x,row*pitch.y)
		if at.y>=min_y:
			if i>=styles.length() or styles[i]=="1":paint(canvas,c,at,pitch,min_y)
			else:
				var points:=roundi(maxf(10.0,pitch.x)*INK_SCALE)
				# Centre full-width characters on their original typewriter stops.
				var advance:=face.get_string_size(c,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x
				var baseline:=at+Vector2((pitch.x-advance)*.5,pitch.x*.9)
				canvas.draw_string(face,baseline,c,HORIZONTAL_ALIGNMENT_LEFT,-1,points,Color("423831"),
					TextServer.JUSTIFICATION_KASHIDA | TextServer.JUSTIFICATION_WORD_BOUND,
					TextServer.DIRECTION_AUTO,TextServer.ORIENTATION_HORIZONTAL,2.0)
		col+=1
