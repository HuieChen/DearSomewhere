from pathlib import Path
import argparse,hashlib,json,os,subprocess,sys,time
sys.path.insert(0,str(Path.cwd()/'tools/qa'))
from export_harness import stage,qa_root,serial_slot
p=argparse.ArgumentParser();p.add_argument('--pack',required=True);p.add_argument('--script',default='tests/native_response_20261212.gd');p.add_argument('--output-root');p.add_argument('--verified-manager-pid',type=int,action='append',default=[]);p.add_argument('--name',required=True);p.add_argument('--english',action='store_true');p.add_argument('--engine-host');p.add_argument('--overlay');p.add_argument('--fixture-arg',action='append',default=[]);p.add_argument('--start',choices=['post_office','residential'],default='post_office');args=p.parse_args()
if args.overlay and not args.engine_host:raise SystemExit('An overlay requires the explicitly labelled SDK-host route')
repo=Path.cwd();q=qa_root('native-response',args.output_root)/args.name
ignored_managers=serial_slot(args.verified_manager_pid)
q.mkdir(parents=True,exist_ok=False);pack=Path(args.pack).resolve();fixture=(repo/args.script).resolve()
env=os.environ.copy()
for key in ['APPDATA','LOCALAPPDATA']:
 d=q/key;d.mkdir();env[key]=str(d)
env['DEAR_TEST_SCRIPT']=str(fixture);env.pop('BOOK_TASK_PATCH',None)
if args.overlay:env['BOOK_TASK_PATCH']=str(Path(args.overlay).resolve())
env['RESPONSE_QA_OUT']=str(q)
executable=pack.parent/'DearSomewhere.exe'
if not executable.is_file():raise SystemExit('The matching delivered EXE is required')
if args.engine_host:
 staged_executable=Path(args.engine_host).resolve()
 bootstrap=q/'dispatch_fixture.gd';bootstrap.write_bytes((repo/'tools/qa/dispatch_fixture.gd').read_bytes())
 prefix=['--main-pack',str(pack),'--script',str(bootstrap)]
else:
 staged_executable=stage(pack,q);prefix=[]
cmd=[str(staged_executable),*prefix,'--windowed','--position','30,40','--resolution','1120x630','--rendering-method','gl_compatibility','--max-fps','60','--log-file',str(q/'engine.log'),'--','--qa-out='+str(q),'--final-save=user://qa/'+args.name+'/slot.json']
if args.english:cmd.append('--english')
cmd.append('--start='+args.start)
cmd.extend(args.fixture_arg)
with pack.open('rb') as f:sha=hashlib.file_digest(f,'sha256').hexdigest()
with executable.open('rb') as f:exe_sha=hashlib.file_digest(f,'sha256').hexdigest()
(q/'fixture.gd').write_bytes(fixture.read_bytes())
env['DEAR_TEST_SCRIPT']=str(q/'fixture.gd')
overlay_sha=hashlib.sha256(Path(args.overlay).read_bytes()).hexdigest() if args.overlay else None
with staged_executable.open('rb') as stream:host_sha=hashlib.file_digest(stream,'sha256').hexdigest()
(q/'source.json').write_text(json.dumps({'pack':str(pack),'pck_sha256':sha,'exe_sha256':exe_sha,'actual_host_sha256':host_sha,'fixture_sha256':hashlib.sha256(fixture.read_bytes()).hexdigest(),'overlay':args.overlay,'overlay_sha256':overlay_sha,'cmd':cmd,'execution':'Explicit SDK host with unchanged base PCK and optional source overlay; not an exported-EXE acceptance' if args.engine_host else 'Unchanged actual export with isolated QA autoload; native OS inputs supplied separately','ignored_verified_project_managers':ignored_managers},indent=2),encoding='utf8')
lease=Path('D:/Codex-build-cache/DearSomewhere-QA-serial-lease.json')
descriptor=os.open(lease,os.O_CREAT|os.O_EXCL|os.O_WRONLY)
with os.fdopen(descriptor,'w',encoding='utf8') as f:json.dump({'launcher_pid':os.getpid(),'output':str(q),'note':'Native keyboard/mouse and actual audio check. One game process only.'},f)
started=time.monotonic()
with (q/'console.txt').open('wb') as output:
 child=subprocess.Popen(cmd,cwd=staged_executable.parent,env=env,stdout=output,stderr=subprocess.STDOUT,creationflags=0x08000000)
 print(json.dumps({'pid':child.pid,'output':str(q),'pck_sha256':sha}),flush=True)
 try:
  while child.poll() is None:
   time.sleep(1)
   log=(q/'engine.log').read_text(encoding='utf-8-sig',errors='replace') if (q/'engine.log').exists() else ''
   if 'SCRIPT ERROR:' in log or (q/'autoload-error.txt').exists() or (time.monotonic()-started>30 and not (q/'ready.txt').exists()) or time.monotonic()-started>600:
    child.terminate();child.wait(timeout=10);raise SystemExit('Native fixture failed, retained output')
 finally:
  if child.poll() is None:child.terminate();child.wait(timeout=10)
  lease.unlink()
 print('EXIT',child.returncode,'wall_seconds',round(time.monotonic()-started,3),flush=True)
 if child.returncode:raise SystemExit(child.returncode)
 with pack.open('rb') as f:assert hashlib.file_digest(f,'sha256').hexdigest()==sha
 with executable.open('rb') as f:assert hashlib.file_digest(f,'sha256').hexdigest()==exe_sha
 (q/'launcher.json').write_text(json.dumps({'exit_code':child.returncode,'elapsed_seconds':time.monotonic()-started,'pck_unchanged':True,'exe_unchanged':True},indent=2),encoding='utf8')
