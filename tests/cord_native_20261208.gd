extends "res://tests/first_letter_seal_input.gd"
## Stop synthetic input at the verified real opening / handover mouse step.
func unwind_cord(_seal:Control)->void:
    root.unfocusable=false
    root.position=Vector2i(120,90)
    root.title="Dear Somewhere - cord rebuilt mouse QA"
    print("OS_MOUSE_READY ",evidence)
    var last_handling:=""
    var last_state:=""
    while is_instance_valid(host):
        var j=host.campaign.journey
        var seal:=node("FirstLetterSeal")
        var state:Dictionary={"token":j.token(),"handling":j.work("grandmother").get("answer",{}).get("handling","sealed")}
        if seal!=null:
            state.merge({"tip":[seal.end_point.x,seal.end_point.y],"paid":seal.unwound,"pulling":seal.pulling,"armed":seal.armed,"opening":seal.opening})
        var text:=JSON.stringify(state)
        if text!=last_state:
            last_state=text
            var file:=FileAccess.open(evidence+"native-state.json",FileAccess.WRITE);file.store_string(text);file.close()
            print("OS_MOUSE_STATE ",text)
        if state.handling!=last_handling:
            last_handling=state.handling
            await RenderingServer.frame_post_draw
            root.get_texture().get_image().save_png(evidence+"phase-"+last_handling+".png")
        await create_timer(.08).timeout
