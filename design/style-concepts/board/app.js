{
const $=(s,r=document)=>r.querySelector(s), NS='http://www.w3.org/2000/svg';
const calm=matchMedia('(prefers-reduced-motion:reduce)').matches||!window.gsap;
const el=(t,p,css={},cls='')=>{const e=document.createElement(t);Object.assign(e.style,css);if(cls)e.className=cls;p.append(e);return e};
const px=(x,y,w,h)=>({left:x+'px',top:y+'px',width:w+'px',height:h+'px'});
// place a cut-out layer at its original position
const put=(p,n,o='50% 50%')=>{const [x,y,w,h,f]=L[n];const e=el('div',p,{...px(x,y,w,h),backgroundImage:`url(l/${n}.webp)`,transformOrigin:o},'s'+(f>1?' f3':''));if(f>1)e.style.animationDelay=-Math.random()*.45+'s';return e};
const bg=(p,n)=>el('div',p,{...px(0,0,860,1828),backgroundImage:`url(l/${n}.webp)`},'s');
const group=(p,o)=>el('div',p,{transformOrigin:o||'50% 50%'},'g');
const hit=(p,label,x,y,w,h,fn)=>{const b=el('button',p,px(x,y,w,h));b.setAttribute('aria-label',label);b.addEventListener('click',fn);return b};
const svg=(p,html,css)=>{const s=document.createElementNS(NS,'svg');s.setAttribute('viewBox','0 0 860 1828');Object.assign(s.style,{...px(0,0,860,1828),pointerEvents:'none',...css});s.innerHTML=html;p.append(s);return s};
const rnd=(a,b)=>a+Math.random()*(b-a);

/* ---------- Red Road ---------- */
const ROAD='M745 640 C790 650 826 664 826 684 C826 706 760 718 700 723 C600 729 450 724 300 733 C190 742 90 770 58 815 C20 868 22 920 36 955 C56 1005 50 1050 40 1085 C26 1140 50 1186 120 1194 C250 1204 420 1182 560 1187 C660 1190 740 1206 790 1235 C850 1275 850 1340 790 1372 C730 1396 620 1399 500 1399 C380 1399 260 1404 180 1426 C90 1450 26 1490 22 1550 C22 1620 90 1680 190 1712';
function A(st){
  bg(st,'a_bg');
  const misc=put(st,'a_misc'),fort=put(st,'a_fort','50% 100%');
  const road=svg(st,`<mask id="rm" maskUnits="userSpaceOnUse" x="0" y="0" width="860" height="1828"><path d="${ROAD}" fill="none" stroke="#fff" stroke-width="104" stroke-linecap="round"/></mask><image href="l/a_road.webp" width="860" height="1828" mask="url(#rm)"/><path id="rp" d="${ROAD}" fill="none"/>`);
  const mp=$('mask path',road),rp=$('#rp',road),len=rp.getTotalLength();
  const mini=el('img',st,{width:'50px',height:'50px',left:'-25px',top:'-25px',opacity:0});mini.src='l/b_tyre.webp';mini.alt='';
  const cow=put(st,'a_cow','30% 100%'),steam=put(st,'a_steam','50% 100%'),auto=put(st,'a_auto','50% 100%');
  const signs=[0,1,2,3,4].map(i=>put(st,'a_sign'+i,'50% 96%')),mile=put(st,'a_mile','50% 100%');
  const slab=group(st,'447px 1168px');put(slab,'a_slab');const V=['a_car','a_bike','a_scoot'].map(n=>put(slab,n,'50% 100%')),btn=put(slab,'a_btn');
  const sp=[put(st,'a_sp1'),put(st,'a_sp2')];
  const T=group(st,'620px 710px'),tb=group(T,'620px 710px');put(tb,'a_tyre');
  const rim=el('div',tb,{...px(519,317,360,360),transform:'matrix(.4445,0,-.036,.9,0,0)'}),rimi=el('div',rim,{width:'100%',height:'100%',backgroundImage:'url(l/a_rim.webp)'},'s');
  const RG=group(T,'660px 205px'),run=put(RG,'a_run','45% 100%'),dust=put(st,'a_dust','100% 100%');
  const logo=put(st,'a_logo','0 100%'),cart=put(st,'a_cart'),h1=put(st,'a_head1','0 100%'),h2=put(st,'a_head2','0 100%');
  const loops=[];
  const go=i=>{if(calm)return;gsap.timeline().to(V[i],{y:-34,rotation:-7,duration:.16,ease:'power2.out'}).to(V[i],{y:0,rotation:0,duration:.5,ease:'bounce.out'}).to(V[i],{x:[640,430,260][i],duration:.55,ease:'power3.in'},.34).set(V[i],{x:[-420,-660,-900][i]}).to(V[i],{x:0,duration:.75,ease:'back.out(1.3)'});kick()};
  const spin=calm?null:gsap.to(rimi,{rotation:'+=360',duration:1.5,ease:'none',repeat:-1});
  const kick=()=>{if(calm)return;gsap.timeline().to(spin,{timeScale:5,duration:.25}).to(spin,{timeScale:1,duration:1.6});gsap.fromTo(dust,{scale:1.4},{scale:1,duration:.8,ease:'power2.out'});gsap.timeline().to(T,{x:26,duration:.2}).to(T,{x:0,duration:.9,ease:'elastic.out(1,.4)'});gsap.timeline().to(RG,{y:-70,rotation:360,duration:.55,ease:'power1.inOut'}).set(RG,{rotation:0}).to(RG,{y:0,duration:.25,ease:'bounce.out'})};
  [['Car',98],['Bike',362],['Scooter',596]].forEach(([n,x],i)=>hit(st,n,x,885,230-(i?50:0),145,()=>go(i)));
  hit(st,'Spin the tyre',450,280,345,420,kick);hit(st,'Find my size',96,1048,676,96,()=>calm||gsap.fromTo(btn,{scale:.94},{scale:1,duration:.6,ease:'elastic.out(1.2,.35)'}));
  if(calm)return ()=>{};
  loops.push(gsap.to(tb,{y:-7,duration:.17,yoyo:true,repeat:-1,ease:'sine.inOut'}),gsap.to(run,{y:-9,rotation:3,duration:.17,yoyo:true,repeat:-1,ease:'sine.inOut'}),
   gsap.to(sp,{x:-46,opacity:.15,duration:.42,repeat:-1,ease:'power1.in',stagger:.14}),gsap.to(steam,{y:-9,scaleY:1.18,duration:.9,yoyo:true,repeat:-1,ease:'sine.inOut'}),
   gsap.to(cow,{rotation:-2.5,duration:1.3,yoyo:true,repeat:-1,ease:'sine.inOut',repeatDelay:.5}),gsap.to(signs,{rotation:i=>i%2?2.4:-2.4,duration:1.1,yoyo:true,repeat:-1,ease:'sine.inOut',stagger:.17}),
   gsap.to(cart,{x:7,rotation:-3,duration:.6,yoyo:true,repeat:-1,ease:'sine.inOut'}),gsap.to(mini,{rotation:'+=360',duration:.7,ease:'none',repeat:-1}));
  const o={p:0};
  return ()=>{const t=gsap.timeline();
    t.set(mini,{opacity:0}).set(mp,{strokeDasharray:len,strokeDashoffset:len})
     .from(logo,{scale:0,rotation:-14,duration:.5,ease:'back.out(2)'},0).from(cart,{scale:0,duration:.7,ease:'back.out(2)'},.15)
     .from(h1,{scale:2.4,opacity:0,duration:.28,ease:'power4.in'},.35).from(h2,{scale:2.4,opacity:0,duration:.28,ease:'power4.in'},.62)
     .fromTo(st,{y:0},{y:9,duration:.05,yoyo:true,repeat:3},.9)
     .from(T,{x:-900,duration:1,ease:'power2.out'},.8).fromTo(spin,{timeScale:6},{timeScale:1,duration:1.6},.8)
     .from(dust,{scale:0,opacity:0,duration:.5,ease:'back.out(2)'},1.5)
     .from(RG,{x:-160,y:-260,duration:.55,ease:'bounce.out'},1.55).from(fort,{scaleY:0,duration:.5,ease:'back.out(1.8)'},1.3)
     .to(mp,{strokeDashoffset:0,duration:2.4,ease:'power1.inOut'},1.35)
     .from(slab,{scale:.2,rotation:-9,opacity:0,duration:.6,ease:'back.out(1.5)'},1.9).from(V,{x:-700,duration:.7,ease:'back.out(1.1)',stagger:-.13},2.2).from(btn,{scaleX:0,duration:.4,ease:'back.out(1.6)'},2.55)
     .from(signs,{scaleY:0,skewX:i=>i%2?24:-24,duration:.7,ease:'elastic.out(1,.5)',stagger:.09},2.6)
     .from(misc,{opacity:0,duration:.4},2.9).from(mile,{y:330,duration:.6,ease:'back.out(1.4)'},3).from(auto,{x:-320,duration:.9,ease:'back.out(1)'},3.1).from(cow,{y:-420,duration:.7,ease:'bounce.out'},3.2).from(steam,{opacity:0,duration:.4},3.7)
     .add(gsap.timeline({repeat:40,repeatDelay:.6}).set(mini,{opacity:1}).fromTo(o,{p:.03},{p:1,duration:6.5,ease:'sine.inOut',onUpdate(){const q=rp.getPointAtLength(o.p*len);gsap.set(mini,{x:q.x,y:q.y-8})}}),3.8)
     .to(auto,{keyframes:[{x:60,duration:.8,ease:'power2.inOut'},{x:-14,duration:1.4,ease:'sine.inOut'},{x:0,duration:.8}],repeat:40,repeatDelay:1.6},5);
    return t};
}

/* ---------- Chalk Pit ---------- */
function B(st){
  bg(st,'b_bg');
  const S=[['145','80','12'],['155','65','13'],['165','80','14'],['185','65','15'],['205','55','16'],['215','60','17']],AT=-102;
  const wrap=group(st,'645px 1234px'),dial=el('div',wrap);dial.id='dial';const spin=el('div',dial);spin.id='spin';const im=el('img',spin);im.src='l/b_tyre.webp';im.alt='';im.draggable=false;
  const r=474,ts=S.map((s,i)=>{const a=(AT+i*60)*Math.PI/180,h=.5;const p=k=>`${612+r*Math.cos(a+k)} ${612+r*Math.sin(a+k)}`;return `<path id="tp${i}" fill="none" d="M${p(-h)} A${r} ${r} 0 0 1 ${p(h)}"/><text text-anchor="middle"><textPath href="#tp${i}" startOffset="50%">${s[0]}/${s[1]} R${s[2]}</textPath></text>`}).join('');
  spin.insertAdjacentHTML('beforeend',`<svg viewBox="0 0 1224 1224">${ts}</svg>`);el('div',dial).id='light';
  const tx=[...spin.querySelectorAll('text')];
  const call=svg(st,`<filter id="ck" x="-5%" y="-5%" width="110%" height="110%"><feTurbulence type="fractalNoise" baseFrequency=".55" numOctaves="2" seed="4" result="n"/><feDisplacementMap in="SourceGraphic" in2="n" scale="5" result="d"/><feColorMatrix in="n" values="0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 -6 5.4"/><feComposite in="d" operator="in"/></filter>
  <g filter="url(#ck)"><text x="166" y="560" transform="rotate(-10 166 560)">Width <tspan>185</tspan></text><text x="352" y="398" transform="rotate(-7 352 398)">Profile <tspan>65</tspan></text><text x="668" y="378" transform="rotate(-2 668 378)">Rim <tspan>15</tspan></text>
  <path d="M262 566C268 594 300 604 350 592M322 574L352 592L328 614"/><path d="M452 414C440 448 500 446 528 484M504 482L530 487L532 460"/><path d="M738 394C692 424 768 434 728 474M728 446L726 477L756 468"/>
  <path d="M352 745C410 672 478 634 566 616M356 712L350 748L386 738M540 602L570 615L548 638"/></g><path d="M548 628L528 584L575 580Z" transform="rotate(-10 548 600) translate(4 8)" style="fill:#ff2a23;stroke:none" id="ptr"/>`);
  call.id='call';const nums=[...call.querySelectorAll('tspan')],arrows=[...call.querySelectorAll('g path')];
  arrows.forEach(p=>{const l=p.getTotalLength();p.style.strokeDasharray=l});
  const cv=el('canvas',st,px(180,820,560,440));cv.width=560;cv.height=440;cv.style.pointerEvents='none';const cx=cv.getContext('2d');let P=[];
  const flag=put(st,'b_flag','32% 100%'),gun=put(st,'b_gun','40% 100%'),jack=put(st,'b_jack','85% 100%');
  const logo=put(st,'b_logo'),head=put(st,'b_head'),und=put(st,'b_under'),btn=put(st,'b_btn');
  let ang=-180,cur=-1; // -180 puts 185/65 R15 at the pointer
  const show=()=>{spin.style.transform=`rotate(${ang}deg)`;const i=((Math.round(-ang/60)%6)+6)%6;if(i!==cur){cur=i;tx.forEach((t,k)=>t.classList.toggle('on',k===i));nums.forEach((n,k)=>n.textContent=S[i][k]);
    if(!calm){arrows.slice(0,3).forEach(p=>gsap.fromTo(p,{strokeDashoffset:p.getTotalLength()},{strokeDashoffset:0,duration:.45,ease:'power2.out'}));spark(26)}}};
  const spark=n=>{for(let i=0;i<n;i++)P.push({x:104,y:252,vx:rnd(2,13),vy:rnd(-9,3),l:rnd(14,34),r:Math.random()<.4})};
  const o={get a(){return ang},set a(v){ang=v;show()}};
  const turn=n=>{const to=(Math.round(ang/60)+n)*60;calm?(o.a=to):gsap.to(o,{a:to,duration:n?1.05:.45,ease:n?'back.inOut(1.25)':'back.out(2)',overwrite:true})};
  show();P=[];
  // drag: angle around the wheel centre (645,1030)
  let d=null,hold=0;const at=e=>{const b=st.getBoundingClientRect(),k=860/b.width;return Math.atan2((e.clientY-b.top)*k-1030,(e.clientX-b.left)*k-645)*180/Math.PI};
  dial.addEventListener('pointerdown',e=>{d=at(e);hold=performance.now()+6000;window.gsap&&gsap.killTweensOf(o);dial.setPointerCapture(e.pointerId);dial.style.cursor='grabbing'});
  dial.addEventListener('pointermove',e=>{if(d===null)return;const a=at(e);let k=a-d;k-=360*Math.round(k/360);d=a;o.a=ang+k});
  ['pointerup','pointercancel'].forEach(v=>dial.addEventListener(v,()=>{if(d===null)return;d=null;hold=performance.now()+6000;dial.style.cursor='';turn(0)}));
  const step=n=>()=>{hold=performance.now()+6000;turn(n)};
  hit(st,'Next tyre size',760,880,90,120,step(-1));hit(st,'Previous tyre size',40,760,90,120,step(1));
  hit(st,'Show tyres that fit',12,1268,834,148,()=>calm||gsap.fromTo(btn,{y:14},{y:0,duration:.6,ease:'elastic.out(1.2,.35)'}));
  if(calm)return ()=>{};
  gsap.ticker.add(()=>{if(st.closest('.off'))return;cx.clearRect(0,0,560,440);P=P.filter(p=>p.l>0);for(const p of P){cx.strokeStyle=p.r?'#ff2a23':'#fff';cx.lineWidth=3;cx.beginPath();cx.moveTo(p.x,p.y);p.x+=p.vx;p.y+=p.vy;p.vy+=.55;p.vx*=.97;p.l--;if(p.y>395){p.y=395;p.vy*=-.45}cx.lineTo(p.x+p.vx*.7,p.y+p.vy*.7);cx.stroke()}});
  gsap.fromTo(flag,{rotation:-8},{rotation:0,duration:.32,yoyo:true,repeat:-1,ease:'sine.inOut'});gsap.to(gun,{x:-5,rotation:-1.6,duration:.07,yoyo:true,repeat:-1,repeatDelay:.02});
  gsap.timeline({repeat:-1,repeatDelay:.35}).to(jack,{rotation:3.2,y:5,duration:.34,ease:'power2.in'}).to(wrap,{y:-9,duration:.34},'<').to(jack,{rotation:0,y:0,duration:.5,ease:'power1.out'}).to(wrap,{y:0,duration:.5,ease:'power1.inOut'},'<');
  gsap.to(btn,{scale:1.025,duration:.8,yoyo:true,repeat:-1,ease:'sine.inOut'});
  setInterval(()=>{if(!st.closest('.off')&&d===null&&performance.now()>hold)turn(-1)},3400);setInterval(()=>st.closest('.off')||spark(3),170);
  return ()=>{hold=performance.now()+5200;const t=gsap.timeline();
    t.from(logo,{clipPath:'inset(0 100% 0 0)',duration:.45,ease:'power3.inOut'},0).from(head,{clipPath:'inset(0 100% 0 0)',duration:.8,ease:'power1.inOut'},.35).from(und,{clipPath:'inset(0 100% 0 0)',duration:.35},1.05)
     .from(dial,{x:1150,duration:1.25,ease:'power3.out'},.5).fromTo(o,{a:360},{a:-180,duration:1.7,ease:'power3.out'},.5)
     .fromTo(st,{x:0},{x:7,duration:.05,yoyo:true,repeat:7},1.2)
     .from(call,{opacity:0,duration:.3},1.9).from(flag,{x:-300,duration:.6,ease:'back.out(1.5)'},1.6).from(gun,{y:420,duration:.6,ease:'back.out(1.5)'},1.8).from(jack,{x:560,duration:.8,ease:'back.out(1.1)'},1.9)
     .from(btn,{y:620,duration:.6,ease:'back.out(1.5)'},2.2).call(()=>spark(80),null,2.4);return t};
}

/* ---------- Horn OK ---------- */
function C(st){
  bg(st,'c_bg');
  const tas=Array.from({length:14},(_,i)=>put(st,'c_tas'+i,'50% 6%'));
  const swL=put(st,'c_swL'),swR=put(st,'c_swR'),logo=put(st,'c_logo'),lem=put(st,'c_lem','52% 4%'),horn=put(st,'c_horn');
  const hub=group(st,'427.5px 438.5px'),ring=group(hub,'427.5px 438.5px');
  const pet=Array.from({length:16},(_,i)=>{const g=group(ring,'427.5px 438.5px');g.style.transform=`rotate(${i*22.5}deg)`;const p=put(g,'c_petal','50% 100%');p.style.top='230px';return p});
  const tyre=put(hub,'c_tyre','145.5px 145.5px');
  const eL=put(st,'c_eyeL','50% 55%'),eR=put(st,'c_eyeR','50% 55%'),pL=put(st,'c_peaL','60% 65%'),pR=put(st,'c_peaR','40% 65%'),gL=put(st,'c_garL','42% 2%'),gR=put(st,'c_garR','58% 2%'),ban=put(st,'c_ban');
  const K=['car','bike','scoot','truck'],pan=K.map((k,i)=>{const [x,y,w,h]=L['c_p_'+k],[vx,vy]=L['c_'+k];const g=el('div',st,{...px(x,y,w,h),pointerEvents:'none',overflow:'hidden',transformOrigin:(i%2?'100%':'0%')+' 50%'});g.classList.add('pan');const p=put(g,'c_p_'+k),v=put(g,'c_'+k,'50% 100%');p.style.left=p.style.top='0';v.style.left=vx-x+'px';v.style.top=vy-y+'px';g.v=v;return g});
  const spin=calm?null:[gsap.to(ring,{rotation:-360,duration:26,ease:'none',repeat:-1}),gsap.to(tyre,{rotation:360,duration:9,ease:'none',repeat:-1})];
  const honk=()=>{if(calm)return;gsap.fromTo(st,{x:0},{x:8,duration:.045,yoyo:true,repeat:11});gsap.fromTo(horn,{scale:1.35,rotation:-12},{scale:1,rotation:0,duration:.8,ease:'elastic.out(1.2,.3)'});gsap.fromTo(ring,{scale:1.28},{scale:1,duration:.9,ease:'elastic.out(1,.35)'});
    gsap.timeline().to(spin,{timeScale:9,duration:.2}).to(spin,{timeScale:1,duration:1.8});gsap.fromTo(pan,{y:0},{y:-14,duration:.13,yoyo:true,repeat:3,stagger:.05});gsap.fromTo(tas,{skewX:34},{skewX:0,duration:1.6,ease:'elastic.out(1.4,.2)',overwrite:false,stagger:.02})};
  const drive=i=>{if(calm)return;const v=pan[i].v,s=i===1||i===3?-1:1;gsap.timeline().to(v,{x:s*-26,duration:.25}).to(v,{x:s*460,duration:.5,ease:'power3.in'}).set(v,{x:s*-460}).to(v,{x:0,duration:.7,ease:'back.out(1.3)'})};
  hit(st,'Sound the horn',716,836,102,72,honk);hit(st,'Spin the tyre',290,300,275,275,honk);
  ['Car','Bike','Scooter','Truck'].forEach((n,i)=>{const [x,y,w,h]=L['c_p_'+K[i]];hit(st,n,x,y,w,h,()=>drive(i))});
  if(calm)return ()=>{};
  const sway=(e,r,d,s=0)=>gsap.fromTo(e,{rotation:-r},{rotation:r,duration:d,yoyo:true,repeat:-1,ease:'sine.inOut',stagger:s});
  sway(tas,9,.9,.07);sway(lem,8,1.15);sway(gL,5,1);sway(gR,-5,1);sway(pL,1.8,1.4);sway(pR,-1.8,1.4);
  gsap.to([swL,swR],{y:-9,duration:.7,yoyo:true,repeat:-1,ease:'sine.inOut',stagger:.2});gsap.to(ban,{y:4,scaleY:1.02,duration:1.2,yoyo:true,repeat:-1,ease:'sine.inOut'});
  gsap.timeline({repeat:-1,repeatDelay:2.1}).to([eL,eR],{scaleY:.06,duration:.09}).to([eL,eR],{scaleY:1,duration:.14}).to([eL,eR],{x:7,duration:.2},'+=.7').to([eL,eR],{x:-7,duration:.25},'+=.5').to([eL,eR],{x:0,duration:.2},'+=.5');
  gsap.to(pan[3].v,{y:-3,duration:.07,yoyo:true,repeat:-1});gsap.to(pan[1].v,{rotation:-1.4,duration:.1,yoyo:true,repeat:-1});gsap.to(pan[0].v,{y:-4,duration:.28,yoyo:true,repeat:-1,ease:'sine.inOut'});gsap.to(pan[2].v,{rotation:2,duration:.45,yoyo:true,repeat:-1,ease:'sine.inOut'});
  return ()=>{const t=gsap.timeline();
    t.from(logo,{scaleX:0,duration:.6,ease:'back.out(1.8)'},0).from(swL,{x:-260,duration:.8,ease:'power2.out'},.3).from(swR,{x:320,duration:.8,ease:'power2.out'},.3).from(tas,{scaleY:0,duration:.5,ease:'back.out(3)',stagger:.03},.2)
     .from(tyre,{scale:0,duration:.8,ease:'back.out(1.6)'},.5).from(pet,{scale:0,duration:.55,ease:'back.out(2.2)',stagger:.05},.85)
     .from(pL,{x:-300,duration:.8,ease:'back.out(1.2)'},1.1).from(pR,{x:300,duration:.8,ease:'back.out(1.2)'},1.1).from([gL,gR],{scaleY:0,duration:.6,ease:'bounce.out'},1.8)
     .from([eL,eR],{opacity:0,duration:.3},1.9).from(ban,{clipPath:'inset(0 50% 0 50%)',duration:.7,ease:'power3.out'},1.7)
     .from(pan,{rotationY:i=>i%2?-100:100,opacity:0,transformPerspective:1100,duration:.7,ease:'back.out(1.3)',stagger:.14},2)
     .from(pan.map(p=>p.v),{x:i=>i%2?430:-430,duration:.7,ease:'back.out(1.1)',stagger:.14},2.5).from(lem,{y:-160,opacity:0,duration:.7,ease:'bounce.out'},3);return t};
}

for(const sec of document.querySelectorAll('section')){
  const st=$('.stage',sec),view=$('.view',sec),k=sec.dataset.k,intro={a:A,b:B,c:C}[k](st);let tl;
  const fit=new ResizeObserver(()=>{view.style.setProperty('--s',view.clientWidth/860);st.parentNode.style.fontSize=0;st.style.zoom=view.clientWidth/860});fit.observe(view);
  const play=()=>{if(calm)return;if(tl){tl.progress(1,true).kill()}tl=intro()};
  $('.bar button',sec).addEventListener('click',play);if(calm)$('.bar button',sec).hidden=true;
  let seen=false;const io=new IntersectionObserver(es=>{const on=es.at(-1).isIntersecting;sec.classList.toggle('off',!on);if(on&&!seen){seen=true;play()}},{threshold:.08});io.observe(view);
}
}
