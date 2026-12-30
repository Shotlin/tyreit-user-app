import cv2, numpy as np, potrace, math, json, sys
im=cv2.imread("design/app-assets/raw/logo.png"); h,w=im.shape[:2]
s=4; big=cv2.resize(im,None,fx=s,fy=s,interpolation=cv2.INTER_CUBIC).astype(int)
b,g,r=big[...,0],big[...,1],big[...,2]
mask=((r<150)&(g<120)).astype(np.uint8)
n,lab,st,ce=cv2.connectedComponentsWithStats(mask,connectivity=4)
comps=sorted([i for i in range(1,n) if st[i,4]>40000],key=lambda i:st[i,0])
print(len(comps),[ (st[i]/s).round().tolist() for i in comps])
def trace(m):
    # fill tiny holes (the two slashes on each t), keep the counter of e
    inv=(1-m).astype(np.uint8); k,l2,s2,_=cv2.connectedComponentsWithStats(inv,connectivity=4)
    for j in range(1,k):
        if s2[j,4]<1100*s*s: m[l2==j]=1
    m=(cv2.GaussianBlur(m.astype(np.float32),(0,0),2.5)>.5)
    p=potrace.Bitmap(m).trace(turdsize=100,alphamax=1.2,opttolerance=1.2)
    f=lambda q:f"{q.x/s:.1f} {q.y/s:.1f}"; d=""
    for c in p:
        d+="M"+f(c.start_point)
        for q in c.segments:
            d+= (f"L{f(q.c)}L{f(q.end_point)}" if q.is_corner else f"C{f(q.c1)} {f(q.c2)} {f(q.end_point)}")
        d+="Z"
    return d
out=[]
for i in comps:
    x,y,ww,hh,_=st[i]; out.append(dict(d=trace((lab==i).astype(np.uint8)),x=x/s,y=y/s,w=ww/s,h=hh/s))
json.dump(out,open("design/app-assets/logo-paths.json","w"))
for o in out: print(round(o['x']),round(o['y']),round(o['w']),round(o['h']),len(o['d']))
