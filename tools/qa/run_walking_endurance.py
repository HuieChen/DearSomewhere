from pathlib import Path
import argparse,ctypes,hashlib,json,os,subprocess,time
from ctypes import wintypes
from export_harness import stage,qa_root
p=argparse.ArgumentParser()
p.add_argument('--pack',required=True);p.add_argument('--name',required=True)
p.add_argument('--output-root');p.add_argument('--seconds',type=float,default=3600);p.add_argument('--overlay')
p.add_argument('--script',default='tests/walking_endurance_20261212.gd')
p.add_argument('--engine-host',action='store_true')
p.add_argument('--pointer-only',action='store_true',help='Background pointer movement; foreground keyboard is accepted separately')
args=p.parse_args();repo=Path.cwd();pack=Path(args.pack).resolve()
q=qa_root('walking-endurance',args.output_root)/args.name
q.mkdir(parents=True,exist_ok=False)
env=os.environ.copy()
for key in ['APPDATA','LOCALAPPDATA']:
 d=q/key;d.mkdir();env[key]=str(d)
env['DEAR_TEST_SCRIPT']=str((repo/args.script).resolve())
env['RESPONSE_QA_OUT']=str(q)
if args.overlay:env['BOOK_TASK_PATCH']=str(Path(args.overlay).resolve())
else:env.pop('BOOK_TASK_PATCH',None)
executable=pack.parent/'DearSomewhere.exe'
if not executable.is_file():raise SystemExit('The matching delivered EXE is required')
staged_executable=Path('D:/Godot_v4.7.2-stable_win64.exe') if args.engine_host else stage(pack,q)
bootstrap=['--main-pack',str(pack),'--script','D:/Codex-build-cache/Dear-Locale-1208/dispatch.gd'] if args.engine_host else []
cmd=[str(staged_executable),*bootstrap,'--windowed','--position','-12000,-12000','--resolution','1920x1080','--rendering-method','gl_compatibility','--max-fps','60','--log-file',str(q/'engine.log'),'--','--qa-out='+str(q),'--qa-duration='+str(args.seconds),'--final-save=user://qa/endurance.json']
if args.pointer_only:cmd.append('--qa-pointer-only')
with pack.open('rb') as stream:sha=hashlib.file_digest(stream,'sha256').hexdigest()
with executable.open('rb') as stream:exe_sha=hashlib.file_digest(stream,'sha256').hexdigest()
fixture=Path(env['DEAR_TEST_SCRIPT']).read_bytes();(q/'fixture.gd').write_bytes(fixture)
env['DEAR_TEST_SCRIPT']=str(q/'fixture.gd')
(q/'source.json').write_text(json.dumps({'pack':str(pack),'sha256':sha,'delivered_exe_sha256':exe_sha,'execution_mode':'Godot 4.7.2 same-PCK host' if args.engine_host else 'unchanged export EXE/PCK with QA autoload','fixture':env['DEAR_TEST_SCRIPT'],'fixture_sha256':hashlib.sha256(fixture).hexdigest(),'overlay':args.overlay,'cmd':cmd,'requested_real_seconds':args.seconds,'pointer_only':args.pointer_only},indent=2),encoding='utf8')
class MemoryStatus(ctypes.Structure):
 _fields_=[('length',wintypes.DWORD),('load',wintypes.DWORD)]+[(n,ctypes.c_ulonglong) for n in ['total_physical','available_physical','total_page_file','available_page_file','total_virtual','available_virtual','available_extended_virtual']]
class ProcessMemory(ctypes.Structure):
 _fields_=[('cb',wintypes.DWORD),('faults',wintypes.DWORD)]+[(n,ctypes.c_size_t) for n in ['peak_working_set','working_set','peak_paged_pool','paged_pool','peak_nonpaged_pool','nonpaged_pool','pagefile','peak_pagefile','private_bytes']]
kernel=ctypes.WinDLL('kernel32',use_last_error=True)
psapi=ctypes.WinDLL('psapi',use_last_error=True)
kernel.OpenProcess.restype=wintypes.HANDLE
kernel.OpenProcess.argtypes=[wintypes.DWORD,wintypes.BOOL,wintypes.DWORD]
psapi.GetProcessMemoryInfo.argtypes=[wintypes.HANDLE,ctypes.POINTER(ProcessMemory),wintypes.DWORD]
kernel.CloseHandle.argtypes=[wintypes.HANDLE]
psapi.EnumProcesses.argtypes=[ctypes.POINTER(wintypes.DWORD),wintypes.DWORD,ctypes.POINTER(wintypes.DWORD)]
kernel.QueryFullProcessImageNameW.argtypes=[wintypes.HANDLE,wintypes.DWORD,wintypes.LPWSTR,ctypes.POINTER(wintypes.DWORD)]
def game_processes(exclude=0):
 ids=(wintypes.DWORD*8192)();used=wintypes.DWORD()
 psapi.EnumProcesses(ids,ctypes.sizeof(ids),ctypes.byref(used));found=[]
 for pid in ids[:used.value//ctypes.sizeof(wintypes.DWORD)]:
  if not pid or pid==exclude:continue
  handle=kernel.OpenProcess(0x1000,False,pid)
  if not handle:continue
  try:
   name=ctypes.create_unicode_buffer(4096);length=wintypes.DWORD(4096)
   if kernel.QueryFullProcessImageNameW(handle,0,name,ctypes.byref(length)):
    base=Path(name.value).name.lower()
    if base.startswith(('godot','dearsomewhere')):found.append({'pid':pid,'name':base})
  finally:kernel.CloseHandle(handle)
 return found
existing=game_processes()
if existing:raise SystemExit('Serial test slot occupied: '+json.dumps(existing))
lease=Path('D:/Codex-build-cache/DearSomewhere-QA-serial-lease.json')
lease_descriptor=os.open(lease,os.O_CREAT|os.O_EXCL|os.O_WRONLY)
with os.fdopen(lease_descriptor,'w',encoding='utf8') as f:json.dump({'launcher_pid':os.getpid(),'output':str(q),'seconds':args.seconds,'note':'One game process only. Do not start another test, including headless.'},f)
started=time.monotonic();last_sample=-10;last_status=-60;stopped_for_error=False
with (q/'console.txt').open('wb') as output,(q/'system-memory.jsonl').open('w',encoding='utf8') as metrics:
 child=subprocess.Popen(cmd,cwd=staged_executable.parent,env=env,stdout=output,stderr=subprocess.STDOUT,creationflags=0x08000000)
 handle=kernel.OpenProcess(0x0400|0x0010,False,child.pid)
 print(json.dumps({'started':child.pid,'output':str(q),'pck_sha256':sha}),flush=True)
 try:
  while child.poll() is None:
   elapsed=time.monotonic()-started
   if elapsed-last_sample>=10:
    last_sample=elapsed
    sys=MemoryStatus();sys.length=ctypes.sizeof(sys);kernel.GlobalMemoryStatusEx(ctypes.byref(sys))
    proc=ProcessMemory();proc.cb=ctypes.sizeof(proc);psapi.GetProcessMemoryInfo(handle,ctypes.byref(proc),proc.cb)
    others=game_processes(child.pid)
    row={'wall_seconds':elapsed,'pid':child.pid,'available_physical':sys.available_physical,'memory_load_pct':sys.load,'working_set':proc.working_set,'private_bytes':proc.private_bytes,'page_fault_count':proc.faults,'other_game_processes':others}
    if others:print('CONCURRENT_GAME_PROCESS',json.dumps(others),flush=True)
    metrics.write(json.dumps(row)+'\n');metrics.flush()
    (q/'heartbeat.json').write_text(json.dumps(row,indent=2))
    log=(q/'engine.log').read_text(encoding='utf-8-sig',errors='replace') if (q/'engine.log').exists() else ''
    startup_failed=elapsed>30 and not (q/'frames.csv').exists()
    if 'SCRIPT ERROR:' in log or 'SHADER ERROR:' in log or startup_failed or (q/'autoload-error.txt').exists() or elapsed>args.seconds+180:
     stopped_for_error=True;child.terminate();break
   if elapsed-last_status>=60:
    last_status=elapsed;print('RUNNING',round(elapsed),'seconds',flush=True)
   time.sleep(1)
  code=child.wait(timeout=15)
 finally:
  if handle:kernel.CloseHandle(handle)
  lease.unlink()
 result={'process_exit':code,'launcher_wall_seconds':time.monotonic()-started,'stopped_for_error':stopped_for_error}
 (q/'launcher.json').write_text(json.dumps(result,indent=2))
 print(json.dumps(result),flush=True)
 if code or stopped_for_error:raise SystemExit(1)
 receipt=json.loads((q/'receipt.json').read_text(encoding='utf-8-sig'))
 with pack.open('rb') as f:assert hashlib.file_digest(f,'sha256').hexdigest()==sha,'PCK changed during the run'
 with executable.open('rb') as f:assert hashlib.file_digest(f,'sha256').hexdigest()==exe_sha,'EXE changed during the run'
 print(json.dumps({k:receipt[k] for k in ['checks','failures','elapsed_seconds','visits','kitchen_visits','trail_visits','days','movement_input']},ensure_ascii=True),flush=True)
 if receipt['failures'] or receipt['elapsed_seconds']<args.seconds:raise SystemExit(1)
