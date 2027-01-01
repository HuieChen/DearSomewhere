"""Build the two local stroke clocks. No fetching or font generation in the game.
Run with python tools/anne_ink/bake.py <hanzi-writer-data-2.0.1.tgz>.
Requires aggdraw, numpy & Pillow. Original character geometry and attribution in
assets/fonts/anne_strokes, Latin outlines from the unmodified OFL font in game.
"""
import base64, hashlib, json, math, re, sys, tarfile, zlib
from pathlib import Path
import aggdraw
import numpy as np
from PIL import Image, ImageDraw, ImageFont
ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'assets/fonts/anne_strokes'
S = 96
NOTICE = ('2026-12-31. Arphic Technology Co., Ltd. 1999, Arphic Public License. '
          '125 characters selected from Make Me a Hanzi via hanzi-writer-data 2.0.1, '
          'converted to an antialiased stroke coverage and time field. '
          'See ARPHICPL.TXT. The data may be copied, changed and redistributed '
          'under that license. No warranty.')
# Hand-authored center lines, in hundredths of an em from the baseline.
# Each list within a letter follows the order of actual writing, including
# secondary strokes (dots, bars and descenders).
LINES={
"'":"11 65 9 44",",":"10 8 10 -7 0 -22",".":"9 4 11 0",
"B":"12 67 12 2/12 66 31 70 52 66 60 56 57 46 45 38 19 34 41 36 57 30 61 20 55 9 38 3 13 3",
"E":"14 67 11 3 58 3/13 69 57 69/12 35 48 35",
"G":"65 61 51 70 32 69 12 54 6 34 10 15 24 3 48 0 62 8 68 32 36 32",
"I":"11 70 10 1","N":"10 0 10 68 30 50 61 1 62 72",
"S":"51 60 45 68 25 71 9 66 5 50 11 41 46 29 52 21 50 9 33 1 18 1 3 9",
"W":"15 72 10 34 13 8 25 0 35 6 44 26 52 65 56 21 64 6 73 0 85 5 93 28 94 54 91 72",
"a":"34 38 28 48 17 47 9 34 7 14 9 4 17 1 26 8 34 29/34 42 36 12 40 3 46 4",
"b":"10 74 9 15 12 5 23 1 34 7 40 24 36 41 28 49 17 46 10 31",
"c":"36 39 28 48 18 46 9 33 6 15 10 5 21 1 32 5 40 14",
"d":"32 38 22 47 11 43 6 28 7 9 13 2 23 6 35 31/38 79 34 40 35 13 38 3",
"e":"6 23 23 22 32 27 39 39 35 46 25 48 15 42 7 26 6 14 12 5 26 1 39 7 44 13",
"f":"34 66 29 74 21 75 15 71 14 52 14 2/1 48 31 49",
"g":"35 37 27 48 15 46 7 29 7 11 13 3 23 5 31 15 36 33 37 3 34 -13 23 -20 4 -14",
"h":"9 75 10 2 19 38 25 46 31 44 36 14 41 5 48 6",
"i":"10 45 9 2/10 72 10 64","k":"11 74 10 2/40 48 13 25 23 26 32 20 38 8 46 0",
"l":"9 73 13 55 10 12 14 4 24 3","m":"9 42 10 3 17 40 23 47 29 44 34 32 34 4 39 38 45 46 50 46 54 37 56 9 60 2 70 2",
"n":"8 49 9 1 17 36 23 46 29 47 34 42 37 12 40 4 46 2",
"o":"26 47 16 46 8 35 5 20 9 6 18 1 30 3 39 11 40 28 33 43 26 47",
"p":"10 -19 7 16 10 39 19 47 30 47 38 38 39 18 33 6 22 3 8 7",
"q":"36 36 29 45 17 47 8 34 7 14 11 5 19 3 27 8 35 23 37 39 37 -21",
"r":"9 48 12 2 17 30 22 44 28 48 36 40",
"s":"34 37 30 45 20 47 9 43 7 33 13 27 32 21 37 12 32 5 21 2 5 8",
"t":"13 71 12 21 17 7 25 3 34 7/1 45 32 46",
"u":"11 47 7 29 10 11 20 2 29 4 36 18 37 36 31 47",
"v":"4 46 22 2 31 34 42 47",
"w":"9 45 6 21 11 3 21 2 30 15 33 35 30 43 28 34 31 17 39 5 51 3 56 9 57 25 47 48",
"x":"4 47 10 25 22 9 38 3/30 47 6 0",
"y":"8 45 9 21 14 7 23 5 30 12 33 31 33 45 36 -3 32 -18 19 -24 2 -18",
"z":"6 44 33 47 37 43 34 35 9 4 42 5"}
def stamp(alpha, curves):
    # Project each covered pixel onto the closest point of the nib trajectory.
    # Parameterize by distance with a short pen lift, preserving crossings.
    y,x=np.nonzero(alpha)
    best=np.full(len(x),np.inf)
    age=best.copy()
    length=0
    for curve in curves:
        for (x0,y0),(x1,y1) in zip(curve,curve[1:]):
            dx,dy=x1-x0,y1-y0
            size=math.hypot(dx,dy)
            if size<.01:continue
            a=np.clip(((x+.5-x0)*dx+(y+.5-y0)*dy)/(size*size),0,1)
            d=(x+.5-x0-a*dx)**2+(y+.5-y0-a*dy)**2
            near=d<best
            age[near]=length+size*a[near]
            best[near]=d[near]
            length+=size
        length+=4
    out=np.ones_like(alpha,dtype=float)
    out[y,x]=age/max(length-4,.01)
    return out,length
def hanzi(data):
    alpha=np.zeros((S,S))
    appearance=np.full((S,S),np.inf)
    total=0
    def point(x,y):
        return ((x+28+(525-y)*-.052)*S/1080,(930-y)*S/1080)
    for shape,path in zip(data['strokes'],data['medians']):
        layer=Image.new('L',(S*2,S*2))
        painter=aggdraw.Draw(layer)
        def move(m):
            x,y=point(int(m[1]),int(m[2]))
            return f'{x*2:.4f} {y*2:.4f}'
        p=re.sub(r'(-?\d+) (-?\d+)',move,shape)
        painter.symbol((0,0),aggdraw.Symbol(p),None,aggdraw.Brush('white'))
        painter.flush()
        coverage=np.asarray(layer.resize((S,S),Image.Resampling.BOX)).astype(float)
        onset,length=stamp(coverage,[list(map(lambda v: point(*v),path))])
        where=coverage>0
        appearance[where]=np.minimum(appearance[where],total+onset[where]*length)
        alpha=np.maximum(alpha,coverage)
        total+=length+6
    return alpha,appearance/total,total
def latin(c):
    # Same baseline and natural advance as the original letter. A narrow
    # margin on each side leaves room for the tails of m, f and y.
    f=ImageFont.truetype(str(ROOT/'assets/fonts/handwriting/latin/Handlee-Regular.ttf'),146)
    layer=Image.new('L',(S*2,S*2))
    d=ImageDraw.Draw(layer)
    if c in '，。':
        if c=='，':d.line((40,124,39,138,30,151),fill=255,width=9,joint='curve')
        else:d.ellipse((21,118,49,146),outline=255,width=6)
        a=np.asarray(layer.resize((S,S),Image.Resampling.BOX))
        y,x=np.indices(a.shape)
        t=np.clip((y-60)/16,0,1) if c=='，' else np.arctan2(18-x,66-y)/math.tau%1
        return a,t,16
    d.text((20,136),c,anchor='ls',font=f,fill=255,stroke_width=1)
    curves=[]
    for line in LINES[c].split('/'):
        nums=list(map(int,line.split()))
        curves.append([(10+x*.73,68-y*.73) for x,y in zip(nums[::2],nums[1::2])])
    a=np.asarray(layer.resize((S,S),Image.Resampling.BOX))
    onset,duration=stamp(a,curves)
    return a,onset,duration
def emit(path,im,metadata):
    # A binary data table, not imported as an sRGB image. The first row is
    # readable without the engine. RG8 = nib arrival, antialiased coverage.
    header=json.dumps(metadata,ensure_ascii=False,separators=(',',':')).encode()
    raw=im[:,:,:2].astype(np.uint8).tobytes()
    path.write_bytes(header+b'\n'+zlib.compress(raw,9))
def build(filename):
    data=Path(filename).read_bytes()
    assert base64.b64encode(hashlib.sha512(data).digest()).decode()=='nbQwM+MaryGoq7pBMIZLCd3lFq03nXuJuwku1+6UbjL58uU+9OULVcMkoNvNuJSoIV7f1bbPRfD4D/LQa5S7qg=='
    src=(ROOT/'scripts/ui/opening_cinematic.gd').read_text('utf8')
    text=re.findall('const ANNE_[A-Z]+ := "(.+?)"',src)
    chars=sorted(set(''.join(text).replace('\\n',''))-{' '})
    cols=14
    array=np.zeros((S*((len(chars)+cols-1)//cols),S*cols,2),dtype=np.uint8)
    units=[]
    strokes=[]
    count=0
    with tarfile.open(filename) as archive:
        (OUT/'ARPHICPL.TXT').write_bytes(archive.extractfile('package/ARPHICPL.TXT').read())
        for i,c in enumerate(chars):
            if 0x4e00<=ord(c)<=0x9fff:
                item=json.load(archive.extractfile(f'package/{c}.json'))
                a,onset,cost=hanzi(item)
                count+=len(item['strokes'])
                strokes.append(len(item['strokes']))
            else:
                a,onset,cost=latin(c)
                strokes.append(1)
            assert (a>0).sum()>20,c
            a=np.minimum(255,a.astype(float)*1.08)
            clock=np.where(a>0,np.clip(onset,0,1)*244+4,0)
            # Extend time just past the contour to prevent interpolation
            # between unprinted paper and a late stroke at a grazing angle.
            for _ in range(2):
                n=np.pad(clock,1)
                clock=np.where(clock>0,clock,np.maximum.reduce([n[1:-1,2:],n[1:-1,:-2],n[2:,1:-1],n[:-2,1:-1]]))
            tile=array[i//cols*S:i//cols*S+S,i%cols*S:i%cols*S+S]
            tile[:,:,0]=clock
            tile[:,:,1]=a
            units.append(round(cost))
    emit(OUT/'anne.bin',array,dict(notice=NOTICE,w=array.shape[1],h=array.shape[0],chars=''.join(chars),cost=units,strokes=strokes,cell=S,columns=cols))
    print('supported',len(chars),'CJK strokes',count)
if __name__=='__main__':
    build(sys.argv[1])
    from title_paths import salutation
    tile=np.array(salutation())
    # Reserve a few time codes for lifting between words. The brush
    # softens its front over three ticks on either side of the current time.
    ticks=tile[:,:,0].astype(float)
    right_word=np.arange(tile.shape[1])[None,:]>=710
    body=(tile[:,:,1]>0)&(ticks<239)
    tile[:,:,0]=np.where(body,np.rint(np.where(right_word,
        80+(ticks-74)*(149/155),ticks*(70/74))),ticks)
    # Let the clock extend into bare paper for linear filtering.
    # The first stroke intentionally starts at zero within the ink.
    for _ in range(2):
        t=np.pad(tile[:,:,0],1)
        near=np.maximum.reduce([t[1:-1,2:],t[1:-1,:-2],t[2:,1:-1],t[:-2,1:-1]])
        tile[:,:,0]=np.where(tile[:,:,1]>0,tile[:,:,0],near)
    emit(OUT/'greeting.bin',tile,dict(notice='Dear Somewhere, original English salutation. 2026-12-31.',w=tile.shape[1],h=tile.shape[0]))
