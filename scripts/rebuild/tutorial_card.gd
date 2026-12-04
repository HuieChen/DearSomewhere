class_name TutorialCard
extends Control

const UI=preload("res://scripts/ui/paper_ui.gd")

var _step:Label
var _title:Label
var _body:Label
var _hint:Label

func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	UI.painted_paper(self,Rect2(0,0,560,166))
	_step=UI.label(self,"",Rect2(28,16,500,25),15,Color("795b4c"))
	_title=UI.label(self,"",Rect2(28,40,500,34),24,UI.INK)
	_body=UI.label(self,"",Rect2(28,76,500,52),18,UI.INK)
	_hint=UI.label(self,"",Rect2(28,130,500,24),15,UI.ACTION_INK)

func configure(step:String,title:String,body:String,hint:String)->void:
	if _step==null:return
	_step.text=step
	_title.text=title
	_body.text=body
	_hint.text=hint
