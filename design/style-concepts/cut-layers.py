import numpy as np, cv2, json, os, sys
PART=sys.argv[1]
from scipy import ndimage as nd
from PIL import Image
rng=np.random.default_rng(4); OUT='board/l/'; M={}
def load(n): return np.array(Image.open(f'mockups/{n}.png').convert('RGB')).astype(np.float32)
def save(name,rgb,a,x,y,boil=0,q=86,keep=False):
    rgba=np.dstack([np.clip(rgb,0,255),np.clip(a,0,1)*255]).astype(np.uint8)
    if not keep:
        ys,xs=np.where(rgba[...,3]>8)
        if len(ys)==0: print('EMPTY',name); return
        p=4; y0,y1,x0,x1=max(ys.min()-p,0),ys.max()+p,max(xs.min()-p,0),xs.max()+p
        rgba=rgba[y0:y1,x0:x1]; x+=int(x0); y+=int(y0)
    h,w=rgba.shape[:2]; f=1
    if boil:
        fr=[]; f=3; yy,xx=np.mgrid[0:h,0:w].astype(np.float32); pm=rgba.astype(np.float32); pm[...,:3]*=pm[...,3:]/255
        for i in range(3):
            d=[cv2.GaussianBlur(rng.standard_normal((h,w)).astype(np.float32),(0,0),7) for _ in 'xy']; d=[v/(v.std()+1e-6)*boil for v in d]
            r=cv2.remap(pm,xx+d[0],yy+d[1],cv2.INTER_LINEAR); al=r[...,3:]; r[...,:3]=r[...,:3]*255/np.maximum(al,1); fr.append(np.clip(r,0,255).astype(np.uint8))
        rgba=np.hstack(fr)
    Image.fromarray(rgba).save(f'{OUT}{name}.webp',quality=q,method=4); M[name]=[int(x),int(y),int(w),int(h),f]
def cleanpatch(im,bad,s):
    c=cv2.blur(bad.astype(np.float32),(s,s)); h,w=c.shape; c[:s]=c[-s:]=9; c[:,:s]=c[:,-s:]=9
    y,x=np.unravel_index(c.argmin(),c.shape); print('patch',y,x,c.min()); return im[y-s//2:y+s//2,x-s//2:x+s//2]
def texture(p,h,w):
    s=p.shape[0]; o=np.zeros((h+2*s,w+2*s,3),np.float32); W=np.zeros((h+2*s,w+2*s,1),np.float32)
    mean=p.mean((0,1)); p=p-cv2.GaussianBlur(p,(0,0),s/5)+mean
    k=np.minimum.outer(np.hanning(s),np.hanning(s))[...,None].astype(np.float32)+1e-3; k=k**2
    for y in range(0,h+s,s//2):
        for x in range(0,w+s,s//2):
            t=np.rot90(p,rng.integers(4)); t=t[:,::-1] if rng.random()<.5 else t; o[y:y+s,x:x+s]+=(t-mean)*k; W[y:y+s,x:x+s]+=k**2
    return (o/np.sqrt(W)+mean)[s//2:s//2+h,s//2:s//2+w]
def spectral(p,h,w):
    g=p.mean(2); g=g-cv2.GaussianBlur(g,(0,0),12)+g.mean(); F=np.abs(np.fft.fft2(g-g.mean()))
    k=np.real(np.fft.ifft2(F)); k=np.fft.fftshift(k); n=cv2.filter2D(rng.standard_normal((h,w)).astype(np.float32),-1,k.astype(np.float32)[k.shape[0]//2-12:k.shape[0]//2+13,k.shape[1]//2-12:k.shape[1]//2+13])
    o=np.empty(h*w,np.float32); o[np.argsort(n.ravel())]=np.interp(np.linspace(0,1,h*w),np.linspace(0,1,g.size),np.sort(g.ravel())); o=o.reshape(h,w)
    return o[...,None]*(p.mean((0,1))/p.mean())
def comps(m,f):
    lab,n=nd.label(m); o=np.zeros(m.shape,bool); 
    for i,sl in enumerate(nd.find_objects(lab)):
        q=lab[sl]==i+1; ys,xs=np.where(q)
        if f(xs.mean()+sl[1].start,ys.mean()+sl[0].start,len(ys),(sl[1].start,sl[0].start,sl[1].stop,sl[0].stop)): o[sl]|=q
    return o
def rect(m,x0,y0,x1,y1): r=np.zeros_like(m); r[y0:y1,x0:x1]=m[y0:y1,x0:x1]; return r
def unmix(im,a,bg): a3=np.maximum(a,.02)[...,None]; return np.clip((im-(1-a3)*bg)/a3,0,255)

H,W=1828,860; yy,xx=np.mgrid[0:H,0:W]
if PART=='a':
    # ---------- A
    A=load('a-home'); H,W=A.shape[:2]; R,G,B=A[...,0],A[...,1],A[...,2]
    bg=np.median(A[60:140,560:800].reshape(-1,3),0); print('red',bg)
    ink=np.clip(np.maximum((np.minimum(G,B)-22)/195,(bg[0]*.93-R)/(bg[0]*.8)),0,1); ink[1684:]=0; ink[:55]=0
    base=texture(cleanpatch(A,ink>.08,84),H,W); base[1684:]=A[1684:]; 
    st=ink[:55]; sb=np.clip((np.minimum(G,B)[:55]-22)/195,0,1)[...,None]; base[:55]=base[:55]*(1-sb)+255*sb
    P=[(745,640),(790,652),(822,672),(824,692),(790,711),(720,722),(600,726),(500,727),(400,728),(300,733),(200,746),(125,768),(68,805),(36,858),(27,905),(33,945),(46,985),(50,1030),(41,1080),(33,1125),(42,1160),(78,1186),(140,1196),(215,1198),(280,1195),(350,1190),(420,1186),(490,1186),(560,1187),(625,1191),(685,1200),(740,1212),(790,1235),(825,1272),(836,1312),(824,1350),(780,1376),(710,1392),(650,1398),(580,1400),(500,1399),(400,1399),(290,1402),(220,1414),(160,1431),(100,1456),(50,1497),(26,1540),(23,1580),(42,1625),(85,1662),(130,1685),(180,1708)]
    line=np.ones((H,W),np.uint8); cv2.polylines(line,[np.array(P)],False,0,1); dist=cv2.distanceTransform(line,cv2.DIST_L2,5)
    # tyre
    neutral=(R-np.maximum(G,B)<70); t=rect(neutral,436,262,806,716).astype(bool); white=np.minimum(G,B)>150
    yy,xx=np.mgrid[0:H,0:W]
    t&=~(white&(yy>600)&(xx<625)); t&=~(white&(yy>610)&(xx>752)); t&=~(white&(yy<290)&(xx<700)&(yy<282)); 
    t=nd.binary_opening(t,iterations=2); lab,n=nd.label(t); t=lab==np.argmax(np.bincount(lab.ravel())[1:])+1; t=nd.binary_fill_holes(nd.binary_closing(t,iterations=6)); t=nd.binary_opening(t,iterations=9); t[709:]=0
    hc=cv2.convexHull(np.argwhere(t)[:,::-1].astype(np.int32)); tt=np.zeros((H,W),np.uint8); cv2.fillPoly(tt,[hc],1); t=tt>0
    ta=cv2.GaussianBlur(nd.binary_erosion(t,iterations=1).astype(np.float32),(0,0),.8); save('a_tyre',A,ta,0,0)
    tg=nd.binary_dilation(t,iterations=3); ink2=ink.copy(); ink2[tg]=0
    road=np.where(dist<37,ink2,0); 
    mp=np.zeros((H,W),np.uint8); cv2.fillPoly(mp,[np.array([(288,1660),(298,1560),(312,1462),(326,1424),(350,1396),(384,1380),(420,1377),(456,1382),(488,1400),(510,1430),(522,1470),(532,1560),(542,1660)])],1); mr=mp>0
    bp=np.zeros((H,W),np.uint8); cv2.fillPoly(bp,[np.array([(630,1262),(800,1237),(806,1300),(640,1316)])],1); road[mr|(bp>0)]=0
    slabm=nd.binary_fill_holes(nd.binary_opening(rect(ink2>.4,58,762,836,1168)&(dist>30),iterations=2)); road[slabm]=0; road[1684:]=0
    # road is filled where hidden by tyre/milestone
    rp=np.zeros((H,W),np.uint8); cv2.polylines(rp,[np.array(P)],False,1,50); hole=(rp>0)&(mr|tg|(bp>0)); road=np.where(hole,1,road); save('a_road',np.full_like(A,250),road,0,0,keep=True)
    rest=ink2.copy(); rest[(road>.05)]=0
    def spr(name,x0,y0,x1,y1,boil=1.3,fill=True,sub=None):
        a=rect(rest,x0,y0,x1,y1); 
        if fill: f=nd.binary_fill_holes(nd.binary_closing(a>.5,iterations=2)); f=nd.binary_erosion(f,iterations=1); a=np.maximum(a,f)
        save(name,unmix(A,a,bg),a,0,0,boil); rest[y0:y1,x0:x1]=0
    im=A
    spr('a_logo',25,65,415,232,1); spr('a_cart',398,100,566,198,1.2,False); 
    hm=rect(rest,25,245,440,552); hh=nd.binary_dilation(comps(hm>.3,lambda x,y,n,b:n>420 and x<430 and not(b[1]>528)),iterations=2)
    for nm,c in (('a_head1',lambda x,y,n,b:y<392),('a_head2',lambda x,y,n,b:y>=392)):
        q=comps(hh,c); a=np.where(q,rest,0); save(nm,unmix(A,a,bg),a,0,0,1); rest[q]=0
    spr('a_run',555,118,780,282,1.5,False); spr('a_sp1',400,255,548,342,1.5,False); du=(yy>578)&(yy<706)&(xx<606)&(((xx>322)&(yy>626))|(xx>380)); keepd=rest.copy(); rest[du]=0; spr('a_sp2',296,528,432,628,1.5,False); rest[du]=keepd[du]
    spr('a_dust',322,578,606,706,1.8,False); spr('a_fort',0,560,330,702,1,False)
    # slab
    sl=A.copy(); boxes={'a_car':(98,893,330,996),'a_bike':(362,880,548,993),'a_scoot':(596,880,766,993)}; sa={}
    wh=np.median(A[1000:1040,280:390].reshape(-1,3),0)
    for k,(x0,y0,x1,y1) in boxes.items():
        a=np.clip((235-A[...,0])/200,0,1); a=rect(a,x0,y0,x1,y1); save(k,np.full_like(A,12),a,0,0,1.2); sl[y0:y1,x0:x1]=wh
    bx=(94,1046,774,1146); b=rect((A[...,0]<120),*bx); b=nd.binary_fill_holes(b); save('a_btn',A,cv2.GaussianBlur(b.astype(np.float32),(0,0),.7),0,0); sl[bx[1]:bx[3],bx[0]:bx[2]]=wh
    s_a=cv2.GaussianBlur(slabm.astype(np.float32),(0,0),.8); save('a_slab',sl,s_a,0,0); rest[nd.binary_dilation(slabm,iterations=4)]=0
    for i,r in enumerate([(26,1236,164,1388),(176,1232,316,1376),(325,1234,466,1368),(474,1234,622,1366),(630,1234,806,1362)]): spr(f'a_sign{i}',*r,1)
    ma=np.where(mr,np.maximum(ink2,nd.binary_erosion(mr,iterations=7)),0); save('a_mile',unmix(A,ma,bg),ma,0,0,.8); rest[mr]=0; spr('a_auto',48,1470,246,1598,1.2,False); spr('a_cow',626,1420,792,1517,1.2,False); spr('a_steam',724,1553,776,1600,2,False); spr('a_misc',0,560,860,1684,.9,False)
    Image.fromarray(np.clip(base,0,255).astype(np.uint8)).save(OUT+'a_bg.webp',quality=88)
if PART in 'ab':
    # rim (from the generated side-on tyre)
    T=np.array(Image.open('assets/tyre-side.png').convert('RGB')).astype(np.float32); g=T[...,1]-np.maximum(T[...,0],T[...,2]); al=1-np.clip((g-14)/90,0,1)
    T2=T.copy(); T2[...,1]=np.minimum(T[...,1],np.maximum(T[...,0],T[...,2])+3)
    ys,xs=np.where(al>.6); cx,cy,r=(xs.min()+xs.max())/2,(ys.min()+ys.max())/2,(xs.max()-xs.min())/2; print('side',cx,cy,r)
    def disc(name,rr,size,gain,off,holes):
        Mx=np.float32([[size/2/rr,0,size/2-cx*size/2/rr],[0,size/2/rr,size/2-cy*size/2/rr]]); a=al if not holes else np.ones_like(al)
        c=T2*al[...,None]+(np.array([10,8,8]))*(1-al[...,None]) if holes else T2
        q=cv2.warpAffine(np.dstack([np.clip(c*gain+off,0,255),a*255]).astype(np.float32),Mx,(size,size),flags=cv2.INTER_AREA)
        y,x=np.mgrid[0:size,0:size]; e=np.clip(size/2-1-np.hypot(x-size/2+.5,y-size/2+.5),0,1); q[...,3]*=e; Image.fromarray(np.clip(q,0,255).astype(np.uint8)).save(OUT+name+'.webp',quality=88)
    disc('a_rim',455,360,3.6,-40,True); disc('b_tyre',r+1,1254,1.5,-6,True)

if PART=='b':
    # ---------- B
    Bm=load('b-home'); lum=Bm.mean(2); redn=Bm[...,0]-np.maximum(Bm[...,1],Bm[...,2])
    bad=(lum>62)|(redn>40); bad[:330]=1; tar=spectral(Bm[1420:1505,672:856],H,W)
    bb=Bm.copy(); m=np.zeros((H,W),np.float32); m[341:1424]=1; m=cv2.GaussianBlur(m,(0,0),2)[...,None]; bb=bb*(1-m)+tar*m
    def chalk(name,x0,y0,x1,y1,cutf=None,lo=118):
        a=np.maximum(np.clip((lum-lo)/70,0,1),np.clip((redn-70)/60,0,1)); a=rect(a,x0,y0,x1,y1)
        if cutf is not None: a[cutf]=0
        a=np.where(nd.binary_opening(cv2.GaussianBlur(a,(0,0),2)>.13,iterations=1),a,0); c=np.where((redn>60)[...,None],[255,42,35],[244,242,238]).astype(np.float32); save(name,c,a,0,0,1.3)
    chalk('b_flag',0,366,272,692,(xx>148)&(yy>486)); chalk('b_gun',8,988,326,1250,(xx>225)&(yy>1205)); chalk('b_jack',362,926,860,1240,(xx<580)&(yy<1140),150)
    def crop(name,im,x0,y0,x1,y1,a=None,fe=0,**k):
        al=np.ones((y1-y0,x1-x0),np.float32) if a is None else a[y0:y1,x0:x1]
        save(name,im[y0:y1,x0:x1],al,x0,y0,**k)
    ba=np.maximum(np.clip((redn-40)/70,0,1),rect(nd.binary_fill_holes(nd.binary_closing(redn>90,iterations=4)),60,1290,800,1395).astype(np.float32)); crop('b_btn',Bm,8,1262,856,1420,ba)

    al=np.maximum(np.clip((lum-52)/90,0,1),np.clip((redn-30)/90,0,1)); tb=np.array([20,19,20.])
    for nm,q in (('b_logo',(55,72,620,190)),('b_head',(34,205,840,300)),('b_under',(100,298,620,340))): save(nm,unmix(Bm,al,tb),rect(al,*q),0,0)
    for x0,y0,x1,y1 in [(55,72,620,190),(34,205,840,300),(100,298,620,340)]:
        m=np.zeros((H,W),np.float32); m[y0:y1,x0:x1]=1; m=cv2.GaussianBlur(m,(0,0),3)[...,None]; bb=bb*(1-m)+tar*m
    Image.fromarray(np.clip(bb,0,255).astype(np.uint8)).save(OUT+'b_bg.webp',quality=86)

if PART=='c':
    # ---------- C
    C=load('c-home'); cb=C.copy(); w0=np.median(C[560:600,240:270].reshape(-1,3),0); print('white',w0)
    non=np.clip((247-C.min(2))/60,0,1)
    def cspr(name,x0,y0,x1,y1,mask=None,erase=True,fill=True,**k):
        a=rect(non,x0,y0,x1,y1); 
        if mask is not None: a=a*mask
        if fill: a=np.maximum(a,nd.binary_fill_holes(a>.6).astype(np.float32))
        save(name,unmix(C,a,w0),a,0,0,**k)
        if erase: cb[nd.binary_dilation(a>.02,iterations=3)]=w0
    D=np.hypot(xx-427.5,yy-438.5)
    ta=np.clip(144-D,0,1)*np.clip(D-60,0,1); save('c_tyre',C[293:585,282:574],ta[293:585,282:574],282,293,keep=True)
    # petal: top one, cleaned
    pm=(D>138)&(xx>388)&(xx<468)&(yy<305)&(yy>206); lab,n=nd.label((non>.35)&pm); pl=lab==lab[250,428]; pa=nd.binary_fill_holes(pl)
    save('c_petal',unmix(C,np.maximum(non*pl,nd.binary_erosion(pa,iterations=1)),w0),np.maximum(non*pl,nd.binary_erosion(pa,iterations=1)),0,0)
    lab,n=nd.label((non>.35)&(D>140)&(D<245)); ids=np.unique(lab[(D>140)&(D<150)]); ids=ids[ids>0]; ring=np.isin(lab,ids)|(D<146); cb[nd.binary_dilation(ring,iterations=3)]=w0
    gl=(xx>197)&(xx<246)&(yy>334)&(yy<542); gr=(xx>612)&(xx<660)&(yy>334)&(yy<542)
    gl=nd.binary_dilation(comps((non>.35)&gl,lambda x,y,n,b:x<228 and n>30),iterations=2); gr=nd.binary_dilation(comps((non>.35)&gr,lambda x,y,n,b:x>630 and n>30),iterations=2); cspr('c_garL',197,334,246,542,gl); cspr('c_garR',612,334,660,542,gr)
    lab,n=nd.label((non>.4)&~gl&~gr&(yy>258)&(yy<668)&(xx>9)&(xx<849)&(D>150)); 
    for nme,sx in (('c_peaL',165),('c_peaR',690)):
        l=lab[400,sx]; mm=nd.binary_dilation(lab==l,iterations=2); ys,xs=np.where(mm); print(nme,l,xs.min(),xs.max(),ys.min(),ys.max()); cspr(nme,xs.min(),ys.min(),xs.max()+1,ys.max()+1,mm)
    sat=C.max(2)-C.min(2); blk=nd.binary_dilation((sat<45)&(C.max(2)<150)&(yy>612)&(yy<672),iterations=2); cspr('c_eyeL',310,612,412,672,blk); cspr('c_eyeR',446,612,546,672,blk)
    notyel=nd.binary_opening(~((C[...,0]>190)&(C[...,1]>130)&(C[...,2]<200)),iterations=1)
    for i,(x,y) in enumerate(zip([35,88,145,206,264,320,375,485,539,594,647,709,773,823],[254,236,224,211,203,201,201,201,201,207,216,227,239,256])): cspr(f'c_tas{i}',x-13,y,x+14,y+34,notyel,fill=False)
    bl,_=nd.label((non>.4)&(yy>655)&(yy<812)&(xx>16)&(xx<842)); bm=nd.binary_dilation(bl==bl[700,430],iterations=2); cspr('c_ban',18,655,842,812,bm)
    def solid(name,x0,y0,x1,y1): save(name,C[y0:y1,x0:x1],np.ones((y1-y0,x1-x0)),x0,y0,keep=True)
    for k,v,p in (('car',(84,972,372,1118),(24,951,417,1177)),('bike',(505,960,765,1120),(439,951,834,1177)),('scoot',(98,1205,332,1390),(24,1197,417,1445)),('truck',(505,1205,775,1392),(439,1197,834,1445))):
        vm=nd.binary_dilation(comps((rect(non,*v)>.35),lambda x,y,n,b:not((y<v[1]+45) and (x<v[0]+45 or x>v[2]-45) and n<900)),iterations=2); cspr('c_'+k,*v,vm); x0,y0,x1,y1=p; save('c_p_'+k,cb[y0:y1,x0:x1],np.ones((y1-y0,x1-x0)),x0,y0,keep=True); cb[y0:y1,x0:x1]=[222,27,27]
    redc=np.median(C[150:170,8+20:55].reshape(-1,3),0)
    def halo(name,poly,im=C):
        a=np.zeros((H,W),np.uint8); cv2.fillPoly(a,[np.array(poly)],1); a=a.astype(np.float32); save(name,im,cv2.GaussianBlur(cv2.erode(a,np.ones((3,3))),(0,0),1.5),0,0); return a
    def plug(a,src):
        global cb; f=cv2.GaussianBlur(cv2.dilate(a,np.ones((5,5))),(0,0),1.5)[...,None]; cb=cb*(1-f)+src*f
    rt=np.array([201.,6,11])+cv2.GaussianBlur(rng.standard_normal((H,W)).astype(np.float32),(0,0),1.2)[...,None]*4
    top=np.median(C[80:95,300:560:7].reshape(-1,3),0); print(redc,top)
    for nm,pl in (('c_swL',[(54,140),(90,102),(140,136),(158,162),(134,198),(72,200)]),('c_swR',[(572,142),(594,116),(638,80),(676,120),(646,152),(656,184),(606,184)])): plug(halo(nm,pl),rt)
    plug(halo('c_logo',[(160,112),(300,84),(440,82),(582,92),(570,182),(440,180),(180,198)]),rt)
    l=halo('c_lem',[(80,1470),(104,1470),(106,1480),(128,1500),(140,1530),(128,1590),(92,1600),(48,1590),(38,1548),(62,1500),(80,1480)]); l[1592:]=0; plug(cv2.dilate(l,np.ones((9,9)))*(yy<1590),rt)
    solid('c_horn',716,836,818,908)
    Image.fromarray(np.clip(cb,0,255).astype(np.uint8)).save(OUT+'c_bg.webp',quality=88)
json.dump(M,open(f'board/{PART}.json','w'))
tot=sum(os.path.getsize(OUT+f) for f in os.listdir(OUT)); print(len(M),'sprites',tot//1024,'KB')
# contact sheets
def chk(names,out,bgc):
    can=Image.new('RGB',(1500,1500),bgc); x=y=rowh=0
    for n in names:
        i=Image.open(OUT+n+'.webp').convert('RGBA'); i.thumbnail((480,300))
        if x+i.width>1500: x=0;y+=rowh+8;rowh=0
        can.paste(i,(x,y),i); x+=i.width+10; rowh=max(rowh,i.height)
    can.save(f'{os.environ["S"]}/{out}.png')
chk([n for n in M if not n.endswith('misc')],'chk_'+PART,dict(a=(0,140,140),b=(0,70,90),c=(120,160,200))[PART])
