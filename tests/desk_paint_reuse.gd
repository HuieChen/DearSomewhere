extends SceneTree
## Compare every prepared layer with the pixels used by the on-demand path.
const Raw=preload("res://scripts/rebuild/raw_art.gd")
const Bitmap=preload("res://scripts/rebuild/authored_bitmap.gd")
const Mail=preload("res://scripts/campaign/campaign_art.gd")
const Props=preload("res://scripts/campaign/desk_props.gd")
const Cards=preload("res://scripts/campaign/postal_reconciliation_rules.gd")
const Cuts=preload("res://modules/restaurant/assets/cut_state_library.gd")
const PRODUCE := ["carrot","mushroom","zucchini","potato","onion"]
var failures:Array[String]=[]
var checks:=0

func _initialize()->void:
    run.call_deferred()

func same(label:String,expected:Image,texture:Texture2D)->void:
    checks+=1
    var readback:=texture.get_image()
    if readback==null or readback.get_size()!=expected.get_size() or readback.get_data()!=expected.get_data():
        failures.append(label)
        push_error(label)

func run()->void:
    for i:int in Mail.LETTER_LAYERS.size():
        var until:=Time.get_ticks_msec()+3000
        while not Mail.prepare_layer(i) and Time.get_ticks_msec()<until:await process_frame
        var layer:String=Mail.LETTER_LAYERS[i]
        var location:=str(Mail.get_binding(layer))
        same(layer,Raw.read(location),Mail.texture(layer))
    for day:int in [2,4]:
        var count:=Cards.INITIAL.size() if day==2 else 2
        for i:int in count:
            var until:=Time.get_ticks_msec()+3000
            while not Props.prepare_one(day,i) and Time.get_ticks_msec()<until:await process_frame
            var path:=Props.ROOT+"objects.png" if i==0 else Props.TABLE
            var texture:Texture2D
            if day==2:
                var code:String=Cards.INITIAL[i]
                if code.is_empty():continue
                path=Props.ROOT+("Cups0" if code.begins_with("c") else "Pents0")+code.substr(1)+".png"
                texture=Props.card(code).atlas
            else:
                texture=Props.radio().atlas if i==0 else Props.table()
            var image:=Raw.read(path)
            Bitmap.prepare_mipmaps(image)
            if day==2:
                var full_size:=image.get_size()
                if Vector2i(texture.get_size())!=full_size:
                    failures.append(path+" changed the card border")
                # Compare every retained mip to the original source chain.
                var levels:=Props._card_levels()
                for level in levels:image.shrink_x2()
                if image.get_height()<320:failures.append(path+" lacks hover detail")
            same(path,image,texture)
    for id:String in PRODUCE:
        var deadline:=Time.get_ticks_msec()+3000
        while not Cuts.prepare_slice(id) and Time.get_ticks_msec()<deadline:await process_frame
        Cuts.finish_slice_load()
        var row:Array=Cuts.ROWS[id]
        var sheet:Texture2D=load(Cuts.SHEETS[row[0]])
        var pixels:=sheet.get_image()
        for column:int in 6:
            var box:Array=Cuts.BOUNDS[row[0]*4+row[1]][column]
            var cut:=pixels.get_region(Rect2i(box[0]-2,box[1]-2,box[2]+4,box[3]+4))
            same(id+str(column),cut,Cuts.texture(id,"slice" if column<3 else "dice",column%3))
    Bitmap.finish_pending()
    print("MATCHED_LAYERS ",checks," failures=",failures)
    quit(0 if failures.is_empty() and checks==42 else 1)
