extends "res://scripts/puzzles/leaf.gd"
## Cast a panel, then watch the rest of the strip change. These are the
## applicants' stories, not instructions to visit the places in town.
const Plot := preload("res://scripts/puzzles/comic_rules.gd")
const Stage := preload("res://scripts/puzzles/comic_art.gd")
const Pen := preload("res://scripts/rebuild/character_handwriting.gd")
const LOCATIONS := {
	"stall":["镇上的餐车","The fry truck"],"bell":["后门按铃","Back door bell"],
	"window":["窗口偷薯条","The serving hatch"],"tree":["树下分赃","Under the tree"],
	"take":["拿起薯条","Pick up"],"pass":["留给对方","Give away"],
	"bite":["偷偷吃掉","Sneak a bite"],"split":["掰成两半","Split in half"],
	"":["",""],"r":["小浣熊","Raccoon"],"g":["海鸥","Gull"],"pair":["一起","Both"]
}
const LINES := {
	"no_scene":["选个动作。","Pick an action."],
	"waiting":["谁来？","Who’s here?"],
	"plan":["又是这俩！薯条刚出锅。","Those two again! Fresh fries."],
	"too_many":["都去按铃，谁拿薯条？","Both at the bell. Who grabs the fries?"],
	"ring":["叮！咸鱼转身去开门了。","Ding! Xianyu goes to the door."],
	"watched":["咸鱼盯着呢。","Xianyu’s watching."],
	"busy":["按铃的还在后门呢。","The lookout’s still at the door."],
	"stolen":["整盒端走！","The whole carton!"],
	"empty":["薯条呢？","Where are the fries?"],
	"absent":["薯条在同伴手里。","My partner has the fries."],
	"alone":["等等，少了个贼。","One thief short."],
	"share":["一人一根。不许挑长的！","One each. No picking the long ones!"],
	"on_table":["最后一根还在桌上。","The last fry is still on the table."],
	"picked":["就剩这一根了。","Just one left."],
	"only_one":["盒里连盐都没了。","Not even salt left in the box."],
	"tug":["轻点儿！要断啦！","Easy! It’ll snap!"],
	"both_here":["你俩谁先让？","Who’s offering first?"],
	"other_g":["薯条在海鸥嘴里呢。","Gull has it."],
	"other_r":["薯条在小浣熊手里呢。","Raccoon has it."],
	"for_g":["给海鸥吧。它飞了那么远。","For Gull. That was a long flight."],
	"for_r":["给小浣熊吧。它老挑短的。","For Raccoon. He took the short ones."],
	"returned":["怎么又回到我这儿了？","How’d it get back to me?"],
	"gulp":["……我就尝尝。","I only meant to taste it."],
	"gone":["连渣都没剩。","Not a crumb left."],
	"early":["等一下，我想把整根给你。","Wait. I wanted you to have it all."],
	"halves":["喂，你又把长的那半给我了。","Hey, you gave me the bigger half again."]
}
const CAST := {"r":Plot.R,"g":Plot.G,"pair":Plot.BOTH}
const PINE := Color("28574e")
const RUSSET := Color("833e2e")
var _chosen := ""
var _pulse := 0.0
var _changed_panels: Array[int] = []

func reset_transient() -> void:
	_chosen=""
	_changed_panels.clear()
	_pulse=0.0

func _page_no() -> int:
	return 1 if d.get("fries",false) and int(d.get("chapter",0))==1 else 0

func _panels() -> Array:
	# Old in-progress role-swap strips have no corresponding fry ownership.
	# Keep any existing case_verified record in the outer folio untouched.
	var chapter:=_page_no()
	var row:Variant=d.get("row"+str(chapter),[])
	if d.get("fries",false) and row is Array and row.size()==4 and row.all(func(p):return p is Dictionary):
		return row.duplicate(true)
	return Plot.start(chapter)

func _replay() -> Dictionary:
	return Plot.play(_page_no(),_panels())

func _words(pair:Array)->String:
	return tr2(pair[0],pair[1])

func prompt()->String:
	if _page_no()==0:return tr2("两只小贼，怎么偷到这盒薯条？","How can the two thieves get those fries?")
	return tr2("只剩一根了。谁舍得吃？","One fry left. Who gets it?")

func _process(dt:float)->void:
	if _pulse>0:
		_pulse=maxf(0,_pulse-dt/.34)
		queue_redraw()

func _frame_rect(i:int)->Rect2:
	return Rect2(19+(i%2)*485,12+floori(i/2.0)*264,468,247)

func _caption(box:Rect2,line:String)->void:
	var face:Font=Pen.font_for("小浣熊",english)
	var px:=25
	while px>16 and face.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>box.size.x:px-=1
	var base:=box.get_center().y+(face.get_ascent(px)-face.get_descent(px))*.5
	draw_string(face,Vector2(box.position.x,base),line,HORIZONTAL_ALIGNMENT_CENTER,box.size.x,px,Color("4c392d"))

func _frame(frame:Dictionary,card:Rect2,i:int,phase:float)->void:
	var pos:=card.position
	sheet(card,Color("f9e8c4"))
	ink(Rect2(pos+Vector2(6,1),Vector2(37,29)),str(i+1),23,RUSSET)
	ink(Rect2(pos+Vector2(47,0),Vector2(370,31)),_words(LOCATIONS[frame.place]),22,PINE)
	Stage.draw_panel(self,frame,sin(phase*PI),null,pos+Vector2(4,31),phase*phase)
	# The panel header already names the scene. Keep empty panels quiet.
	var line:=_words(LINES[frame.action])
	if frame.cast==0 and (_page_no()==0 or frame.place==""):
		line=""
	_caption(Rect2(pos+Vector2(8,211),Vector2(452,36)),line)
	var highlight:=not held.is_empty() and card.has_point(pointer)
	draw_rect(Rect2(pos+Vector2(4,31),Vector2(460,180)),PINE if highlight else Color("835938"),false,4 if highlight else 2,true)

func paint()->void:
	var story:=_replay()
	var chapter:=_page_no()
	for i in 4:
		var card:=_frame_rect(i)
		_frame(story.frames[i],card,i,_pulse if i in _changed_panels else 0.0)
		if chapter==1 or i>0:hot("frame"+str(i),card,chapter==1)
	var end:=Rect2(646,541,325,56)
	if story.won and _result.is_empty():
		sheet(end,Color("c8dbb7"))
		ink(end,tr2("下一页  →","Next page  →") if chapter==0 else tr2("定稿","Finish strip"),25,PINE)
		hot("keep",end)
	if chapter==1 and _result.is_empty():
		var prev:=Rect2(20,541,214,56)
		sheet(prev)
		ink(prev,tr2("←  上一页","←  First page"),23)
		hot("prev",prev)
	_caption(Rect2(237,540,406,57),tr2("一    薯条大盗","I    The Fry Thieves") if not chapter else tr2("二    最后一根","II    The Last Fry"))
	_palette(chapter)
	if held.is_empty() or _index(held)<0:return
	var lifted:Rect2=_hits[_index(held)].rect
	lifted.position+=pointer-grab
	if held.begins_with("frame"):
		var i:=int(held.right(1))
		_frame(story.frames[i],lifted,i,0)
	else:_sticker(lifted,held,false)

func _palette(chapter:int)->void:
	ink(Rect2(993,10,395,47),tr2("把角色拖进格子","Drag a thief into a panel") if chapter==0 else tr2("每格放一个角色和一个动作","Pick who and what they do"),24,PINE)
	ink(Rect2(993,54,395,38),tr2("也可以点角色，再点格子。","Or tap a thief, then a panel.") if chapter==0 else tr2("角色和动作都能重复用。","Reuse any sticker."),21)
	if chapter==0:
		_sticker(Rect2(1010,107,172,181),"r")
		_sticker(Rect2(1198,107,172,181),"g")
		_sticker(Rect2(1010,310,360,183),"pair")
	else:
		for i in 3:_sticker(Rect2(1004+i*127,100,115,124),["r","g","pair"][i])
		ink(Rect2(998,234,385,49),tr2("动作","Actions"),23,PINE)
		for i in 4:
			_sticker(Rect2(1010+(i%2)*185,290+floori(i/2.0)*126,174,113),["split","take","pass","bite"][i])
		ink(Rect2(993,550,395,42),tr2("拖动两格可以互换。","Drag panels to swap them."),21)

func _sticker(box:Rect2,key:String,active:=true)->void:
	var selected:=key==_chosen or held==key
	sheet(box,Color("d5dfbc") if selected else Color("f6e1b9"))
	if selected:draw_rect(box.grow(-3),PINE,false,2.5,true)
	var inside:=Rect2(box.position+Vector2(5,7),box.size-Vector2(10,46))
	if key in CAST:
		var half:=Vector2(inside.size.x*.53,inside.size.y)
		if key!="g":Stage.cutout(self,Plot.R,inside if key=="r" else Rect2(inside.position,half))
		if key!="r":Stage.cutout(self,Plot.G,inside if key=="g" else Rect2(inside.end-half,half))
	else:Stage.action_icon(self,key,inside)
	ink(Rect2(box.position+Vector2(4,box.size.y-37),Vector2(box.size.x-8,34)),_words(LOCATIONS[key]),22)
	if active:hot(key,box,true)

func shadow_enabled()->bool:return false

func act(key:String,at:Vector2,drag:bool)->void:
	var story:=_replay()
	var chapter:=_page_no()
	if key=="keep" and story.won:
		_chosen=""
		if chapter==0:
			d.chapter=1
			note("","flip")
		else:solve(tr2("两个小偷，一人半根。","Two thieves. Half a fry each."))
		return
	if key=="prev" and chapter==1:
		_chosen=""
		d.chapter=0
		note("","flip")
		return
	var landing:=target(at) if drag else key
	if not landing.begins_with("frame"):
		if not drag and (key in CAST or (chapter==1 and key in Plot.LAST)):
			_chosen="" if _chosen==key else key
			note("","paper")
		return
	var i:=int(landing.right(1))
	if i==0 and chapter==0:return
	var piece:=key if drag else _chosen
	var row:=_panels()
	if piece.begins_with("frame") and chapter==1 and piece!=landing:
		var j:=int(piece.right(1))
		var old:Dictionary=row[i]
		row[i]=row[j]
		row[j]=old
	elif piece in CAST:
		var who:int=CAST[piece]
		row[i].cast=0 if int(row[i].cast)==who and not drag else who
	elif piece in Plot.LAST and chapter==1:
		row[i].place="" if row[i].place==piece and not drag else piece
	else:
		if int(row[i].cast)==0:
			note(tr2("点右边的角色，再点这一格。","Tap a character on the right, then this panel."))
		elif chapter==1 and row[i].place=="":
			note(tr2("这一格还缺个动作。","This panel needs an action."))
		else:
			note(tr2("点另一个角色，再点这一格就能换人。","Tap a different character, then this panel to swap."))
		return
	_apply(row,i)

func _apply(row:Array,i:int)->void:
	_chosen=""
	var old:=_replay()
	if not d.get("fries",false):d.clear()
	d.fries=true
	d["row"+str(_page_no())]=row
	var current:=_replay()
	_changed_panels.clear()
	for idx in 4:
		if current.frames[idx]!=old.frames[idx]:_changed_panels.append(idx)
	_pulse=1.0
	if current.won:note(tr2("分赃成功！","They got away with it!") if _page_no()==0 else tr2("咔嚓！","Snap!"),"stamp")
	else:note("","bell" if current.frames[i].action=="ring" else "paper")

func hints()->Array:
	if _page_no()==0:
		return [
			tr2("咸鱼不走，谁也够不着薯条。","Xianyu needs to leave the hatch."),
			tr2("按铃的不能同时在窗口。","The lookout can’t be at the hatch too."),
			tr2("海鸥按铃，小浣熊拿，最后一起分。","Gull rings, Raccoon steals, both share.")]
	return [
		tr2("最后一根现在在谁手里？","Who’s holding the last fry?"),
		tr2("把薯条让出去，对方就能再让回来。","Give it away. The other thief can give it back."),
		tr2("小浣熊让给海鸥，海鸥让回来，最后一起掰开。","Raccoon offers it, Gull returns it. Split it together.")]

func assist()->void:
	if _replay().won:
		act("keep",Vector2.ZERO,false)
		return
	var row:=_panels()
	var first:=Plot.R if (_page_no()==1 and int(row[0].cast)!=Plot.G) or (_page_no()==0 and int(row[1].cast)==Plot.R) else Plot.G
	var other:=Plot.BOTH^first
	var sample:=[Plot.panel("stall",Plot.BOTH),Plot.panel("bell",first),Plot.panel("window",other),Plot.panel("tree",Plot.BOTH)]
	if _page_no()==1:sample=[Plot.panel("take",first),Plot.panel("pass",first),Plot.panel("pass",other),Plot.panel("split",Plot.BOTH)]
	for i in 4:
		if sample[i]!=row[i]:
			row[i]=sample[i]
			_apply(row,i)
			return
