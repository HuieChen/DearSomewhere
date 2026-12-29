extends Control
## Only the two teammates wait at the centre. The invitation belongs to Anne once offered.
const UI=preload("res://scripts/ui/paper_ui.gd")
const P=preload("res://scripts/ui/town_stationery.gd")
const Cast=preload("res://scripts/rebuild/authored_cast.gd")
const Bird=preload("res://assets/authoring/town_paper_1229/yolk.png")
const Seat=preload("res://scripts/chess_corner/visitor.gd")
const Team=preload("res://scripts/campaign/sandwich_team.gd")
const LINES:=[
    ["咸蛋黄","Salted Egg Yolk","Anne！你是刚搬来的，对吧？","Anne! You’ve just moved here, haven’t you?"],
    ["Anne","Anne","嗯。怎么了？","Yes. Why?"],
    ["咸蛋黄","Salted Egg Yolk","三个人一队，得有一位新来的。报名表上还空着一个名字。","Teams of three, with one newcomer. We’ve got one blank line on our entry form."],
    ["小浣熊","Siri","赢了有十张三明治券。","Ten sandwich vouchers if we win."],
    ["咸蛋黄","Salted Egg Yolk","你把背面的规则也看完了吗？","Did you read the rules on the back?"],
    ["小浣熊","Siri","看了。背面没说怎么分。","I did. It doesn’t say how to split them."],
    ["咸蛋黄","Salted Egg Yolk","我把题带来了。要看看吗？","I brought the puzzle along. Want a look?"]
]
var game
var street
var gull:TextureRect
var siri:TextureRect
var cue:TextureButton
var station:=false
var talking:=false
var speaker_index:=0

static func centre(host)->bool:
    if not Team.eligible(host):return false
    var journey=host.campaign.journey
    if journey.state.get("sandwich_team",{}).get("stage","")=="posted":return false
    # Do not displace a scheduled recipient in a resumed chapter.
    return journey.current_step().get("place","")!="community_center"

static func refresh(host)->void:
    if not host.campaign.active():return
    var road=host._street_road
    var world:Control=road.world
    var group=world.get_node_or_null("CommunityTeam")
    var at_stall:bool=road.family=="postal" and host.campaign.journey.state.get("sandwich_team",{}).get("stage","")=="posted"
    if at_stall:
        var visitor=world.get_node_or_null("ChessVisitor")
        at_stall=visitor!=null and visitor.guest=="resident" and not visitor.appointment()
    var present:bool=at_stall or (road.family=="community" and centre(host))
    if group!=null:
        group.visible=present
        return
    if not present:return
    group=new()
    group.name="CommunityTeam"
    group.mouse_filter=MOUSE_FILTER_IGNORE
    group.game=host
    group.street=road
    group.station=at_stall
    world.add_child(group)
    group.setup()

func setup()->void:
    gull=TextureRect.new()
    gull.texture=Bird
    gull.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    gull.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    gull.texture_filter=TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    gull.name="Yolk"
    var foot:=Vector2(1148,844) if station else Vector2(3320,851)
    stand(gull,foot,202)
    if not station:
        siri=Cast.scene_figure("Siri")
        siri.name="SiriTeammate"
        stand(siri,Vector2(3511,850),Cast.street_height("Siri"))
    cue=game._new_dialogue_bubble(game._tr("和咸蛋黄说话","Talk to Yolk"))
    cue.name="YolkAtStall" if station else "TeamVisit"
    cue.z_index=4
    UI.place(cue,self,Rect2(foot+Vector2(-46,-283),Vector2(104,69)))
    cue.pressed.connect(approach)

func stand(figure:TextureRect,foot:Vector2,height:float)->void:
    var dims:=Vector2(figure.texture.get_size().aspect()*height,height)
    UI.place(figure,self,Rect2(foot-dims*Vector2(.5,1),dims))
    figure.mouse_filter=MOUSE_FILTER_IGNORE
    P.clean_edge(figure)
    figure.pivot_offset=figure.size*Vector2(.5,.975)
    figure.z_index=1
    figure.modulate=game.walker.modulate
    street.ambient_figures.append(figure)
    var hit:=Button.new()
    hit.name="Talk"+str(figure.name)
    for style in ["normal","hover","pressed","focus"]:hit.add_theme_stylebox_override(style,StyleBoxEmpty.new())
    hit.z_index=3
    hit.focus_mode=Control.FOCUS_NONE
    hit.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
    UI.place(hit,self,figure.get_rect())
    hit.pressed.connect(approach)

var idle:=0.0
func _process(dt:float)->void:
    if not is_instance_valid(cue):return
    cue.visible=not talking and not game.busy and not is_instance_valid(game.modal) and is_visible_in_tree()
    if not cue.visible or not is_instance_valid(gull):return
    if game.preferences.values.get("reduced_motion",false):
        gull.rotation=0
        if is_instance_valid(siri):siri.rotation=0
        return
    idle=fmod(idle+minf(.05,dt),6.8)
    # One small, off-beat lean toward the paper. Feet remain planted.
    var tilt:=smoothstep(3.75,3.99,idle)-smoothstep(4.6,4.85,idle)
    gull.rotation=tilt*-.032
    if is_instance_valid(siri):
        siri.rotation=(smoothstep(4.54,4.78,idle)-smoothstep(5.4,5.82,idle))*.023

func approach()->void:
    if not is_visible_in_tree() or game.busy or is_instance_valid(game.modal) or not street.can_interact.call():return
    var destination:=Vector2(977,872) if station else Vector2(3070,872)
    game.walker.walk_to(destination,meet)

func meet()->void:
    if not is_visible_in_tree() or game.busy or is_instance_valid(game.modal) or street!=game._street_road:return
    if not game.campaign.at("chess_stall" if station else "community_center"):return
    var j=game.campaign.journey
    var d=Seat.new_dialogue(game,"TeamConversation")
    talking=true
    d.light_source=game.walker
    for who in ["咸蛋黄","Salted Egg Yolk","Yolk"]:d.speaker_portraits[who]="team_gull"
    for who in ["小浣熊","Siri"]:d.speaker_portraits[who]="team_siri"
    d.track_scene_actors(game.walker,gull)
    if is_instance_valid(siri):siri.hide()
    d.tree_exited.connect(restore_actors,CONNECT_ONE_SHOT)
    d.chosen.connect(answer.bind(d))
    if station:
        table_chat(d)
    elif j.state.has("sandwich_team") or j.state.get("team_invited",false):
        speaker_index=LINES.size()-1
        var active:bool=j.state.has("sandwich_team")
        d.configure(game._tr("咸蛋黄","Yolk"),game._tr("上次那张纸，我替你夹好了。","I kept our sheet flat for you.") if active else game._tr("第三个位置还给你留着呢。","We saved you the third spot."),choices(active),"courier_source.jpg","team_gull")
    else:
        speaker_index=0
        d.advanced.connect(advance.bind(d))
        speak(d)

func restore_actors()->void:
    talking=false
    if is_instance_valid(siri):siri.show()
    if is_instance_valid(gull):gull.show()
    if is_instance_valid(game) and game._street_road==street and game.view=="world":game.campaign.refresh_street_residents.call_deferred()

func choices(resuming:bool)->Array:
    return [{"id":"open","text":game._tr("接着填","Continue") if resuming else game._tr("看看邀请函","See the invitation")},{"id":"later","text":game._tr("待会儿来","Maybe later")}]

func speak(d)->void:
    var row:Array=LINES[speaker_index]
    var lang:=int(game.preferences.values.language=="en")
    d.configure(row[lang],row[2+lang],choices(false) if speaker_index==LINES.size()-1 else [],"courier_source.jpg","team_gull")

func advance(d)->void:
    if d!=game.modal or speaker_index>=LINES.size()-1:return
    speaker_index+=1
    if speaker_index==LINES.size()-1:
        # Once the invitation has been offered Anne can read it later in her bag.
        var j=game.campaign.journey
        if not j.state.get("team_invited",false):
            j.state.team_invited=true
            if not j.save():
                j.state.erase("team_invited")
                speaker_index-=1
                game._show_save_problem(j.last_error)
                return
    speak(d)

func table_chat(d)->void:
    var saved:Dictionary=game.campaign.journey.state.get("chess_corner",{}).get("yolk/gomoku",{})
    var mid:bool=not saved.get("moves",[]).is_empty() and not saved.get("finished",false)
    var easy:Dictionary=game.campaign.journey.state.get("chess_corner",{}).get("yolk/casual",{})
    var unfinished:bool=not easy.get("moves",[]).is_empty() and not easy.get("finished",false)
    var options:=[{"id":"stones","text":game._tr("接着下","Resume Gomoku") if mid else game._tr("认真下一盘五子棋","Gomoku • a challenge")},
        {"id":"casual","text":game._tr("接着下轻松局","Resume easy game") if unfinished else game._tr("轻松下一盘五子棋","Gomoku • easygoing")},{"id":"practice","text":game._tr("再做一次数独","Practise Sudoku")},{"id":"work","text":game._tr("你以前也常来吗？","Always played here?")},{"id":"later","text":game._tr("先去送信","Back to my round")}]
    d.configure(game._tr("咸蛋黄","Yolk"),game._tr("那颗黑子别碰。上次你就下在那儿。","Leave that black stone. That’s where you played last time.") if mid else game._tr("Arthur 让我练练输了以后怎么握手。来一盘？","Arthur says I need to practise shaking hands after a loss. Care for a game?"),options,"courier_source.jpg","team_gull")

func answer(id:String,d)->void:
    if game.modal!=d:return
    var j=game.campaign.journey
    match id:
        "later":d.finish()
        "work":
            d.configure(game._tr("咸蛋黄","Yolk"),game._tr("以前干的活跟生物有关。那时候，下班路过，顶多看两眼。辞了以后天天来。偶尔还是挺想那帮同事的。","Back when I worked in biology, I’d stop and watch after work. Since I quit, I play every day. I do miss the people I worked with."),[{"id":"back","text":game._tr("坐一会儿","Sit awhile")},{"id":"later","text":game._tr("回头见","See you")}],"courier_source.jpg","team_gull")
        "back":table_chat(d)
        "stones":
            if station:Team.gomoku(game)
        "casual":
            if station:Team.gomoku(game,true)
        "practice":
            if station:Team.show_visit(game)
        "open":
            if station or not centre(game):return
            if not j.state.get("team_invited",false):
                j.state.team_invited=true
                if not j.save():
                    j.state.erase("team_invited")
                    game._show_save_problem(j.last_error)
                    d.finish()
                    return
            Team.show_visit(game)
