// 관측자 → design/pixel/observer.svg · .png   (실행: node tools/art/pixel/observer.js)
// 관측자 도트판. 좌표 = 게임 좌표(observer.gd), 바닥 y=0, 위가 음수
const X=require('./pix.js');const {R,P,mir,both,frame,h2,vn,lerp,cl,fill,tube,bez,taper,plot,line,groove,rivet,disc,stamp}=X;
const cv=new X.Canvas(700,980,350,966);
const HEART=[0,-1790],HS=165,SHAPE=[[0,-.55],[.38,-.95],[.78,-.88],[1,-.5],[.95,-.05],[.5,.5],[0,1],[-.5,.5],[-.95,-.05],[-1,-.5],[-.78,-.88],[-.38,-.95]];
const HALO=[0,-2485],HR=860;
const S=(s,p)=>s>0?p:mir(p);
const sp=(s,p)=>[p[0]*s,p[1]];
const key=(x,y)=>-(x-cv.CX)/330*.55-Math.max(0,(y-560)/400)*.45;
const st=(a)=>{const o=Object.assign({r:'steel',t:2.4,gy:-1.0,bev:3,bk:1.4,hi:1.3,key},a);o.gx=(o.gx||0)*1.15;return o;};
const br=(a)=>Object.assign({r:'brass',t:2.8,gy:-0.8,bev:2,bk:1.3,hi:1,wear:0.7},a);
const heartGlow=(k,rad)=>(x,y)=>{const h=cv.dot(HEART),d=Math.hypot(x-h[0],y-h[1]);return k*Math.max(0,1-d/rad);};

function halo(p){const L=cv.layer(),c=cv.dot(HALO),a0=p.halo||0.196;
 // 안쪽 살과 관측 고리
 for(let i=0;i<8;i++){const a=a0+i*Math.PI/4+.2,d=[Math.cos(a),Math.sin(a)];tube(cv,L,[[HALO[0]+d[0]*250,HALO[1]+d[1]*250],[HALO[0]+d[0]*840,HALO[1]+d[1]*840]],v=>lerp(9,20,v),{r:'steel',t:1.9,a:1});}
 const ring=(r0,w,o)=>{const n=160,q=[],h=[];for(let i=0;i<n;i++){const a=i/n*6.28319;q.push([HALO[0]+Math.cos(a)*(r0+w),HALO[1]+Math.sin(a)*(r0+w)]);h.push([HALO[0]+Math.cos(a)*(r0-w),HALO[1]+Math.sin(a)*(r0-w)]);}fill(cv,L,q,Object.assign({holes:[h]},o));};
 ring(610,13,{r:'brass',t:1.9,bev:1,bk:1,wear:1.2});
 // 햇살 가시: 긴 것·짧은 것, 하나는 부러졌다
 for(let i=0;i<32;i++){const a=a0+(i+.5)*Math.PI/16,d=[Math.cos(a),Math.sin(a)],long=i%2===0,len=(i===21?70:long?205:95),b=HR+18;tube(cv,L,[[HALO[0]+d[0]*b,HALO[1]+d[1]*b],[HALO[0]+d[0]*(b+len),HALO[1]+d[1]*(b+len)]],taper(long?21:15,i===21?.25:.9,1.2),{r:'brass',t:long?2.6:2.1,gv:-1.4,a:1.5});}
 ring(HR,25,{r:'steel',t:2.3,bev:3,bk:1.4,hi:1.2,wear:.8});
 for(let i=0;i<96;i++){const a=a0+i*Math.PI/48,d=[Math.cos(a),Math.sin(a)],r1=i%6===3?17:7;line(cv,L,[[HALO[0]+d[0]*(HR-r1),HALO[1]+d[1]*(HR-r1)],[HALO[0]+d[0]*(HR+r1),HALO[1]+d[1]*(HR+r1)]],R.steel[i%6===3?0:1]);}
 for(let i=0;i<16;i++){const a=a0+i*Math.PI/8,q=[HALO[0]+Math.cos(a)*HR,HALO[1]+Math.sin(a)*HR];
  disc(cv,L,q,56,br({t:2.6,bev:3,gy:-1.4}));disc(cv,L,q,36,{r:'amber',t:0,bev:0,hi:0,wear:0,out:R.brass[0]});
  const hot=p.lens??1,g=cv.dot(q);disc(cv,L,q,30,{r:'amber',t:0,bev:0,hi:0,wear:0,out:null,d:.5,fn:(x,y)=>{const dx=x+.5-g[0],dy=y+.5-g[1];if(Math.abs(dx)<1.3-Math.abs(dy)*.16&&Math.abs(dy)<6)return 0;return Math.min(3.4,hot*Math.max(0,3.3-Math.hypot(dx+1,dy+1)*.36));}});}
 return L;}

function cloak(p){const L=cv.layer();
 const right=[[0,-2420],[300,-2430],[520,-2380],[600,-2100],[628,-1700],[668,-1300],[700,-905],[655,-850],[628,-930],[590,-800],[562,-690],[528,-845],[486,-760],[452,-905],[400,-820],[352,-600],[318,-770],[270,-700],[232,-860],[180,-770],[128,-640],[96,-800],[48,-730],[0,-820]];
 const left=[[0,-820],[-60,-690],[-92,-810],[-150,-720],[-196,-860],[-250,-590],[-300,-740],[-342,-690],[-380,-850],[-430,-700],[-470,-820],[-520,-760],[-556,-900],[-600,-640],[-640,-830],[-700,-870],[-660,-1300],[-622,-1700],[-596,-2100],[-520,-2380],[-300,-2430]];
 fill(cv,L,right.concat(left),{r:'cloth',t:2.0,gy:1.0,bev:0,hi:0,wear:.9,d:.4,fn:(x,y,D)=>{const gy=(y-cv.CY)/cv.k,hw=lerp(520,700,cl((gy+2380)/1500,0,1))*cv.k,u=(x-cv.CX)/hw,w=u*17+Math.sin(y*.012+u*3)*.7+vn(x,y*.35,40,3)*1.6,f=Math.sin(w),g=Math.sin(w*.5+1);return f*1.15+g*.55-(D<4&&gy>-1000?.9:0)-Math.abs(u)*.2;}});
 // 헤진 구멍
 for(const [x,y,a,b] of [[-520,-1120,22,46],[-505,-1010,12,26],[430,-1060,20,60],[590,-1230,13,38],[-585,-1330,10,30],[250,-920,14,30]]){const c=cv.dot([x,y]);for(let j=-b*.27;j<b*.27;j++)for(let i=-a*.27;i<a*.27;i++)if((i/(a*.27))**2+(j/(b*.27))**2+(vn(c[0]+i,c[1]+j,3,8)-.5)<.8)L[(Math.floor(c[1]+j))*cv.W+Math.floor(c[0]+i)]=0;}
 return L;}

function leg(L,s){const H=[210*s,-1020],F=[230*s,0],T=frame(H,F,s),q=t=>P(t,T);
 tube(cv,L,[H,[F[0],-90]],v=>v<.5?92:70,{r:'steel',t:1.0,a:1,ring:7,rk:.8});
 // 정강이: 앞뒤로 갈라진 각진 장갑
 fill(cv,L,q('M-132,556 L-40,516 L60,516 L142,552 L132,700 L92,860 L-76,860 L-116,720 Z'),st({t:2.0,gx:s*-1.4,sh:[0,4]}));
 fill(cv,L,q('M-52,540 L8,500 L66,540 L50,760 L22,852 L-22,852 L-40,760 Z'),st({t:2.9,gx:s*-1.2,gy:-1.4}));
 line(cv,L,q('M8,520 L6,838'),R.steel[5],{gap:.2});
 for(let i=0;i<3;i++)line(cv,L,q(`M74,${640+i*34} L102,${622+i*34}`),R.steel[0],{w:2});
 fill(cv,L,q('M-84,846 L92,846 L104,902 L-94,902 Z'),br({t:2.2}));
 // 허벅지
 fill(cv,L,q('M-112,20 L120,20 L148,190 L122,380 L30,440 L-70,400 L-116,240 Z'),st({t:2.2,gx:s*-1.6,gy:-.8}));
 fill(cv,L,q('M-20,60 L90,40 L112,200 L86,350 L26,396 L-22,340 Z'),st({t:2.8,gx:s*-1,gy:-1.2}));
 groove(cv,L,q('M-6,150 L104,140'),'steel');groove(cv,L,q('M-8,250 L106,236'),'steel');
 // 무릎: 뼈빛 가시
 fill(cv,L,q('M-88,430 L-6,366 L86,430 L104,512 L30,610 L-24,610 L-104,520 Z'),st({t:2.5,gx:s*-1.2,gy:-1.4,sh:[0,5]}));
 fill(cv,L,q('M0,392 L44,468 L20,520 L2,640 L-18,520 L-40,468 Z'),br({t:3.4,gx:s*-1.4,gy:-.6}));
 for(const [a,b] of [[-66,470],[72,470],[-60,530],[66,530]])rivet(cv,L,T([a,b]));
 // 발
 const fx=v=>v*s+F[0];const f=(t)=>P(t).map(([x,y])=>[fx(x),y]);
 fill(cv,L,f('M-96,-104 L70,-104 L128,-46 L150,0 L-128,0 L-118,-50 Z'),st({t:1.8,gy:-1.6,gx:s*-.8}));
 fill(cv,L,f('M-70,-112 L56,-112 L92,-62 L-86,-62 Z'),st({t:2.6}));
 fill(cv,L,f('M-20,-100 L22,-100 L44,-44 L14,0 L-12,0 L-34,-44 Z'),br({t:2.7,gy:-1.4}));
 groove(cv,L,f('M-112,-34 L134,-34'),'steel');}
function legs(){const L=cv.layer();leg(L,-1);leg(L,1);return L;}

function torso(p){const L=cv.layer(),gl=heartGlow(p.core??1.0,105);
 // 안쪽 몸통
 fill(cv,L,both('M0,-2420 L320,-2420 L470,-2350 L455,-2000 L408,-1700 L320,-1300 L380,-1290 L370,-1040 L240,-990 L0,-960'),st({t:1.0,gy:-.6,bev:4,wear:.8,hi:0}));
 // 엉덩이 옆 갑옷 두 겹
 for(const s of [-1,1]){
  fill(cv,L,S(s,P('M170,-1230 L390,-1262 L470,-1010 L452,-838 L330,-800 L196,-900 Z')),st({t:1.7,gx:s*-1.2,gy:-1.2}));
  fill(cv,L,S(s,P('M150,-1262 L376,-1300 L424,-1130 L408,-1000 L300,-962 L170,-1040 Z')),st({t:2.3,gx:s*-1.4,gy:-1.2,sh:[0,6]}));
  line(cv,L,S(s,P('M178,-1062 L300,-990 L398,-1024')),R.brass[4],{w:2,gap:.12});line(cv,L,S(s,P('M206,-924 L330,-830 L440,-862')),R.brass[3],{w:2,gap:.15});
  for(const [a,b] of [[190,-1200],[360,-1232],[392,-1080]])rivet(cv,L,sp(s,[a,b]));}
 // 배: 겹친 마디
 for(let i=3;i>=0;i--){const y=-1530+i*66,w=332-i*6;for(const s of [-1,1])fill(cv,L,S(s,P(`M2,${y+36} L${w},${y-10} L${w-16},${y+62} L2,${y+114} Z`)),st({t:2.0-i*.12,gy:-1.6,gx:s*-1.1,bev:2,fn:gl}));}
 for(let i=0;i<4;i++)for(const s of [-1,1])line(cv,L,[[s*(268-i*5),-1512+i*66],[s*(230-i*5),-1500+i*66]],R.steel[0],{w:3});
 // 심장 구덩이
 const pit=both('M0,-2110 L120,-2086 L226,-1990 L276,-1850 L262,-1700 L170,-1560 L0,-1470');
 fill(cv,L,pit,{r:'blood',t:.2,bev:0,wear:.8,hi:0,d:.5,out:R.steel[0],ow:2,fn:heartGlow((p.core??1)*2.6,62)});
 const hole=cv.layer();fill(cv,hole,pit,{r:'blood',t:1,bev:0,wear:0,hi:0});
 for(const s of [-1,1]){
  tube(cv,L,bez([s*60,-1930],[s*70,-2010],[s*130,-2040],[s*190,-2110]),17,{r:'blood',t:2.0,a:1.6,ring:6,rk:1});
  tube(cv,L,bez([s*120,-1650],[s*170,-1640],[s*200,-1600],[s*240,-1560]),13,{r:'blood',t:1.6,a:1.4,ring:5,rk:1});}
 // 옆구리와 가슴판
 for(const s of [-1,1]){
  fill(cv,L,S(s,P('M296,-1950 L402,-1996 L446,-2090 L432,-1860 L392,-1660 L330,-1562 L196,-1500 L150,-1530 L250,-1660 Q306,-1790 296,-1950 Z')),st({t:2.1,gx:s*-1.4,gy:-.8,fn:gl,sh:[0,3]}));
  for(let i=0;i<3;i++)groove(cv,L,S(s,P(`M${300-i*18},${-1850+i*92} L${424-i*22},${-1896+i*96}`)),'steel');
  fill(cv,L,S(s,P('M10,-2350 L200,-2386 L430,-2340 L458,-2180 Q448,-2050 384,-1976 L290,-1944 Q232,-2070 118,-2112 L10,-2150 Z')),st({t:2.5,gx:s*-1.6,gy:-1.6,bev:4,sh:[0,6],fn:gl}));
  groove(cv,L,S(s,P('M60,-2166 Q180,-2150 250,-2070 Q300,-2020 320,-1972')),'steel');
  line(cv,L,S(s,P('M18,-2160 L112,-2124 Q226,-2076 284,-1954')),R.brass[4],{w:2,gap:.1});
  groove(cv,L,S(s,P('M300,-2340 L340,-2200 L440,-2150')),'steel');
  for(const [a,b] of [[250,-2330],[400,-2300],[420,-2210],[350,-2050]])rivet(cv,L,sp(s,[a,b]));}
 // 심장을 움켜쥔 뼈 갈고리
 for(const s of [-1,1]){const f=(a,b,c,d,w)=>tube(cv,L,bez([s*a[0],a[1]],[s*b[0],b[1]],[s*c[0],c[1]],[s*d[0],d[1]]),taper(w,.75,1.5),{r:'brass',t:2.9,a:1.9,gv:.7,ring:9,rk:.8});
  f([318,-1990],[250,-2060],[190,-2030],[150,-1968],27);f([330,-1810],[290,-1850],[240,-1830],[196,-1790],25);f([290,-1620],[240,-1650],[180,-1630],[128,-1640],24);}
 // 허리띠와 앞 휘장
 const tab=both('M0,-1230 L112,-1240 L104,-900 L112,-640 L84,-560 L70,-650 L48,-520 L30,-620 L0,-470');
 fill(cv,L,tab,{r:'cloth',t:3.0,gy:-1.2,bev:0,hi:0,wear:.8,d:.4,out:R.cloth[0],sh:[0,3],fn:(x)=>Math.sin((x-cv.CX)*.33+1)*.7});
 for(const s of [-1,1])line(cv,L,[[s*96,-1220],[s*88,-900],[s*96,-650]],R.brass[4],{w:2,gap:.18});
 {const c=cv.dot([0,-930]);const q=[[0,-1030],[52,-930],[0,-830],[-52,-930]];fill(cv,L,q,{r:'cloth',t:1,bev:0,wear:0,out:R.brass[4]});disc(cv,L,[0,-930],19,{r:'brass',t:4,bev:1,out:R.brass[1]});plot(cv,L,c[0],c[1],R.brass[0]);
  for(const s of [-1,1])line(cv,L,[[s*24,-800],[0,-760],[0,-690]],R.brass[3]);}
 for(const s of [-1,1])fill(cv,L,S(s,P('M4,-1292 L386,-1322 L394,-1262 L4,-1222 Z')),br({t:2.0,gx:s*-.9,bev:2,sh:[0,4]}));
 fill(cv,L,both('M0,-1350 L62,-1310 L78,-1250 L40,-1186 L0,-1160'),br({t:3.2,gy:-1.6,bev:3}));disc(cv,L,[0,-1258],24,{r:'blood',t:2.5,gy:-2,bev:1,out:R.brass[0]});
 // 목깃
 for(const s of [-1,1]){fill(cv,L,S(s,P('M330,-2360 L402,-2560 L322,-2700 L268,-2560 L180,-2400 L210,-2350 Z')),st({t:1.5,gx:s*-1.6,gy:-1.8}));
  line(cv,L,S(s,P('M322,-2688 L388,-2560 L326,-2380')),R.brass[4],{gap:.12,w:2,dx:s>0?-2:0});}
 fill(cv,L,both('M0,-2420 L210,-2440 L268,-2360 L160,-2250 L46,-2180 L0,-2120'),st({t:2.7,gy:-1.6,bev:4,sh:[0,6]}));
 line(cv,L,both('M0,-2140 L50,-2200 L166,-2270 L250,-2352').slice(0,-1),R.brass[4],{w:2,gap:.1,dy:-2});
 return L;}

function core(p){const L=cv.layer();const v=(k,i)=>[HEART[0]+SHAPE[i%12][0]*HS*k,HEART[1]+SHAPE[i%12][1]*HS*k],all=k=>SHAPE.map((_,i)=>v(k,i));
 fill(cv,L,all(1.22),{r:'brass',t:2.3,gy:-1.2,bev:4,bk:1.6,hi:1.2,wear:.9});
 fill(cv,L,all(1.05),{r:'blood',t:0,bev:0,wear:0,hi:0,out:R.brass[0]});
 const n=p.plates??12;
 fill(cv,L,all(.62),{r:'blood',t:4.2,bev:0,wear:0,hi:0,d:.5,out:null,fn:heartGlow(3.0,20)});
 for(let i=0;i<12;i++){if(i>=n)continue;const a=v(1,i),b=v(1,i+1),c=v(.58,i+1),d=v(.58,i),mx=(a[0]+b[0])/2-HEART[0],my=(a[1]+b[1])/2-HEART[1],l=Math.hypot(mx,my),li=(mx*-.46+my*-.89)/l;
  fill(cv,L,[a,b,c,d],{r:'blood',t:2.6+li*1.1,bev:1.5,bk:.8,hi:1,chip:.2,wear:.4,out:R.blood[0],d:.4});}
 if(n<12)for(let i=n;i<12;i++)fill(cv,L,[v(.98,i),v(.98,i+1),v(.6,i+1),v(.6,i)],{r:'blood',t:3.6,bev:0,wear:1.2,out:R.blood[1],d:.5});
 const c=cv.dot(HEART).map(Math.floor);
 stamp(cv,L,[c[0]-5,c[1]-9],['.ww....ww..','wwww..wwww.','wwwwwwwwwww','.wwwwwwwww.','..wwwwwww..','...wwwww...','....www....','.....w.....'],{w:R.blood[7]});
 return L;}

const SH=s=>[470*s,-2260];
function elbow(a,b,seg,s){const dx=b[0]-a[0],dy=b[1]-a[1],l=Math.hypot(dx,dy),h=Math.sqrt(Math.max(0,seg*seg-l*l/4));let n=[dy/l,-dx/l];if(n[0]*s<0)n=[-n[0],-n[1]];return [(a[0]+b[0])/2+n[0]*h,(a[1]+b[1])/2+n[1]*h];}
function arm(L,s,F){const A=SH(s),E=elbow(A,F,620,s);
 tube(cv,L,[A,E],78,{r:'steel',t:1.1,a:1.1,ring:7,rk:.9});tube(cv,L,[E,F],62,{r:'steel',t:1.1,a:1.1,ring:6,rk:.9});
 let T=frame(A,E,s),q=t=>P(t,T);
 fill(cv,L,q('M-104,180 L96,150 L112,330 L84,500 L-66,500 L-96,350 Z'),st({t:2.1,gx:-1.5,gy:-.9}));
 fill(cv,L,q('M-24,170 L70,158 L80,330 L48,470 L-6,470 L-30,330 Z'),st({t:2.7,gx:-1.2}));
 line(cv,L,q('M-92,470 L78,470'),R.brass[4],{w:2,gap:.12});
 T=frame(E,F,s);q=t=>P(t,T);
 // 팔뚝: 바깥으로 벌어진 지느러미
 fill(cv,L,q('M70,60 L176,20 L150,170 L186,220 L138,320 L150,372 L84,440 Z'),br({t:2.2,gx:-1,gy:-.6}));
 fill(cv,L,q('M-92,90 L96,76 L120,240 L92,440 L70,510 L-64,510 L-96,300 Z'),st({t:2.3,gx:-1.6,gy:-1}));
 fill(cv,L,q('M-30,110 L58,100 L70,250 L40,430 L-12,430 L-36,260 Z'),st({t:3.0,gx:-1.2,gy:-1.2}));
 for(let i=0;i<4;i++)line(cv,L,q(`M-22,${190+i*44} L52,${182+i*44}`),R.steel[1],{w:1});
 fill(cv,L,q('M-84,488 L84,488 L98,560 L-92,560 Z'),br({t:2.6,sh:[0,3]}));
 // 팔꿈치
 disc(cv,L,E,104,st({t:2.2,gy:-1.6,gx:-1.4,bev:4}));disc(cv,L,E,62,br({t:2.4,gy:-1.4,bev:3}));disc(cv,L,E,26,st({t:1,gy:1,bev:2}));
 tube(cv,L,bez([E[0]+s*76,E[1]-34],[E[0]+s*140,E[1]-60],[E[0]+s*190,E[1]-150]),taper(34,.8),{r:'brass',t:2.9,a:1.7,gv:.6,ring:9,rk:.8});
 return [E,F];}
function pauldron(L,s){const q=t=>S(s,P(t));
 fill(cv,L,q('M300,-2130 Q500,-2200 724,-2090 L700,-1950 Q520,-2050 340,-1996 Z'),st({t:1.9,gx:s*-1.4,gy:-1.2}));
 line(cv,L,q('M344,-2014 Q520,-2068 698,-1970'),R.brass[4],{w:2,gap:.12});
 fill(cv,L,q('M268,-2236 Q480,-2330 722,-2216 L728,-2080 Q506,-2182 304,-2108 Z'),st({t:2.2,gx:s*-1.4,gy:-1.3,sh:[0,5]}));
 line(cv,L,q('M308,-2126 Q506,-2200 722,-2100'),R.brass[4],{w:2,gap:.12});
 tube(cv,L,bez([s*690,-2250],[s*800,-2270],[s*860,-2380],[s*880,-2520]),taper(50,.8),{r:'brass',t:2.8,a:1.9,gv:.8,ring:11,rk:.8});
 tube(cv,L,bez([s*700,-2130],[s*770,-2130],[s*820,-2180],[s*840,-2270]),taper(36,.8),{r:'brass',t:2.4,a:1.7,gv:.8,ring:10,rk:.8});
 fill(cv,L,q('M236,-2300 Q300,-2470 470,-2490 Q650,-2470 712,-2300 L716,-2206 Q480,-2330 258,-2218 Z'),st({t:2.5,gx:s*-1.6,gy:-2.0,bev:4,sh:[0,6]}));
 line(cv,L,q('M262,-2236 Q480,-2346 712,-2226'),R.brass[4],{w:2,gap:.1});
 groove(cv,L,q('M330,-2436 Q376,-2340 372,-2282'),'steel');groove(cv,L,q('M600,-2452 Q604,-2360 588,-2288'),'steel');
 // 칼자국
 line(cv,L,s>0?[[640,-2400],[676,-2316]]:[[-300,-2390],[-350,-2300],[-344,-2276]],R.steel[0],{w:2});line(cv,L,s>0?[[648,-2400],[684,-2316]]:[[-292,-2390],[-342,-2300]],R.steel[5],{});
 for(const [a,b] of [[290,-2290],[420,-2318],[560,-2318],[680,-2270]])rivet(cv,L,sp(s,[a,b]),'brass',5);}
function cannon(L,s,broken){const B=[530*s,-2370],M=[640*s,-2470],T=frame(B,M,s),q=t=>P(t,T);
 if(broken){disc(cv,L,B,70,{r:'steel',t:1,bev:3,wear:1.5});fill(cv,L,q('M-34,20 L36,10 L30,62 L12,48 L-4,74 L-20,50 L-30,66 Z'),{r:'steel',t:1.4,bev:2,wear:1.5});disc(cv,L,B,26,{r:'amber',t:1.6,bev:0,wear:2,out:R.steel[0]});return;}
 fill(cv,L,q('M-78,-60 L78,-60 L92,10 L56,70 L-56,70 L-92,10 Z'),{r:'brass',t:3.3,gx:-1.4,gy:-.8,bev:3,bk:1.4,hi:1,wear:.6});
 fill(cv,L,q('M-40,40 L40,40 L44,118 L-44,118 Z'),{r:'brass',t:3.6,gx:-3.2,bev:0,wear:.4});
 for(const v of [58,76,94])line(cv,L,q(`M-42,${v} L42,${v}`),R.brass[1]);
 fill(cv,L,q('M-58,110 L58,110 L66,168 L-66,168 Z'),{r:'brass',t:4.0,gx:-3,bev:2,bk:1,hi:1,wear:.4});
 {const e=[],n=28;for(let i=0;i<n;i++)e.push(T([Math.cos(i/n*6.283)*56,168+Math.sin(i/n*6.283)*26]));fill(cv,L,e,{r:'brass',t:2,bev:0,wear:0});const g=e.map(([x,y],i)=>T([Math.cos(i/n*6.283)*40,168+Math.sin(i/n*6.283)*17]));fill(cv,L,g,{r:'amber',t:3.4,bev:0,wear:.8,out:R.amber[1]});}
 disc(cv,L,B,34,{r:'steel',t:2,gy:-1.5,bev:2});rivet(cv,L,B);}
function hand(L,s,F,dir){ // 줄 없는 인형사의 손: 갈고리 손가락
 const T=frame(F,[F[0]+dir[0],F[1]+dir[1]],s),q=t=>P(t,T);
 const fg=[[-62,40,-120,120,-104,236],[-34,64,-62,170,-40,300],[0,70,4,190,14,322],[34,60,66,168,62,290],[62,20,136,70,130,186]];
 for(const [a,b,c,d,e,f] of fg){const A=T([a,b]),C=T([c,d]),E=T([e,f]);tube(cv,L,[A,C],23,{r:'steel',t:2.4,a:1.6});tube(cv,L,[C,E],taper(20,.55,2),{r:'brass',t:3.0,a:1.8,gv:.8});disc(cv,L,C,21,st({t:2.6,bev:2}));}
 fill(cv,L,q('M-84,-44 L84,-44 L96,30 L60,96 L-58,96 L-92,34 Z'),st({t:2.4,gx:-1.6,gy:-1.2,bev:3}));
 fill(cv,L,q('M-40,-30 L44,-30 L52,28 L26,66 L-26,66 L-48,28 Z'),st({t:3.1,gx:-1,bev:2}));
 for(const u of [-52,-18,18,52])rivet(cv,L,T([u,74]),'brass',6);}

function shield(p){const L=cv.layer(),d=[-7,60],l=Math.hypot(...d),C=p.shieldAt||[-607,-1040],T=frame(C,[C[0]+d[0]/l,C[1]+d[1]/l],1),q=t=>P(t,T),b=t=>both(t).map(T);
 const hot=p.crystal??0;
 fill(cv,L,b('M0,-600 L70,-566 L262,-600 L280,-360 L268,60 L196,340 L96,510 L0,600'),br({t:2.5,gx:-1.4,gy:-1.2,bev:5,bk:1.6,wear:1}));
 fill(cv,L,b('M0,-552 L62,-520 L226,-548 L242,-350 L230,46 L166,318 L78,470 L0,544'),st({t:1.7,gx:-1.4,gy:-1.4,bev:3,ow:2,wear:.9}));
 // 쪼개진 철판과 가운데 뼈대
 for(const s of [-1,1]){fill(cv,L,q('M0,0').length?P(`M${s*30},-500 L${s*60},-486 L${s*204},-512 L${s*218},-350 L${s*214},-214 L${s*120},-176 L${s*30},-250 Z`,T):[],st({t:2.3,gx:-1.2,gy:-1.6,bev:3}));
  fill(cv,L,P(`M${s*30},250 L${s*120},180 L${s*200},190 L${s*146},318 L${s*70},440 L${s*30},480 Z`,T),st({t:1.9,gx:-1.2,gy:-1.4,bev:3}));
  for(const [x,y] of [[190,-490],[196,-250],[52,-466],[180,214],[56,430]])rivet(cv,L,T([s*x,y]),'brass',5);}
 fill(cv,L,b('M0,-540 L20,-420 L30,-230 L0,-200'),br({t:3,gx:-1.5}));fill(cv,L,b('M0,200 L30,230 L20,410 L0,530'),br({t:2.6,gx:-1.5}));
 fill(cv,L,b('M0,-250 L150,0 L0,250'),br({t:2.7,gy:-1.6,gx:-1,bev:5,bk:1.7,sh:[0,5]}));
 for(const s of [-1,1])tube(cv,L,[T([s*130,0]),T([s*236,0])],taper(28,.7),{r:'brass',t:3,a:1.6});
 // 보라 수정
 const V=[[0,-190],[104,-20],[0,190],[-104,-20]].map(T),O=T([-14,-26]);
 fill(cv,L,[[0,-206],[120,-10],[0,206],[-120,-10]].map(T),{r:'violet',t:0,bev:0,wear:0});
 const face=(a,c,t)=>fill(cv,L,[a,c,O],{r:'violet',t:t+hot,bev:1.2,bk:.9,hi:1,chip:.1,wear:.3,out:null,d:.5});
 const e=[[0,-190],[56,-104],[104,-14],[52,96],[0,190],[-56,92],[-104,-14],[-54,-108]].map(T);const tt=[2.6,2.1,1.6,1.2,1.7,2.4,3.3,3.7];e.forEach((a,i)=>face(a,e[(i+1)%8],tt[i]));
 const c=cv.dot(T([0,0])).map(Math.floor);stamp(cv,L,[c[0]-2,c[1]-9],['..w..','..w..','.www.','.www.','.www.','wwwww','wwwww','wwwww','wwwww','wwwww','wwwww','wwwww','.www.','.www.','.www.','..w..','..w..'],{w:R.violet[hot?6:5]});
 // 흉터
 line(cv,L,P('M96,-440 L150,-330 L140,-280',T),R.steel[0],{w:2});line(cv,L,P('M106,-440 L160,-330',T),R.steel[5]);line(cv,L,P('M-170,330 L-120,250',T),R.steel[0],{w:2});
 return L;}

function head(p){const L=cv.layer(),A=p.tilt||0,ro=([x,y])=>{const dx=x,dy=y+2380;return [dx*Math.cos(A)-dy*Math.sin(A),-2380+dx*Math.sin(A)+dy*Math.cos(A)];},q=t=>P(t).map(ro),b=t=>both(t).map(ro),SS=(s,t)=>S(s,P(t)).map(ro);
 const eye=R[p.eye||'brass'];
 for(const s of [-1,1]){
  tube(cv,L,bez([s*130,-2660],[s*360,-2600],[s*520,-2740],[s*492,-3030],34).map(ro),taper(62,.72,1.5),{r:'brass',t:2.3,a:2.0,gv:1.5,ring:13,rk:1,wear:.9});
  tube(cv,L,bez([s*150,-2560],[s*250,-2520],[s*300,-2570],[s*318,-2660]).map(ro),taper(32,.8),{r:'brass',t:2.1,a:1.6,gv:1,ring:9,rk:.8});}
 fill(cv,L,b('M0,-2830 L70,-2812 L138,-2750 L180,-2650 L190,-2540 L166,-2430 L84,-2340 L0,-2280'),st({t:2.0,gx:-1.6,gy:-1.0,bev:5,bk:1.4}));
 // 정수리 갈라진 판
 for(const s of [-1,1])fill(cv,L,SS(s,'M14,-2814 L66,-2798 L128,-2742 L168,-2660 L60,-2640 L14,-2652 Z'),st({t:s<0?2.9:2.3,gy:-1.4,bev:3}));
 // 눈구멍
 fill(cv,L,b('M0,-2626 L172,-2676 L184,-2566 L120,-2548 L0,-2560'),{r:'steel',t:0,bev:0,wear:0,hi:0});
 // 볼판
 for(const s of [-1,1]){fill(cv,L,SS(s,'M20,-2556 L118,-2546 L186,-2572 L178,-2470 L150,-2416 L80,-2344 L22,-2306 Z'),st({t:s<0?2.5:2.0,gy:-1.3,bev:3}));
  for(let i=0;i<4;i++){const x=48+i*27;line(cv,L,SS(s,`M${x},${-2500-i*5} L${x-3},${-2404-i*16}`),R.steel[0],{w:2});}
  // 찌푸린 눈두덩
  fill(cv,L,SS(s,'M8,-2612 L60,-2640 L186,-2706 L196,-2660 L130,-2630 L50,-2596 Z'),st({t:s<0?3.3:2.7,bev:2,gy:-1.6,sh:[0,2]}));
  // 눈: 가늘게 찢어진 빛
  fill(cv,L,SS(s,'M30,-2590 L62,-2606 L128,-2638 L134,-2618 L108,-2590 L66,-2578 Z'),{r:p.eye||'brass',t:6.4,bev:0,wear:0,hi:0,out:eye[3]});}
 // 코등 뼈 볏
 fill(cv,L,b('M0,-2920 L16,-2850 L26,-2700 L20,-2600 L30,-2540 L16,-2380 L0,-2250'),br({t:3.1,gx:-2.4,gy:-.8,bev:3,sh:[0,2]}));
 return L;}

function sword(p){const L=cv.layer(),V=p.swordAt||[840,-2050],a=p.swordAng??(97.8*Math.PI/180),D=[Math.cos(a),Math.sin(a)],T=frame(V,[V[0]+D[0],V[1]+D[1]],1),q=t=>P(t,T),b=t=>both(t).map(T),hot=p.hot||0;
 const rr=hot?'blood':'steel',g=70+80,E=g+820;
 // 칼날: 이 빠진 두 면
 fill(cv,L,q(`M0,${g} L-58,${g} L-54,${g+300} L-46,${g+318} L-55,${g+336} L-52,${g+560} L-44,${g+572} L-50,${g+590} L-44,${E-120} L0,${E} Z`),{r:rr,t:hot?4.4:4.6,gy:-.8,bev:3,bk:1.4,hi:1,wear:.8});
 fill(cv,L,q(`M0,${g} L58,${g} L56,${g+180} L47,${g+196} L55,${g+212} L52,${g+640} L44,${E-120} L0,${E} Z`),{r:rr,t:hot?3.2:3.0,gy:-.8,bev:3,bk:1.4,hi:1,wear:.8});
 fill(cv,L,q(`M-15,${g+10} L15,${g+10} L10,${E-230} L0,${E-190} L-10,${E-230} Z`),{r:hot?'blood':'steel',t:hot?6.3:1,bev:0,wear:.4,out:hot?R.blood[3]:R.steel[0]});
 for(let i=0;i<6;i++){const y=g+60+i*86;stamp(cv,L,cv.dot(T([0,y])).map(v=>Math.floor(v)-1),[['o.o','.o.','o.o'],['ooo','.o.','.o.'],['.o.','ooo','.o.']][i%3],{o:hot?R.blood[7]:R.amber[4]});}
 // 날개 코등이
 fill(cv,L,b(`M0,${g-52} L60,${g-44} L170,${g-96} L206,${g-150} L196,${g-58} L128,${g+10} L50,${g+30} L0,${g+62}`),br({t:3.0,gy:1.0,bev:3,bk:1.6}));
 disc(cv,L,T([0,g-8]),24,{r:hot?'blood':'amber',t:4,gy:-2,bev:1,out:R.brass[0]});
 tube(cv,L,[T([0,g-46]),T([0,g-196])],19,{r:'cloth',t:3,a:1.6,ring:5,rk:1.6,flat:1});
 fill(cv,L,b(`M0,${g-266} L34,${g-226} L18,${g-190} L0,${g-182}`),br({t:3.4,bev:2}));
 return L;}

function assemble(p={}){const G=[],add=(id,L)=>G.push([id,L]);const FL=[-600,-1100],FR=p.handR||[600,-1100];
 add('halo',halo(p));add('cloak',cloak(p));add('legs',legs());{const t=torso(p);X.relight(cv,t,HEART,92);add('torso',t);}add('core',core(p));
 let L=cv.layer();arm(L,-1,FL);add('arm_shield',L);
 L=cv.layer();const [E]=arm(L,1,FR);const dd=[FR[0]-E[0],FR[1]-E[1]],l=Math.hypot(...dd);hand(L,1,FR,[dd[0]/l,dd[1]/l]);add('arm_sword',L);
 for(const s of [-1,1]){L=cv.layer();pauldron(L,s);add(s<0?'pauldron_l':'pauldron_r',L);L=cv.layer();cannon(L,s,p.broken===s);add(s<0?'cannon_l':'cannon_r',L);}
 add('head',head(p));add('shield',shield(p));add('sword',sword(p));return G;}
module.exports={cv,assemble};
if(require.main===module){const t=Date.now(),G=assemble({}),C=cv.layer();for(const [,L] of G)X.over(C,L);X.png(__dirname+'/../../../design/pixel/observer.png',cv.W,cv.H,X.toRGBA(C));
 const svg=`<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${cv.W} ${cv.H}" width="${cv.W}" height="${cv.H}" shape-rendering="crispEdges">\n`+G.map(([id,L])=>X.svgLayer(L,cv.W,cv.H,id)).join('')+'</svg>\n';require('fs').writeFileSync(__dirname+'/../../../design/pixel/observer.svg',svg);console.log(Date.now()-t,'ms',svg.length);}
