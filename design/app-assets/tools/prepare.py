"""raw/*.png -> app/public/img/*.webp : trim to the visible pixels, resize, compress. Skips files that are up to date."""
import os, sys
from concurrent.futures import ProcessPoolExecutor
from PIL import Image
import numpy as np
R="design/app-assets/raw"; O="app/public/img"
SIZE={"tyre-side":1000,"car-swift":1200,"car-top":900,"scene-showroom":1100,"scene-pickup":1100,"scene-delivery":1100,"showroom":1100,"sidewall":1000}
def one(n):
    im=Image.open(f"{R}/{n}.png").convert("RGBA"); a=np.array(im); a[...,3][a[...,3]<10]=0; im=Image.fromarray(a)
    ys,xs=np.where(a[...,3]>24); im=im.crop((xs.min(),ys.min(),xs.max()+1,ys.max()+1))
    if n=="tyre-side": im=im.resize((max(im.size),)*2,Image.LANCZOS)
    k=1100 if n.startswith("car-") and n!="car-top" else SIZE.get(n,760)
    im.thumbnail((k,k),Image.LANCZOS); im.save(f"{O}/{n}.webp",quality=86,method=3); return f"{n} {im.size} {os.path.getsize(f'{O}/{n}.webp')//1024} KB"
if __name__=="__main__":
    os.makedirs(O,exist_ok=True)
    t=[f[:-4] for f in sorted(os.listdir(R)) if f!="logo.png" and not f.startswith("doodle")]
    t=[n for n in t if not (os.path.exists(f"{O}/{n}.webp") and os.path.getsize(f"{O}/{n}.webp")>0 and os.path.getmtime(f"{O}/{n}.webp")>os.path.getmtime(f"{R}/{n}.png"))]
    with ProcessPoolExecutor(3) as p:
        for r in p.map(one,t): print(r,flush=True)
