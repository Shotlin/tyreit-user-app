"""Find both wheel circles in every side-view car so the app can turn the real wheels."""
import cv2, numpy as np, json, glob, os
from PIL import Image
out={}
for p in sorted(glob.glob("app/public/img/car-*.webp")):
    n=os.path.basename(p)[:-5]
    if n=="car-top": continue
    im=Image.open(p).convert("RGBA"); w,h=im.size; al=np.asarray(im)[...,3]; bg=Image.new("RGBA",im.size,(255,255,255,255)); bg.alpha_composite(im); g=cv2.cvtColor(np.asarray(bg.convert("RGB")),cv2.COLOR_RGB2GRAY)
    r=[]
    for x0 in (0,w//2):
        # lowest visible pixels of each half = the tyre's contact point: gives the centre x and bottom y
        a=al[:,x0:x0+w//2]>128; bot=max(np.where(a.any(1))[0]); xs=np.where(a[bot-3])[0]; cx=x0+xs.mean()
        best=(-1,0,0)
        for rad in np.arange(w*.066,w*.1,1):       # radius whose lower arc hugs the silhouette
            cy=bot-rad; th=np.linspace(np.pi*.12,np.pi*.88,60); px=cx+rad*np.cos(th); py=cy+rad*np.sin(th)
            ins=al[(py-3).astype(int).clip(0,h-1),px.astype(int).clip(0,w-1)]>128; outs=al[(py+4).astype(int).clip(0,h-1),px.astype(int).clip(0,w-1)]<128; s=(ins&outs).mean()
            if s>best[0]: best=(s,rad,cy)
        r.append([round(cx/w,4),round(best[2]/h,4),round(best[1]/w,4)]); print(n,x0>0,round(best[0],2),r[-1])
    out[n]=dict(ar=round(w/h,4),w=r)
open("app/src/data/wheels.json","w").write(json.dumps(out))
