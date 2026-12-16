extends "res://tests/five_day_playthrough.gd"
## Actual frame captures from one isolated visit. All prose in editable fields
## is sample player writing. Only the day and completed-game flag are seeded.
var chapter:=""
var gallery:Array=[]
var folder:=""
var journey
var debug_stage:=""
func run()->void:
    if not OS.get_user_data_dir().replace("\\","/").contains("/isolated/") or not evidence.contains("Bookshop"):
        quit(2)
        return
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--part="):debug_stage=arg.trim_prefix("--part=")
    folder=evidence+"images/"
    DirAccess.make_dir_recursive_absolute(folder)
    root.unfocusable=true
    root.content_scale_size=Vector2i(1600,900)
    root.size=Vector2i(1600,900)
    host=Host.new()
    host.allow_display_changes=false
    root.add_child(host)
    host.preferences.values.language="zh"
    host.preferences.path="user://qa/shop-settings.json"
    host.core.save_path="user://qa/shop-core.json"
    host.core.new_game()
    journey=host.campaign.journey
    journey.path="user://qa/shop-turn.json"
    journey.new_journey()
    journey.state.intro_seen=true
    host.core.state.minute=610
    host._shop_room("bookstore")
    await settle(.75)
    if debug_stage in ["plates","reframe"]:
        await tap("BookshopCounter")
        for id:String in host.modal.BOOKS:
            if debug_stage=="reframe" and id not in ["005","010","035","057","073","077","079","091","092","096","R11","R22","R54","R66","S07","S09","S10"]:continue
            chapter="封面 · "+("小镇印本" if id.begins_with("S") else ("想读清单" if id.begins_with("R") else "书架选藏"))
            var info:Dictionary=preload("res://scripts/bookshop/plates.gd").info(id)
            var book:Dictionary=host.modal.BOOKS[id]
            host.modal.inspect(id)
            var access:String=host.modal.language_line(id) if host.modal.Library.readable(id) else "已售罄"
            verify(info.license=="CC0" and preload("res://scripts/bookshop/plates.gd").load_plate(id)!=null,"licensed art "+id)
            verify((node("ReadTab")!=null)==host.modal.Library.readable(id),"stock "+id)
            await snap("jacket-"+id,book.title,book.author+"   ·   "+access+"。封面选自克利夫兰艺术博物馆的《"+info.artwork+"》（CC0）。")
            host.modal.request_close()
            await process_frame
        await leave_desk()
    if debug_stage=="revisit":
        chapter="借书与收藏"
        await tap("BookshopCounter")
        await tap("My1")
        await revisit_notes()
        await leave_desk()
    for part:String in ["arrival","discover","shelves","date","reading","crafting","pocket","writer","post"]:
        if debug_stage!="" and debug_stage!=part:continue
        await call(part)
        await leave_desk()
    print("ALBUM_END ",gallery.size()," images ",checks," checks ",errors)
    quit(0 if errors.is_empty() else 1)

func leave_desk()->void:
    for i in 14:
        if not is_instance_valid(host.modal):return
        await key(KEY_ESCAPE)
    verify(not is_instance_valid(host.modal),"leave "+chapter)

func snap(id:String,title:String,caption:String,at:Array=[])->void:
    await process_frame
    await RenderingServer.frame_post_draw
    var image:=root.get_texture().get_image()
    var path:=folder+id+".png"
    verify(image.save_png(path)==OK and image.get_size()==Vector2i(1600,900),id+" frame")
    gallery.append({"id":id,"title":title,"caption":caption,"chapter":chapter,"points":at})
    var f:=FileAccess.open(evidence+"index.json",FileAccess.WRITE)
    f.store_string(JSON.stringify(gallery,"\t"))
    f.close()
    print("PLATE ",gallery.size()," ",id)

func tap(id:String)->void:
    if not await click(id):
        print("STOPPED ",id," after ",gallery.back().id if gallery else "")
        await shot("halt-"+id)
        quit(3)
        await process_frame
    if id in ["Next","Prev"]:await settle(.12)

func put(id:String,value:String)->void:
    var field:=node(id)
    if not verify(field!=null,"editor "+id):quit(4);return
    field.grab_focus()
    field.text=value
    if field is TextEdit:field.text_changed.emit()
    else:field.text_changed.emit(value)
    field.release_focus()
    await process_frame

func stroke(start:Vector2,stop:Vector2)->void:
    var m:=root.get_final_transform()
    var down:=InputEventMouseButton.new()
    down.button_index=MOUSE_BUTTON_LEFT
    down.button_mask=MOUSE_BUTTON_MASK_LEFT
    down.position=m*start
    down.global_position=down.position
    down.pressed=true
    Input.parse_input_event(down)
    await process_frame
    for n in range(1,11):
        var motion:=InputEventMouseMotion.new()
        motion.button_mask=MOUSE_BUTTON_MASK_LEFT
        motion.position=m*start.lerp(stop,n/10.0)
        motion.global_position=motion.position
        motion.relative=(stop-start)/10
        Input.parse_input_event(motion)
        await process_frame
    var up:=InputEventMouseButton.new()
    up.button_index=MOUSE_BUTTON_LEFT
    up.position=m*stop
    up.global_position=up.position
    up.pressed=false
    Input.parse_input_event(up)
    await settle(.32)

func arrival()->void:
    chapter="进店"
    await snap("room","书店开门了","柜台上立着一张导览。可以翻开看看，也可以直接去两边挑书。",[[90,384,"左架"],[1080,344,"后架"],[1520,395,"右架"],[854,374,"中间书架"],[1272,512,"梯子"],[188,617,"柜台"],[661,687,"黑猫"],[584,360,"店主"]])
    var cat=node("BookshopCat")
    var targets:={"head":[68,60,"头"],"rump":[99,213,"后腿"],"tail":[169,158,"尾巴"],"belly":[50,178,"腹部"]}
    var locations:=[]
    for area:String in targets:
        var spot:Array=targets[area]
        var point:Vector2=cat.position+Vector2(spot[0],spot[1])/1.6
        verify(cat.region(point-cat.position)==area,"contact "+area)
        await click_at(point)
        for tick in 12:
            if cat.pending!=area:break
            await process_frame
        verify(cat.last==area,"cat "+area+" last "+cat.last+" pending "+cat.pending)
        locations.append([point.x,point.y,spot[2]])
    await snap("pet","柜台前的黑猫","摸头会听见呼噜声，碰后腿会喵一声。碰尾巴或肚子时，它会低声抗议。想看具体位置，可以在图册中点「显示标记」。",locations)
    await tap("BookshopCounter")
    await snap("counter","柜台上的索引册","左页找书、写作和收发件，右页收着借过的书、笔记和自己的作品。")
    await tap("CatVolume")
    await snap("volume","调小或关闭猫声","点左下角的猫咪音量，数值会依次变化。",[[434,697,"猫声"]])
    await leave_desk()
    await tap("ShopConversation")
    await settle(2.4)
    if is_instance_valid(host.modal):
        await snap("talk","和店主聊一会儿","点柜台后的人物或对话气泡。店主说起书架和街坊们包好的书。")
        for i in 10:
            if not node("AdvanceDialogue"):break
            await tap("AdvanceDialogue")
    if is_instance_valid(host.modal):
        await key(KEY_ESCAPE)
        if is_instance_valid(host.modal):host._close()
    await settle(.45)

func discover()->void:
    chapter="柜台上的导览"
    await tap("ShopGuide")
    for i in 8:
        if i>0:await tap("GuideTopic"+str(i))
        var item:Array=preload("res://scripts/bookshop/guide.gd").TOPICS[i]
        await snap("guide-"+str(i),item[0],item[2])
    await tap("GuideTopic3")
    await tap("Visitread0")
    chapter="读完一本书"
    if is_instance_valid(host.modal.alert):await settle(2.8)
    await snap("nahan","《呐喊》自序","从导览进去便能读到自序，不用先办借书证。")
    await tap("Next")
    await snap("lu-next","翻过一张书页","两页的文字接着上一张往下排，页角的卷痕留在字外面。")
    await tap("ReadTools")
    await put("FindText","孔乙己")
    await tap("Find")
    await snap("lu-find","找到《孔乙己》","在整本书里查找，翻到这几个字出现的地方。")
    await tap("ReadTools")
    await put("PageNumber",str(host.modal.history.back().pages.size()))
    await tap("GoPage")
    await snap("lu-end","《社戏》的结尾","读到全书最后一页，右下角就没有下一页了。")
    await tap("ReadTools")
    await tap("OpenSections")
    await snap("lu-contents","《呐喊》的目录","从自序到《社戏》，可以直接翻到想读的那一篇。")
    await tap("Later")
    await tap("Section9")
    verify(host.modal.route.p>0,"jump to Ah Q")
    await snap("ah-q","翻到《阿Q正传》","章节按正文里的位置定位，换了字号也能找到。")
    await tap("ReadTools")
    await tap("OpenSections")
    await tap("BookStart")
    await leave_desk()
    await tap("BookshopCounter")
    await tap("Desk0")
    await tap("Groupavailable")
    await snap("available","现在就能读","从这里找能整本读下去的书，书名下方标有语言。")
    for id in ["007","008","003","023"]:
        await put("Query",id)
        await tap("Search")
        await tap("Entry"+id)
        var title:String=host.modal.BOOKS[id].title
        await snap("cover-"+id,"《"+title+"》的装帧","书布、书脊和封面上的图案随书而变。")
        if id!="007":
            await tap("ReadTab")
            await snap("page-"+id,"翻开《"+title+"》","《浮生六记》收录传世的四卷。" if id=="008" else "收录英文原文，字号、行距都可以自己调。")
            await key(KEY_ESCAPE)
        await key(KEY_ESCAPE)

func shelves()->void:
    chapter="从书架找书"
    for s:Array in [["Left","左边的书架","文学、哲学与生命。"],["Rear","后排的书架","女性、自我、社会、艺术与战争。"],["Right","右边的书架","推理、漫画、日常与幻想。"],["High","顺着梯子往上看","高层书架也有独立入口，翻到这里不需要移动梯子。"]]:
        await tap("Bookshop"+s[0])
        await snap("case-"+s[0],s[1],s[2])
        await tap("Group"+str(host.modal.GROUPS[host.modal.route.screen][1]))
        if s[0]=="Left":
            await snap("group","翻到哲学与思想","点左页的分类，右页随之换成这一类的书目。")
            if node("Later"):
                await tap("Later")
                await snap("shelf-next","往后翻一页","右下角的箭头只在还有书目时出现。")
            await tap("ToIndex")
            await snap("index","在总索引里找书","「现在就能读」列出有正文的书，书名下方标着实际收录的语言。")
            await put("Query","Plato")
            await tap("Search")
            await snap("query","输入 Plato 找柏拉图","书名、作者、编号和已有的英文别名都能用来检索。")
            await tap("Entry011")
            await snap("republic","《理想国》的封面","可以直接翻开，也可以先借回去。")
            await tap("ReadTab")
            await snap("plato","翻开《理想国》","这里收的是本杰明·乔伊特的英译本，原文直接印在两页上。")
            await key(KEY_ESCAPE)
            await key(KEY_ESCAPE)
            await put("Query","R08")
            await tap("Search")
            await tap("EntryR08")
            await snap("order","《东方快车谋杀案》已售罄","封面上盖了章，还能把书名记在想读清单里。")
            await tap("Wish")
            await snap("wish","记在想读的书里","再点一次可以从清单移除。")
            await key(KEY_ESCAPE)
            await put("Query","月亮的第九个港口")
            await tap("Search")
            await snap("missing","没找到的时候","点清除筛选，回到全部书目。")
            await tap("Reset")
            await tap("Groupwishes")
            await snap("wishes","翻开想读清单","从索引左页或柜台右页都能找到刚才记下的《东方快车谋杀案》。")
        await leave_desk()
    await tap("BookshopDisplay")
    await snap("display","为什么把这两本摆在一起","翻开「小镇居民推荐」，左边是一组对读，右边是小镇印本和读者推荐。")
    await tap("Hogs")
    await snap("manual","同叫《养猪致富》","这是 Bowersox 的手册。小镇自己印的那一本在独立出版架上。")
    await key(KEY_ESCAPE)
    await tap("Mood")
    await snap("mood","今天想读什么？","可以选「想念某个人」，也可以让书店随便挑一本。")
    await tap("Mood2")
    await snap("surprise","店里挑出的这一本","同一种心情可能遇到不同的书。选书时会避开刚刚抽到的那本。")
    await key(KEY_ESCAPE)
    await key(KEY_ESCAPE)
    await tap("Press")
    await snap("spines","小镇印本，第一排","点书脊，或把它往下拖出来。")
    await tap("Later")
    await snap("spines2","小镇印本，第二排","第六册到第十册。每本书的位置是固定的。")
    var spine:=node("SpineS09")
    var pos:=spine.get_global_rect().get_center()
    await stroke(pos,pos+Vector2(0,76))
    verify(node("ReadTab")!=null,"drag spine")
    await snap("drag","抽出旧地图集","书脊向下拖出后会出现封面，点「放回书架」可以回到原位。")
    await tap("ReadTab")
    await settle(2.7)
    await snap("map","旧地图集的扉页","这一版是文字导览。旧纸在书沟和外缘略微发黄。")
    await tap("Next")
    await snap("guide","地图上能找到的地方","翻过扉页，读一读书店、车站和棋摊的条目。")

func date()->void:
    chapter="与一本陌生的书约会"
    await tap("BookshopDisplay")
    await tap("Blind")
    await snap("blind","与一本陌生的书约会","先读小镇居民留在纸包上的话。想知道是哪本书，就点一下绳结。")
    await tap("ChangeTray")
    await snap("second","再看三本","一份观察报告、一本邮局的小册子，还有一页日记。来回换不会丢掉拆封进度。")
    await tap("QuickS08")
    await snap("quick","也可以直接拆开","点纸包下方的「直接拆开」，会跳过解绳和揭胶带，直接看到这本书。")
    await tap("PutBack")
    await tap("ChangeTray")
    await tap("ParcelS05")
    await snap("untied","先松开绳结","第三本的棉绳已经取下，胶带还压着封口。")
    await key(KEY_ESCAPE)
    await tap("Blind")
    verify(int(host.modal.lib.data.blind.get("S05",0))==1,"parcel resume")
    await tap("ParcelS05")
    await snap("peeled","揭开胶带","退出再回来，刚才拆到哪里就还在哪里。再点纸包展开。")
    await tap("ParcelS05")
    await snap("chess","《如何优雅地输掉一盘棋》","封面外侧多了一张居民写的荐书笺。纸包拆掉后，这段话还留在书边。")
    await tap("KeepSlip")
    await snap("slip","把推荐读完","打开纸笺，是刚才读到的那段话，右上角留着包书时的编号。")
    await tap("TurnSlip")
    await put("ReplyText","我倒喜欢他下到一半，忽然问起天气的地方。\n\n下次跟阿公下棋，要是他问我冷不冷，我得先看看他的车。")
    await snap("verso","在背面写下自己的读法","这几行是示例玩家写的。点「夹回书里」后，内容只留在本机。")
    await tap("TuckSlip")
    await tap("ReadTab")
    await snap("chess-text","翻开书，看看作者怎么说","右下的纸条入口和这册书放在一起。")
    await tap("ReadSlip")
    await tap("TurnSlip")
    verify(node("ReplyText").text.contains("阿公"),"reopen saved note")
    await tap("TuckSlip")
    await key(KEY_ESCAPE)
    await tap("PutBack")
    await tap("QuickS07")
    await tap("ReadTab")
    await snap("tree","车站那棵树","打开第二个纸包，看看居民提到的那顿早饭。")
    await key(KEY_ESCAPE)
    await tap("PutBack")
    await tap("QuickS06")
    await snap("thinker","《如何假装读过一本名著》","第六册署名「某生者」，封面用了罗丹的《思想者》。翻到第三章，就能数数纸笺上提到的那六个词。")
    await tap("FlipCover")
    await snap("back","翻到封底","再点「封面」就能翻回来。")
    await tap("FlipCover")
    await tap("Recommend")
    await put("Message","我最喜欢最后那条勘误。书名印错，竟有人当真把名著读完了。出版社还郑重道了歉。")
    await snap("recommend","如果换你来推荐","写的是示例玩家自己的读后感。读者推荐册目前保存在本机。")
    await tap("SaveMessage")
    await tap("PutBack")
    await snap("opened","三本都拆开了","封面朝上放回原来的位置。下次进店仍可打开，不会重复领到同一本。")

func read_at_home()->void:
    await tap("BookshopDisplay")
    await tap("Classic")
    await tap("ReadTab")
    if is_instance_valid(host.modal.alert):await settle(2.7)

func reading()->void:
    chapter="翻书与批注"
    await read_at_home()
    await snap("toc","扉页和章节目录","左页是作者简介和版权页，右页的章节名可以直接点。数字指的是跨页。")
    await tap("Chapter2")
    await snap("six","第三章写了哪六个词","在书里找刚才那张荐书笺提到的段落。")
    await tap("OldNotes")
    await snap("old","页边的两行字","点右页下方的字，可以读前人留下的一问一答。")
    await tap("ReadTools")
    await snap("settings","目录与笔记","左页调页码、字号、行距、环境音和计时，右页放摘录与笔记。")
    await tap("BackToContents")
    await tap("Next")
    await snap("next","从页角翻过去","可以点页角，按键盘左右键，或向书沟方向拖动页角。")
    await tap("ReadTools")
    await put("PageNumber","2")
    await tap("GoPage")
    var para:=node("Paragraph3") as RichTextLabel
    if para:
        var r:=para.get_global_rect()
        await stroke(r.position+Vector2(7,18),r.position+Vector2(307,18))
        verify(not host.modal.route.get("quote","").is_empty(),"select a passage")
        await snap("select","用鼠标选字","选好一句话，打开左边的目录与笔记。")
        await tap("ReadTools")
        await snap("selection","把一句话拿到手边","选中的原句出现在右页。可以划线、高亮、保存摘录或写笔记。")
        await tap("Markunderline")
        await snap("underline","在书页上画线","划线落在原来的段落里。")
    var another:=node("Paragraph7") as RichTextLabel
    if another:
        var r:=another.get_global_rect()
        await stroke(r.position+Vector2(7,18),r.position+Vector2(354,18))
        await tap("ReadTools")
        await tap("Markhighlight")
        await snap("highlight","给另一句标上颜色","两种标记可以在同一跨页看到。")
        await tap("ReadTools")
        await tap("Markquote")
    await tap("ReadTools")
    await tap("Marknote")
    await put("Message","这里把封底排在正文前面。以后逛旧书店，倒想看看哪一页的折角最多。")
    await snap("note","写在刚读过的那一页","这是示例阅读笔记，可以单独导出，也可以把自己写的文字收入第 101 本书。")
    await tap("Include")
    await tap("SaveMessage")
    await key(KEY_ESCAPE)
    await tap("ReadTools")
    await put("FindText","沉默")
    await snap("find","在书里找「沉默」","输入关键词，点查找即可跳到所在跨页。")
    await tap("Find")
    await snap("found","第五章，成为思想家","查找会把书翻到这段话所在的位置。")
    await tap("ReadTools")
    await tap("Size27")
    await snap("larger","把字号调大","改字号后重新排版，阅读位置跟着段落走。")
    await tap("ReadTools")
    await tap("Spacing")
    await snap("spacing","把行距放宽","需要时可以点同一处切回紧凑排版。")
    await tap("ReadTools")
    await tap("Simple")
    await snap("plain","简洁阅读","正文铺在浅色纸面上，仍能翻页、借书和夹书签。")
    for option in ["Simple","Size24","Spacing","Sea","Timer","Reduce"]:
        await tap("ReadTools")
        await tap(option)
    await snap("clock","翻书时计时","右页上方留出计时位置。环境声和计时器可分别开关。")
    await tap("ReadTools")
    await snap("sound","海浪、计时和减少动效","这页显示三个选项的当前状态。图册不播放声音。")
    await tap("ResetTimer")
    for option in ["Timer","Sea","Reduce"]:
        await tap("ReadTools")
        await tap(option)
    await tap("ReadTools")
    await put("PageNumber",str(host.modal.history.back().pages.size()))
    await tap("GoPage")
    await snap("end","读到最后的勘误和证书","页码输入也能直达末页。证书在这版里是印在纸上的文字。")
    await leave_desk()
    await tap("BookshopDisplay")
    await tap("Press")
    await tap("SpineS04")
    await tap("ReadTab")
    await tap("ChefNote")
    await snap("chef","餐车老板的批注","读《三明治的101种错误做法》时，右下角还留着一张纸条。")

func crafting()->void:
    chapter="亲手做书签"
    await read_at_home()
    await tap("ReadTools")
    await put("PageNumber","2")
    await tap("GoPage")
    await tap("ReadBookmark")
    for n in 4:
        await snap("box"+str(n),["灯塔和小镇","小猪和植物","线条和图案","邮戳和素纸"][n],"左页选款式，右页放自己做过的书签。共四页，每页六款。")
        if n!=3:await tap("Later")
    await tap("Design18")
    await snap("design","挑一张邮戳书签","可以在现成图案上继续改，也可以从空白纸开始。")
    await put("BookmarkName","四点的末班船")
    await put("BookmarkText","四点的末班船")
    await tap("Toolpaper")
    await snap("stock","换纸，起个名字","上栏是收藏时用的名字，下栏是要印到书签上的字。")
    await tap("Toolhole")
    await click_at(Vector2(1089,253))
    await snap("punch","在上沿打孔","避开纸边，在纸面上点出一个孔。",[[1089,253,"孔"]])
    await tap("Toolthread")
    await click_at(Vector2(1089,253))
    await snap("thread","把绳穿过去","选穿绳，再点刚打好的孔。")
    await tap("Toolink")
    await tap("Toolstamp")
    await click_at(Vector2(1103,545))
    await snap("stamp","蘸印泥，盖章","印章会留在落下的位置。")
    await tap("Toolpen")
    await stroke(Vector2(1049,491),Vector2(1131,489))
    await snap("pen","给船名画一条线","按住画笔一划，松开后才记作一笔。")
    await tap("Undo")
    await snap("undo","撤回刚才那一笔","撤销保留之前的孔、绳和印章。")
    await tap("Redo")
    await tap("Tooleraser")
    await click_at(Vector2(1090,490))
    await tap("Undo")
    await snap("redo","重做和橡皮","橡皮会移去当前面的最后一层。这张图里又撤销了擦除。")
    await tap("Toolcut")
    await stroke(Vector2(1018,615),Vector2(1160,615))
    verify(host.modal.sketch.design.cut>0,"cut paper")
    await settle(2.3)
    await snap("cut","沿底部横裁","从左边缘拖到右边缘，裁去一截。")
    await tap("Flip")
    await put("BookmarkText","船票留在书里")
    await snap("reverse","翻到背面","两面能分别写字，孔和绳的位置共用。")
    await tap("Flip")
    await tap("ArtExport")
    await settle(.6)
    await snap("export-mark","导出书签","导出的是当前面的透明 PNG。图里的文件路径是演示用的隔离目录。")
    await tap("Place")
    await snap("clip","夹进第二个跨页","右侧露出的数字标签可以带你回到夹书签的位置。")
    await tap("Next")
    await tap("Ribbon0")
    verify(host.modal.route.p==1,"jump back to bookmark")
    await snap("jump","从别的章节翻回书签","点书边的数字，回到刚才画线的位置。")

func pocket()->void:
    chapter="借书与收藏"
    await read_at_home()
    await tap("ReadLoan")
    if node("Stamp"):
        await put("Nickname","阿澄")
        await snap("card","第一次借书","借书证上的称呼可以自己填。点右边的印章，办好借书证并借走这本书。")
        await tap("Stamp")
    await snap("loan","登记借阅","借到后，书边的「免费借阅」换成了「归还」。")
    await leave_desk()
    await tap("BookshopCounter")
    await tap("My0")
    await snap("loans","私人书架","这里收着还没有归还的书。点书名接着读。")
    await tap("EntryS06")
    await snap("resume","接着上次的位置读","阅读位置、笔记和书签都在。")
    await tap("ReadLoan")
    await snap("returned","归还书本","借阅结束，之前保存的阅读记录仍然保留。")
    await key(KEY_ESCAPE)
    await key(KEY_ESCAPE)
    await tap("My4")
    await snap("history","借阅记录","同一本书的借出和归还分开记录。")
    await key(KEY_ESCAPE)
    await tap("My1")
    await snap("notes","翻阅自己的笔记","摘录、标记、读后感和荐书笺背面的字都能从这里找回。")
    await revisit_notes()
    await leave_desk()
    await tap("BookshopCounter")
    await tap("My2")
    await snap("kept","保存过的书签","点一张书签，可以复制，也可以从原书取出。")
    if node("Item0"):
        await tap("Item0")
        await snap("bookmarked","取出或复制","取出会解除它和原书的关联，复制则会保留原件。")
        await tap("Copy")
        await snap("duplicate","留一份副本","新副本独立保存，不占用原件夹书的位置。")
        await tap("Item1")
        if node("Detach"):
            await tap("Detach")
            await tap("Finish")
    await leave_desk()
    await tap("BookshopCounter")
    await tap("Desk2")
    await tap("Make")
    await snap("blank","从一张空白纸开始","不需要先借书，也可以从柜台进入工坊。")
    await leave_desk()
    await tap("BookshopDisplay")
    await tap("Picks")
    await snap("picks","读者推荐册","这里是自己刚才写过的推荐。没有上传到线上，也没有其他玩家的投稿。")

func revisit_notes()->void:
    var notes:=""
    var slip:=""
    for i in 5:
        var entry:=node("Item"+str(i))
        if not entry:continue
        if entry.tooltip_text.begins_with("这里把封底"):notes=entry.name
        if entry.tooltip_text.contains("阿公"):slip=entry.name
    if not verify(not notes.is_empty() and not slip.is_empty(),"saved note and slip listed"):return
    await tap(slip)
    verify(node("ReplyText").text.contains("阿公"),"same private words on the slip")
    await snap("again","从柜台找回荐书笺","点那条写到阿公的留言，就能重新拿到那张纸笺，在背面接着写。")
    await tap("TuckSlip")
    await tap(notes)
    await snap("journal","重读笔记和原句","左边是书里选中的话，右边是自己当时写下的笔记。")
    await tap("ExportNote")
    await snap("note-formats","单独导出笔记","可以把自己的这段话单独存成文件。")
    await key(KEY_ESCAPE)
    await tap("ReturnToMark")
    await snap("source","从笔记回到原书","翻回写下笔记时读到的位置。右页的第一句正是笔记里提到的那句。")
    await key(KEY_ESCAPE)
    await tap("Remove")
    await snap("confirm","删除前确认","点取消可以保留这条笔记。")
    await tap("Cancel")
    verify(node("ReturnToMark")!=null,"cancel preserves note")

func writer()->void:
    chapter="写一本自己的书"
    await tap("BookshopCounter")
    await tap("Desk3")
    await snap("new","给书取名","署名可以留空。左页管整本书，右页是正在写的这一页。")
    await put("WorkName","等船的人")
    await put("Byline","阿澄")
    await tap("Genre")
    await put("Manuscript","每天四点，外公都要去码头。\n\n渡船靠岸，他站在卖票的小窗边，替下船的人数行李。碰上有人腾不出手，他就把伞撑过去。")
    await snap("draft","选随笔，写第一页","示例作品《等船的人》。点左页的作品形式可以轮换体裁。")
    await tap("Keep")
    await snap("save","保存草稿","草稿可以从柜台的「我的作品」重新打开。")
    await tap("NewPage")
    await put("Manuscript","我问过他，到底在等谁。\n\n他说，你小时候一个人坐船来看我，船上下来那么多人，只有你没带伞。")
    await snap("new-page","再写一页","右下角可以往前翻、调整页序、增加一页或复制这一页。")
    await tap("Duplicate")
    await put("Manuscript","末班船靠岸时，下起了雨。")
    await snap("copy-page","复制一页再改","在副本上改写这一段，原页还在。")
    await tap("Reorder")
    await snap("reorder","把结尾往前挪","点「前移」，第三页放到了第二页。")
    await tap("DeletePage")
    await snap("drop-page","删去多的一页","第一次只会提示，再点一次才会删除。")
    await tap("DeletePage")
    await tap("BackPage")
    await tap("ForwardPage")
    await tap("Add101")
    await snap("add101","另存一段到第 101 本书","这次放入的是第二页，原来的随笔仍有两页。")
    await tap("Preview")
    await snap("preview","预览整本书","书名和署名在左页，右页是排好的文字。")
    await tap("Later")
    await snap("preview2","翻到第二页","这里可以直接装订，也可以先返回修改。")
    await key(KEY_ESCAPE)
    await tap("Bind")
    for step in 4:
        await snap("bind"+str(step),["两面印在一张纸上","沿折线对折","按页码套好","沿书脊打两枚钉"][step],["两页正文补两页空白，按骑马订的页序排在纸张两面。","印张中间的虚线是折痕。","书名与署名印上封面，书脊上标出了准备装订的位置。","封面左边可以看到订书钉。确认后，这一版收进我的作品。"][step])
        await tap("BindStep")
    await snap("bound","装订完成","继续改草稿时，已经装订的版本单独保留。")
    await tap("Revisions")
    await snap("version","翻阅第一版","有多个版本时，可以在这里轮换查看。")
    await tap("SaveAs")
    await snap("formats","带走自己的文字","可选纯文本、Markdown、网页和 Word。导出对象是玩家自己的内容。")
    for ext in ["txt","md","html","docx"]:
        await tap("Export"+ext)
        await snap("export-"+ext,"导出 "+ext.to_upper(),"底部会列出保存位置。这里使用隔离目录，实际文件保存在各自的用户目录。")
    await leave_desk()
    await tap("BookshopCounter")
    await tap("My3")
    await snap("works","我的作品","从柜台重新找到《等船的人》，可以继续编辑。")
    await tap("Item0")
    await tap("Preview")
    await tap("BindNow")
    await tap("Revisions")
    await tap("Version")
    await snap("editions","从预览直接存为第二版","封存的版本可轮换查看，原来的版本仍在。")
    await leave_desk()
    await tap("BookshopCounter")
    await tap("My5")
    await snap("book101","第一百零一本书","把自己在不同地方写下的文字放在同一本里。题名仍可修改。")
    await tap("Preview")
    if node("Later"):await tap("Later")
    await snap("anthology","把摘记和随笔放在一起","这张图展示本次保存在私人合辑里的文字。")

func post()->void:
    chapter="收发件与再访"
    await tap("BookshopCounter")
    await tap("Desk4")
    await snap("post","柜台的收发件","这里能存放本机草稿。没有连接其他玩家，也不会把信发出去。")
    await tap("AddDraft")
    await settle(.5)
    var board=host.modal.workshop.desk
    board.editor.text="阿公：\n\n上次你把票根夹在书里，我便照着做了一张书签。船已经换了时刻表，四点的那班现在四点一刻才开。\n\n阿澄"
    board.editor.text_changed.emit()
    if not host.modal.lib.data.bookmarks.is_empty():board.attach_mark()
    await settle(.45)
    await snap("letter","把书签夹在信里","在信纸上写好草稿，还能附上自己做的书签。")
    await tap("LeaveWorkshop")
    await settle(.4)
    verify(not host.modal.lib.data.outbox.is_empty(),"draft retained")
    await snap("outbox","回到草稿列表","点右页的开头几行，可以再把信打开。")
    await leave_desk()
    await tap("BookshopDisplay")
    await tap("Zine")
    await put("Manuscript","本期题目　码头附近\n\n第一篇　等船的人")
    await snap("zine","共创小刊的本地草稿","这版可以先写稿和预览。没有联网投稿或其他玩家的内容。")
    await leave_desk()
    await tap("LeaveShop")
    await wait_ready()
    await settle(.8)
    await snap("street","回到街上","左下角离开店面，回到主线街道。")
    journey.state.finished=true
    journey.state.erase("flight_pending")
    host._title()
    await settle(1.5)
    await snap("stay","再待一会儿","演示存档标记为已通关后，主菜单会多一个独立入口。")
    await tap("StayALittleLonger")
    await settle(.5)
    # A quiet visit is valid. Re-enter through the menu to photograph a visitor.
    for attempt in 10:
        if node("Guest0"):break
        await tap("ReturnFromBookshop")
        await settle(1.0)
        await tap("StayALittleLonger")
        await settle(.5)
    await snap("free","通关后再进书店","这里没有送信任务。书架、柜台、猫和自己的笔记都还在。")
    if node("Guest0"):
        await tap("Guest0")
        var greeting:Label=node("GuestGreeting")
        verify(greeting!=null and greeting.get_parent().get_global_rect().encloses(greeting.get_global_rect()) and greeting.get_line_count()==greeting.get_visible_line_count(),"greeting fits paper")
        await snap("guest","碰到来书店的人","不一定每次都有来客。点人物听一句招呼。")
    await tap("BookshopCounter")
    await tap("Resume")
    await snap("returning","再翻开上次读的那本","自由访问和主线共用私人书架，阅读记录会保留。")
    await leave_desk()
    await tap("ReturnFromBookshop")
    verify(host.view=="title","return from independent shop")

