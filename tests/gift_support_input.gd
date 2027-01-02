extends "res://tests/gift_stability_input.gd"
const Rules=preload("res://scripts/campaign/five_day_state.gd")
const SETUPS=[
    ["on-edge","",["#POOFF","#POOFF","#KKKFF","BBBT##"]],
    ["seam","gap",["#FFFPP","#FFFOO","#KKKOO","BBBT##"]],
    ["corner","roll",["#FFPPB","#FFOOB","#FFOOB","KKKT##"]],
    ["two-strips","",["#FFFOO","#FFFOO","#PPKKK","TBBB##"]],
    ["lined-up","",["#OOFFF","#OOFFF","#PPKKK","BBBT##"]]
]
const SYMBOLS={"frame":"F","toy":"O","bone":"B","pad":"P","knot":"K","treat":"T"}

func layout_of(rows:Array)->Dictionary:
    var layout:={}
    for item:Dictionary in host.modal.step.items:
        var mark:String=SYMBOLS[item.id]
        for y in rows.size():
            var col:int=rows[y].find(mark)
            if col<0:continue
            layout[item.id]=[col,y,rows[y].count(mark)!=int(item.w)]
            break
    return layout

# Rectangles are small enough to enumerate without visual search or
# assuming the locations of the inserts. Square rotations are identical.
func count_layouts(step:Dictionary, order:Array, placed:Dictionary, totals:Dictionary)->void:
    if placed.size()==order.size():
        var result:=Rules.gift_test(step,placed)
        if result.is_empty():
            result="upright" if placed.frame[2] else "flat"
            print("SUPPORTED ",JSON.stringify(placed))
        totals[result]=totals.get(result,0)+1
        return
    var item:Dictionary=order[placed.size()]
    for rotated in [false,true]:
        if rotated and item.w==item.h:continue
        var dims:=Rules.packing_rect(item,[0,0,rotated]).size
        for y in int(step.rows)-dims.y+1:
            for x in int(step.columns)-dims.x+1:
                var pos:=[x,y,rotated]
                if not Rules.packing_error(step,item,pos,placed).is_empty():continue
                placed[item.id]=pos
                count_layouts(step,order,placed,totals)
                placed.erase(item.id)

func test_gap(layout:Dictionary)->void:
    var pad:=node("Pack_pad")
    var rope:=node("Pack_knot")
    var a:Vector2=pad.get_meta("resting_position")
    var b:Vector2=rope.get_meta("resting_position")
    var start:=root.get_final_transform()*node("CampaignFinish").get_global_rect().get_center()
    for pressed in [true,false]:
        var button:=InputEventMouseButton.new()
        button.button_index=MOUSE_BUTTON_LEFT
        button.pressed=pressed
        button.position=start
        button.global_position=start
        Input.parse_input_event(button)
        await process_frame
    var travel:=0.0
    var safe:=true
    var captured:=false
    var deadline:=Time.get_ticks_msec()+550
    while Time.get_ticks_msec()<deadline:
        await process_frame
        travel=maxf(travel,minf(pad.position.y-a.y,b.y-rope.position.y))
        safe=safe and pad.position.x==a.x and rope.position.x==b.x
        for end_piece in [pad,rope]:
            for id in SYMBOLS:
                var other:=node("Pack_"+id)
                if end_piece!=other and end_piece.get_rect().intersects(other.get_rect()):safe=false
        if travel>3.0 and not captured:
            captured=true
            await shot("seam-shake")
    print("SEAM movement per end=",travel," safe=",safe)
    verify(travel>3.0 and safe,"both ends move toward the break, staying clear of the photo and ball")
    verify(pad.position==a and rope.position==b and host.modal.answer.positions==layout,"no drift or edits from checking")
    var first:String=host.modal.notice.text
    verify("空隙" in first or "gap" in first,"first shake names the visible break")
    await click("CampaignFinish")
    verify(host.modal.notice.text!=first,"second unchanged shake gives a more specific clue")
    await shot("seam-retry")
    await click("PackUndo")
    await put("pad",Vector2(4,0))
    await click("CampaignFinish")
    verify(host.modal.notice.text==first,"an edited box starts again with the observation")

func cases()->void:
    var j=host.campaign.journey
    j.state.flags.dog_photo="garden"
    if not verify(await open_packing(5,"dog_gift",2),"open the actual day-five gift"):return
    var totals:={}
    var step:Dictionary=host.modal.step
    var order:Array=step.items.duplicate()
    order.sort_custom(func(a,b):return a.w*a.h>b.w*b.h)
    count_layouts(step,order,{},totals)
    print("LAYOUTS ",totals)
    verify(totals=={"upright":8,"flat":8,"pivot":9,"slide":14,"roll":10,"scrape":144,"gap":10,"pad":1},"all 204 complete layouts, including both orders of the soft row")
    await shot("00-open")
    for setup in SETUPS:
        var paper=host.modal
        var label:String=setup[0]
        var layout:=layout_of(setup[2])
        if not paper.answer.positions.is_empty():await click("PackReset")
        for id:String in ["frame","toy","bone","treat","knot","pad"]:
            var p:Array=layout[id]
            await put(id,Vector2(p[0],p[1]),p[2])
            if not verify(paper.answer.positions.get(id)==p,label+" placed "+id):return
            if label=="lined-up" and id=="knot":
                await click("CampaignFinish")
                verify(j.token()=="dog_gift:2" and Rules.gift_support(step,paper.answer.positions)=="roll","no support at an empty corner")
                await shot("short-row")
        var issue:=Rules.gift_test(step,paper.answer.positions)
        verify(issue==setup[1],label+" gives "+issue)
        await shot(label+"-rest")
        if issue=="gap":await test_gap(layout)
        elif issue=="roll":
            await click("CampaignFinish")
            verify(j.token()=="dog_gift:2" and paper.answer.positions==layout,"a corner without a continuous strip is loose")
            await shot(label+"-shake")
            var initial:String=paper.notice.text
            verify("绳结" not in initial and "knot" not in initial,"first shake only describes the moving ball")
            await click("CampaignFinish")
            verify("绳结" in paper.notice.text or "knot" in paper.notice.text,"repeat shake suggests the missing support")
            await shot(label+"-retry")
        if label!="lined-up":continue
        await key(KEY_ESCAPE)
        await wait_ready()
        if not await open_current():return
        var saved:Dictionary=JSON.parse_string(JSON.stringify(layout))
        verify(JSON.parse_string(JSON.stringify(host.modal.answer.positions))==saved,"horizontal arrangement survives closing the desk")
        await click("CampaignFinish")
        await wait_ready()
        if not verify(j.token()=="dog_gift:3","a full soft row can go to sealing"):return
        await shot("lid")
        verify_carton()
        var restored:=Rules.new()
        restored.path=j.path
        if verify(restored.load_journey() and restored.token()=="dog_gift:3","fresh save reopens at the lid"):
            verify(restored.state.events.dog_gift.choices["2"].positions==saved,"the save keeps every orientation")
        for action in 4:await do_sealing_action()
        await wait_ready()
        verify(j.token()=="dog_gift:4","the gift enters the outbox once")

func run()->void:
    if not OS.get_user_data_dir().contains("gift"):
        quit(2)
        return
    root.mode=Window.MODE_WINDOWED
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.size=Vector2i(960,540) if "--proof-width=960" in OS.get_cmdline_user_args() else Vector2i(1280,720)
    root.unfocusable=true
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.campaign.journey.path="user://qa/gift-bridge.json"
    host.preferences.values.language="en" if "--english" in OS.get_cmdline_user_args() else "zh"
    if verify(host.campaign.journey.new_journey(),"isolated save"):
        await cases()
    await retire_fixture()
    print("GIFT BRIDGE ",checks," failures=",errors)
    quit(0 if errors.is_empty() else 1)
