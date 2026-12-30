"""Splits a sheet into separate pictures by their own outlines, and builds the doodle atlas for the living background.
usage: cutout.py sheet <raw name> <size> <name,name,...> [min area]   |   cutout.py doodles"""
import sys, json, os
import numpy as np, cv2
from PIL import Image
R="design/app-assets/raw/"; I="flutter_app/assets/img/"
def parts(al, grow, least):
    d=cv2.dilate(al,np.ones((grow,grow),"uint8")); c,l,st,ce=cv2.connectedComponentsWithStats(d); return l,st,ce,[i for i in range(1,c) if st[i][4]>least]
if sys.argv[1]=="sheet":
    n,k,names=sys.argv[2],int(sys.argv[3]),sys.argv[4].split(","); im=Image.open(R+n+".png").convert("RGBA"); a=np.array(im); al=(a[...,3]>40).astype("uint8")
    l,st,ce,o=parts(al,15,int(sys.argv[5]) if len(sys.argv)>5 else 9000)
    rows=sorted(o,key=lambda i:ce[i][1]); H=a.shape[0]; two=len(names)>5 or a.shape[0]>a.shape[1]*.8
    o=sorted(o,key=lambda i:((ce[i][1]>H/2) if two else 0,ce[i][0])); print(len(o),"found",[tuple(int(v) for v in st[i][:4]) for i in o]); assert len(o)==len(names)
    for i,nm in zip(o,names):
        if nm=="-": continue
        b=a.copy(); b[...,3][l!=i]=0; b[...,3][b[...,3]<12]=0; ys,xs=np.where(b[...,3]>30); x=Image.fromarray(b).crop((xs.min(),ys.min(),xs.max()+1,ys.max()+1)); x.thumbnail((k,k),Image.LANCZOS); x.save(I+nm+".webp",quality=86,method=4); print(nm,x.size,os.path.getsize(I+nm+".webp")//1024,"KB")
else:
    g=cv2.imread(R+"doodle-pattern.png",0); s=g.shape[0]/900; ink=(g<150).astype("uint8")
    # boxes on the 900 px plan: one doodle each, checked by eye
    B=[(104,20,322,306),(337,34,453,268),(474,2,594,118),(231,280,562,456),(601,262,850,468),(30,334,212,506),(262,466,530,632),(534,470,688,642),(702,494,800,584),(50,498,254,674),(682,624,772,770),(214,654,418,724),(464,650,620,776),(30,682,210,860),(214,758,314,892),(334,782,544,870)]
    cell=150; at=Image.new("L",(cell*4,cell*4),0); out=[]
    for q,(x0,y0,x1,y1) in enumerate(B):
        c=ink[int(y0*s):int(y1*s),int(x0*s):int(x1*s)].copy(); m,l,st,ce=cv2.connectedComponentsWithStats(cv2.dilate(c,np.ones((13,13),"uint8"))); big=max(range(1,m),key=lambda i:st[i][4]); keep=[i for i in range(1,m) if i==big or (st[i][0]>3 and st[i][1]>3 and st[i][0]+st[i][2]<c.shape[1]-3 and st[i][1]+st[i][3]<c.shape[0]-3)]
        c[~np.isin(l,keep)]=0; p=Image.fromarray((c*255).astype("uint8")); p.thumbnail((cell-12,cell-12),Image.LANCZOS); at.paste(p,((q%4)*cell+(cell-p.width)//2,(q//4)*cell+(cell-p.height)//2))
    w=Image.new("RGBA",at.size,(255,255,255,0)); w.putalpha(at); w.save(I+"doodles.png",optimize=True); print(w.size,os.path.getsize(I+"doodles.png")//1024,"KB"); b=Image.new("RGB",at.size,(75,13,22)); b.paste((255,240,210),mask=at); b.save(sys.argv[2])
