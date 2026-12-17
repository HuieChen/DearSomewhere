extends "res://tests/truck_counter_service_input.gd"
## Run the day four order with the same three inputs on each available jar.

func check_quick_dressing(view:Control) -> void:
	var game=view.kitchen
	var selector:OptionButton=game.modal_body.find_children("*","OptionButton",true,false)[0]
	await check_seasoning_shapes(view,selector)
	await super.check_quick_dressing(view)

# Exercise the menu and bottle in the live fourth order. Each group is
# wiped before proceeding, so later photos show the real serving gesture.
func check_seasoning_shapes(view:Control,selector:OptionButton) -> void:
	var game=view.kitchen
	var plate=game._plating_canvas
	var basis:Transform2D=plate.get_global_transform_with_canvas()
	var count_before:int = game.session.presentation.get("strokes",[]).size()
	var restore:=selector.selected
	for group:Array in [["ketchup","mayonnaise","mustard","chili_sauce"],["honey","sesame_oil","soy_sauce","vinegar"],["salt","pepper","cumin","curry"]]:
		for row in group.size():
			var id:String = group[row]
			var index := -1
			for j in selector.item_count:
				if selector.get_item_metadata(j)==id: index=j
			if not verify(index>=0 and not selector.is_item_disabled(index),"stocked "+id):return
			selector.select(index)
			selector.item_selected.emit(index)
			var bottle=game._plating_bottle(id)
			var before:float=bottle.get_meta("remaining_ml")
			var y:float=(row-1.5)*.375
			var at:Vector2=plate.center()+Vector2(.0,y)*plate.radius()
			var dx:=Vector2.RIGHT*float(plate.radius().x)
			var dot:Vector2=basis*(at-.59*dx)
			turner_pointer(view,dot,"down")
			turner_pointer(view,dot,"up")
			var hold:Vector2=basis*(at-.36*dx)
			turner_pointer(view,hold,"down")
			await create_timer(.32).timeout
			var tool:Sprite2D=plate._bottle_preview
			var nozzle:Vector2=plate.Held.mouth(id)*tool.texture.get_size()
			verify(tool.visible and tool.scale.is_equal_approx(Vector2.ONE*tool.scale.x) and tool.scale.y*tool.texture.get_height()>125.0,"recognisable held size "+id)
			verify((basis*tool.transform*(tool.offset+nozzle)).distance_to(hold)<2,"painted tip on actual dose "+id)
			if id in ["ketchup","mustard","soy_sauce","cumin","honey"]:await snap("plate-jar-"+id)
			turner_pointer(view,hold,"up")
			var a:Vector2=basis*(at-.13*dx)
			turner_pointer(view,a,"down")
			for i in 15:
				var u:=float(i)/14.0
				var p:Vector2=basis*(at+dx*(-.13+u*.72)+Vector2(0,sin(u*TAU)*.06*plate.radius().y))
				turner_pointer(view,p,"hover")
				await process_frame
				if i==14:turner_pointer(view,p,"up")
			var strokes:Array=game.session.presentation.get("strokes",[])
			if not verify(strokes.size()==count_before+(row+1)*3,"one impression per gesture "+id):return
			var used:=0.0
			for j in [-1,-2,-3]:
				var stroke:Dictionary=strokes[j]
				verify(stroke.id==id and stroke.points.size()==stroke.deposits.size(),"projected "+id)
				for ml:float in stroke.deposits: used+=ml
			verify(strokes[-2].amount_ml>strokes[-3].amount_ml and strokes[-1].points.size()>3,"tap, hold and draw "+id)
			verify(absf(before-float(bottle.get_meta("remaining_ml"))-used)<.005,"measured "+id)
		await process_frame
		await snap("seasoning-"+str(group[0]))
		plate.clear_sauce()
		await process_frame
		verify(game.session.presentation.get("strokes",[]).is_empty() and game.session.garnishes.is_empty(),"wipe seasoning")
	selector.select(restore)
	selector.item_selected.emit(restore)
