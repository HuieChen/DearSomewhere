from pathlib import Path
import numpy as np, json, hashlib, wave
import argparse
p=argparse.ArgumentParser(description='Rebuild the registered CC0 cutting contacts from retained decoded source files. No network or synthesis.')
p.add_argument('--sources',type=Path,required=True,help='Directory with *-pcm.s16, *-source.ogg and *-provenance.json')
a=p.parse_args();q=a.sources.resolve()
r=Path(__file__).resolve().parents[1]
folder=r/'modules/restaurant/assets/audio/recorded'
# Real, separately recorded ingredients. Offsets retain one isolated contact.
sources={
 'mushroom':(360790,'dutchlady','Cutting mushrooms on a synthetic cutting board', [.45,1.17],90,3400,.48),
 'root':(785184,'YouMightLikeThis','Slicing a raw carrot on a bamboo board',[15.100,16.545],170,9500,.66),
 'crisp':(764468,'CarikaDarvall','Cutting a cucumber in pieces',[1.665,3.765],150,11000,.59),
 'juicy':(188192,'SpliceSound','Slicing tomato on a wooden cutting board',[1.905,8.230],90,6500,.47),
 'protein':(360796,'dutchlady','Cutting meat on a synthetic cutting board',[.950,8.470],70,4200,.46),
 'leaf':(760374,'Colonnades','Chopping romaine lettuce on a kitchen cutting board',[2.61,4.795],500,10500,.51),
}
records=[];source_records=[];bank_path=r/'modules/restaurant/data/audio_bank.json';bank=json.loads(bank_path.read_text(encoding='utf8'))
for kind in list(sources)+['delicate']:
 origin='mushroom' if kind=='delicate' else kind
 sid,author,description,positions,hp,lp,peak=sources[origin]
 if kind=='delicate':hp,lp,peak=70,2200,.35
 x=np.fromfile(q/(origin+'-pcm.s16'),dtype='<i2').astype(float)/32768
 provenance=json.loads((q/(origin+'-provenance.json')).read_text())
 raw=q/(origin+'-source.ogg')
 source_records.append({'id':sid,'author':author,'description':description,'page':provenance['page'],'preview_url':provenance['preview'],'license':'CC0-1.0','license_url':'https://creativecommons.org/publicdomain/zero/1.0/','source_sha256':hashlib.sha256(raw.read_bytes()).hexdigest(),'source_format':'Ogg Vorbis preview' if raw.read_bytes().startswith(b'OggS') else 'MP3 preview','original_lossless':False})
 names=[]
 for variant,t in enumerate(positions,1):
  start=max(0,t-.028);stop=min(len(x)/48000,t+.29)
  part=x[round(start*48000):round(stop*48000)].copy()
  part-=np.mean(part)
  f=np.fft.rfftfreq(len(part),1/48000)
  response=1/(1+(hp/np.maximum(f,1))**4)/(1+(f/lp)**6)
  part=np.fft.irfft(np.fft.rfft(part)*response,n=len(part))
  # Millisecond edge fades prevent the edit boundary becoming a fake knife click.
  fade_in=min(96,len(part));fade_out=min(1200,len(part))
  part[:fade_in]*=np.linspace(0,1,fade_in);part[-fade_out:]*=np.linspace(1,0,fade_out)
  gain=min(3.0,peak/max(.0001,float(np.max(np.abs(part)))))
  # Offline source comparison found tomato take 2 masked by the same pan bed.
  if kind=='juicy' and variant==2:gain*=10**(3/20)
  part*=gain;pcm=np.rint(np.clip(part,-.94,.94)*32767).astype('<i2').tobytes()
  stem=f'chop_{kind}_{variant:02}'
  # Listen locally to the exact same PCM that ships, never a louder preview.
  with wave.open(str(q/(stem+'.wav')),'wb') as w:w.setnchannels(1);w.setsampwidth(2);w.setframerate(48000);w.writeframes(pcm)
  text='[gd_resource type="AudioStreamWAV" format=3]\n\n[resource]\nformat = 1\nloop_mode = 0\nmix_rate = 48000\nstereo = false\ndata = PackedByteArray('+', '.join(str(b) for b in pcm)+')\n'
  path=folder/(stem+'.tres');path.write_bytes(text.encode('utf8'));resource='res://'+path.relative_to(r).as_posix();names.append(resource)
  records.append({'file':resource,'source_id':sid,'page':provenance['page'],'license':'CC0-1.0','source_start_seconds':start,'source_end_seconds':stop,'pcm_sha256':hashlib.sha256(pcm).hexdigest(),'sha256':hashlib.sha256(path.read_bytes()).hexdigest(),'sample_rate':48000,'channels':1,'frames':len(pcm)//2,'peak':float(np.max(np.abs(part))),'processing':f'One real contact; {hp}Hz high-pass / {lp}Hz low-pass; 2ms in / 25ms out; gain {gain:.5f}; no synthesis','approximation':kind=='delicate'})
 bank['chop_'+kind]=names
manifest_path=folder/'manifest.json';manifest=json.loads(manifest_path.read_text(encoding='utf8'))
manifest['cutting_sources']={str(row['id']):row for row in source_records}
manifest['cutting_derivatives']=records
manifest['cutting_audition_status']='Offline model listening reviewed all 14 takes against originals, then replaced root/protein/juicy take points. Final in-engine revised mix still requires verification; user is playing the previous candidate. Delicate gel/fat is a damped porous-food approximation, not a tofu field recording.'
manifest_path.write_text(json.dumps(manifest,ensure_ascii=False,indent=2)+'\n',encoding='utf8')
bank_path.write_text(json.dumps(bank,ensure_ascii=False,indent=2)+'\n',encoding='utf8')
(q/'cutting-clips.json').write_text(json.dumps(records,indent=2),encoding='utf8')
print('Native PCM cutting resources:',len(records),'bytes:',sum((folder/Path(v['file']).name).stat().st_size for v in records))
