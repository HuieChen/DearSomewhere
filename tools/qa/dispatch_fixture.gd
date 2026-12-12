extends SceneTree
## Explicit SDK-host route; never labelled as the delivered EXE.
func _initialize()->void:
    install.call_deferred()
func install()->void:
    var patch:=OS.get_environment("BOOK_TASK_PATCH")
    if not patch.is_empty() and not ProjectSettings.load_resource_pack(patch,true):
        push_error("Unable to mount the acceptance source overlay")
        quit(6);return
    var fixture:=load(OS.get_environment("DEAR_TEST_SCRIPT")) as Script
    if fixture==null or not fixture.can_instantiate():
        push_error("Acceptance fixture did not compile")
        quit(2);return
    call_deferred("_initialize")
    set_script(fixture)
