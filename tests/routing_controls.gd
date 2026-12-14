extends "res://tests/five_day_playthrough.gd"
const Lab=preload("res://tests/routing/desk.gd")
const Ledger=preload("res://tests/routing/ledger.gd")
var folder:="user://qa/dispatch-"+str(Time.get_ticks_usec())+"/"
class NoSpace extends Ledger:
    func _write(_entries:Array)->bool:return false

var desk:Lab

func pointer(at:Vector2,button:int=0,down:bool=true)->void:
    var e:InputEventMouse
    if button:
        var press:=InputEventMouseButton.new()
        press.button_index=button
        press.pressed=down
        e=press
    else:
        e=InputEventMouseMotion.new()
        e.button_mask=MOUSE_BUTTON_MASK_LEFT
    e.position=root.get_final_transform()*(desk.puzzle.global_position+at)
    e.global_position=e.position
    Input.parse_input_event(e)
    await process_frame

func exercise()->void:
    for order:String in ["ABC","ACB","BAC","BCA","CAB","CBA"]:
        var state:=Ledger.new()
        state.path=folder+order+".json"
        verify(state.request("notice","market",0)=="clerk" and state.logbook.is_empty(),"unauthorised")
        for i in 3:
            var id:String={"A":"notice","B":"letter","C":"order"}[order[i]]
            var where:="cici" if id=="notice" else state.venue()
            verify(state.request(id,where,i+1)=="stale","stale")
            verify(state.request(id,where,i)=="ok",order+" commit "+id)
            verify(state.request(id,where,i)=="replay" and state.logbook.size()==i+1,"dedupe")
            var other:=Ledger.new()
            other.path=state.path
            other.restore()
            verify(state.facts()==other.facts() and other.venue()==state.venue(),"cold read "+order)
            state=other
        verify(state.proof()==["joint","split","old"][order.find("A")],order+" register")
        var gate:="side_gate" if order.begins_with("A") else "main_gate"
        verify(state.request("venue","main_gate" if gate=="side_gate" else "side_gate",3)=="notice_date" and state.request("venue",gate,3)=="ok","independent equipment")
        var corrupt:=FileAccess.open(state.path,FileAccess.WRITE)
        corrupt.store_string("{}")
        corrupt.close()
        state.restore()
        verify(state.recovered and state.logbook.size()==3 and not state.blocked,"torn primary")
        verify(state.request("venue",gate,3)=="ok","rewrite after recovery")
    var book:=NoSpace.new()
    var possible:=[]
    var counts:=[0,0,0]
    for p in 3:
        for address:String in Ledger.SITES:
            var reasons:=book.clashes(p,address)
            if reasons.is_empty():possible.append([p,address])
            for j in 3:
                var trial:=reasons.duplicate()
                trial.erase(["number","authority","date"][j])
                if trial.is_empty():counts[j]+=1
            print("P17 ",p," ",address," ",reasons)
    verify(possible==[[2,"centre"]] and counts==[2,2,2],"unique, each clue necessary")
    verify(book.request("notice","cici",0)=="save" and book.logbook.is_empty(),"failed persistence rolls back")
    for j in 2:
        verify(book.fits(j,Ledger.TARGET[j]+Vector2(46,0),0),"snap inclusive")
        verify(not book.fits(j,Ledger.TARGET[j]+Vector2(47,0),0) and not book.fits(j,Ledger.TARGET[j],1),"no false positive")

func run()->void:
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
    root.size=Vector2i(960,540) if "--small" in OS.get_cmdline_user_args() else Vector2i(1920,1080)
    exercise()
    desk=Lab.new()
    desk.ledger.path=folder+"preview.json"
    desk.english="--english" in OS.get_cmdline_user_args()
    root.add_child(desk)
    await settle(.45)
    print("SIZE ",root.size)
    await review("home")
    await click("Case0")
    await review("notice")
    await click("notice")
    await click("market")
    verify(desk.ledger.logbook.is_empty() and desk.picked=="notice","wrong clerk retained")
    var first_reply:=desk.note.text
    await click("market")
    verify(desk.note.text!=first_reply and desk.ledger.logbook.is_empty(),"short second refusal, no commitment")
    await key(KEY_ESCAPE)
    verify(desk.picked=="" and desk.mode=="venue","cancel pickup")
    await carry("letter","market")
    verify(desk.ledger.facts().get("letter","")=="market","drag a sealed letter")
    for id:String in ["notice","cici","order","centre"]:await click(id)
    verify(desk.ledger.proof()=="split","split receipts")
    await review("split")
    await click("main_gate")
    await click("Close")
    await click("Case1")
    await click("record1")
    await click("market")
    await review("carrier")
    await click("record2")
    await click("market")
    verify(not desk.ledger.facts().has("parcel"),"date error retained")
    await click("centre")
    await review("signed")
    await key(KEY_ESCAPE)
    await click("Case2")
    await review("map")
    await click("Turn")
    var centre:=desk.point
    var corner:=centre+Vector2(6,122)
    var travel_by:=Vector2(-180,27)
    var before:=desk.ledger.logbook.size()
    for use_mouse in [true,false]:
        await pointer(corner,MOUSE_BUTTON_LEFT)
        await pointer(corner+travel_by)
        verify(desk.held and desk.point.distance_to(centre+travel_by)<2,"drag a portrait edge without a jump")
        verify(desk.print_shadow.size==Vector2(Ledger.PIECE.y,Ledger.PIECE.x) and desk.contact.shadow_offset.y==7,"portrait contact follows the raised print")
        if use_mouse:await shot("portrait-grip")
        await key(KEY_R)
        verify(desk.turn==2 and desk.point.distance_to(corner+travel_by+Vector2(122,-6))<2,"turn around the actual grip")
        if use_mouse:
            await pointer(corner+travel_by,MOUSE_BUTTON_RIGHT)
            await pointer(corner+travel_by,MOUSE_BUTTON_RIGHT,false)
        else:await key(KEY_ESCAPE)
        await pointer(corner+travel_by,MOUSE_BUTTON_LEFT,false)
        verify(not desk.held and desk.turn==1 and desk.point==centre and desk.ledger.logbook.size()==before,"withdraw restores angle and centre without a commit")
    await click_at(desk.puzzle.global_position+Vector2(66,93))
    verify(desk.stage==0 and desk.turn==1,"wrong turn")
    for j in 3:await click("Turn")
    for j in 2:
        await click_at(desk.puzzle.global_position+Ledger.TARGET[j]+Ledger.PIECE*.5+Vector2(12,9))
        await settle(.6)
        verify(desk.stage==j+1,"picture transfer "+str(j))
        await review("photo"+str(j))
    verify(not desk.print_shadow.visible,"the fitted photograph lies flat")
    await click("office")
    verify(not desk.ledger.facts().has("redirect"),"old site refused")
    await click("market")
    var check:=Ledger.new()
    check.path=desk.ledger.path
    check.restore()
    verify(check.logbook.size()==8,"all work saved once")
    desk.open("home")
    await settle()
    await review("filed")
    print("DISPATCH ",checks," failures ",errors)
    quit(0 if errors.is_empty() else 1)

func carry(from:String,to:String)->void:
    var start:=node(from).get_global_rect().get_center()
    var finish:=node(to).get_global_rect().get_center()
    for part in 9:
        var m:=InputEventMouseMotion.new()
        m.position=root.get_final_transform()*start.lerp(finish,part/8.0)
        m.global_position=m.position
        m.relative=(finish-start)/8
        if part>0:m.button_mask=MOUSE_BUTTON_MASK_LEFT
        Input.parse_input_event(m)
        await process_frame
        if part==0 or part==8:
            var e:=InputEventMouseButton.new()
            e.position=m.position
            e.global_position=e.position
            e.pressed=part==0
            e.button_index=MOUSE_BUTTON_LEFT
            Input.parse_input_event(e)
            await process_frame
    await settle()

func review(tag:String)->void:
    await shot(tag)
    for l:Node in root.find_children("*","Label",true,false):
        if not l.is_visible_in_tree() or not l.has_meta("ink_bounds"):continue
        var max_size:Vector2=l.get_meta("ink_bounds")
        verify(l.size.x<=max_size.x+1 and l.size.y<=max_size.y+1 and l.get_visible_line_count()>=l.get_line_count(),"ink "+tag+" "+str(l.text)+" "+str(l.size)+" "+str(l.get_visible_line_count())+"/"+str(l.get_line_count()))
