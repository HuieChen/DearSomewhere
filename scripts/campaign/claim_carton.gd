extends RefCounted
## The station crate reuses the actual gift packing tray, including its front
## lip. Only the shipping labels are new. The customer's package stays sealed.
const Stock=preload("res://scripts/campaign/gift_parcel.gd")
const Book=preload("res://scripts/campaign/claim_book.gd")
const UI=preload("res://scripts/ui/paper_ui.gd")
const Hand=preload("res://scripts/campaign/envelope_trace.gd").HAND

static func tray(surface:Control)->void:
    var box:=Control.new()
    box.name="WestB17"
    box.mouse_filter=Control.MOUSE_FILTER_IGNORE
    UI.place(box,surface,Rect2(83,601,1034,206))
    Stock.packing_tray(box)
    Stock.packing_front(box)

static func parcel(face:Control,id:String,lang:int)->void:
    var wrap:=Control.new()
    wrap.name="Parcel"
    wrap.mouse_filter=Control.MOUSE_FILTER_IGNORE
    UI.place(wrap,face,Rect2(8,8,face.size.x-16,face.size.y-16))
    Stock.packing_lid(wrap)
    Stock.swatch(wrap,Rect2(31,0,34,wrap.size.y-10),Stock.BAND)
    Stock.swatch(wrap,Rect2(31,wrap.size.y-11,34,11),Stock.SIDE)
    var slip:=UI.paper_leaf(wrap,Rect2(82,13,wrap.size.x-98,wrap.size.y-39))
    var no:=UI.label(slip,"№ "+Book.TICKETS[id],Rect2(14,4,slip.size.x-24,34),21,Color("674d32"))
    var recipient:=UI.label(slip,Book.ADDRESS[id],Rect2(14,39,slip.size.x-25,35),25,Color("4b3328"))
    recipient.add_theme_font_override("font",Hand)
    var sender:String=Book.CELLS.radio[Book.RETURNED[id]][2][lang]
    var office:=UI.label(slip,sender,Rect2(14,76,slip.size.x-22,32),19,Color("34635a"))
    for line:Label in [recipient,office,no]:line.mouse_filter=Control.MOUSE_FILTER_IGNORE
    var crease:=ColorRect.new()
    crease.color=Color("986e4655")
    crease.mouse_filter=Control.MOUSE_FILTER_IGNORE
    UI.place(crease,slip,Rect2(14,39,slip.size.x-28,1.5))
