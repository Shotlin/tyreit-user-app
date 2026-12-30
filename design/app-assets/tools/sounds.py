"""New sounds of the app, made from nothing but maths, so Tyre It owns them. Mono, 32 kHz."""
import numpy as np, wave, os
from numpy import pi
R=32000; O="flutter_app/assets/sfx/"; rng=np.random.default_rng(7)
T=lambda L:np.arange(int(R*L))/R
def filt(x,lo,hi):
    f=np.fft.rfft(x); k=np.fft.rfftfreq(len(x),1/R); f*=1/(1+(k/hi)**6)*(1-1/(1+(k/max(lo,1))**4)); return np.fft.irfft(f,len(x))
noise=lambda n,lo,hi:(lambda y:y/np.abs(y).max())(filt(rng.standard_normal(n),lo,hi))
def bar(f,L=1.1,v=1.):   # marimba: a wooden bar with its own overtones and a soft mallet
    t=T(L); y=np.sin(2*pi*f*t)*np.exp(-t*5.2)+.32*np.sin(2*pi*f*3.93*t)*np.exp(-t*15)+.1*np.sin(2*pi*f*9.5*t)*np.exp(-t*40); m=noise(len(t),300,2600)*np.exp(-t*260)*.35; return v*(y+m)*np.minimum(1,t*900)
def thud(f=70,L=.5,v=1.): t=T(L); return v*(np.sin(2*pi*(f*t+f*.55*(1-np.exp(-t*30))/30))*np.exp(-t*11)+noise(len(t),60,520)*np.exp(-t*45)*.55)
def mixin(parts,L):
    o=np.zeros(int(R*L))
    for at,y in parts: i=int(at*R); y=y[:len(o)-i]; o[i:i+len(y)]+=y
    return o
def room(x,w=.2,d=.33):  # short warm room
    n=int(R*d); ir=rng.standard_normal(n)*np.exp(-np.arange(n)/R*17); ir=filt(ir,180,4200); ir/=np.sqrt((ir**2).sum()); N=len(x)+n; y=np.fft.irfft(np.fft.rfft(x,N)*np.fft.rfft(ir,N),N)[:len(x)]; return x+w*y
def roll(L,a=1.,sp=11):  # rubber on asphalt: low rumble broken up by the tread blocks
    t=T(L); return a*(noise(len(t),45,430)*.9+noise(len(t),500,2200)*.22*(.5+.5*np.sin(2*pi*sp*4*t)))*(.72+.28*np.sin(2*pi*sp*t))
def save(n,x,peak=.84):
    x=x-x.mean(); f=int(.004*R); x[:f]*=np.linspace(0,1,f); g=int(.03*R); x[-g:]*=np.linspace(1,0,g); x=np.tanh(x/np.abs(x).max()*1.25); x=x/np.abs(x).max()*peak
    w=wave.open(O+n+".wav","wb"); w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((x*32000).astype("<i2").tobytes()); w.close(); print(n,f"{len(x)/R:.2f}s",os.path.getsize(O+n+".wav")//1024,"KB")
D,Fs,A,B,D2,E2,Fs2=293.66,369.99,440.,493.88,587.33,659.26,739.99
# the brand: a tyre rolls in over the letters, drops into place, and the name rings
r=roll(1.25); k=np.linspace(0,1,len(r)); r*=np.sin(pi*k**.6)**1.2*(1-.3*k)
save("intro",room(mixin([(0,r*.75),(.18,thud(95,.22,.3)),(.42,thud(95,.22,.32)),(.68,thud(90,.22,.34)),(1.3,thud(58,.7,1.15)),(1.36,bar(D,1.4,.55)),(1.48,bar(A,1.3,.5)),(1.62,bar(D2,1.5,.62)),(1.64,bar(Fs2,1.4,.26))],3.0),.3))
for i,(a,b) in enumerate([(D,A),(Fs,D2),(A,Fs2)]): save(f"note{i+1}",room(mixin([(0,bar(a,.9,.7)),(.09,bar(b,1.,.8))],1.15),.24))
# car arrives: engine falls, tyres bite once, springs settle
t=T(1.5); f=np.interp(t,[0,.8,1.1,1.5],[118,84,44,38]); ph=2*pi*np.cumsum(f)/R; en=sum(np.sin(ph*h)/h**1.1 for h in (1,2,3,4.02,6))*np.interp(t,[0,.25,.95,1.25,1.5],[.1,.9,.7,.2,0]); br=noise(len(t),900,2300)*np.interp(t,[0,.78,.9,1.05,1.12,1.5],[0,0,.32,.26,0,0])
save("arrive",room(en*.55+noise(len(t),60,500)*np.interp(t,[0,.5,1.1,1.5],[.25,.35,.05,0])+br*.6+mixin([(1.08,thud(62,.35,.6))],1.5),.12),.7)
# leaves: pulls away
t=T(1.6); f=np.interp(t,[0,.5,.55,1.6],[46,96,70,132]); ph=2*pi*np.cumsum(f)/R; save("leave",(sum(np.sin(ph*h)/h**1.1 for h in (1,2,3,4.02,6))*.6+noise(len(t),60,600)*.35)*np.interp(t,[0,.12,.7,1.6],[0,.9,.8,0]),.62)
# one nut: the impact wrench spins up, hammers, stops
t=T(.42); h=(t*31)%1; save("nut",(noise(len(t),1100,6500)*np.exp(-h*9)*.9+np.sin(2*pi*np.cumsum(np.interp(t,[0,.1,.36,.42],[170,460,430,240]))/R)*.34+noise(len(t),200,900)*.25)*np.interp(t,[0,.03,.34,.42],[0,1,1,0]),.62)
t=T(1.); save("lift",(np.sin(2*pi*np.cumsum(np.interp(t,[0,.2,1],[70,112,150]))/R)*.5+noise(len(t),250,1500)*.4)*np.interp(t,[0,.12,.85,1],[0,.8,.7,0]),.5)
# side bar: the tyre rolls the door open and clicks into its stop; and back
for n,rev in (("open",0),("close",1)):
    L=.62; r=roll(L,1,15); k=np.linspace(0,1,len(r)); e=np.sin(pi*np.minimum(1,k*1.15)**(.7 if not rev else 1.2)); air=noise(len(r),500,3600)*np.sin(pi*k)**2*.35
    save(n,room(mixin([(0,(r*.7+air)*e),(.4 if not rev else .44,thud(120,.2,.75)),(.42,bar(A if not rev else D,.2,.35))],L),.12),.7)
save("step",mixin([(0,thud(120,.14,.6)),(.012,noise(int(R*.1),500,3000)*np.exp(-T(.1)*60)*.3)],.16),.55)
def ting(f,L=.35): t=T(L); return (np.sin(2*pi*f*t)+.6*np.sin(2*pi*f*2.76*t)*np.exp(-t*14)+.4*np.sin(2*pi*f*5.4*t)*np.exp(-t*28))*np.exp(-t*13)
save("key",mixin([(a,ting(f)*v) for a,f,v in [(0,2350,.6),(.05,3120,.5),(.12,2680,.7),(.19,3500,.4),(.27,2350,.45)]],.6),.42)
def horn(L): t=T(L); return sum(np.sign(np.sin(2*pi*f*t))*.2+np.sin(2*pi*f*t)*.5 for f in (415,523))*np.interp(t,[0,.012,L-.03,L],[0,1,1,0])
save("horn",filt(mixin([(0,horn(.12)),(.19,horn(.22))],.45),180,2600),.42)
save("stamp",room(mixin([(0,thud(85,.4,1)),(.004,noise(int(R*.08),300,2500)*np.exp(-T(.08)*70)*.6)],.5),.18),.8)
