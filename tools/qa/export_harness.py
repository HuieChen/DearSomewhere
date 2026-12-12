from pathlib import Path
import os,shutil,json,subprocess
OVERFLOW_PAUSED_REASON='12 December integrity correction: E write/read mismatches remain unresolved; retain C/D originals and use an intact explicit output root.'

def verify_overflow(target:Path,needed_bytes:int=0)->None:
    """Apply the emergency integrity correction before any QA staging writes."""
    if target.drive.upper()=='E:':raise SystemExit(OVERFLOW_PAUSED_REASON)
    if shutil.disk_usage(target.anchor).free<needed_bytes+2*1024**3:
        raise SystemExit('The selected intact disk lacks room for QA staging.')


def qa_root(task:str,explicit:str|None=None)->Path:
    if explicit:
        result=Path(explicit).resolve();verify_overflow(result);return result
    # The later emergency correction suspends automatic E routing. Small QA on
    # D uses hard links to its verified original pack; do not duplicate big packs.
    if shutil.disk_usage('D:/').free<2*1024**3:
        raise SystemExit('D lacks room for QA; choose an intact explicit output root. '+OVERFLOW_PAUSED_REASON)
    return Path('D:/CodexDeliveries/QA-FrameRoot-1212')


def serial_slot(verified_managers:list[int]|None=None)->list[dict]:
    """Only an explicitly verified, argument-free Project Manager may be ignored."""
    command="@(Get-CimInstance Win32_Process | Where-Object { $_.Name -like 'Godot*' -or $_.Name -like 'DearSomewhere*' } | Select-Object ProcessId,Name,CreationDate,ExecutablePath,CommandLine) | ConvertTo-Json -Compress"
    raw=subprocess.check_output(['powershell.exe','-NoProfile','-Command',command],text=True,encoding='utf-8',errors='replace').strip()
    found=json.loads(raw) if raw else []
    if isinstance(found,dict):found=[found]
    ignored=[];busy=[]
    for row in found:
        if row['ProcessId'] in (verified_managers or []):
            executable=str(row.get('ExecutablePath') or '').strip()
            command_line=str(row.get('CommandLine') or '').strip().strip('"').strip()
            if executable and command_line.casefold()==executable.casefold() and row['Name'].lower().startswith('godot'):
                row['reason']='Operator verified this same PID as the idle Godot Project Manager; no runtime arguments'
                ignored.append(row);continue
            raise SystemExit('The declared Project Manager PID now has runtime arguments; slot remains occupied.')
        busy.append(row)
    if busy:raise SystemExit('Serial test slot occupied: '+json.dumps([{'pid':v['ProcessId'],'name':v['Name']} for v in busy]))
    return ignored


def stage(pack:Path,output:Path)->Path:
    """Keep the delivered EXE/PCK intact; add only a local QA autoload."""
    verify_overflow(output,0 if pack.drive.lower()==output.drive.lower() else pack.stat().st_size)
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
