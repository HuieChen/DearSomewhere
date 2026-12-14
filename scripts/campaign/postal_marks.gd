extends RefCounted
## Vector motifs adapted from Lucide (ISC/MIT), see third_party/lucide-postage.
const CARTON=preload("res://scripts/campaign/gift_parcel.gd")
const DESIGNS={
    "returned_mayor": "<svg width=\"96\" height=\"96\" viewBox=\"0 0 96 96\" xmlns=\"http://www.w3.org/2000/svg\"><rect x=\"3\" y=\"3\" width=\"90\" height=\"90\" rx=\"3\" fill=\"#f9cbb3\" stroke=\"#f9cbb3\" stroke-width=\"6\" stroke-dasharray=\"6 4\"/><circle cx=\"48\" cy=\"48\" r=\"40\" fill=\"#ffedd2\"/><path d=\"M41 73 Q43 66 48 71 Q56 65 56 73 L48 80Z\" fill=\"#b44d50\"/><g fill=\"none\" stroke=\"#b44d50\" stroke-width=\"2.05\" stroke-linecap=\"round\" stroke-linejoin=\"round\" transform=\"translate(20 16) scale(2.4)\">  <path d=\"M11.25 16.25h1.5L12 17z\" />  <path d=\"M16 14v.5\" />  <path d=\"M4.42 11.247A13.2 13.2 0 0 0 4 14.556C4 18.728 7.582 21 12 21s8-2.272 8-6.444a11.7 11.7 0 0 0-.493-3.309\" />  <path d=\"M8 14v.5\" />  <path d=\"M8.5 8.5c-.384 1.05-1.083 2.028-2.344 2.5-1.931.722-3.576-.297-3.656-1-.113-.994 1.177-6.53 4-7 1.923-.321 3.651.845 3.651 2.235A7.5 7.5 0 0 1 14 5.277c0-1.39 1.844-2.598 3.767-2.277 2.823.47 4.113 6.006 4 7-.08.703-1.725 1.722-3.656 1-1.261-.472-1.855-1.45-2.239-2.5\" /></g></svg>",
    "portfolio": "<svg width=\"96\" height=\"96\" viewBox=\"0 0 96 96\" xmlns=\"http://www.w3.org/2000/svg\"><rect x=\"3\" y=\"3\" width=\"90\" height=\"90\" rx=\"3\" fill=\"#9bcfc3\" stroke=\"#9bcfc3\" stroke-width=\"6\" stroke-dasharray=\"6 4\"/><rect x=\"8\" y=\"8\" width=\"80\" height=\"80\" rx=\"3\" fill=\"#fff0be\"/><circle cx=\"71\" cy=\"26\" r=\"11\" fill=\"#ed994a\"/><g fill=\"none\" stroke=\"#296670\" stroke-width=\"2.05\" stroke-linecap=\"round\" stroke-linejoin=\"round\" transform=\"translate(20 19) scale(2.35)\">  <path d=\"M12 22a1 1 0 0 1 0-20 10 9 0 0 1 10 9 5 5 0 0 1-5 5h-2.25a1.75 1.75 0 0 0-1.4 2.8l.3.4a1.75 1.75 0 0 1-1.4 2.8z\" />  <circle cx=\"13.5\" cy=\"6.5\" r=\".5\" fill=\"#296670\" />  <circle cx=\"17.5\" cy=\"10.5\" r=\".5\" fill=\"#296670\" />  <circle cx=\"6.5\" cy=\"12.5\" r=\".5\" fill=\"#296670\" />  <circle cx=\"8.5\" cy=\"7.5\" r=\".5\" fill=\"#296670\" /></g></svg>",
    "maya_private": "<svg width=\"96\" height=\"96\" viewBox=\"0 0 96 96\" xmlns=\"http://www.w3.org/2000/svg\"><rect x=\"3\" y=\"3\" width=\"90\" height=\"90\" rx=\"3\" fill=\"#c0ce7d\" stroke=\"#c0ce7d\" stroke-width=\"6\" stroke-dasharray=\"6 4\"/><path d=\"M10 84V43Q10 9 48 9Q86 9 86 43V84Z\" fill=\"#fff5dc\"/><path d=\"M45 72v13l5-5 4 5V72\" fill=\"#c46732\"/><g fill=\"none\" stroke=\"#305640\" stroke-width=\"2.05\" stroke-linecap=\"round\" stroke-linejoin=\"round\" transform=\"translate(20 19) scale(2.35)\">  <path d=\"M12 5v16\" />  <path d=\"M20.001 19A2 2 0 0 0 22 17V5a2 2 0 0 0-1.999-2L16 3.002A5 5 0 0 0 12 5a5 5 0 0 0-4-2H4a2 2 0 0 0-2 2v12a2 2 0 0 0 1.999 2H8a5 5 0 0 1 4 2 5 5 0 0 1 4-2z\" /></g></svg>",
    "dog_gift": "<svg width=\"96\" height=\"96\" viewBox=\"0 0 96 96\" xmlns=\"http://www.w3.org/2000/svg\"><path d=\"M1 26L23 1H95V95H23L1 70Z\" fill=\"#d5aa67\"/><path d=\"M6 28L27 8H88V88H27L6 68Z\" fill=\"#fff1c8\"/><circle cx=\"17\" cy=\"48\" r=\"5\" fill=\"#986b3d\"/><g fill=\"none\" stroke=\"#81512c\" stroke-width=\"2.05\" stroke-linecap=\"round\" stroke-linejoin=\"round\" transform=\"translate(33 15) scale(1.92 2.75)\">  <path d=\"M17 10c.7-.7 1.69 0 2.5 0a2.5 2.5 0 1 0 0-5 .5.5 0 0 1-.5-.5 2.5 2.5 0 1 0-5 0c0 .81.7 1.8 0 2.5l-7 7c-.7.7-1.69 0-2.5 0a2.5 2.5 0 0 0 0 5c.28 0 .5.22.5.5a2.5 2.5 0 1 0 5 0c0-.81-.7-1.8 0-2.5Z\" /></g></svg>",
    "cover_letter": "<svg width=\"96\" height=\"96\" viewBox=\"0 0 96 96\" xmlns=\"http://www.w3.org/2000/svg\"><rect x=\"3\" y=\"3\" width=\"90\" height=\"90\" rx=\"3\" fill=\"#bea2b9\" stroke=\"#bea2b9\" stroke-width=\"6\" stroke-dasharray=\"6 4\"/><path d=\"M48 4L92 48 48 92 4 48Z\" fill=\"#fff2d9\"/><path d=\"M12 18H28 M12 24H21 M68 78H84 M75 72H84\" stroke=\"#584267\" stroke-width=\"2\"/><g fill=\"none\" stroke=\"#584267\" stroke-width=\"2.05\" stroke-linecap=\"round\" stroke-linejoin=\"round\" transform=\"translate(20 19) scale(2.35)\">  <path d=\"M14.086 18.412A2 2 0 0 1 12.67 19H5v-7.672a2 2 0 0 1 .586-1.414L11.75 3.75a6 6 0 1 1 8.49 8.49z\" />  <path d=\"M16 8 2 22\" />  <path d=\"M17.488 15H9\" /></g></svg>"
}
static var cache:Dictionary={}

static func print_mark(parent:Control,kind:String,points:PackedVector2Array)->Polygon2D:
    if not cache.has(kind):
        var image:=Image.new()
        if image.load_svg_from_string(DESIGNS[kind],2.0)!=OK:
            push_error("Postage art failed: "+kind)
            return null
        image.generate_mipmaps()
        cache[kind]=ImageTexture.create_from_image(image)
    var print_mark_node:=Polygon2D.new()
    print_mark_node.name="Postage_"+kind
    print_mark_node.texture=cache[kind]
    print_mark_node.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    print_mark_node.uv=corners(Rect2(Vector2.ZERO,print_mark_node.texture.get_size()))
    print_mark_node.polygon=points
    parent.add_child(print_mark_node)
    return print_mark_node

static func corners(r:Rect2)->PackedVector2Array:
    return [r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)]

static func on_carton(area:Vector2,wide:bool)->PackedVector2Array:
    var fit:=minf(area.x/CARTON.DESIGN.x,area.y/CARTON.DESIGN.y)
    var offset:=(area-CARTON.DESIGN*fit)*.5
    var quad:=PackedVector2Array()
    var face:=CARTON.RIGHT_FACE
    for uv:Vector2 in corners(Rect2(.12,.26,.76,.54) if wide else Rect2(.30,.15,.49,.63)):
        var high:Vector2=face[0].lerp(face[1],uv.x)
        var low:Vector2=face[3].lerp(face[2],uv.x)
        quad.append(offset+high.lerp(low,uv.y)*fit)
    return quad

static func on_paper(paper:Rect2,center_y:float)->PackedVector2Array:
    var h:=minf(paper.size.x*.159,paper.size.y*.30)
    var center:=paper.position+paper.size*Vector2(.795,center_y)
    return corners(Rect2(center-Vector2.ONE*h*.5,Vector2.ONE*h))
