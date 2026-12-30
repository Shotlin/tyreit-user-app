"""Ink sheets -> small vector files used as CSS masks, so doodles can take any colour and stay sharp."""
import cv2, numpy as np, potrace, sys, os
O="app/public/img"
def svg(mask,out,w,h,S=2):
    m=cv2.resize(mask,(w*S,h*S),interpolation=cv2.INTER_CUBIC)<=.5; f=lambda q:f"{q.x/S:.1f} {q.y/S:.1f}"; d=""
    for c in potrace.Bitmap(m).trace(turdsize=20,alphamax=1.1,opttolerance=.5):
        d+="M"+f(c.start_point)+"".join(f"L{f(q.c)}L{f(q.end_point)}" if q.is_corner else f"C{f(q.c1)} {f(q.c2)} {f(q.end_point)}" for q in c.segments)+"Z"
    open(f"{O}/{out}.svg","w").write(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w} {h}"><path d="{d}" fill-rule="evenodd"/></svg>'); print(out,w,h,os.path.getsize(f"{O}/{out}.svg")//1024,"KB",flush=True)
def ink(p): g=cv2.imread(p,0).astype(np.float32); return np.clip((200-g)/140,0,1)
def cells(p,cols,rows,names,size=300):
    a=ink(p); H,W=a.shape
    # Blobs belong to the cell that holds their centre, so nothing is sliced by the grid.
    n,lab,st,ce=cv2.connectedComponentsWithStats((cv2.dilate(a,np.ones((9,9)))>.3).astype(np.uint8)); cell=(ce[:,0]//(W/cols)+cols*(ce[:,1]//(H/rows))).astype(int)
    for i,nm in enumerate(names):
        if not nm: continue
        ids=[j for j in range(1,n) if cell[j]==i and st[j,4]>60]
        if not ids: print("empty",nm); continue
        m=np.isin(lab,ids)*a; ys,xs=np.where(m>.3); m=m[ys.min():ys.max()+1,xs.min():xs.max()+1]; h,w=m.shape; k=size/max(h,w); w2,h2=int(w*k)+8,int(h*k)+8
        c=np.zeros((h2,w2),np.float32); r=cv2.resize(m,(w2-8,h2-8),interpolation=cv2.INTER_AREA); c[4:4+r.shape[0],4:4+r.shape[1]]=r; svg(c,"d-"+nm,w2,h2)
if __name__=="__main__":
    if sys.argv[1]=="cells": cells(sys.argv[2],int(sys.argv[3]),int(sys.argv[4]),sys.argv[5].split(","))
    else: a=ink(sys.argv[2]); a=cv2.resize(a,(640,640),interpolation=cv2.INTER_AREA); svg(a,"pattern",640,640,2)
