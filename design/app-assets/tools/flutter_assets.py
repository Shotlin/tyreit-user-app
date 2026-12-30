"""Everything the Flutter app needs besides the frames: art, fonts, sounds, logo path, Hindi strings."""
import re, json, os, wave, struct, math, random, glob, sys
import numpy as np
from PIL import Image
from fontTools.ttLib import TTFont
F="flutter_app/"; R="design/app-assets/raw/"; I=F+"assets/img/"
def cut(im):
    a=np.array(im.convert("RGBA")); a[...,3][a[...,3]<12]=0; ys,xs=np.where(a[...,3]>30); return Image.fromarray(a).crop((xs.min(),ys.min(),xs.max()+1,ys.max()+1))
def save(im,n,k,q=84): im.thumbnail((k,k),Image.LANCZOS); im.save(I+n+".webp",quality=q,method=4); print(n,im.size,os.path.getsize(I+n+".webp")//1024,"KB")
what=sys.argv[1]
if what=="art":
    for n,k in dict([("fitter-back",900),("car-34",1200),("fitter-roll",900),("driver-solo",1000),("courier-solo",1000),("van",1100),("interior-layers",1000)]).items(): save(cut(Image.open(R+n+".png")),n,k)
    for n in ["strip-fort","strip-city","strip-highway","strip-monsoon"]:
        im=Image.open(R+n+".png").convert("RGBA"); b=cut(im); save(b,n,1500,80)
    for n,k in [("workshop-bg",1300),("tread-new",900),("tread-worn",900)]: save(Image.open(R+n+".png").convert("RGB"),n,k,78)
    p=Image.open(R+"props.png").convert("RGBA"); w,h=p.size
    # objects are found by their own outlines, so nothing is cut even if a cell is not perfectly centred
    import cv2
    al=(np.array(p)[...,3]>40).astype("uint8"); al=cv2.dilate(al,np.ones((25,25),"uint8")); c,l,st,ce=cv2.connectedComponentsWithStats(al); o=sorted([i for i in range(1,c) if st[i][4]>6000],key=lambda i:(ce[i][1]>h/2,ce[i][0])); assert len(o)==8,len(o)
    for i,n in zip(o,"wrench gauge jack chai key cone cross depth".split()):
        a=np.array(p); a[...,3][l!=i]=0; save(cut(Image.fromarray(a)),"p-"+n,520)
    for f in glob.glob("app/public/img/*.webp"):
        n=os.path.basename(f)
        if not n.startswith("scene-"): open(I+n,"wb").write(open(f,"rb").read())
if what=="rest":
    B="app/node_modules/"
    for s,o in [("@fontsource-variable/anek-latin/files/anek-latin-latin-standard-normal","AnekLatin"),("@fontsource-variable/anek-latin/files/anek-latin-latin-ext-standard-normal","AnekExt"),("@fontsource-variable/anek-devanagari/files/anek-devanagari-devanagari-standard-normal","AnekDeva"),("@fontsource/kalam/files/kalam-latin-700-normal","Kalam"),("@fontsource/kalam/files/kalam-devanagari-700-normal","KalamDeva")]:
        t=TTFont(B+s+".woff2"); t.flavor=None; t.save(F+f"assets/fonts/{o}.ttf"); print(o,os.path.getsize(F+f"assets/fonts/{o}.ttf")//1024)
    r=22050; random.seed(4)
    def syn(n,L,fn):
        N=int(r*L); d=[fn(i/r,i/r/L) for i in range(N)]; m=max(map(abs,d)) or 1; w=wave.open(F+f"assets/sfx/{n}.wav","wb"); w.setnchannels(1); w.setsampwidth(2); w.setframerate(r); w.writeframes(b"".join(struct.pack("<h",int(max(-1,min(1,x/m*.86))*32000)) for x in d)); w.close()
    st={"l":0.}; N=lambda k:(st.__setitem__("l",st["l"]+(random.uniform(-1,1)-st["l"])*k),st["l"])[1]; sn=lambda f,t:math.sin(2*math.pi*f*t)
    syn("tick",.04,lambda t,k:(random.uniform(-1,1)*.5+sn(2200,t))*math.exp(-t*190))
    syn("thud",.28,lambda t,k:math.sin(2*math.pi*(95*t-90*t*t))*math.exp(-t*17))
    syn("roll",.9,lambda t,k:N(.035)*math.sin(math.pi*k)**1.5*(.7+.3*math.sin(t*95)))
    syn("wrench",.5,lambda t,k:(N(.4)*(1 if sn(27,t)>.1 else .16)+.12*sn(190+60*k,t))*min(1,k*14)*(1-k)**.6)
    syn("whoosh",.42,lambda t,k:N(.05+.25*math.sin(math.pi*k))*math.sin(math.pi*k)**2)
    def bell(t,f,s): u=t-s; return 0 if u<0 else (sn(f,u)+.35*sn(2*f,u)+.15*sn(3.01*f,u))*math.exp(-u*7)*min(1,u*200)
    syn("done",1.0,lambda t,k:(bell(t,587,0)+bell(t,740,.12)+bell(t,880,.24))*min(1,(1-k)*8))
    syn("pop",.09,lambda t,k:math.sin(2*math.pi*(320*t+1800*t*t))*math.exp(-t*38))
    s=open("app/src/components/logoPaths.ts",encoding="utf8").read(); L=json.loads(s[s.index("= [{")+2:].strip().rstrip(";"))
    os.makedirs(F+"lib/data",exist_ok=True)
    open(F+"lib/ui/logo_paths.dart","w").write("// Traced from the generated logo by design/app-assets/tools/trace_logo.py\nconst logoPaths = <String>[\n"+",\n".join("  '"+x["d"]+"'" for x in L)+",\n];\n") if os.makedirs(F+"lib/ui",exist_ok=True) is None else 0
    h=open("app/src/lib/hi.ts",encoding="utf8").read(); m=re.findall(r'^\s*("(?:[^"\\]|\\.)*")\s*:\s*("(?:[^"\\]|\\.)*")',h,re.M); q=lambda s:"'"+json.loads(s).replace("\\","\\\\").replace("'","\\'").replace("$","\\$").replace("\n","\\n")+"'"
    open(F+"lib/data/hi.dart","w",encoding="utf8").write("// Hindi. Needs a read-through by a native speaker in Jhansi before launch.\nconst hiBase = <String, String>{\n"+"".join(f"  {q(a)}: {q(b)},\n" for a,b in dict(m).items())+"};\n"); print(len(m),"Hindi strings")
if what=="seq":
    src=sys.argv[2]; k=int(sys.argv[3]); size=tuple(map(int,sys.argv[4].split("x")))
    from concurrent.futures import ThreadPoolExecutor
    def one(f): im=Image.open(f).convert("RGBA").resize(size,Image.LANCZOS); im.save(F+"assets/seq/"+os.path.basename(f)[:-4]+".webp",quality=74,method=4)
    with ThreadPoolExecutor(3) as p: list(p.map(one,sorted(glob.glob(src+"/*.png"))))
    print(sum(os.path.getsize(f) for f in glob.glob(F+"assets/seq/*"))//1024,"KB in seq")
