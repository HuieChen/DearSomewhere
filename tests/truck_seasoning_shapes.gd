extends "res://tests/truck_counter_service_input.gd"
## Run the day four order with the same three inputs on each available jar.

func check_quick_dressing(view:Control) -> void:
	var game=view.kitchen
	var selector:OptionButton=game.modal_body.find_children("*","OptionButton",true,false)[0]
	await check_plate_rack(view,selector)
	await check_seasoning_shapes(view,selector)
	await super.check_quick_dressing(view)
	var empty_caption := selector.text
	var shelf = game.modal_body.find_child("PlateJars",true,false)
	turner_pointer(view,shelf.get_global_transform_with_canvas()*shelf._slot(1).get_center(),"hover")
	await process_frame
	turner_pointer(view,game._plating_canvas.get_global_transform_with_canvas()*game._plating_canvas.center(),"hover")
	await process_frame
	verify(not empty_caption.is_empty() and selector.text==empty_caption and selector.selected<0,"hover after last drop restores choose prompt")

func check_plate_rack(view:Control, selector:OptionButton) -> void:
	var game = view.kitchen
	var plate = game._plating_canvas
	var shelf = game.modal_body.find_child("PlateJars",true,false)
	var undo:Button = game.modal_body.find_child("UndoSeasoning",true,false)
	if not verify(is_instance_valid(shelf) and selector.item_count == 12,"12 jars on the plating shelf"): return
	var plate_size:Vector2=plate._ceramic_rect().size
	verify(plate_size.x >= 812.0 and plate_size.y >= 566.0,"enlarging the rack keeps the plate full size")
	for i in selector.item_count:
		var cell:Rect2=shelf._slot(i)
		var bottle_rect:Rect2=shelf._jar_rect(i)
		var ratio:Vector2=bottle_rect.size/shelf._jars[i].get_size()
		verify(cell.size.x>=87 and cell.size.y>=130 and cell.encloses(bottle_rect) and is_equal_approx(ratio.x,ratio.y) and (bottle_rect.size.x>=79 or bottle_rect.size.y>=110),"large proportional bottle and full hit area "+str(selector.get_item_metadata(i)))
	var shelf_basis:Transform2D = shelf.get_global_transform_with_canvas()
	var basis:Transform2D = plate.get_global_transform_with_canvas()
	var home:Vector2 = shelf_basis*shelf._slot(0).get_center()
	var goal:Vector2 = basis*(plate.center() + Vector2(.38,.32)*plate.radius())
	var outside:Vector2 = basis*Vector2(plate.size.x-18,plate.size.y-15)
	var bottle = game._plating_bottle("ketchup")
	var initial:float = bottle.get_meta("remaining_ml")
	var wasted:float = game.session.plating_waste_ml
	var bowl:Button
	var flat_plate:Button
	for button in game.modal_body.find_children("*","Button",true,false):
		if button.text==game._word("汤碗"): bowl=button
		if button.text==game._word("平盘"): flat_plate=button
	await click(bowl,view)
	await process_frame
	var scroller:ScrollContainer = shelf.get_parent().get_parent()
	verify(scroller.get_v_scroll_bar().max_value<=scroller.size.y+1,"bowl, broth, jars and actions fit together")
	await snap("shelf-bowl")
	await click(flat_plate,view)
	await process_frame
	shelf_basis=shelf.get_global_transform_with_canvas()
	home=shelf_basis*shelf._slot(0).get_center()
	var layout:Array = game.session.dish.duplicate(true)
	turner_pointer(view,shelf_basis*shelf._slot(4).get_center(),"hover")
	await create_timer(.17).timeout
	verify(selector.selected==0 and selector.text==selector.get_item_text(4),"hover shows jar without switching")
	await snap("shelf-hover")
	turner_pointer(view,home,"down")
	turner_pointer(view,home-Vector2(64,7),"hover")
	await process_frame
	await snap("shelf-lift")
	turner_pointer(view,outside,"hover")
	await process_frame
	verify(plate.carrying_jar() and plate._bottle_preview.visible,"pickup without opening a menu")
	turner_pointer(view,outside,"up")
	verify(not plate.drawing and plate.mode=="move","discarded drag restores arrange mode immediately")
	await create_timer(.19).timeout
	verify(plate.clip_contents and not plate.drawing and bottle.get_meta("remaining_ml")==initial,"release outside costs nothing")
	turner_pointer(view,home,"down")
	turner_pointer(view,goal,"up")
	await process_frame
	var dot:float = initial-float(bottle.get_meta("remaining_ml"))
	if not verify(absf(dot-.35)<.001 and game.session.presentation.get("strokes",[]).size()==1,"quick shelf drop costs one dot"):return
	turner_pointer(view,home,"down")
	var at:Vector2 = basis*(plate.center()+plate.radius()*Vector2(.63,-.21))
	turner_pointer(view,at,"hover")
	await process_frame
	verify(game.session.presentation.strokes.size()==1,"travel over rim is dry")
	await create_timer(.23).timeout
	await snap("shelf-pour")
	for i in 32:
		at=basis*(plate.center()+plate.radius()*Vector2(.63-.04*i,-.21+sin(.30*i)*.12))
		turner_pointer(view,at,"hover")
		await process_frame
	turner_pointer(view,at,"up")
	await process_frame
	var after:float=bottle.get_meta("remaining_ml")
	await create_timer(.16).timeout
	verify(game.session.presentation.strokes.size()>=3 and undo.is_visible_in_tree() and not undo.disabled,"long squeeze spans chunks")
	await snap("shelf-long")
	await click(undo,view)
	verify(game.session.presentation.get("strokes",[]).size()==1 and game.session.garnishes.size()==1 and absf(float(game.session.garnishes[0].liquid_state.volume_ml)-dot)<.001,"undo leaves first dot and original dose")
	verify(bottle.get_meta("remaining_ml")==after and absf(game.session.plating_waste_ml-wasted-initial+after+dot)<.001,"undo records waste without refilling")
	await snap("shelf-undo")
	var shortcut := InputEventKey.new()
	shortcut.keycode = KEY_Z
	shortcut.ctrl_pressed = true
	shortcut.pressed = true
	root.push_input(shortcut,true)
	shortcut.pressed = false
	root.push_input(shortcut,true)
	await process_frame
	verify(undo.disabled and game.session.garnishes.is_empty() and game.session.dish==layout,"undo to clean dish preserves food layout")

# Exercise the shelf and bottle in the live fourth order. Each group is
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
			var shelf = game.modal_body.find_child("PlateJars",true,false)
			var grip:Vector2 = shelf.get_global_transform_with_canvas()*shelf._slot(index).get_center()
			var balance:float = game._plating_bottle(id).get_meta("remaining_ml")
			await click_at(grip,view)
			verify(selector.selected==index and plate.sauce_id==id and plate.mode=="sauce" and balance==game._plating_bottle(id).get_meta("remaining_ml"),"rack selects without spilling "+id)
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
		await click(game.modal_body.find_child("ClearSeasoning",true,false),view)
		await process_frame
		verify(game.session.presentation.get("strokes",[]).is_empty() and game.session.garnishes.is_empty(),"wipe seasoning")
	selector.select(restore)
	selector.item_selected.emit(restore)
