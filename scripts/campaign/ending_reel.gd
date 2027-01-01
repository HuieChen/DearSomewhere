extends Control
## One transport for paper, memories, subtitles and credits.
const UI=preload("res://scripts/ui/paper_ui.gd")
const Closing=preload("res://scripts/campaign/closing_memories.gd")
const StreetCache=preload("res://scripts/rebuild/street_texture_cache.gd")
const Flight=preload("res://scripts/campaign/ending_flight.gd")
const Timeline=preload("res://scripts/campaign/ending_timeline.gd")
const Ink=preload("res://scripts/ui/anne_ink.gd")
const ROOT:="res://assets/authoring/"
const FILM:=ROOT+"ending_20261212/"
const LOFT:=ROOT+"postal_loft_20261205/loft.png"
const SLEEP:=ROOT+"opening_cover_20261205/loft_bedroom.png"
const STREET:=ROOT+"streets_20261101/"
const OFFICE:=ROOT+"post_office_20261120/post_office_base_no_clock.png"
const PAGE:=ROOT+"opening_20261204/desk_last_frame.webp"
const MORNING:=STREET+"residential_morning.png"
const NOON:=STREET+"community_noon.png"
const STORES:=ROOT+"coastal_shop_interiors_20261206/"
const TRUCK:=ROOT+"food_truck_20261206/"
const DAWN:=TRUCK+"room.webp"
const PRINTS:=ROOT+"grandma_photos_20261206/"
const SKY=preload("res://scripts/rebuild/street_clouds.gdshader")
const Birds=preload("res://scripts/rebuild/street_bird_motion.gd")
const TABLE:=ROOT+"postal_sorting_20261208/sorting_counter_closeup.png"
const BOOK:=ROOT+"grandma_notebook_20261205/closed.png"
const SCREEN:=Rect2(0,0,1600,900)
var game
var paused:=false
var slow:=false
var away:=false
var skipped:=false
var phase:="lift"
var clock:=0.0
var index:=-1
var waiting_for_view:=false
# The first room is already moving before its first caption. A chapter
# replay starts in that room without the time spent folding the letter.
const ARRIVAL_SPAN:=1.66
const LIFT_OVERLAP:=1.83
var room_lead:=0.0
var dissolve_from:=0.0
var line:=-1
var plan:Array=[]
var words:Array=[]
var starts:Dictionary={}
var duration:=0.0
var desk:Control
var scenery:Control
var flight:Flight
var cards:Control
var current:Control
var previous:Control
var caption:Label
var fade:TextureRect
var cover:TextureRect
var controls:Control
var pace:Button
var proceed:Button
var salutation:Ink
var plain_title:Label
var prepared:Dictionary={}
var marks:Array=[]
var primed_credits:=false
var sound_mark:=0
var book:Control
var breezes:Dictionary={}
var credits_prints:Array[Texture2D]=[]
var pending_prints:Array[String]=[]
var pending_masks:Dictionary={}
var pending_stills:Dictionary={}
var done_masks:Dictionary={}
const Bitmap=preload("res://scripts/rebuild/authored_bitmap.gd")

# Each transform runs on the decoder's private image. Credits and camera
# backgrounds use different sampling limits.
static func _credit_pixels(pixels:Image)->Image:
    if pixels.get_width()>900:
        pixels.resize(900,maxi(1,roundi(900.0*pixels.get_height()/pixels.get_width())),Image.INTERPOLATE_BILINEAR)
    return null

static func _still_pixels(pixels:Image,limit:int)->Image:
    # Filter before generating the mip chain. Keep the original pixels when
    # the screen is large enough to show them.
    if limit>0 and pixels.get_width()>limit:
        pixels.resize(limit,roundi(float(limit)*pixels.get_height()/pixels.get_width()),Image.INTERPOLATE_LANCZOS)
    if pixels.get_format()==Image.FORMAT_RGB8:pixels.convert(Image.FORMAT_RGBA8)
    return null

static func _room_width(file:String,window:Vector2i)->int:
    # Three untrimmed rooms. The largest zoom is 1.18 including the pan
    # allowance. Leave an extra margin for filtering on both axes.
    if file not in [STORES+"tarot_shop.webp",STORES+"record_store.webp",DAWN]:return 0
    return maxi(1600,ceili(maxf(window.x,window.y*16.0/9.0)*1.23))

func _print_step()->void:
    if pending_prints.is_empty():return
    var path:=pending_prints.front() as String
    if not Bitmap.queued(path):
        Bitmap.prepare_image(path,false,Rect2i(),_credit_pixels)
        return
    if not Bitmap.ready_to_upload(path):return
    var pixels:=Bitmap.take_image(path,false)
    pending_prints.pop_front()
    if not pixels or pixels.is_empty():return
    var print_art:=ImageTexture.create_from_image(pixels)
    var inscription:=str(Closing.Camera.photo_metadata(path).get("caption","")).strip_edges()
    if not inscription.is_empty():print_art.set_meta("album_inscription",inscription)
    credits_prints.append(print_art)

var detaching:=false
var opening_stills:Array[String]=[]

# Keep the two opening images with this sheet. Queue them one at a time,
# never block typing and hand the same node to the player on confirmation.
func prepare_at_desk(state:Dictionary,audio)->void:
    warm_letter_score(audio)
    mouse_filter=MOUSE_FILTER_IGNORE
    opening_stills=[LOFT,PRINTS+"childhood_photo.png" if "childhood_photo" in state.evidence else SLEEP]
    _queue(LOFT)
    set_process(true)

# Read the original WAV while the desk is open. Do not play or change a
# bus here. The usual location change still owns the start and fade-in.
# The player outlives the desk if the writer changes language or cancels.
static func warm_letter_score(audio:AudioFeedback)->void:
    var player:=audio.emotional_music
    var path:=audio.EMOTIONAL_TRACK
    if player.stream!=null or player.has_meta("loading_final_score"):return
    player.set_meta("loading_final_score",true)
    var tree:=player.get_tree()
    var result:Array[AudioStreamWAV]=[null]
    var read:=func():result[0]=AudioStreamWAV.load_from_file(path)
    var job:=WorkerThreadPool.add_task(read,false,"Letter score")
    while not WorkerThreadPool.is_task_completed(job):
        await tree.process_frame
    WorkerThreadPool.wait_for_task_completion(job)
    if not is_instance_valid(player):return
    player.remove_meta("loading_final_score")
    if player.stream==null and result[0]!=null:
        player.stream=result[0]

func _process(_delta:float)->void:
    if phase=="credits" and not skipped and is_instance_valid(flight):
        var dt:=reading_delta()
        flight.advance(dt)
        # Hold both the ink and its paper still through the short dissolve.
        return
    if opening_stills.is_empty():
        set_process(false)
        return
    var file:=opening_stills[0]
    _queue(file)
    _collect(file)
    if file not in loading:opening_stills.pop_front()

func leave_desk()->void:
    detaching=true
    get_parent().remove_child(self)
    detaching=false

func _exit_tree()->void:
    if detaching:return
    for path in pending_prints:
        if Bitmap.queued(path):Bitmap.take_image(path,false)
    for path in pending_masks:
        if Bitmap.queued(path):Bitmap.take_image(path,false)
    for path in pending_stills:
        if Bitmap.queued(path):Bitmap.take_image(path)
    pending_stills.clear()
    for key in loading.keys():
        if ResourceLoader.load_threaded_get_status(key)!=ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
            ResourceLoader.load_threaded_get(key)
        loading.erase(key)
var loading:Dictionary={}

func _queue(file:String)->void:
    if file in prepared or file in loading or file.is_empty() or not ResourceLoader.exists(file):return
    if ResourceLoader.load_threaded_request(file,"Texture2D")==OK:loading[file]=true

func _collect(file:String)->void:
    if file not in loading:return
    var status:=ResourceLoader.load_threaded_get_status(file)
    if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS:return
    if status!=ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
        var image:=ResourceLoader.load_threaded_get(file) as Texture2D
        if image:prepared[file]=image
    loading.erase(file)

# paragraph, offset within the thought, painting, camera anchor,
# starting and ending lens, physical print (only when actually collected).
func _cut(n:int,offset:float,file:String,x:float,z:float,end:float,print_id:="")->void:
    var at:=float(starts[n])+offset
    var prop:=""
    var key:=print_id+"_photo"
    if key in game.campaign.journey.state.evidence:
        if print_id in ["theo","last"]:prop=PRINTS+key+".png"
        else:
            file=PRINTS+key+".png"
            # Fit the actual print, holding enough air above the hairline.
            z=1.24 if print_id in ["rae","childhood","departure"] else 1.31
            end=z+.047 if print_id in ["childhood","maya","food_truck"] else z-.041
            x=.48 if print_id=="childhood" else (.59 if print_id=="maya" else .52)
    elif print_id=="notebook" and "notebook" in game.campaign.journey.state.evidence:
        prop=BOOK
    if not prop.is_empty():
        file=TABLE
        x=.5
        z=1.33
        end=1.36
    plan.append([at,file,x,z,end,prop])

func _edit()->void:
    var locale:String="en" if game.preferences.values.language=="en" else "zh"
    words=Timeline.CUTS[locale]
    duration=Timeline.duration(locale)
    var first_length:Dictionary={}
    for row:Array in words:
        if first_length.has(row[0]):continue
        starts[row[0]]=row[1]
        first_length[row[0]]=float(row[2])-float(row[1])
    _cut(1,-starts[1],LOFT,.58,1.19,1.04)
    _cut(2,-.25,SLEEP,.46,1.04,1.10,"childhood")
    _cut(3,-.76,STREET+"residential_noon.png",.61,1.12,1.04,"departure")
    _cut(3,7.0,FILM+"desk.webp",.45,1.02,1.08)
    _cut(4,-.75,FILM+"shop.webp",.40,1.11,1.04)
    _cut(5,-1.0,FILM+"dusk.webp",.52,1.03,1.09)
    # In English the destination has its own line. Arrive at the house
    # as Anne starts to imagine an ordinary morning in either language.
    _cut(5,3.35,STREET+"community_sunset.png",.054,1.09,1.14)
    _cut(5,8.32 if locale=="en" else 6.72,MORNING,.307,1.13,1.07)
    _cut(6,-1.45,SLEEP,.45,1.0,1.04)
    _cut(7,-.68,NOON,.06,1.18,1.09,"young")
    _cut(7,6.0,PAGE,.49,1.05,1.18)
    _cut(7,15.9 if locale=="en" else 13.0,FILM+"night.webp",.52,1.05,1.10)
    _cut(8,-.83,FILM+"shop_light.webp",.39,1.34,1.28)
    _cut(9,-.8,OFFICE,.25,1.14,1.02)
    _cut(9,5.3,STREET+"residential_noon.png",.865,1.15,1.05)
    _cut(10,-1.0,STORES+"tarot_shop.webp",.52,1.08,1.18)
    _cut(11,-.9,OFFICE,.76,1.24,1.04,"last")
    _cut(12,-1.1,LOFT,.68,1.56,1.51,"notebook")
    # Rae is Grandma's partner. This memory belongs to the film even on
    # chapter replay, where the player's photo collection can be empty.
    _cut(13,-1.25,PRINTS+"rae_photo.png",.46,1.24,1.20)
    _cut(13,first_length[13],STREET+"community_sunset.png",.465,1.14,1.06,"theo")
    _cut(14,-1.2,STORES+"record_store.webp",.36,1.04,1.12)
    _cut(14,4.2,STREET+"community_night.png",.89,1.17,1.03)
    _cut(15,-.9,STREET+"community_morning.png",.243,1.18,1.05)
    _cut(16,-1.0,NOON,.46,1.1,1.18)
    _cut(16,5.0,STREET+"community_morning.png",.69,1.12,1.23,"food_truck")
    _cut(16,11.1,DAWN,.48,1.18,1.06)
    plan.back()[5]=TRUCK+"window_morning.webp"
    _cut(17,-1.2,STORES+"bookstore.webp",.41,1.05,1.09,"maya")
    _cut(17,first_length[17],Closing.NIGHT,.31,1.12,1.18)
    _cut(18,-1.42,Closing.DUSK,.609,1.28,1.0)

func _prepare(i:int)->void:
    if i>=plan.size():return
    for column in [1,5]:
        var file:String=plan[i][column]
        if file.is_empty() or prepared.has(file):continue
        # Windows updates contain the artist's original WebPs without
        # import metadata. Decode them off-thread before each cut, with
        # the same bounded lookahead used for imported textures.
        if file.ends_with(".webp") and FileAccess.file_exists(file):
            if not pending_stills.has(file):
                var width:=_room_width(file,get_window().size)
                Bitmap.prepare_image(file,true,Rect2i(),_still_pixels.bind(width))
                pending_stills[file]=true
            elif Bitmap.ready_to_upload(file):
                var pixels:=Bitmap.take_image(file)
                pending_stills.erase(file)
                if pixels!=null and not pixels.is_empty():
                    prepared[file]=ImageTexture.create_from_image(pixels)
                else:
                    push_error("Cannot read closing still "+file)
            continue
        _queue(file)
        _collect(file)

# Use the same painted sky, bird anchors, exclusion masks and motion
# as the player's walk. The film clock also holds the clouds on pause.
func _sky(file:String,tex:Texture2D)->void:
    var family:="community" if file==NOON else "residential"
    var path:=Birds.MASK_ROOT+family+"_cloud_clearance.png"
    if not FileAccess.file_exists(path):return
    if path not in done_masks:
        if path not in pending_masks:
            Bitmap.prepare_image(path,false)
            pending_masks[path]=true
            return
        if not Bitmap.ready_to_upload(path):return
        var pixels:=Bitmap.take_image(path,false)
        pending_masks.erase(path)
        if not pixels or pixels.is_empty():return
        done_masks[path]=ImageTexture.create_from_image(pixels)
    var material:=ShaderMaterial.new()
    material.shader=SKY
    material.set_shader_parameter("next_art",tex)
    material.set_shader_parameter("community_sky",family=="community")
    material.set_shader_parameter("clearance",done_masks[path])
    var period:=1 if file==NOON else (2 if file==Closing.DUSK else 0)
    Birds.apply(material,family,period,period,true)
    material.set_shader_parameter("motion_strength",.83)
    breezes[file]=material

# The first spread uses two separate paintings. Keep their cached textures
# alive until the existing notebook compositor takes ownership. In particular,
# don't synchronously open them when a new subtitle becomes visible.
const DIARY_STOCK:=[
    ROOT+"grandma_journal_20261205/paper_p01.png",
    ROOT+"grandma_journal_20261205/p01.png"]
var diary_art:Array[Texture2D]=[]
var diary_step:=0

func _prepare_diary()->void:
    if diary_step>DIARY_STOCK.size():return
    if plan[17][5]!=BOOK or not game.campaign.journey.state.flags.get("journal_clasp_released",false):
        diary_step=DIARY_STOCK.size()+1
        return
    if diary_step==DIARY_STOCK.size():
        _open_diary()

    else:
        var file:String=DIARY_STOCK[diary_step]
        _queue(file)
        _collect(file)
        if file in loading:return
        if prepared.has(file):
            diary_art.append(prepared[file])
            prepared.erase(file)
    diary_step+=1

func _open_diary()->void:
    # Reuse the read-only leaf compositor without tab, button, unlock
    # or excerpt state. No unrevealed text is rendered for a closed clasp.
    var state:Dictionary=game.campaign.journey.state
    if not state.evidence.has("notebook") or not state.flags.get("journal_clasp_released",false):return
    var reader=load("res://scripts/campaign/grandma_notebook.gd").new()
    reader._host=game
    reader.process_mode=PROCESS_MODE_DISABLED
    reader.mouse_filter=MOUSE_FILTER_IGNORE
    reader.name="ReadNotebook"
    UI.place(reader,self,SCREEN)
    reader.hide()
    var size_on_table:=Vector2(1200.0,1200.0*reader.OPEN.get_height()/reader.OPEN.get_width())
    reader._art=UI.texture(reader,"",Rect2((SCREEN.size-size_on_table)*.5,size_on_table))
    reader._leaf=Closing.layer(reader,"JournalLeafContent")
    reader.set_meta("reel_layout",true)
    await reader._render_page()
    diary_art.clear()
    reader.pivot_offset=SCREEN.get_center()
    reader.position=Vector2(0,-60)
    reader.rotation=-.038
    book=reader

# The three empty dark mounts are baked into both bedroom paintings.
# Sample the adjacent painted wall on the same surface, before opacity
# is applied. A child patch would show through during a cross-dissolve.
var loft_wall:ShaderMaterial
func _loft_wall()->ShaderMaterial:
    if loft_wall==null:
        var shader:=Shader.new()
        shader.code="""
shader_type canvas_item;
uniform float arrival = 1.0;
void fragment() {
    vec2 p=UV*vec2(2560.0,1440.0);
    bool upper = abs(p.x-768.)<40. && abs(p.y-184.)<48.;
    bool middle = abs(p.x-739.)<73. && abs(p.y-499.)<52.;
    bool lower = abs(p.x-744.)<32. && abs(p.y-601.5)<40.;
    if (upper || middle || lower) {
        COLOR.rgb=textureLod(TEXTURE,vec2(704.,557.)/vec2(2560.,1440.),0.).rgb;
    }
    // Focus first on the window ahead of the nose. Filter the incoming
    // painting as the wood leaves the frame, then resolve its own colours.
    // Keep the plane on its separate, sharp layer throughout.
    if (arrival < 1.0) {
        // Light reaches the near edge of the desk before the details of
        // the room do. Composite the two weights in one pass so that a
        // dark item (photo or phone) cannot stain the incoming wall.
        float distance_to_window = length((UV-vec2(.57,.085))*vec2(.31,.93));
        float centre = .172 + .51*min(distance_to_window,1.0);
        float room = smoothstep(centre-.156,centre+.143,arrival);
        float spill = smoothstep(0.,centre,arrival);
        float wash = .52*spill*spill*(1.-room);
        float coverage = room+wash;
        vec3 paper_light = vec3(.94,.866,.76);
        COLOR.rgb = mix(paper_light,COLOR.rgb,room/max(.00001,coverage));
        COLOR.a *= coverage;
    }
}
"""
        loft_wall=ShaderMaterial.new()
        loft_wall.shader=shader
    return loft_wall

func _change(i:int)->void:
    var row:Array=plan[i]
    if previous:previous.queue_free()
    previous=current
    current=Closing.layer(scenery,"View%d"%i)
    var tex:Texture2D=prepared.get(row[1],prepared.get(LOFT))
    if tex==null:tex=Flight.BACK
    current.set_meta("planned_texture",tex==prepared.get(row[1]))
    var photo:=Closing.photo(current,tex)
    if row[1] in [LOFT,SLEEP] or tex==prepared.get(LOFT):photo.material=_loft_wall()
    photo.size=tex.get_size()*maxf(1600.0/tex.get_width(),900.0/tex.get_height())
    photo.stretch_mode=TextureRect.STRETCH_SCALE
    photo.texture_filter=TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    if breezes.has(row[1]):
        var sky:=Closing.photo(photo,tex,Rect2(Vector2.ZERO,photo.size))
        sky.name="Tide"
        sky.stretch_mode=TextureRect.STRETCH_SCALE
        sky.material=breezes[row[1]]
    if row[1]==TABLE:photo.self_modulate=Color(.92,.87,.79)
    var prop:Texture2D=prepared.get(row[5])
    if row[1]==DAWN and prop:
        var morning:=Closing.photo(photo,prop,Rect2(Vector2.ZERO,photo.size))
        morning.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
        morning.show_behind_parent=true
    elif row[5]==BOOK and book:
        book.reparent(current,false)
        book.show()
    elif prop:
        photo.self_modulate=Color(.98,.96,.94)
        var card:=Closing.photo(current,prop,Rect2(310,64,980,622))
        card.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        card.pivot_offset=card.size*.5
        card.rotation=-.047
        var shadow:=card.duplicate() as TextureRect
        shadow.self_modulate=Color(.13,.09,.055,.32)
        shadow.position+=Vector2(3,9)
        current.add_child(shadow)
        current.move_child(shadow,1)
    for file in prepared.keys():
        # The walk reuses this exact panorama. Keep one reference through
        # the title instead of decoding and uploading it a second time.
        if file in [LOFT,Closing.NIGHT] or file in row:continue
        # A previous conversion of the same still can serve its reprise.
        # Only retain panoramas over a single intervening shot.
        var keep:=false
        var until:=plan.size() if file.begins_with(FILM) else mini(i+2,plan.size())
        for future in range(i+1,until):
            if file in plan[future]:
                keep=true
                break
        if not keep:prepared.erase(file)
    index=i
    # Sky materials own their panoramas even after prepared.erase(). The
    # outgoing photo keeps its own material until the crossfade is complete.
    for path in breezes.keys():
        if not prepared.has(path):breezes.erase(path)

const SALUTATION_DISSOLVE := 1.18

func _pan(item:Control,i:int,t:float)->void:
    var row:Array=plan[i]
    var end:float=plan[i+1][0]+1.4 if i+1<plan.size() else duration+SALUTATION_DISSOLVE
    var start:=float(row[0])-(room_lead if i==0 else 0.0)
    var u:=clampf((t-start)/(end-start),0.0,1.0)
    var frame:TextureRect=item.get_child(0)
    var print_view:=str(row[1]).begins_with(PRINTS)
    var height_bias:=.48
    if print_view:height_bias=.39 if row[1]!=PRINTS+"food_truck_photo.png" else .57
    elif row[1]==PAGE:height_bias=.98
    # Keep the original focal point while reserving lateral travel through
    # the shot. The two paintings in a dissolve advance in the same direction.
    var width_factor:=frame.size.x/1600.0
    var distance:=(end-start)*(30.0 if print_view else 48.0)
    # The photographed prints have different white borders. Pan inside
    # their image areas, without exposing a moving strip of white paper.
    var trim:=Vector2.ZERO
    if print_view:
        match str(row[1]).get_file():
            "childhood_photo.png":trim=Vector2(.081,.100)
            "departure_photo.png":trim=Vector2(.094,.083)
            "young_photo.png":trim=Vector2(.115,.108)
            "rae_photo.png":trim=Vector2(.067,.076)
            "maya_photo.png":trim=Vector2(.105,.086)
            "food_truck_photo.png":trim=Vector2(.147,.111)
        distance=minf(distance,132.0)
    var safe:=1.0-trim.x-trim.y
    var need:=(1.0+minf(distance/1600.0,.16))/safe
    var start_zoom:=maxf(float(row[3]),need/width_factor)
    var end_zoom:=maxf(float(row[4]),need/width_factor)
    var zoom:=lerpf(start_zoom,end_zoom,u)
    var margin:=minf(start_zoom,end_zoom)*frame.size.x*safe-1600.0
    # Frame both ends first. Clamping a moving focal point on every frame
    # makes a zoom suddenly change direction when it hits a print border.
    var pan:=maxf(0.0,minf(margin*.96,distance))
    var w0:=frame.size.x*start_zoom
    var w1:=frame.size.x*end_zoom
    var first:=clampf(800.0-w0*float(row[2]),1600.0-w0*(1.0-trim.y)+pan*.5,-w0*trim.x-pan*.5)
    var last:=clampf(800.0-w1*float(row[2]),1600.0-w1*(1.0-trim.y)+pan*.5,-w1*trim.x-pan*.5)
    # Follow a point on the page with a small delay, keeping the subtitle still.
    var air:=maxf(0.0,flight.seconds-Flight.CLEAR_DESK) if phase=="lift" else flight.air_seconds
    var lag:=Flight.breeze(maxf(0.0,air-.32))
    frame.scale=Vector2.ONE*zoom
    var extent:=frame.size*zoom
    var left:=1600.0-extent.x*(1.0-trim.y)
    var right:=-extent.x*trim.x
    var x:=lerpf(first+pan*.5,last-pan*.5,u)
    var y:=(900.0-extent.y)*height_bias
    # Let the wind settle as the available overscan runs out.
    x-=lag.x*.23*smoothstep(0.0,62.0,minf(x-left,right-x))
    y-=lag.y*.27*smoothstep(0.0,52.0,minf(y+extent.y-900.0,-y))
    frame.position=Vector2(clampf(x,left,right),clampf(y,900.0-extent.y,0.0))
    if frame.has_node("Tide"):frame.get_node("Tide").material.set_shader_parameter("weather_time",t)
    if item.has_node("ReadNotebook"):
        var diary:=item.get_node("ReadNotebook") as Control
        if not diary.has_meta("rest_x"):diary.set_meta("rest_x",diary.position.x)
        diary.position.x=float(diary.get_meta("rest_x"))+98.0*(.5-u)
        diary.scale=Vector2.ONE*(.80+.026*u)
    elif item.get_child_count()==3:
        for k in [1,2]:
            var prop:=item.get_child(k) as Control
            if not prop.has_meta("rest_x"):prop.set_meta("rest_x",prop.position.x)
            prop.position.x=float(prop.get_meta("rest_x"))+126.0*(.5-u)
            prop.scale=Vector2.ONE*(1.0+.034*u)

func _image(t:float)->void:
    if index+1<plan.size() and t>=plan[index+1][0]:
        _prepare(index+1)
        var incoming:Array=plan[index+1]
        # Hold the last real shot while a panorama or its prop is still decoding.
        # Keep the rest of the timeline (flight, sound, subtitles) running.
        if incoming[1] in pending_stills or incoming[1] in loading or incoming[5] in pending_stills or incoming[5] in loading:
            waiting_for_view=true
            if current:_pan(current,index,t)
            return
        dissolve_from=t if waiting_for_view else float(incoming[0])
        waiting_for_view=false
        _change(index+1)
    if index+1<plan.size() and t>=plan[index+1][0]-5.0:_prepare(index+1)
    # Start preparing the last panorama before the short night shot.
    if index==plan.size()-3 and t>=plan[index+1][0]-2.0:
        _prepare(index+2)
    if index+1<plan.size():
        var upcoming:String=plan[index+1][1]
        if upcoming in [MORNING,NOON,Closing.DUSK] and not breezes.has(upcoming) and prepared.has(upcoming):
            _sky(upcoming,prepared[upcoming])
    _pan(current,index,t)
    if previous:
        var age:float=t-dissolve_from
        var span:=1.15
        var old:String=plan[index-1][1]
        if plan[index][1] in [MORNING,DAWN,Closing.DUSK]:span=1.39
        elif plan[index][1]==TABLE:span=.8
        elif old==TABLE:span=.91
        current.modulate.a=smoothstep(0,span,age)
        if age<span:_pan(previous,index-1,t)
        else:
            previous.queue_free()
            previous=null

func _titles()->void:
    var grad:=Gradient.new()
    grad.offsets=PackedFloat32Array([0,.42,.79,1])
    grad.colors=PackedColorArray([Color("1c141400"),Color("20171b22"),Color("18131a98"),Color("170f188a")])
    var mask:=GradientTexture2D.new()
    mask.gradient=grad
    mask.width=2
    mask.height=384
    mask.fill_to=Vector2.DOWN
    fade=Closing.photo(cards,mask,Rect2(0,450,1600,450))
    fade.stretch_mode=TextureRect.STRETCH_SCALE
    caption=Closing.ink(cards,"AnnesVoice","",Rect2(128,707,1344,128),35,true)
    caption.add_theme_color_override("font_color",Color("fff9ea"))
    caption.add_theme_constant_override("line_spacing",4)
    var stock:=AtlasTexture.new()
    stock.atlas=Flight.BACK
    stock.region=Rect2(246,158,572,410)
    cover=Closing.photo(self,stock)
    move_child(cover,flight.get_index())
    cover.modulate.a=0
    salutation=Ink.new()
    salutation.name="Salutation"
    salutation.accessibility_name="Dear Somewhere,"
    UI.place(salutation,cards,Rect2(360,375,880,140))
    if salutation.prepare(true):
        salutation.signature()
    else:
        push_error("Missing pen traces for the last line.")
        plain_title=Closing.ink(cards,"SalutationText","Dear Somewhere,",Rect2(0,355,1600,180),114)
        plain_title.add_theme_color_override("font_color",Color("594338"))
        plain_title.visible_characters=0

func _subtitle(t:float)->void:
    if line+1<words.size() and t>=words[line+1][1]:
        line+=1
        caption.text=words[line][3]
        var widest:=0.0
        for fragment in caption.text.split("\n"):
            widest=maxf(widest,UI.ACTION_FONT.get_string_size(fragment,HORIZONTAL_ALIGNMENT_LEFT,-1,35).x)
        caption.add_theme_font_size_override("font_size",mini(35,floori(35.0*1328/maxf(widest,1.0))))
        caption.size=Vector2(1344,128)
    if line<0:return
    var row:Array=words[line]
    caption.modulate.a=smoothstep(row[1],row[1]+.57,t)*(1-smoothstep(row[2]-.46,row[2],t))
    fade.modulate.a=1.0-smoothstep(duration-3.68,duration-2.7,t)

func _mix(t:float)->void:
    var weight:=.66+.21*smoothstep(starts[13]-1.0,starts[13]+5.2,t)
    for id in [6,12]:
        weight-=.35*(smoothstep(starts[id]-2.8,starts[id],t)-smoothstep(starts[id+1]-.4,starts[id+1]+2.7,t))
    weight*=smoothstep(-3.6,3.0,t)*(1-smoothstep(starts[19],duration-3.2,t))
    # Leave a breath between the two familiar motifs. Their natural loops
    # and level controls stay on the original Music bus.
    var guitar:float=(smoothstep(starts[7],starts[7]+4.6,t)-smoothstep(starts[10]-4.4,starts[10],t))
    guitar+=smoothstep(starts[14]-.8,starts[14]+4,t)-smoothstep(starts[18]-3.8,starts[18],t)
    weight*=1.0-(smoothstep(starts[7]-4,starts[7],t)-smoothstep(starts[10],starts[10]+3.3,t))
    weight*=1.0-(smoothstep(starts[14]-4.8,starts[14]-.8,t)-smoothstep(starts[18],starts[18]+4.2,t))
    game.stage.set_meta("score_gain",weight)
    var coast:bool=(t>=starts[5]-.85 and t<starts[6]) or (t>=starts[8]-.8 and t<starts[9]) or t>starts[18]-1.2
    var town:bool=t>=starts[14]-.72 and t<starts[18]-1.2
    game.sound.score_beds(-24 if coast else -37,-29 if coast and t<duration-4 else -76,-74 if coast or town else -34,-32 if town else -78,guitar*.78)

func _menu()->void:
    controls=Closing.layer(self,"PauseReading")
    var paper=UI.paper_leaf(controls,Rect2(585,293,430,303))
    paper.mouse_filter=MOUSE_FILTER_STOP
    proceed=UI.paper_action(controls,game._tr("继续","Resume"),Rect2(617,323,366,70),_pause.bind(false))
    proceed.name="ResumeReading"
    pace=UI.paper_action(controls,"",Rect2(617,410,366,70),_pace)
    pace.name="ReadingPace"
    var button:=UI.paper_action(controls,game._tr("跳过动画（信已保存）","Skip animation · Letter saved"),Rect2(617,497,366,70),_skip)
    button.name="SkipFilm"
    var actions:=[proceed,pace,button]
    for i in actions.size():
        var b:Button=actions[i]
        b.focus_neighbor_top=b.get_path_to(actions[i-1])
        b.focus_neighbor_bottom=b.get_path_to(actions[(i+1)%actions.size()])
        b.focus_previous=b.focus_neighbor_top
        b.focus_next=b.focus_neighbor_bottom
        UI.fit_action(b,23)
    _update_pace()
    controls.hide()

func _update_pace()->void:
    pace.text=game._tr("恢复正常速度","Normal reading speed") if slow else game._tr("慢些读","Read more slowly")
    UI.fit_action(pace,23)

func _pace()->void:
    slow=not slow
    _update_pace()

func _pause(value:bool)->void:
    paused=value
    if value and is_instance_valid(salutation):salutation.rest()
    controls.visible=paused
    if paused:
        # Keep the lowest button above Anne's hat on the promenade.
        controls.position.y=-86.0 if phase=="credits" else 0.0
        proceed.grab_focus()
    game.sound.hold_ending(value or away)

func _skip()->void:
    skipped=true
    game.stage.set_meta("skip_closing",true)
    _pause(false)

func _notification(what:int)->void:
    if not is_instance_valid(controls):return
    if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT or what==NOTIFICATION_WM_WINDOW_FOCUS_IN:
        away=what==NOTIFICATION_WM_WINDOW_FOCUS_OUT
        if away and is_instance_valid(salutation):salutation.rest()
        game.sound.hold_ending(paused or away)

func accept_input(e:InputEvent)->bool:
    if phase=="black" or skipped or not is_instance_valid(controls) or away:return true
    if e is InputEventKey and e.pressed and not e.echo:
        if e.keycode in [KEY_ESCAPE,KEY_SPACE]:
            _pause(not paused)
            return true
        if paused and e.keycode==KEY_S:
            _skip()
            return true
    if e is InputEventMouseButton and e.pressed and not e.canceled and not e.double_click and e.button_index==MOUSE_BUTTON_LEFT and not paused and (phase!="lift" or clock>.68):
        _pause(true)
        return true
    return not paused

# The engine can report a long draw as a large process delta, then several
# very short catch-up frames. Keep the camera, paper, walker and credits on one
# clock. Don't advance a whole tenth of a second on the first frame back.
func _dt()->float:
    if paused or away:return 0.0
    var step:=get_process_delta_time()
    if phase in ["lift","memories","title","credits"] and step>Engine.time_scale/15.0:
        return minf(step,Engine.time_scale/30.0)
    return minf(step,.1)

func reading_delta()->float:
    return _dt()*(.75 if slow else 1.0)

func _launch()->void:
    for field in [desk.editor,desk.address]:
        field.release_focus()
        field.deselect()
        field.placeholder_text=""
    var tools:Array=[desk.title_label,desk.notice,desk.finish_button,desk.surface.get_node("CampaignClose"),desk.area.get_node("WritingTools")]
    if is_instance_valid(desk.recording):tools.append(desk.recording)
    var private_draft:=desk.surface.get_node_or_null("UsePrivateSheet") as Control
    if private_draft:tools.append(private_draft)
    if desk.has_node("BesideLetter"):
        for button in desk.get_node("BesideLetter").find_children("*","Button",true,false):
            if button.name!="TurnDeskPhoto":tools.append(button)
    marks=[[.77,"letter_lift"],[1.48,"letter_fold"],[2.20,"sheet_turn"],[3.07,"letter_fold"],[4.42,"letter_slide"]]
    var captured:=false
    # A late room may postpone the dissolve, never the aircraft.
    var memory_entry:=5.67
    while clock<memory_entry+LIFT_OVERLAP and not skipped:
        await get_tree().process_frame
        clock+=_dt()
        _prepare(0)
        _prepare(1)
        if not captured:
            for tool in tools:
                if is_instance_valid(tool):tool.modulate.a=1-smoothstep(0.0,.58,clock)
            if clock>=.62 and not paused and not away:
                if DisplayServer.get_name()!="headless":await RenderingServer.frame_post_draw
                if paused or away or skipped:continue
                flight.take_paper(desk)
                desk.surface.hide()
                flight.show()
                captured=true
        if captured:
            flight.pose(clock)
            # Keep the right edge of the desk in frame. The photo and
            # wood leave together, ahead of the incoming bookshelf.
            var chase:=smoothstep(4.27,6.98,clock)
            desk.pivot_offset=Vector2(1040,0)
            desk.scale=Vector2.ONE*(1.0+.253*chase)
            desk.position.x=-125.0*chase
        if sound_mark<marks.size() and clock>=marks[sound_mark][0]:
            game.sound.play(marks[sound_mark][1],-7.0)
            sound_mark+=1
        if clock>3.8:
            game.sound.score_beds(-24,-55,-37,-70)
            game.stage.set_meta("score_gain",.66*smoothstep(-3.6,3.0,minf(0.0,clock-memory_entry-LIFT_OVERLAP)))
        # Follow the nose towards the window. Bring up the actual first
        # memory beneath it, without an intermediate blank paper flash.
        if clock>=memory_entry:
            if LOFT in loading:
                memory_entry=clock
                continue
            if index<0:
                room_lead=LIFT_OVERLAP
                _image(0.0)
                scenery.pivot_offset=Vector2(140,120)
                scenery.show()
            var elapsed:=clock-memory_entry
            var arrival:=clampf(elapsed/ARRIVAL_SPAN,0.0,1.0)
            _loft_wall().set_shader_parameter("arrival",arrival)
            # Continue the same tracking move through the handover. The
            # subtitle mask follows the light, without dimming the bed twice.
            _pan(current,0,minf(elapsed-room_lead,0.0))
            fade.modulate.a=smoothstep(1.12,LIFT_OVERLAP,elapsed)
            scenery.scale=Vector2.ONE*(1.0+.095*(1.0-smoothstep(0,LIFT_OVERLAP,elapsed)))
            if arrival>=1.0:
                desk.hide()
    if skipped:return
    # The first room is already on screen. Pass the same print to the
    # third shot before releasing the desk, so the second shot never
    # needs to request that file again. The normal cut retires it.
    var third:String=plan[2][1]
    for photo:Texture2D in desk.get_meta("farewell_prints",[]):
        if photo and photo.resource_path==third:
            prepared[third]=photo
            break
    desk.queue_free()
    desk=null

func reveal_walk(seconds:float)->void:
    if not cover.visible:return
    # The moving walk is already underneath. Let the writing leave the
    # paper slightly before the paper disappears into the sunset.
    cards.modulate.a=1.0-smoothstep(0,.58,seconds)
    cover.modulate.a=1.0-smoothstep(.08,.88,seconds)
    if seconds>=.88:
        cards.hide()
        cover.hide()

# A reverse view of the observatory's Veil Nebula, under Anne's own
# question about the next stop. Same image and credit as the telescope
# (ESA/Hubble & NASA, Z. Levay, CC BY 4.0, assets/observatory_20261207/SOURCES.md).
# Keep the theatre's one camera, plane, sound clock and subtitle track.
const VEIL:="res://assets/observatory_20261207/veil_4k.jpg"
class Passage extends Control:
    var survey:Texture2D
    var field:=PackedVector3Array()
    var time:=0.0
    var still:=false
    func _ready()->void:
        name="BeyondTheLookout"
        mouse_filter=MOUSE_FILTER_IGNORE
        texture_filter=TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
        var rng:=RandomNumberGenerator.new()
        rng.seed=12775
        for i in 680:
            field.append(Vector3(rng.randf_range(-1.3,1.3),rng.randf_range(-.78,.78),rng.randf()))
    func _draw()->void:
        var u:=smoothstep(0.0,1.0,time)
        var distance:=u*(.065 if still else 1.34)
        var eye:=Vector2(746+108*u,339+53*u)
        draw_rect(Rect2(0,0,1600,900),Color("101930"))
        if survey:
            var scale_by:float=maxf(1650.0/survey.get_width(),943.0/survey.get_height())*(1.0+distance*.63)
            var extent:=survey.get_size()*scale_by
            draw_texture_rect(survey,Rect2((eye-extent*Vector2(.45+u*.06,.34+u*.05)).clamp(Vector2(1600,900)-extent,Vector2.ZERO),extent),false,Color(.60,.71,.83,.82))
        for i in field.size():
            var star:=field[i]
            var z:=fposmod(star.z-distance,1.0)
            var ray:=Vector2(star.x,star.y)*649.0
            var p:=eye+ray/(z+.08)
            if p.x<0 or p.x>1600 or p.y<0 or p.y>900:continue
            var alpha:float=(1.0-smoothstep(.67,1.0,z))*(.18+.5*(1.0-z))*(1.0-smoothstep(523,750,p.y))
            var ink:=Color(1,.92,.74,alpha) if i%5==0 else Color(.79,.9,1.0,alpha)
            var tail:=eye+ray/(z+.08+(.0 if still else .0038*sin(time*PI)))
            draw_line(tail,p+Vector2(.19,.1),ink,.68+(1.0-z)*.95,true)
            if i%13==0:draw_circle(p,2.85,Color(ink,alpha*.2))

var stars:Passage
var star_window:=Vector2.ZERO
func _passage(t:float)->void:
    if t<star_window.x-7 or not is_instance_valid(stars):return
    if t>star_window.y:
        stars.hide()
        stars.queue_free()
        stars=null
        return
    if not stars.survey and FileAccess.file_exists(VEIL):
        if not pending_stills.has(VEIL):
            Bitmap.prepare_image(VEIL,true,Rect2i(),_still_pixels.bind(1536))
            pending_stills[VEIL]=true
        elif Bitmap.ready_to_upload(VEIL):
            var pixels:=Bitmap.take_image(VEIL)
            pending_stills.erase(VEIL)
            if pixels and not pixels.is_empty():stars.survey=ImageTexture.create_from_image(pixels)
    if t<star_window.x:return
    stars.show()
    stars.time=clampf(inverse_lerp(star_window.x,star_window.y,t),0.0,1.0)
    stars.modulate.a=smoothstep(.0,.25,stars.time)*(1.0-smoothstep(.67,1.0,stars.time))
    stars.queue_redraw()

func play(owner_node,letter:Control)->void:
    game=owner_node
    desk=letter
    clip_contents=true
    mouse_filter=MOUSE_FILTER_IGNORE
    _edit()
    pending_prints=Closing.print_files(game)
    _prepare(0)
    _prepare(1)
    scenery=Closing.layer(self,"MemoryViews")
    scenery.hide()
    star_window=Vector2(starts[18]-1.28,starts[19]+.45)
    stars=Passage.new()
    stars.still=bool(game.preferences.values.get("reduced_motion",false))
    add_child(stars)
    stars.hide()
    flight=Flight.new()
    flight.name="FoldedPage"
    add_child(flight)
    flight.hide()
    cards=Closing.layer(self,"CaptionLayer")
    _titles()
    fade.modulate.a=0
    _menu()
    var replay:=desk==null
    if not replay:
        await _launch()
    else:
        cover.modulate.a=1
        while LOFT in loading and not skipped:
            _prepare(0)
            await get_tree().process_frame
    if not skipped:
        flight.depart(replay,duration,starts[18]-.65)
        flight.passage=star_window+Vector2.ONE*flight.air_seconds
        flight.frame_memories(plan)
        if index<0:_image(0)
        fade.modulate.a=1
        scenery.show()
        phase="memories"
        clock=0
        var retire_at:=2.0
        while clock<duration and not skipped:
            await get_tree().process_frame
            var dt:=reading_delta()
            clock+=dt
            flight.advance(dt)
            if clock>=retire_at:
                retire_at=INF if StreetCache.retire_for_film() else clock+.70
            if clock>starts[10]+1.7 and index<17:_prepare_diary()
            if clock>2.5:_print_step()
            if clock>=duration-8 and not primed_credits:
                Closing.prepare(get_tree())
                primed_credits=true
            _image(clock)
            _passage(clock)
            _subtitle(clock)
            _mix(clock)
            if replay:cover.modulate.a=1-smoothstep(0,.92,clock)
    if not skipped:
        phase="title"
        clock=0
        while clock<6.08 and not skipped:
            await get_tree().process_frame
            var dt:=reading_delta()
            clock+=dt
            flight.advance(dt)
            if clock<SALUTATION_DISSOLVE:_image(duration+clock)
            else:scenery.hide()
            cover.scale=Vector2.ONE*1.105
            # Settle the paper under the handwriting before the first downstroke.
            cover.position=Vector2(lerpf(-18.0,-53.0,smoothstep(0,.98,clock)),-33.0)
            cover.modulate.a=smoothstep(0,SALUTATION_DISSOLVE,clock)
            if plain_title:
                plain_title.visible_ratio=clampf((clock-1.03)/2.015,0,1)
            elif dt>0:
                salutation.write_name(clock)
            game.stage.set_meta("score_gain",.84*smoothstep(.5,5.8,clock))
    salutation.rest()
    phase="credits"
    if skipped:
        game.prepare_title_return()
        if primed_credits:Closing.cancel_preparation()
        # Fade the actual, paused frame. Do not briefly flash a second scene
        # when the user has chosen to skip both the reel and credits.
        var veil:=ColorRect.new()
        veil.color=Color.BLACK
        veil.name="ClosingBlack"
        veil.modulate.a=0
        UI.place(veil,game.stage,SCREEN)
        var gain:float=game.stage.get_meta("score_gain",0.0)
        var age:=0.0
        game.sound.score_beds(-42,-68,-80,-80)
        while age<.68:
            await get_tree().process_frame
            age+=_dt()
            veil.modulate.a=smoothstep(0,.68,age)
            game.stage.set_meta("score_gain",gain*(1-veil.modulate.a))
        if is_instance_valid(desk):desk.queue_free()
        game.stage.set_meta("closing_finished",true)
        game.stage.set_meta("closing_score",false)
        return
    game.sound.score_beds(-31,-28,-80,-80)
    _pause(false)
    prepared.clear()
    set_process(true)
    await Closing.play(game,self)
