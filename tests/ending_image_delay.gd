extends RefCounted

# Keep timing deterministic without changing the gameplay loader.
class DelayedShot extends "res://scripts/campaign/ending_reel.gd":
    var pans := 0
    func _prepare(_i:int)->void:
        pass
    func _pan(item:Control,_i:int,_t:float)->void:
        assert(item != null)
        pans+=1
    func _change(i:int)->void:
        previous=current
        current=Control.new()
        add_child(current)
        index=i

static func check_timing() -> bool:
    var reel := DelayedShot.new()
    reel.plan=[[0.0,"first",0,0,0,""],[1.0,"second",0,0,0,"prop"]]
    reel.loading["first"]=true
    reel._image(0.0)
    var safe:bool=reel.index==-1 and reel.pans==0
    reel.loading.clear()
    reel._image(.1)
    var first:=reel.current
    reel.loading["second"]=true
    reel._image(1.25)
    safe=safe and reel.index==0 and reel.current==first and reel.pans>=2
    reel.loading.clear()
    reel.loading["prop"]=true
    reel._image(1.75)
    safe=safe and reel.index==0 and reel.current==first
    reel.loading.clear()
    reel._image(2.0)
    safe=safe and reel.index==1 and reel.previous==first and is_zero_approx(reel.current.modulate.a)
    reel._image(2.575)
    safe=safe and absf(reel.current.modulate.a-.5)<.001
    reel.free()
    return safe
