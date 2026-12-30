"""Cuts a side-view walking person into body, two thighs and two shins with round joints, for real steps in Flutter.
Writes one atlas per person and lib/ui/rigs.dart."""
import numpy as np, cv2, json, sys, os
from PIL import Image
R="design/app-assets/raw/"; I="flutter_app/assets/img/"
# all points in source pixels. hem: last row that is certainly shirt, first row that is certainly trousers
P=json.load(open("design/app-assets/tools/rigs.json"))
def grid(h,w): return np.mgrid[0:h,0:w][::-1].astype("float32")
def build(n,c):
    im=Image.open(R+c["src"]+".png").convert("RGBA"); a=np.array(im); H,W=a.shape[:2]; X,Y=grid(H,W); al=a[...,3].astype("float32"); al[al<40]=0
    lab,n_=cv2.connectedComponents((al>90).astype("uint8"))[::-1][:2]
    m,l,st,_=cv2.connectedComponentsWithStats((al>90).astype("uint8")); big=1+int(np.argmax(st[1:,4])); keep=cv2.dilate((l==big).astype("uint8"),np.ones((5,5),"uint8"))>0; al[~keep]=0
    if "drop" in c:   # a thing that is drawn separately (the rolling tyre)
        dx,dy,dr=c["drop"]; inside=(X-dx)**2+(Y-dy)**2<dr*dr; save=np.zeros((H,W),bool)
        for x0,y0,x1,y1,bright in c["save"]:
            box=(X>x0)&(X<x1)&(Y>y0)&(Y<y1)
            if bright: g=(a[...,:3].min(-1)>bright)&box; g=cv2.morphologyEx(g.astype("uint8"),cv2.MORPH_CLOSE,np.ones((15,15),"uint8"))>0; box=g
            save|=box
        for poly in c.get("savepoly",[]): z=np.zeros((H,W),"uint8"); cv2.fillPoly(z,[np.array(poly,np.int32)],1); save|=z>0
        al[inside&~save]=0
    h0,h1=c["hem"]; red=(a[...,0]>c.get("red",150)); maroon=(a[...,0]<150)&(a[...,0].astype(int)-a[...,1]>25)&(a[...,2].astype(int)-a[...,1]>-4); arm=np.zeros((H,W),bool)
    for poly in c["arm"]: z=np.zeros((H,W),"uint8"); cv2.fillPoly(z,[np.array(poly,np.int32)],1); arm|=z>0
    if c.get('skin'): arm&=~(maroon&(Y>c['skin'])); arm=cv2.morphologyEx(arm.astype('uint8'),cv2.MORPH_OPEN,np.ones((9,9),'uint8'))>0
    red=cv2.morphologyEx(red.astype('uint8'),cv2.MORPH_CLOSE,np.ones((21,21),'uint8'))>0
    body=(Y<h0)|((Y<h1)&red)|arm; hem=(h0+h1)//2
    base=a.astype("float32").copy(); base[...,3]=al
    # trousers go on upwards under the shirt, so nothing opens when a leg swings
    up=base.copy(); k=120; lo=h1+4
    for y in range(max(0,lo-k),lo): up[y]=up[min(H-1,2*lo-y)]
    up[arm]=0
    parts={}; b=base.copy(); b[~body,3]=0; parts["body"]=b
    cx=c["split"]
    for s,near in (("a",1),("b",0)):
        hip,knee,ank=[np.array(c[s][i],"float32") for i in ("hip","knee","ankle")]; d=(ank-hip)/np.linalg.norm(ank-hip); pr=(X-knee[0])*d[0]+(Y-knee[1])*d[1]
        side=(X>=cx) if c[s]["side"]=="r" else (X<cx); rh,rk=c[s]["r"]; own=(side&(Y>lo-2))|((X-hip[0])**2+(Y-hip[1])**2<rh*rh); jk=(X-knee[0])**2+(Y-knee[1])**2<rk*rk
        for nm,mask in (("thigh",own&((pr<=0)|jk)),("shin",side&((pr>0)|jk)&(Y>lo))):
            q=up.copy(); q[~mask,3]=0
            if not near: q[...,:3]*=.78
            parts[nm+s]=q
    k=c["high"]/H; out={}; x=0; crops=[]
    for nm,q in parts.items():
        q=cv2.GaussianBlur(q[...,3],(0,0),.8)[...,None]*0+q; z=Image.fromarray(q.clip(0,255).astype("uint8")); bb=Image.fromarray((q[...,3]>8).astype("uint8")*255).getbbox(); z=z.crop(bb); s=(max(1,round(z.width*k)),max(1,round(z.height*k))); crops.append(z.resize(s,Image.LANCZOS)); out[nm]=[x,0,*s,bb[0]*k,bb[1]*k]; x+=s[0]+4
    at=Image.new("RGBA",(x,max(q.height for q in crops)),(0,0,0,0)); 
    for (nm,o),q in zip(out.items(),crops): at.paste(q,(o[0],0))
    at.save(I+f"w-{n}.webp",quality=88,method=4); print(n,at.size,os.path.getsize(I+f"w-{n}.webp")//1024,"KB")
    f=lambda v:f"Offset({v[0]*k:.1f}, {v[1]*k:.1f})"; r=lambda v:"Bit("+", ".join(f"{q:.1f}" for q in v)+")"; leg=lambda s:f"Leg({r(out['thigh'+s])}, {r(out['shin'+s])}, {f(c[s]['hip'])}, {f(c[s]['knee'])}, {f(c[s]['ankle'])}, {c[s]['sole']*k:.1f})"
    return f"  '{n}': Rig('w-{n}', Size({W*k:.1f}, {H*k:.1f}), {r(out['body'])}, {leg('a')}, {leg('b')}),\n"
L=[build(n,c) for n,c in P.items() if os.path.exists(R+c["src"]+".png")]
open("flutter_app/lib/ui/rigs.dart","w").write("// Written by design/app-assets/tools/rig.py\nimport 'package:flutter/widgets.dart';\nimport 'walk.dart';\n\nconst rigs = <String, Rig>{\n"+"".join(L)+"};\n")
