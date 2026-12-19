"""Cut short food contacts from the restaurant's existing CC0 takes. Run at project root."""
from pathlib import Path
import wave
import numpy as np
src=Path("modules/restaurant/assets/audio/recorded")
dst=src.parent/"landing"
dst.mkdir(parents=True,exist_ok=True)
rate=24000
def take(name,start,length,pitch,cutoff,decay):
 with wave.open(str(src/(name+".wav")),"rb") as w:
  assert w.getsampwidth()==2
  r=w.getframerate()
  mono=np.frombuffer(w.readframes(w.getnframes()),dtype="<i2").reshape(-1,w.getnchannels()).astype(float).mean(axis=1)
  x=mono[round(start*r):round((start+length*pitch)*r)]
  x=x-np.mean(x)
  i=np.arange(-64,65)
  k=np.sinc(i*2*cutoff/r)*np.blackman(129)
  x=np.convolve(x,k/k.sum(),mode="same")
  x=np.interp(np.arange(0,len(x)-1,r*pitch/rate),np.arange(len(x)),x)
  t=np.arange(len(x))/rate
  x*=np.minimum(1,t/.004)*np.minimum(1,(t[-1]-t)/.032)*np.exp(-t/decay)
  return x/np.max(abs(x))
def save(name,*layers):
 y=np.zeros(max(round(at*rate)+len(x) for at,level,x in layers))
 for at,level,x in layers:
  j=round(at*rate);y[j:j+len(x)]+=x*level
 y-=y.mean()*np.sin(np.linspace(0,np.pi,len(y)))**2*2
 y=y/max(abs(y))*.57
 with wave.open(str(dst/(name+".wav")),"wb") as w:
  w.setparams((1,2,rate,0,"NONE","not compressed"))
  w.writeframes((y*32767).round().astype("<i2").tobytes())
 return y
# A short, damped contact. Avoid the blade, lid, paper tear and metallic shaker takes.
wood=take("chop_01",.047,.147,.77,1920,.061)
root=take("chop_03",.106,.14,.9,2970,.053)
soft=take("stir_wet_01",.168,.16,.73,1570,.075)
veg=take("stir_wet_02",.251,.155,.87,2750,.062)
damp=take("drop_01",.108,.19,1.1,1960,.096)
leaf=take("wipe_01",.008,.126,.85,2830,.07)
ring=take("serve_01",.077,.096,.73,2480,.046)
heat=take("hot_drop_01",.024,.26,.92,3350,.133)
banks=[
 save("basket", (0,1,wood),(.021,.24,leaf),(.052,.21,soft)),
 save("basket_soft",(0,1,soft),(.01,.36,wood),(.023,.23,leaf)),
 save("root",(0,1,root),(.002,.28,ring),(.044,.16,wood)),
 save("crisp",(0,1,veg),(.003,.4,root),(.016,.14,ring)),
 save("mushroom",(0,1,soft),(.005,.49,wood)),
 save("juicy",(0,1,veg),(.006,.47,damp)),
 save("leaf",(0,.58,leaf),(.003,1,veg),(.022,.31,soft)),
 save("protein",(0,1,soft),(.001,.63,damp),(.033,.18,wood)),
 save("delicate",(0,1,damp),(.012,.69,soft)),
 save("heat",(0,1,heat))]
