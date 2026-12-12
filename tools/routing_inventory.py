"""Reproduce the static inventory. Runtime branches require a separate save replay."""
from pathlib import Path
import json, csv, collections, hashlib
root=Path(__file__).resolve().parents[1]
out=root/"docs/routing"
out.mkdir(parents=True,exist_ok=True)
src=root/"data/campaign/five_days.json"
data=json.loads(src.read_bytes())
events=data["events"]
by={e["id"]:e for e in events}
assert len(events)==len(by)
seen=set()
with (out/"steps.csv").open("w",encoding="utf-8-sig",newline="") as f:
 w=csv.writer(f,lineterminator="\n")
 w.writerow("token day optional_event title en prerequisites type place speaker item_flag needs gives when page_access turns zh_chars en_chars pages_zh pages_en next".split())
 for e in events:
  i=e["id"]
  assert all(k in seen and by[k]["day"]<=e["day"] for k in e["after"]),i
  seen.add(i)
  for j,s in enumerate(e["steps"]):
   t=s.get("turns",[])
   seq=[i+":"+str(j+1)] if j+1<len(e["steps"]) else [k+":0" for k,v in by.items() if i in v["after"]]
   prev=[i+":"+str(j-1)] if j else e["after"]
   access="pull_sheet" if "pull_sheet" in s else "outside" if "outside" in s else "runtime" if "pages" in s else ""
   w.writerow([i+":"+str(j),e["day"],e.get("optional",False),s["title"],s.get("title_en",""),"|".join(prev),s["kind"],s["place"],s.get("speaker",""),s.get("flag",""),s.get("requires",""),",".join(s.get("gives",{})),s.get("when",""),access,len(t),*[sum(len(r.get(lang,"")) for r in t) for lang in ("zh","en")],len(s.get("pages",[])),len(s.get("pages_en",[])),"|".join(seq)])
print("catalog",hashlib.sha256(src.read_bytes()).hexdigest(),len(events),sum(len(e["steps"]) for e in events),collections.Counter(e["day"] for e in events))
print("speakers (authored labels, not NPC count)",sorted({s["speaker"] for e in events for s in e["steps"] if "speaker" in s}))
print("steps",collections.Counter(s["kind"] for e in events for s in e["steps"]))

with (out/"text_index.csv").open("w",encoding="utf-8-sig",newline="") as f:
 w=csv.writer(f,lineterminator="\n")
 w.writerow(["day","token","json_key_or_line_id","speaker","zh_literal_length","en_literal_length","access","rights"])
 for e in events:
  for j,s in enumerate(e["steps"]):
   token=e["id"]+":"+str(j)
   for i,t in enumerate(s.get("turns",[])):
    w.writerow([e["day"],token,t.get("source_id") or t.get("line_id") or t.get("id") or "turns/"+str(i),t.get("speaker",""),len(t.get("zh","")),len(t.get("en","")),"runtime dialogue branch","locked; no inferred author"])
   for k in ("pages","letter_pages","actions","sentences"):
    zh=s.get(k,[])
    en=s.get(k+"_en",[])
    for i in range(max(len(zh),len(en))):
     w.writerow([e["day"],token,k+"/"+str(i),s.get("speaker",""),len(zh[i]) if i<len(zh) and isinstance(zh[i],str) else "",len(en[i]) if i<len(en) and isinstance(en[i],str) else "","runtime / do not unlock","locked; no inferred author"])
with (out/"flow.md").open("w",encoding="utf-8",newline="\n") as f:
 f.write("# 五日静态依赖\n\n实线来自 after。虚线仅标出日期边界，换日还须运行时检查。事件标记 * 表示可选。动态中间步骤由 current_step 选择。\n\n~~~mermaid\nflowchart TD\n")
 for i,e in by.items():
  d=e['day']
  f.write(f"  {i}[\"D{d} · {i}{'*' if e.get('optional') else ''}\"]\n")
  for k in e['after']:f.write(f"  {k} --> {i}\n")
  if not e['after']:f.write(f"  start{d} --> {i}\n")
  if not e.get('optional') and not any(i in other['after'] for other in events):
   f.write(f"  {i} --> night{d}\n")
 for day in range(1,5):f.write(f"  night{day} -.-> start{day+1}\n")
 f.write("~~~\n")
print("optional", [e["id"] for e in events if e.get("optional")])

with (out/"reading.csv").open("w",encoding="utf-8-sig",newline="") as f:
 w=csv.writer(f,lineterminator="\n")
 w.writerow(["day","mandatory_events","potential_turns","literal_zh","literal_en","step_location_changes_in_catalog_order","longest_turns_in_one_step","actual_forced_text","actual_clicks","actual_wait","player_hints"])
 for day in range(1,6):
  items=[i for i in events if i['day']==day and not i.get('optional')]
  steps=[s for e in items for s in e["steps"]]
  turns=[t for s in steps for t in s.get('turns',[])]
  w.writerow([day,len(items),len(turns),*[sum(len(t.get(lang,'')) for t in turns) for lang in ('zh','en')],sum(a['place']!=b['place'] for a,b in zip(steps,steps[1:])),max(len(s.get('turns',[])) for s in steps),*(["NOT TESTED"]*4)])
