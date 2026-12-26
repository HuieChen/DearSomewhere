extends SceneTree
## Two button events can arrive in the same frame without an intervening
## motion. Use the real page controls and viewport, including at reduced scale.
const Register = preload("res://scripts/puzzles/register.gd")
const Repair = preload("res://scripts/puzzles/repair.gd")
var page
var en := false
var checks := 0
var failures: Array[String] = []
var saving := true
var saved: Array[Dictionary] = []
var sounds: Array[String] = []

func _initialize() -> void:
    en = "--english" in OS.get_cmdline_user_args()
    run.call_deferred()

func check(ok: bool, comment: String) -> void:
    checks += 1
    if not ok:
        failures.append(comment)
        print("MISSED ", comment)

func store_leaf(state: Dictionary, _won: bool) -> bool:
    if saving: saved.append(state)
    return saving

func mount(script, seed: Dictionary = {}) -> void:
    if is_instance_valid(page):
        page.queue_free()
        await process_frame
    saved.clear()
    sounds.clear()
    page = script.new()
    root.add_child(page)
    page.position = Vector2(70, 104)
    page.size = Vector2(1400, 610)
    page.scale = Vector2(.91, .91)
    page.setup(seed, en, store_leaf, func(s):sounds.append(s))
    await process_frame
    await process_frame

func point(key: String) -> Vector2:
    var i: int = page._index(key)
    if i < 0:
        check(false, "missing " + key)
        return Vector2.ZERO
    var p: Vector2 = page._hits[i].rect.get_center()
    check(page.target(p) == key, "hit " + key)
    return p

func button(at: Vector2, down: bool, cancel := false, which := MOUSE_BUTTON_LEFT) -> void:
    var e := InputEventMouseButton.new()
    e.position = page.get_global_transform_with_canvas() * at
    e.button_index = which
    e.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
    e.pressed = down
    e.canceled = cancel
    root.push_input(e, true)

func motion(at: Vector2, pressed := true) -> void:
    var e := InputEventMouseMotion.new()
    e.position = page.get_global_transform_with_canvas() * at
    e.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
    root.push_input(e, true)

func sweep(a: Vector2, b: Vector2) -> void:
    button(a, true)
    button(b, false)
    check(page.held == "" and not page._dragging, "hand is free")

func run() -> void:
    await mount(Register)
    for i in 2:
        var bay:Rect2=Register.POCKETS[i]
        var origin:Vector2=Register.TRAY_ORIGIN
        check(page.target(origin+Register.LABELS[i])=="tray"+str(i),"number and compartment agree")
        for dx in [40,176,316]:
            check(page.target(origin+bay.position+Vector2(dx,75))=="tray"+str(i),"the entire painted bay receives mail")
    check(page.target(Register.TRAY_ORIGIN+Vector2(180,-5))=="","desk between mail and wood is clear")
    check(page.target(Register.TRAY_ORIGIN+Vector2(180,373))=="","shadow is outside the tray")
    var a: Vector2 = page.START + Vector2(140, 100)
    var b: Vector2 = a + Vector2(170, 212) - page.START
    check(page.target(a) == "card", "grab on yellow stock")
    button(a, true)
    motion(a.lerp(b, .5))
    motion(b, false)
    check(page.held == "" and page._down == "" and page._pos() == page.START, "missed release clears the preview")
    button(b, false)
    check(saved.is_empty() and not page._aligned(), "a stale up cannot place or save the sheet")
    sounds.clear()
    button(a, true)
    motion(a.lerp(b, .69))
    await process_frame
    check(not page._aligned() and saved.is_empty(), "preview alone does not solve or save")
    button(b, false)
    check(page._aligned() and not page._ready_word(), "use release position even when the previous motion ended early")
    check(saved.size() == 1 and sounds.count("paper") == 1, "one transition to dragging and a single write")
    page.undo_one()
    await process_frame
    check(page.d.is_empty() and page._pos().is_equal_approx(page.START), "undo restores original paper")
    sweep(a, b)
    check(page._aligned(), "paper lands with no intermediate position")
    await process_frame
    sweep(point("row1"), point("row1"))
    check(page._ready_word(), "lookup after the short gesture")
    await process_frame
    var count_before := saved.size()
    button(b, true)
    motion(b + Vector2(75, 6))
    button(b + Vector2(7, 1), false)
    check(page._ready_word() and page.d.get("row",-1) == 1, "a nudge landing on the same letters keeps the lookup")
    check(saved.size()==count_before, "same landing adds no extra write or undo step")
    sweep(b, a)
    check(not page.d.has("word") and not page.d.has("row"), "moving to a different reading clears the old lookup")
    page.undo_one()
    check(page._ready_word() and page.d.get("row",-1)==1, "one undo restores both letters and row")
    await process_frame
    var label_74:Vector2=Register.TRAY_ORIGIN+Register.LABELS[0]
    var label_47:Vector2=Register.TRAY_ORIGIN+Register.LABELS[1]
    sweep(point("mail"),label_74)
    check(not page.d.get("mail_route_verified",false) and page._ready_word(),"a wrong label retains the reading")
    await process_frame
    var retry:Dictionary=page.d.duplicate(true)
    sweep(point("mail"), point("tray1"))
    check(page.d.get("mail_route_verified", false), "place in the correct tray")
    await mount(Register,retry)
    sweep(point("mail"),label_47)
    check(page.d.get("mail_route_verified",false),"drop on the paper number after reopening")
    await process_frame
    await process_frame
    check(page.target(label_47)=="" and page.target(label_74)=="","no active corners on filed mail")

    await mount(Register)
    button(a, true)
    motion(a.lerp(b, .85))
    button(b, false, true)
    check(saved.is_empty() and not page._moving.is_finite(), "cancel discards preview")
    button(a, true)
    motion(b)
    button(b, true, false, MOUSE_BUTTON_RIGHT)
    button(b, false)
    check(saved.is_empty() and page.held == "", "right cancel followed by late release")
    button(a, true)
    motion(b)
    page.release_focus()
    button(b, false)
    check(saved.is_empty(), "loss of focus does not commit")
    saving = false
    sweep(a, b)
    check(page.d.is_empty() and saved.is_empty() and not page._moving.is_finite(), "failed write restores yellow card")
    saving = true
    sweep(a, a + Vector2(2, 1))
    check(page.d.get("selected",false) and not page.d.has("pattern"), "a tiny tremor still selects")
    sweep(point("copy"), point("row1"))
    check(not page.d.has("row"), "button cannot be dragged to a different control")

    await mount(Repair)
    sweep(point("tongs"), point("scrap"))
    check(page.d.get("clean", false), "pick up flake with tweezers")
    sweep(point("blot"),point("corner"))
    check(not page.d.get("dry",false) and page.d.get("tool","")=="blot", "short blot still needs pressure or a tap")
    var stain:Vector2=page._stain_at()
    sweep(stain,stain+Vector2(12,4))
    check(page.d.get("dry",false),"a shaky tap still blots with the selected tool")
    await process_frame
    sweep(point("peak"),point("peak_gap"))
    check(page._mask()==0 and page._turned(1),"upside-down print stays loose")
    button(point("turn"),true)
    button(point("turn"),false)
    await create_timer(.27).timeout
    check(not page._turned(1),"turn button rotates the loose fragment")
    var a2:Vector2=point("peak")
    var to_peak:Vector2=point("peak_gap")
    button(a2,true)
    motion(to_peak)
    check(page._at_join(1,to_peak) and page._mask()==0,"nearby seam previews before committing")
    motion(to_peak+Vector2(0,100))
    check(not page._at_join(1,page.pointer) and page._mask()==0,"leaving the edge lifts the paper again")
    motion(to_peak)
    button(to_peak,true,false,MOUSE_BUTTON_RIGHT)
    button(to_peak,false)
    check(page._mask()==0,"a cancelled upper piece is still loose")
    sweep(a2,to_peak)
    check(page._mask()==2 and sounds.back()=="snap","a quick upper tear fits on release")
    await process_frame
    sweep(point("margin"),point("gap"))
    check(page._mask()==2,"wrong drop keeps the top")
    sweep(point("margin"),point("margin_gap"))
    check(page._mask()==6,"lower edge seated")
    await process_frame
    sweep(point("corner"),Vector2(640,284))
    check(page._mask()==6,"a sheet hanging over the board does not snap into place")
    sweep(point("corner"),point("gap"))
    check(page.d.get("joined",false),"a fast final drag joins the three scraps")
    await process_frame
    for join:Vector2 in [Repair.TEAR[4],Repair.UPPER[14],Repair.LOWER[15],Repair.TEAR[30]]:
        check(page.target(Repair.BASE+join*Repair.Z)=="gap","any tear accepts tape")
    check(page.target(Repair.BASE+Vector2(78,84)*Repair.Z)=="","intact paper is not a seam")
    var offset:=Vector2(-61,0)
    var seam:Vector2=Repair.BASE+Repair.TEAR[4]*Repair.Z
    sweep(page._tool_rect(2).get_center()+offset,seam+offset)
    check(page.d.get("fixed",false),"edge grip tapes the seam under the roll")
    await mount(Repair)
    var at:Vector2=page._stain_at()+offset
    button(page._tool_rect(0).get_center()+offset,true)
    motion(at)
    await create_timer(.65).timeout
    button(at,false)
    check(page.d.get("dry",false),"edge grip blots the mark under the centre")
    page.queue_free()
    await process_frame
    print("FOLIO_RELEASE checks=", checks, " failures=", failures)
    quit(0 if failures.is_empty() else 1)
