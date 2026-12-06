"""Run the original regression contract serially in an isolated Godot user directory."""
import argparse,json,os,subprocess,time
from pathlib import Path
p=argparse.ArgumentParser()
p.add_argument('--godot',required=True);p.add_argument('--out',required=True);p.add_argument('--user',required=True)
p.add_argument('--only',default='');p.add_argument('--gpu',action='store_true')
a=p.parse_args();root=Path(__file__).resolve().parents[1];out=Path(a.out);out.mkdir(parents=True,exist_ok=True)
env=dict(os.environ,APPDATA=a.user);results=[]
suite=json.loads((root/'docs/cooking_import/regression_suite.json').read_text(encoding='utf-8'))['scripts']
for target in suite:
    if a.only and a.only not in target:continue
    name=Path(target).stem
    # Tests that capture a frame need a real renderer; headless never emits frame_post_draw.
    body=(root/target).read_text(encoding='utf-8')
    needs_render=any(key in body for key in ['frame_post_draw','get_texture().get_image'])
    if not a.only and needs_render != a.gpu:continue
    log=out/(name+'.log');start=time.monotonic()
    cmd=[a.godot,'--path',str(root),'--script','res://tests/kitchen_legacy/bootstrap.gd',
         '--log-file',str(log),'--fixed-fps','120']
    if not a.gpu:cmd.append('--headless')
    # Recovered render fixtures use the first user argument as their output path.
    cmd+=['--',str(out/(name+'.png')),'--fixture=res://'+target]
    with (out/(name+'.console')).open('w',encoding='utf-8') as f:
        try:
            r=subprocess.run(cmd,env=env,stdout=f,stderr=f,timeout=210)
            code=r.returncode
        except subprocess.TimeoutExpired:code=124
    text=log.read_text(encoding='utf-8',errors='replace') if log.exists() else ''
    record={'script':target,'code':code,'seconds':round(time.monotonic()-start,2),
            'script_errors':'SCRIPT ERROR' in text,'engine_errors':'ERROR:' in text,
            'result':[line for line in text.splitlines() if 'PASS' in line or 'FAIL' in line][-8:]}
    results.append(record);(out/'results.json').write_text(json.dumps(results,ensure_ascii=False,indent=2),encoding='utf-8')
    print(json.dumps(record,ensure_ascii=False),flush=True)
