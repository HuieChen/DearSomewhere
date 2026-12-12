from pathlib import Path
import os,shutil

def stage(pack:Path,output:Path)->Path:
    """Keep the delivered EXE/PCK intact; add only a local QA autoload."""
    runtime=output/'runtime';runtime.mkdir()
    for name in ['DearSomewhere.exe','DearSomewhere.pck']:
        if pack.drive.lower()==runtime.drive.lower():os.link(pack.parent/name,runtime/name)
        else:shutil.copyfile(pack.parent/name,runtime/name)
    config=pack.parent/'override.cfg'
    original=config.read_text(encoding='utf-8-sig') if config.exists() else ''
    if '[autoload]' in original:raise RuntimeError('Review existing autoload overrides before staging')
    (runtime/'override.cfg').write_text(original+'\n[autoload]\nResponseAcceptance="*res://response_acceptance.gd"\n',encoding='utf8')
    (runtime/'response_acceptance.gd').write_text('''extends Node
func _ready()->void:install.call_deferred()
func install()->void:
    var tree:=get_tree()
    var output:=OS.get_environment("RESPONSE_QA_OUT")
    FileAccess.open(output+"/autoload-started.txt",FileAccess.WRITE).store_string(str(Time.get_ticks_usec()))
    var deadline:=Time.get_ticks_msec()+20000
    while tree.current_scene==null and Time.get_ticks_msec()<deadline:await tree.process_frame
    var previous:=tree.current_scene
    if is_instance_valid(previous):
        var sound=previous.get("sound")
        if is_instance_valid(sound):
            sound.shutdown()
            var retiring:=Time.get_ticks_msec()+1500
            while sound.has_pending_playbacks() and Time.get_ticks_msec()<retiring:await tree.process_frame
        tree.current_scene=null
        previous.queue_free()
        await tree.process_frame
        await tree.process_frame
    var fixture:=load(OS.get_environment("DEAR_TEST_SCRIPT")) as Script
    if fixture==null or not fixture.can_instantiate():
        FileAccess.open(output+"/autoload-error.txt",FileAccess.WRITE).store_string("Fixture did not compile")
        tree.quit(2);return
    tree.set_script(fixture)
    tree.call_deferred("_initialize")
''',encoding='utf8')
    return runtime/'DearSomewhere.exe'
