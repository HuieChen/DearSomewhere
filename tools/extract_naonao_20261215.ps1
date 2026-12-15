# Import the original 1280 x 1280 Naonao JPEG without rescaling.
param([Parameter(Mandatory=$true)][string]$Source,[Parameter(Mandatory=$true)][string]$Destination)
$ErrorActionPreference='Stop'
if ((Get-FileHash -LiteralPath $Source -Algorithm SHA256).Hash -ne '06BAFEE4061F66E5F0975DEBF6BF1E57482E42DBFEB72A19A88C3835B7A5F2D4') {throw 'Expected the original Naonao JPEG.'}
Add-Type -AssemblyName System.Drawing
Add-Type -TypeDefinition @'
using System;
using System.Collections.Generic;
public static class NaonaoMatte {
    const int W=1280, N=W*W;
    static int[] steps={1,-1,W,-W};
    static bool Lace(int i) {return i%W>=485 && i%W<=531 && i/W>=1038 && i/W<=1129;}
    public static void Extract(byte[] pixels) {
        // Measure coverage on the original white matte. Leave the interior untouched.
        var src=(byte[])pixels.Clone();
        var ink=new int[N];
        var dist=new int[N];
        var q=new Queue<int>();
        for(int i=0;i<N;i++) {
            int b=i*4;
            ink[i]=255-Math.Min(src[b],Math.Min(src[b+1],src[b+2]));
            dist[i]=9;
        }
        // Exterior, gap between hair and face, inside the loose shoelace.
        foreach(int p in new[]{0,557+229*W,506+1055*W}){
            if(ink[p]<=15){q.Enqueue(p);dist[p]=0;}
        }
        while(q.Count>0){
            int i=q.Dequeue();
            foreach(int step in steps){
                int j=i+step;
                if(j<0 || j>=N || dist[j]==0 || ink[j]>(Lace(j)?13:18)) continue;
                q.Enqueue(j); dist[j]=0;
            }
        }
        for(int i=W;i<N-W;i++) if(dist[i]!=0) {
            foreach(int step in steps) if(dist[i+step]==0){dist[i]=1;q.Enqueue(i);break;}
        }
        while(q.Count>0) {
            int i=q.Dequeue();
            if(dist[i]>=4)continue;
            foreach(int step in steps) if(dist[i+step]>dist[i]+1) {
                dist[i+step]=dist[i]+1;q.Enqueue(i+step);
            }
        }
        for(int i=0;i<N;i++) {
            int b=i*4;
            if(dist[i]==0){pixels[b+3]=0;continue;}
            if(dist[i]>3)continue;
            if(i%W>=548 && i%W<=565 && i/W>=235 && i/W<=263 && ink[i]<194){
                // Hair ends narrow to a single pixel beside the inner opening.
                int hair=i;
                for(int k=-4;k<=4;k++)if(ink[i+k]>ink[hair])hair=i+k;
                if(ink[hair]>200){
                    Array.Copy(src,hair*4,pixels,b,3);
                    pixels[b+3]=(byte)Math.Max(0,(ink[i]-24)*255/(ink[hair]-24));
                    continue;
                }
            }
            if(Lace(i) && ink[i]<69) {
                double a=Math.Min(1, Math.Max(0,(ink[i]-14)/19.0));
                for(int k=0;k<3;k++) pixels[b+k]=(byte)Math.Max(0,255-(255-src[b+k])/Math.Max(.37,a));
                pixels[b+3]=(byte)Math.Round(255*a);
                continue;
            }
            // Nearest opaque colour with similar chroma to avoid leaking adjacent materials.
            double best=double.MaxValue;
            int nearest=-1;
            for(int v=-5;v<=5;v++)for(int u=-5;u<=5;u++){
                int j=i+u+W*v;
                if(dist[j]<4 || ink[j]<28 || ink[j]<ink[i]*.79)continue;
                double d=u*u+v*v;
                for(int k=0;k<3;k++){
                    double diff=(255-src[j*4+k])*(double)ink[i]/ink[j]-(255-src[b+k]);
                    d+=diff*diff*.003;
                }
                if(d<best){best=d;nearest=j;}
            }
            if(nearest<0){
                if(ink[i]<52){pixels[b+3]=0;continue;}
                if(ink[i]<150 && i/W<285){
                    nearest=i;
                    for(int k=-3;k<=3;k++)if(ink[i+k]>ink[nearest])nearest=i+k;
                }else continue;
            }
            int dot=0,norm=0;
            for(int k=0;k<3;k++){
                int c=255-src[nearest*4+k]; norm+=c*c;dot+=c*(255-src[b+k]);
            }
            double estimate=Math.Min(1,(double)dot/norm);
            if(dist[i]==3 && estimate>.95)continue;
            if(dist[i]>1 && estimate<.42 && ink[i]>35)continue;
            double alpha=Math.Min(1,Math.Max(0,(estimate-.13)/.87));
            for(int k=0;k<3;k++){
                double color=255-(255-src[b+k])/Math.Max(.08,estimate);
                double weight=Math.Min(1,(1-estimate)*1.85+(dist[i]==1?.25:0));
                pixels[b+k]=(byte)Math.Round(Math.Max(0,Math.Min(255,color*(1-weight)+src[nearest*4+k]*weight)));
            }
            pixels[b+3]=(byte)Math.Round(255*alpha);
        }
        // Discard disconnected JPEG ringing. Keep only the component attached to the sweater.
        var keep=new bool[N];
        int seed=620+400*W;
        keep[seed]=true;
        q.Enqueue(seed);
        while(q.Count!=0) {
            int i=q.Dequeue();
            for(int y=-1;y<=1;y++)for(int x=-1;x<=1;x++) {
                int j=i+y*W+x;
                if(!keep[j] && pixels[4*j+3]>12) {keep[j]=true;q.Enqueue(j);}
            }
        }
        for(int i=0;i<N;i++)if(!keep[i])pixels[4*i+3]=0;
        var edge=(byte[])pixels.Clone();
        for(int i=W;i<N-W;i++){
            if(dist[i]>2 || Lace(i))continue;
            int a=0;
            foreach(int step in steps)a+=edge[(i+step)*4+3];
            pixels[i*4+3]=(byte)((8*edge[i*4+3]+a)/12);
        }
        // Pad transparent pixels against light-coloured bilinear sampling fringes.
        for(int i=W;i<N-W;i++)if(edge[4*i+3]==0){
            int j=i;
            foreach(int step in steps)if(edge[4*(i+step)+3]>edge[4*j+3])j=i+step;
            if(j!=i)Array.Copy(pixels,j*4,pixels,i*4,3);
        }
    }
}
'@
$img=[System.Drawing.Bitmap]::new($Source)
try {
    $cut=$img.Clone([System.Drawing.Rectangle]::new(0,0,1280,1280),[System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    try {
        $bits=$cut.LockBits([System.Drawing.Rectangle]::new(0,0,1280,1280),[System.Drawing.Imaging.ImageLockMode]::ReadWrite,[System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
        try {
            $buff=[byte[]]::new(1280*1280*4)
            [Runtime.InteropServices.Marshal]::Copy($bits.Scan0,$buff,0,$buff.Length)
            [NaonaoMatte]::Extract($buff)
            [Runtime.InteropServices.Marshal]::Copy($buff,0,$bits.Scan0,$buff.Length)
        } finally {$cut.UnlockBits($bits)}
        $crop=$cut.Clone([System.Drawing.Rectangle]::new(400,40,440,1192),[System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
        try {$crop.Save($Destination,[System.Drawing.Imaging.ImageFormat]::Png)} finally {$crop.Dispose()}
    } finally {$cut.Dispose()}
} finally {$img.Dispose()}