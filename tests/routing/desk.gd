extends Control
## Developer-only counter. No connection to the player's five-day profile.
const UI=preload("res://scripts/ui/paper_ui.gd")
const Daily=preload("res://scripts/campaign/daily_mail_desk.gd")
const Mail=preload("res://scripts/campaign/authored_mail.gd")
const Transfer=preload("res://scripts/campaign/postal_object_transfer.gd")
const Ledger=preload("res://tests/routing/ledger.gd")
const Sound=preload("res://scripts/ui/audio_feedback.gd")
const Chart=preload("res://scripts/rebuild/final_paper_map.gd")
const Scene=preload("res://assets/authoring/post_office_20261120/post_office_base_no_clock.png")
const RUST:=Color("963e2c")
const PINE:=Color("285f59")
var ledger:=Ledger.new()
var sound:=Sound.new()
var english:=false
var mode:="home"
var table:Control
var picked:=""
var note:Label
var fragment:TextureRect
var print_shadow:Panel
var contact:=StyleBoxFlat.new()
var stage:=0
var puzzle:Button
var point:=Vector2(702,230)
var turn:=0
var offset:=Vector2.ZERO
var held:=false
var dragging:=false
var pressed_at:=Vector2.ZERO
var pressed_turn:=0
var heard_announcement:=false
var rendering:=false
var revision:=0

func tx(zh:String,en:String)->String:
    return en if english else zh

func _ready()->void:
    size=Vector2(1600,900)
    sound.settings_path="user://solmere-practice/sound.cfg"
    add_child(sound)
    ledger.restore()
    Daily.counter(self,720)
    render()

func writing(parent:Control,words:String,r:Rect2,pt:int=30,ink:Color=UI.INK)->Label:
    var label:=UI.label(parent,"",r,pt,ink)
    label.add_theme_font_override("font",UI.ACTION_FONT)
    label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    label.add_theme_constant_override("line_spacing",-1)
    label.clip_text=true
    label.text=words
    label.size=r.size
    label.set_meta("ink_bounds",r.size)
    return label

func stock(parent:Control,r:Rect2,tint:Color=UI.STOCK_TINT)->Control:
    var leaf:=UI.paper_leaf(parent,r,tint)
    var grain:=TextureRect.new()
    grain.texture=preload("res://scripts/ui/paper_fibre.gd").MASK
    grain.mouse_filter=Control.MOUSE_FILTER_IGNORE
    grain.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    grain.stretch_mode=TextureRect.STRETCH_TILE
    grain.modulate.a=.38
    UI.place(grain,leaf,Rect2(Vector2(18,18),r.size-Vector2(36,36)))
    return leaf

func action(id:String,words:String,r:Rect2,callback:Callable)->Button:
    var b:=UI.tool_action(table,words,r,callback)
    b.name=id
    b.add_theme_font_size_override("font_size",28)
    return b

func message(words:String,ink:Color=PINE)->void:
    note.text=words
    note.add_theme_color_override("font_color",ink)

func leave()->void:
    if rendering:
        mode="home"
        return
    if get_viewport().gui_is_dragging():
        get_viewport().gui_cancel_drag()
    elif mode=="home":get_tree().quit()
    else:open("home")

func open(next:String)->void:
    if rendering:return
    sound.play("journal_turn")
    mode=next
    point=Vector2(702,230)
    turn=0
    render()

func render()->void:
    if table:
        table.hide()
        table.queue_free()
    rendering=false
    picked=""
    held=false
    dragging=false
    table=Control.new()
    UI.place(table,self,Rect2(0,0,1600,900))
    UI.tool_close(table,Vector2(1470,42),leave).name="Close"
    var band:=stock(table,Rect2(120,772,1360,100))
    note=writing(band,"",Rect2(32,6,1296,86),29,PINE)
    revision=ledger.logbook.size()
    var done:=ledger.facts()
    match mode:
        "home":
            var title:=stock(table,Rect2(398,109,804,124))
            writing(title,tx("试投簿   /   Solmere 邮局","Trial dispatch   /   Solmere Post"),Rect2(0,0,804,124),40,PINE)
            var names:=[tx("换场的演出","A change of venue"),tx("回到邮局的包裹","The returned parcel"),tx("一截旧街景","A corner of town")]
            var ids:=["venue","parcel","redirect"]
            for i in 3:
                var x:=142+i*452
                var b:=Button.new()
                UI.place(Daily.bare(b),table,Rect2(x,302,410,299))
                b.name="Case"+str(i)
                Mail.place(b,"ordinary_closed",Rect2(0,0,410,299))
                var tag:=stock(b,Rect2(52,94,306,104))
                writing(tag,names[i],Rect2(8,0,290,104),29)
                b.pressed.connect(open.bind(ids[i]))
                if done.has(ids[i]):writing(tag,tx("已核","Filed"),Rect2(88,110,130,55),30,RUST)
                b.mouse_entered.connect(func():b.position.y=292)
                b.mouse_exited.connect(func():b.position.y=302)
            action("Language","中文 / English",Rect2(645,631,310,74),func():english=not english;render())
            message(tx("任选一件试投。单独保存，随时可以放回。","Pick any dispatch. This desk keeps its own progress."))
        "venue":venue_case(done)
        "parcel":parcel_case(done)
        "redirect":picture_case(done)
    if ledger.blocked:message(tx("记录损坏，已停止写入并保留原件。","Damaged file. Changes blocked to preserve the original."),RUST)
    elif ledger.recovered:message(tx("已找回上一次留底。","Recovered the previous dispatch record."),RUST)

func _input(e:InputEvent)->void:
    var back:bool=e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_RIGHT and e.pressed
    if e.is_action_pressed("ui_cancel") or (back and (held or not picked.is_empty())):
        get_viewport().set_input_as_handled()
        if held or dragging:
            held=false
            dragging=false
            turn=pressed_turn
            move_piece(pressed_at)
        elif not picked.is_empty():
            if get_viewport().gui_is_dragging():get_viewport().gui_cancel_drag()
            unpick()
        else:leave()
        return
    if e is InputEventKey and e.pressed and mode=="redirect" and stage<2:
        var direction:=Vector2.ZERO
        match e.keycode:
            KEY_LEFT:direction.x=-1
            KEY_RIGHT:direction.x=1
            KEY_UP:direction.y=-1
            KEY_DOWN:direction.y=1
            KEY_R:
                if not e.echo:rotate_piece()
            KEY_ENTER,KEY_KP_ENTER:
                if get_viewport().gui_get_focus_owner()!=puzzle:return
                try_fit()
            _:return
        if direction!=Vector2.ZERO:
            move_piece(point+direction*(6 if e.shift_pressed else 28))
            puzzle.grab_focus()
        get_viewport().set_input_as_handled()

func slip(id:String,r:Rect2,caption:String,body:String,signed:String="")->void:
    var item:=Transfer.Source.new()
    item.station=table
    item.name=id
    item.disabled=not signed.is_empty()
    item.accessibility_name=caption+" "+body
    UI.place(Daily.bare(item),table,r)
    var face:=Control.new()
    face.name="Face"
    face.mouse_filter=Control.MOUSE_FILTER_IGNORE
    UI.place(face,item,Rect2(Vector2.ZERO,r.size))
    var r0:=Rect2(Vector2.ZERO,r.size)
    if id=="letter":
        Mail.place(face,"ordinary_closed",Rect2(0,0,260,r.size.y))
        stock(face,Rect2(222,6,r.size.x-222,r.size.y-12))
        writing(face,caption,Rect2(232,28,440,51),30,PINE)
        writing(face,body,Rect2(232,81,440,70),27)
    else:
        stock(face,r0)
        writing(face,caption,Rect2(26,18,r.size.x-52,48),30,PINE)
        writing(face,body,Rect2(26,63,r.size.x-52,r.size.y-80),28)
    if item.disabled:
        var mark:=stock(face,Rect2(46 if id=="letter" else r.size.x-196,50 if id=="letter" else 6,190,58),Color("efd9ac"))
        mark.rotation=-.07
        writing(mark,signed,Rect2(6,0,178,58),24,RUST)
        return
    item.pressed.connect(pick.bind(id,false))
    item.picked.connect(pick.bind(id,true))
    item.returned.connect(unpick)
    item.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND

func pick(id:String,drag:bool)->void:
    var again:=id==picked and not drag
    unpick()
    if again:return
    picked=id
    var face:=table.get_node(id+"/Face") as Control
    face.position.y=-9
    face.rotation=-.012
    sound.play("letter_lift")
    message(tx("手中  ·  ","Holding  ·  ")+str(table.get_node(id).accessibility_name))

func unpick()->void:
    if not picked.is_empty() and table.has_node(picked+"/Face"):
        var face:=table.get_node(picked+"/Face") as Control
        face.position.y=0
        face.rotation=0
    picked=""
    message(tx("选一件，再点交给谁。也可以直接拖动。","Pick an item, then a destination. You can also drag."))

func stop(id:String,caption:String,body:String,r:Rect2)->void:
    var target:=Transfer.Destination.new()
    target.station=table
    target.name=id
    target.accessibility_name=caption+" "+body
    UI.place(Daily.bare(target),table,r)
    stock(target,Rect2(Vector2.ZERO,r.size),Color("ecdfbe"))
    writing(target,caption,Rect2(12,12,r.size.x-24,52),32,PINE)
    writing(target,body,Rect2(12,62,r.size.x-24,r.size.y-72),28)
    target.pressed.connect(drop.bind(id))
    target.received.connect(func(item:Transfer.Source):
        if picked==str(item.name):drop(id))
    target.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
    target.mouse_entered.connect(func():target.position.y=r.position.y-5)
    target.mouse_exited.connect(func():target.position.y=r.position.y)

func drop(id:String)->void:
    if picked.is_empty():
        message(tx("还没取件。","No mail in hand."))
        return
    if mode=="parcel":commit("parcel",picked.right(1)+"/"+id)
    else:commit(picked,id)

func commit(id:String,destination:String)->void:
    if rendering:return
    var result:=ledger.request(id,destination,revision)
    if result!="ok":
        var notices:={
            "clerk":tx("我能在台上报幕，可没权在公告上签字。","I can announce the show. I can’t sign the notice."),
            "recipient":tx("公告处只收场地通知。","The clerk can only sign venue notices."),
            "moved":tx("这里没见到收件人。布告牌上挂的是哪一场？","Nobody here to sign. Which venue is on the board?"),
            "number":tx("代领联和这只包裹的编号不同。","The collection slip bears a different parcel number."),
            "authority":tx("搬运单只记经手人，不能代领。","A carrier’s docket is not a collection permit."),
            "date":tx("这个地址在再投日已经失效。","That address had expired by the second dispatch."),
            "notice_date":tx("侧门只认新址联单。核对两张回执的签字地点。","Side access requires both receipts at the new site. Check where each was signed."),
            "forward":tx("相片是搬迁前拍的。再看看日期。","The photograph predates the move. Check the dates."),
            "save":tx("没能存下回执，原件还在。请重试。","Couldn’t save the receipt. The item is still yours. Retry."),
            "locked":tx("存档待恢复，未写入。","Recovery needed. No changes saved.")}
        if result=="clerk":
            if heard_announcement:notices.clerk=tx("这得由公告员签。","Only the clerk can sign this.")
            heard_announcement=true
        message(notices.get(result,tx("请再核对一次。","Check again.")),RUST)
        sound.play("letter_return")
        return
    rendering=true
    sound.play("snap" if id in ["map","photo"] else "stamp")
    if id=="map":
        message(tx("道路已经接上。","Roads matched."))
        get_tree().create_timer(.52).timeout.connect(render)
    else:render.call_deferred()

func site(id:String)->String:
    return tx("集市","Market") if id=="market" else tx("社区中心","Centre")

func heading(title:String,detail:String)->void:
    var sheet:=stock(table,Rect2(120,29,1300,134))
    writing(sheet,title,Rect2(22,8,1256,55),34,PINE)
    writing(sheet,detail,Rect2(22,61,1256,58),27)

func receipt(done:Dictionary,id:String)->String:
    if not done.has(id):return ""
    if id=="notice":return tx("已签 · cici","Signed · cici")
    return tx("已签 · ","At ")+site(done[id])

func venue_case(done:Dictionary)->void:
    var current:=ledger.venue()
    var proof:=ledger.proof()
    heading(tx("今晚的演出   /   现行公告   ·   ","Tonight’s show    /    Posted venue   ·   ")+site(current),
        tx("乐队和餐车只随生效的公告换场。","The band and the truck follow the posted venue."))
    slip("notice",Rect2(145,190,690,164),tx("场地变更","Change of venue"),tx("集市改到社区中心。公告员签收后生效。","Market to Centre. Effective on the clerk’s signature."),receipt(done,"notice"))
    slip("letter",Rect2(145,383,690,174),tx("乐队  ·  Theo","Band  ·  Theo"),tx("私人信件   /   本人签收","Sealed   /   Addressee only"),receipt(done,"letter"))
    slip("order",Rect2(145,591,690,154),tx("餐车订单","Truck order"),tx("咸鱼签收。餐车跟着公告走。","For Xianyu. Catering follows the notice."),receipt(done,"order"))
    if proof.is_empty():
        stop("cici",tx("公告处","Notice board"),tx("公告员   /   cici","Clerk   /   cici"),Rect2(945,197,499,147))
        for i in 2:
            var place:String=Ledger.SITES[i]
            var guests:=tx("Theo 和咸鱼","Theo and Xianyu") if current==place else tx("空场","No one here")
            stop(place,site(place),guests,Rect2(945,389+196*i,499,150))
        message(tx("拿一封信，递给签收人或送到场地。","Take a dispatch to the clerk or deliver it at a venue."))
    else:
        var record:=stock(table,Rect2(891,216,620,470))
        var label:={"joint":tx("联合登记","Joint register"),"old":tx("换场前的两张回执","Two receipts before the move"),"split":tx("两地回执","Receipts from both venues")}
        writing(record,label[proof],Rect2(30,29,560,65),32,PINE)
        writing(record,"Theo   /   "+site(done.letter)+"\n"+tx("咸鱼","Xianyu")+"   /   "+site(done.order),Rect2(18,100,584,104),30)
        writing(record,tx("器材车只凭新址双签走侧门，散单从正门进。","Both signed at Centre? Side gate for the van. Otherwise, main gate."),Rect2(32,213,556,110),29)
        if not done.has("venue"):
            for i in 2:
                var v:String=["main_gate","side_gate"][i]
                action(v,[tx("正门","Main gate"),tx("侧门","Side gate")][i],Rect2(948+262*i,562,240,82),commit.bind("venue",v))
            message(tx("签收地点已留底。","The original signatures are on file."))
        else:
            writing(record,tx("器材车   →   社区中心","Van   →   Centre") + ("   /   "+tx("侧门","Side") if proof=="joint" else "   /   "+tx("正门","Main")),Rect2(10,321,600,103),32,RUST)
            complete()

func complete()->void:
    message(tx("回执已留底。用右上角 × 放回。","Receipt filed. Return with ×."))

func parcel_case(done:Dictionary)->void:
    heading(tx("包裹 P17    /    19 日再投","Parcel P17    /    Redelivery on the 19th"),
        tx("14 日 Arthur 代收。16 日退回邮局，再投凭代领联签收。","14th · Arthur signed as proxy. Returned on the 16th. Permit needed."))
    var owners:=["Arthur",tx("海鸥","Gull"),tx("小浣熊","Raccoon")]
    for i in Ledger.CLAIMS.size():
        var form:Dictionary=Ledger.CLAIMS[i]
        var details:=tx("代领联  ·  %s   /   仅代领","Collection permit   /   %s   /   Agent only") % form.number
        if form.power=="carry":
            details=tx("搬运单  ·  %s   /   16 日送回邮局","Carrier   /   %s   /   Returned on the 16th") % form.number
        slip("record"+str(i),Rect2(141,194+i*190,665,155),owners[i],details,tx("归档","Filed") if done.has("parcel") else "")
    var registry:=stock(table,Rect2(899,193,557,167))
    writing(registry,tx("P17 转寄登记","P17   /   Forwarding"),Rect2(16,12,525,58),31,PINE)
    writing(registry,tx("18 日起由集市转到社区中心","From the 18th · Market to Centre"),Rect2(18,68,521,75),28)
    if done.has("parcel"):
        writing(stock(table,Rect2(898,410,560,247)),tx("19 日   /   社区中心\n小浣熊代领 P17","19th   /   Centre\nRaccoon collected P17 as agent"),Rect2(18,20,524,210),31,RUST)
        complete()
    else:
        for i in 2:
            var v:String=Ledger.SITES[i]
            stop(v,site(v),tx("签收联","Signature here"),Rect2(899,393+188*i,557,148))
        message(tx("把经手人的单据送到签收地点。","Place a person’s slip at the delivery address."))

func picture_case(done:Dictionary)->void:
    stage=int(done.has("map"))+int(done.has("photo"))
    heading(tx("拾到的相纸    /    旧街登记","Found prints    /    Street register"),
        [tx("同版地图掉了一角。把两份图上的路接起来。","Match the roads on the torn copy to the town map."),
        tx("12 日的底片   /   哪一扇窗还在原处？","Negative from the 12th   /   Which window is still there?"),
        tx("12 日的相纸和邮局柜台吻合。","The print from the 12th matches the post office.")][stage])
    var i:=mini(1,stage)
    var frame:=stock(table,Rect2(93,185,944,558))
    puzzle=Button.new()
    puzzle.name="Surface"
    UI.place(Daily.bare(puzzle),frame,Rect2(22,26,900,506))
    var surface:=TextureRect.new()
    surface.mouse_filter=Control.MOUSE_FILTER_IGNORE
    surface.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    var source:Texture2D
    if i==0:
        var chart:=Chart.map_texture()
        source=crop(chart,Rect2(0,144,1875,1054))
    else:source=crop(Scene,Rect2(0,0,2560,1440))
    surface.texture=source
    UI.place(surface,puzzle,Rect2(0,0,900,506))
    # Keep the cast shadow under the cutout. It belongs to the desk light,
    # so a quarter turn must not send it off to the side.
    print_shadow=Panel.new()
    print_shadow.mouse_filter=Control.MOUSE_FILTER_IGNORE
    contact.bg_color=Color("efdfbd")
    contact.shadow_color=Color(.18,.11,.08,.37)
    print_shadow.add_theme_stylebox_override("panel",contact)
    puzzle.add_child(print_shadow)
    fragment=TextureRect.new()
    fragment.name="Fragment"
    fragment.texture=crop(source,Rect2(Ledger.TARGET[i]*source.get_size()/surface.size,Ledger.PIECE*source.get_size()/surface.size))
    fragment.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    fragment.mouse_filter=Control.MOUSE_FILTER_IGNORE
    fragment.pivot_offset=Ledger.PIECE*.5
    UI.place(fragment,puzzle,Rect2(Vector2.ZERO,Ledger.PIECE))
    if stage==2:
        puzzle.disabled=true
        point=Ledger.TARGET[1]+Ledger.PIECE*.5
        turn=0
        paint_fragment()
        var list:=stock(table,Rect2(1066,192,446,307))
        writing(list,tx("相纸袋   /   19 日再寄\n\n16 日起，邮局的相纸转寄集市。社区中心的相纸仍送原址。","Prints · 19th\n\nFrom the 16th, send Post Office prints to Market. Centre prints stay put."),Rect2(26,10,394,286),27)
        if not done.has("redirect"):
            action("office",tx("邮局","Post Office"),Rect2(1092,518,396,66),commit.bind("redirect","office"))
            action("market",site("market"),Rect2(1092,598,396,66),commit.bind("redirect","market"))
            action("centre",site("centre"),Rect2(1092,678,396,66),commit.bind("redirect","centre"))
            message(tx("袋上写的是拍摄地点。今天投往哪里？","The sleeve lists the original site. Where does the print go today?"))
        else:
            writing(stock(table,Rect2(1080,536,410,148)),tx("已转寄   /   集市","Forwarded   /   Market"),Rect2(10,16,390,116),30,RUST)
            complete()
        return
    puzzle.gui_input.connect(handle_piece)
    puzzle.grab_focus()
    paint_fragment()
    var insert:=stock(table,Rect2(1075,215,425,261))
    writing(insert,tx("比对留底\n\n拖动相纸，或点一下落点。\n方向键微调，R 转向。","Reference copy\n\nDrag or click to place.\nArrows to move, R to turn."),Rect2(16,15,393,231),28)
    action("Turn",tx("转向","Turn"),Rect2(1118,520,348,78),rotate_piece)
    action("Check",tx("比对","Compare"),Rect2(1118,625,348,78),try_fit)
    message(tx("相纸的边缘应当和底图连起来。","Look for lines that continue across the edges.") if i==0 else tx("道路已贴合。再看看相片。","The roads line up. Now try the print."))

func crop(source:Texture2D,region:Rect2)->AtlasTexture:
    var texture:=AtlasTexture.new()
    if source is AtlasTexture:
        texture.atlas=source.atlas
        region.position+=source.region.position
    else:texture.atlas=source
    texture.region=region
    texture.filter_clip=true
    return texture

func handle_piece(e:InputEvent)->void:
    if rendering or stage==2:return
    if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
        if e.pressed:
            held=true
            pressed_at=point
            pressed_turn=turn
            # Test against the paper in its own coordinates, including the
            # tips that stick out of the original box after a quarter turn.
            var local:Vector2=fragment.get_transform().affine_inverse()*e.position
            offset=point-e.position if Rect2(Vector2.ZERO,fragment.size).has_point(local) else Vector2.ZERO
            paint_fragment()
            sound.play("letter_lift")
        elif held:
            held=false
            dragging=false
            move_piece(e.position+offset)
            try_fit()
    if e is InputEventMouseMotion and held:
        dragging=true
        move_piece(e.position+offset)

func move_piece(to:Vector2)->void:
    var half:=Ledger.PIECE*.5
    if turn%2!=0:half=Vector2(half.y,half.x)
    point=to.clamp(half,puzzle.size-half)
    paint_fragment()

func rotate_piece()->void:
    if stage>1 or rendering:return
    var anchor:=point-offset
    turn=(turn+1)%4
    if held:
        offset=Vector2(-offset.y,offset.x)
        move_piece(anchor+offset)
    else:move_piece(point)
    sound.play("paper")

func paint_fragment()->void:
    fragment.position=point-Ledger.PIECE*.5
    fragment.rotation=turn*PI*.5
    fragment.self_modulate=Color.WHITE if stage==2 else Color("fff4ce")
    print_shadow.visible=stage<2 and not rendering
    if print_shadow.visible:
        contact.shadow_size=10 if held else 6
        contact.shadow_offset=Vector2(0,7 if held else 3)
        var footprint:=fragment.get_transform()*Rect2(Vector2.ZERO,fragment.size)
        print_shadow.position=footprint.position.round()
        print_shadow.size=footprint.size.round()
    fragment.queue_redraw()

func try_fit()->void:
    if rendering or stage>1:return
    var p:=fragment.position.round()
    if not ledger.fits(stage,p,turn):
        message(tx("线条还没接上。","The edges don’t meet yet."),RUST)
        return
    var old_stage:=stage
    commit("map" if stage==0 else "photo","%d/%d/%d"%[int(p.x),int(p.y),turn])
    if rendering:
        print_shadow.hide()
        fragment.position=Ledger.TARGET[old_stage]
        fragment.self_modulate=Color.WHITE
        point=Vector2(703,240)
        turn=0
