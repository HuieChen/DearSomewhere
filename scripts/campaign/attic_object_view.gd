extends Control
## All ways of putting down an inspected attic object share one saved result.
var controller:Node
var object_index:int
var night:int
var returning:=false

func request_close()->void:
    if returning or not is_instance_valid(controller) or controller.host.modal!=self:return
    if not controller.journey.inspect_attic(object_index,night):
        controller.host._show_save_problem(controller.localized_error(controller.journey.last_error))
        return
    returning=true
    controller.host.sound.play("paper")
    _put_away.call_deferred()

func _put_away()->void:
    if is_instance_valid(controller) and controller.host.modal==self:
        controller.host._close()
