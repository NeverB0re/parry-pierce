// 관측자 → design/pixel/observer.svg · .png   (실행: node tools/art/pixel/observer.js)
// 기체·탄과 같은 기준 도트로 그린다: 1도트 = 게임 1/0.27 유닛. 원점 = 바닥 가운데, 위가 음수.
// 이 파일의 좌표 1 = 2도트, 반 칸(h) = 1도트. 외곽선·홈·밝은 모서리는 언제나 1도트다.
// 관절·판정 위치는 observer.gd 의 유닛 좌표를 U() 로 옮겨 쓴다.
const X=require('./pix.js');const {R,P,mir,lerp,cl,fill,tube,bez,plot,line,over}=X;
const N=2,h=1/N,K=X.K/N;
const cv=new X.Canvas(700,980,350,966,N);
const U=(x,y)=>[x*K,y*K],ux=x=>(x-cv.CX)/N,uy=y=>(y-cv.CY)/N; // ux, uy = 도트 → 이 파일의 좌표
const I=R.iron,B=R.bone;
const HEART=U(0,-1790),HS=165*K,SHAPE=[[0,-.55],[.38,-.95],[.78,-.88],[1,-.5],[.95,-.05],[.5,.5],[0,1],[-.5,.5],[-.95,-.05],[-1,-.5],[-.78,-.88],[-.38,-.95]];
const HALO=U(0,-2485),HR=860*K;
const side=(s,p)=>s>0?p:mir(p), flip=(s,p)=>p.map(([x,y])=>[x*s,y]); // flip = 순서를 지키는 좌우 뒤집기 (굵기가 변하는 관)
// 단순한 덩어리: 얼룩·바둑판 없이 면마다 한 색, 빛 받는 모서리에만 밝은 한 줄
const pl=o=>Object.assign({r:'iron',t:3,bev:2.4,bk:.7,hi:1.6,wear:0,d:0,chip:-1},o);
const flat=o=>Object.assign({r:'iron',t:1,bev:0,hi:0,wear:0,d:0},o);
const bar=o=>Object.assign({r:'iron',t:3,a:2.6,edge:.3,wear:0,d:0},o);
// 공: 가운데가 칸이거나 칸 모서리다 (반 도트에 맞춘다)
const mid=c=>cv.dot(c).map(v=>Math.round(v*2)/2);
function round(L,c,r,f){const g=mid(c),n=Math.ceil(r)+1;for(let y=Math.floor(g[1])-n;y<=g[1]+n;y++)for(let x=Math.floor(g[0])-n;x<=g[0]+n;x++){const i=x+.5-g[0],j=y+.5-g[1],d=Math.hypot(i,j);if(d<=r){const k=f(i,j,d);if(k)plot(cv,L,x,y,k);}}}
function ball(L,c,r,t=2.6,ramp='iron'){const q=R[ramp];r*=N;round(L,c,r,(i,j,d)=>{if(d>r-1.05)return q[0];
 const a=Math.hypot(i+r*.36,j+r*.42)/r,e=Math.hypot(i+r*.2,j+r*.24)/r;
 return q[cl(Math.round(a<.1?t+3.6:a<.25?t+2.3:e<.62?t+1:e<.93?t:t-1),1,q.length-1)];});}
const spike=(L,a,b,w,t=3.6)=>tube(cv,L,[a,b],v=>w*(1-v)+.7,{r:'bone',t,a:1.5,edge:.2,wear:0,d:0,gv:.8});
// 홈: 어두운 1도트 + 바로 아래 밝은 1도트
const cut=(L,p,dk=I[0],lt=I[5])=>{line(cv,L,p,lt,{dy:1});line(cv,L,p,dk);};
// 좌우 한 쌍의 선: 오른쪽만 긋고 칸 단위로 뒤집는다. 좌표를 뒤집어 그으면 한 칸씩 밀려 끊긴다
function pair(L,pts,c,cLeft=c,o={}){const T=cv.layer();line(cv,T,pts,c,Object.assign({},o,{keep:false}));for(let i=0;i<T.length;i++)if(T[i]){const k=i-i%cv.W+cv.W-1-i%cv.W;if(L[i])L[i]=c;if(L[k])L[k]=cLeft;}}
const cut2=(L,p,dk=I[0])=>{pair(L,p,I[4],I[5],{dy:1});pair(L,p,dk);};
// 리벳: 칸 모서리를 가운데로 한 4×4 도트
const STUD=['.75.','7631','5310','.10.'],stud=(L,c,r='iron')=>{const g=cv.dot(c).map(Math.round);STUD.forEach((s,j)=>[...s].forEach((ch,i)=>{if(ch!=='.')plot(cv,L,g[0]-2+i,g[1]-2+j,R[r][Math.min(+ch,R[r].length-1)],1);}));};
const studs=(L,q)=>q.forEach(([x,y])=>{stud(L,[x,y]);stud(L,[-x,y]);});
// 관에 두른 마디: at = 관 시작부터의 도트 거리들, T = 관 길이(도트)
const bands=(T,at)=>(x,y,u,v)=>{for(const a of at){const z=v*T-a;if(z>=0&&z<1)return -2;if(z>=1&&z<2)return 1;}return 0;};
const len=(a,b)=>Math.hypot(b[0]-a[0],b[1]-a[1])*N;

const LENS=[[B[2],B[3]],[R.amber[2],R.amber[3]],[R.amber[4],R.amber[5]]];
function lens(L,c,m){ball(L,c,6.4,2.4);round(L,c,5.2,(i,j,d)=>d>4.1?I[0]:i+j<-1?m[1]:m[0]);}
const onHalo=(a,r)=>[HALO[0]+Math.cos(a)*r,HALO[1]+Math.sin(a)*r];
// 살: 하나 걸러 부러져 있다
function spokes(L,a0){const at=onHalo;for(let i=0;i<8;i++){const a=a0+i*Math.PI/4+.2,k=[.36,.62,.3,.55,.36,.3,.66,.42][i];tube(cv,L,[at(a,HR*k),at(a,HR-2)],2.2,bar({t:1.9,a:1.4}));}}
// 고리: 가운데 홈과 고른 눈금
function haloRing(){const L=cv.layer(),q=[];spokes(L,.196);for(let i=0;i<=128;i++)q.push(onHalo(i/64*Math.PI,HR));
 tube(cv,L,q,3.6,bar({t:2.4,a:1.7,fn:(x,y,u,v)=>{if(Math.abs(u)<.08)return -1.6;const z=v*96%1;return u<0&&u>-.8&&z<.066?-1.4:0;}}));return L;}
function halo(p){const L=haloRing(),a0=p.halo??.196;for(let i=0;i<16;i++)lens(L,onHalo(a0+i*Math.PI/8,HR),LENS[p.lens??0]);return L;}

function cloak(p={}){const L=cv.layer(),w=p.sway||0;
 const r=P('M0 -318 L52 -316 L74 -298 L82 -240 L92 -160 L98 -112 L95 -101 L93 -105 L90 -92 L87 -100 L84 -104 L80 -92 L78 -95 L74 -84 L70 -93 L66 -98 L61 -91 L60 -95 L56 -88 L51 -101 L46 -112 L38 -105 L37 -108 L30 -104 L0 -110').map(([x,y])=>[x+(x>40?w*cl((y+250)/130,0,1):0),y]);
 fill(cv,L,r.concat(mir(r)),{r:'shade',t:1.9,bev:0,hi:0,wear:0,d:0,out:R.shade[0],fn:(px,py)=>{const x=px/N-175,y=py/N,u=x/(70+(y-165)*.1),q=Math.sin(u*15+(y-170)*.006*Math.sign(u));return q>.93?2:q>.62?1.1:q<-.93?-1.9:q<-.45?-1:0;}});
 return L;}

function leg(L,s){const q=t=>side(s,P(t)),z=p=>side(s,p);
 tube(cv,L,flip(s,[[27,-142],[33,-104]]),10.5,bar({t:2.6,fn:bands(77,[22,26])}));
 tube(cv,L,flip(s,[[33,-106],[38,-68]]),9.5,bar({t:2.6,flat:1,fn:bands(78,[24,58])}));
 cut(L,q('M29 -92 L32 -78'),I[1],I[4]);
 ball(L,[34*s,-105],8.6);round(L,[34*s,-105],5,(i,j,d)=>d>3.9?I[1]:i+j<-2?I[6]:I[4]);
 // 정강이와 발: 아래로 넓어지는 각진 판
 fill(cv,L,q('M28 -66 L49 -66 L54 -30 L52 -14 L27 -14 L24 -32 Z'),pl({t:3.8,hi:2,fn:x=>ux(x)-39*s>1?-1.2:0}));
 fill(cv,L,q('M31 -57 L36 -57 L36.5 -34 L30 -34 Z'),flat({t:3,out:I[1]}));fill(cv,L,q('M43 -57 L47 -57 L50 -34 L43.5 -34 Z'),flat({t:2,out:I[1]}));
 line(cv,L,q('M39 -58 L40 -16'),I[1]);line(cv,L,z([[39,-58],[40,-16]]),I[6],{dx:-1});
 cut(L,q('M25 -29 L54 -29'));for(const x of [29,49.5])stud(L,[x*s,-22]);
 ball(L,[38.5*s,-69],10.4);round(L,[38.5*s,-69],7,(i,j,d)=>d>5.9?I[0]:i+j<-4?I[6]:i+j<3?I[4]:I[3]);
 fill(cv,L,q('M23 -16 L55 -16 L63 -6 L64 0 L19 0 L19 -7 Z'),pl({t:3,gy:-1.6,hi:2}));
 cut(L,q('M21 -7 L62 -7'));line(cv,L,q('M26 -17 L53 -17'),B[2]);line(cv,L,q('M26 -16.5 L53 -16.5'),B[3]);
 for(const x of [32,42.5,53])line(cv,L,q(`M${x} -5 L${x+1} -1`),I[0]);}
function legs(){const L=cv.layer();leg(L,-1);leg(L,1);return L;}

function torso(p){const L=cv.layer(),sm=p.seam||[B[2],B[3]];
 // 허리 뒤 천
 fill(cv,L,P('M-40 -165 L40 -165 L40 -128 L22 -122 L0 -112 L-22 -122 L-40 -128 Z'),flat({r:'shade',t:1,out:R.shade[0],fn:x=>{const a=Math.abs(ux(x))%9;return a<.6?-1:a>7?1:0;}}));
 // 굴뚝
 for(const s of [-1,1]){fill(cv,L,side(s,P('M46 -326 L56 -326 L56 -312 L46 -312 Z')),pl({t:2.6,fn:x=>ux(x)>51*s?-1:0}));fill(cv,L,side(s,P('M44 -329.5 L58 -329.5 L58 -325 L44 -325 Z')),pl({t:3.4,hi:2}));cut(L,side(s,P('M46.5 -321 L55 -321')));}
 // 몸통 한 덩어리: 가운데 능선 왼쪽이 밝고 오른쪽이 어둡다
 const b=P('M0 -324 L30 -325 L60 -317 L68 -298 L64 -268 L54 -220 L47 -184 L46 -169 L0 -169');
 fill(cv,L,b.concat(mir(b)),pl({t:3.6,bev:0,hi:2,fn:(x,y)=>{const u=ux(x),v=uy(y),a=Math.abs(u);let t=u>0?-1:0;if(v<-296+a*.12)t+=1;else if(a>30-(v+240)*.05)t-=1;if(v>-208)t-=u>0?0:.6;return t;}}));
 // 어깨 쪽 가슴판 이음과 리벳
 cut2(L,P('M27 -292 L46 -288 L64 -293'));studs(L,[[54,-302.5],[41,-299],[59,-311]]);
 // 옆구리 판과 금색 솔기
 for(const [x0,y0,x1,y1] of [[34,-280,60,-271],[34,-263,57,-254],[32,-246,54,-237],[27,-229,50,-220]]){
  pair(L,[[x0+1,y0-h],[x1-1,y1-h]],I[4],I[5]);pair(L,[[x0,y0],[x1,y1]],I[0],I[0],{w:4});
  pair(L,[[x0+1,y0+2],[x1,y1+2]],sm[1]);pair(L,[[x0+1,y0+2+h],[x1,y1+2+h]],sm[0]);pair(L,[[x0+1,y0+3],[x1,y1+3]],I[1]);}
 studs(L,[[53,-266],[50.5,-249],[47,-232.5]]);
 pair(L,P('M66 -296 L62 -262 L52 -214 L45 -172'),I[0],I[0],{w:3});pair(L,P('M65 -296 L61 -262 L51 -214 L44 -172'),sm[1]);pair(L,P('M64.5 -296 L60.5 -262 L50.5 -214 L43.5 -172'),sm[0]);
 // 배: 가로 띠 셋
 for(const [y,w] of [[-207,51],[-194,49],[-182,47]]){line(cv,L,[[-w,y],[w-h,y]],I[0],{w:2});line(cv,L,[[-w+1,y+1],[-h,y+1]],I[6]);line(cv,L,[[0,y+1],[w-4,y+1]],I[4]);
  studs(L,[[w-9,y+(y===-207?7:6)]]);}
 pair(L,P('M22 -205.5 L20 -170'),I[1]);pair(L,P('M21.5 -205.5 L19.5 -170'),I[4],I[5]);
 // 가운데 능선과 전투 흠집
 for(const [y0,y1] of [[-292,-272],[-222,-209]]){line(cv,L,[[-h,y0],[-h,y1]],I[6]);line(cv,L,[[0,y0],[0,y1]],I[1]);}
 for(const [x,y,a,c] of [[-44,-281,5,4],[-41,-282,3,2],[-20,-222,4,-3],[24,-290,4,3],[-15,-287,3,2],[37,-224,-4,3],[-33,-190,5,-2],[12,-176,5,2]])cut(L,[[x,y],[x+a,y+c]],I[1],I[6]);
 // 목 보호대
 const g=P('M0 -296 Q24 -298 33 -318 L38 -327 L27 -331 L0 -331');fill(cv,L,g.concat(mir(g)),pl({t:4,bk:0,hi:2,fn:x=>ux(x)>4?-1:0}));
 const g2=P('M0 -299 Q21 -301 29 -317');pair(L,g2,I[1]);pair(L,g2,I[5],I[6],{dy:1});
 const n=P('M0 -304 Q17 -305 24 -320 L26 -334 L0 -334');fill(cv,L,n.concat(mir(n)),flat({t:.6,fn:(x,y)=>uy(y)>-309?1:0}));
 // 허리띠와 치마 갑옷
 for(const [x,w] of [[-36,17],[36,17],[-18,17],[18,17],[0,18]]){const k=(m,b)=>P(`M${x-w/2+m} -168 L${x+w/2-m} -168 L${x+w/2-m} ${b-9+m*.4} L${x+w/2-m-2} ${b-4} L${x+w/2-6} ${b} L${x-w/2+6} ${b} L${x-w/2+m+2} ${b-4} L${x-w/2+m} ${b-9+m*.4} Z`);
  fill(cv,L,k(0,-129),pl({t:4,bev:0,hi:2,fn:px=>ux(px)>x?-1:0}));fill(cv,L,k(2.5,-132.5),flat({t:2.8,out:I[1],fn:px=>ux(px)>x?-1:0}));
  line(cv,L,[[x-h,-164],[x-h,-138]],I[5]);line(cv,L,[[x,-164],[x,-138]],I[1]);stud(L,[x,-135]);}
 fill(cv,L,P('M-48 -175 L48 -175 L48 -165 L-48 -165 Z'),pl({t:3,hi:0}));
 for(const [y,c] of [[-174,B[4]],[-173.5,B[3]],[-173,B[2]],[-167,B[2]]])line(cv,L,[[-47,y],[47-h,y]],c);
 studs(L,[[43,-169.5],[29,-169.5],[15,-169.5]]);
 return L;}

const hv=(k,i)=>[HEART[0]+SHAPE[i%12][0]*HS*k,HEART[1]+SHAPE[i%12][1]*HS*k],hall=k=>SHAPE.map((_,i)=>hv(k,i));
// 안쪽 심: 0 꺼짐 · 1 약함 · 2 평소 · 3 뛰는 순간
function heart(L,k){const [t,out,m]=[[.8,1,0],[2.6,2,0],[4.6,4,.34],[5.6,5,.46]][k];fill(cv,L,hall(.62),flat({r:'blood',t,out:R.blood[out],fn:(x,y)=>ux(x)<0&&uy(y)<HEART[1]+2?.6:0}));
 if(m){fill(cv,L,hall(m+.09),flat({r:'blood',t:6,out:null}));fill(cv,L,hall(m),flat({r:'blood',t:7,out:null}));}}
// 뼈 발톱
function claws(L){for(const s of [-1,1])for(const [x,y] of [[11,-263],[28,-254],[14,-224]]){const g=cv.dot([x*s,y]).map(Math.round);for(let j=-5;j<5;j++)for(let i=-6;i<6;i++){const a=Math.abs(i+.5),b=Math.abs(j+.5);if(a+b>8)continue;plot(cv,L,g[0]+i,g[1]+j,a>5||b>4||a+b>7?B[0]:a<1&&b<1?B[1]:i+j<-4?B[5]:i+j<1?B[4]:i+j<4?B[3]:B[2]);}}}
// 바깥 면 한 장 = 장갑. hot = 맞은 순간 두 단계 밝게
function facet(L,i,hot=0){const a=hv(1.09,i),b=hv(1.09,i+1),d=hv(.6,i+1),e=hv(.6,i),m=[(a[0]+b[0])/2-HEART[0],(a[1]+b[1])/2-HEART[1]],l=-(m[0]*.5+m[1]*.85)/HS,t=3+cl(l*1.3,-1,1)+hot,k=(p,q,z)=>[lerp(p[0],q[0],z),lerp(p[1],q[1],z)];
 fill(cv,L,[a,b,d,e],flat({r:'blood',t,out:null}));
 fill(cv,L,[a,b,k(b,d,.2),k(a,e,.2)],flat({r:'blood',t:t+(l>0?1:-1),out:null}));}
const ridge=(L,i,o)=>line(cv,L,[hv(1.02,i),hv(.66,i)],R.blood[hv(1,i)[1]<HEART[1]?5:4],o);
// p.plates = 앞에서부터 남은 면 수, p.facets = 남은 면 번호 묶음(게임용), p.core = 심의 밝기 0..1
function core(p){const L=cv.layer(),n=p.plates??12,has=i=>p.facets?p.facets.has(i):i<n,c=p.core??1;
 // 심장으로 들어가는 관
 for(const s of [-1,1]){const q=bez([54,-298],[33,-299],[24,-289],[15,-266]);let T=0;for(let i=1;i<q.length;i++)T+=len(q[i-1],q[i]);
  tube(cv,L,flip(s,q),4.7,bar({t:3,a:1.8,fn:bands(T,[10,14,70,74])}));
  tube(cv,L,flip(s,[[35,-294.5],[31.5,-292]]),5,{r:'blood',t:4,a:1.6,edge:.3,wear:0,d:0,flat:1});
  tube(cv,L,flip(s,[[17.5,-272],[14.5,-265]]),5.4,{r:'bone',t:2.6,a:1.4,edge:.3,wear:0,d:0,flat:1});}
 // 붉은 빛이 번진 갑옷 → 검은 홈 → 얇은 뼈색 테
 if(c>0)fill(cv,L,hall(1.36),flat({r:'blood',t:1,out:null}));
 fill(cv,L,hall(1.25),flat({t:.6,out:I[0]}));
 fill(cv,L,hall(1.17),flat({r:c>0?'bone':'iron',t:c>0?2:4,out:c>0?B[4]:I[5]}));fill(cv,L,hall(1.12),flat({r:'blood',t:1,out:R.blood[0]}));
 for(let i=0;i<12;i++)if(has(i))facet(L,i);else fill(cv,L,[hv(1.09,i),hv(1.09,i+1),hv(.6,i+1),hv(.6,i)],flat({r:'blood',t:0,out:null}));
 // 면 사이의 능선: 빛 받는 위쪽은 밝게, 아래쪽은 어둡게
 for(let i=0;i<12;i++)if(has(i))ridge(L,i);
 heart(L,c>.5?2:c>0?1:0);claws(L);
 return L;}

const SHD=s=>[470*K*s,-2260*K],SEG=620*K;
function elbow(a,b,s){const dx=b[0]-a[0],dy=b[1]-a[1],l=Math.hypot(dx,dy),q=Math.sqrt(Math.max(0,SEG*SEG-l*l/4));let n=[dy/l,-dx/l];if(n[0]*s<0)n=[-n[0],-n[1]];return [(a[0]+b[0])/2+n[0]*q,(a[1]+b[1])/2+n[1]*q];}
const upperArm=(L,A,E)=>tube(cv,L,[A,E],11.5,bar({t:3.1,fn:bands(SEG*N,[62,66,116,120])}));
const foreArm=(L,E,F,t)=>tube(cv,L,[E,[F[0]-t[0]*7,F[1]-t[1]*7]],9.5,bar({t:2.8,flat:1,fn:bands((SEG-7)*N,[34,38,84,110])}));
const cuff=(L,F,t)=>{tube(cv,L,[[F[0]-t[0]*14,F[1]-t[1]*14],[F[0]-t[0]*7,F[1]-t[1]*7]],11,bar({t:3.3,flat:1,fn:bands(14,[4,9])}));};
const elbowBall=(L,E)=>{ball(L,E,11.6);round(L,E,8,(i,j,d)=>d>6.9?I[0]:i+j<-4?I[6]:i+j<4?I[4]:I[3]);round(L,E,2.6,()=>I[1]);};
// t = 팔뚝 방향. up = 팔 기울기와 관계없이 반듯하게
function hand(L,F,s,t,up){const n=[-t[1],t[0]];
 // 손: 손등 판 아래로 같은 폭의 손가락 넷, 몸 쪽에 엄지. 팔이 35도 안쪽으로 기울면 손은 반듯하게 세워 칸이 깨지지 않게 한다
 const O0=up?F.map(v=>Math.round(v*N)/N):F,hq=p=>P(p).map(([x,y])=>up?[O0[0]+x*s,O0[1]+y]:[F[0]-n[0]*x*s+t[0]*y,F[1]-n[1]*x*s+t[1]*y]);
 [[-10,12],[-5,14],[0,14],[5,12]].forEach(([x,b])=>{fill(cv,L,hq(`M${x} 2 L${x+5} 2 L${x+5} ${b-1.5} L${x+4} ${b} L${x+1} ${b} L${x} ${b-1.5} Z`),pl({t:3.4,hi:1.4,fn:(px,py)=>uy(py)>O0[1]+8?-1:0}));line(cv,L,hq(`M${x+1} 8 L${x+4} 8`),I[1]);});
 fill(cv,L,hq('M-14 -5 L-9 -5 L-9 6 L-10 7 L-13 7 L-14 6 Z'),pl({t:3.2,hi:1.4}));
 fill(cv,L,hq('M-10 -8 L10 -8 L11 -5 L11 4 L-11 4 L-11 -5 Z'),pl({t:3.8,hi:2}));
 fill(cv,L,hq('M-7 -5.5 L7 -5.5 L8 -3 L8 0 L-8 0 L-8 -3 Z'),flat({t:2.8,out:I[1]}));
 line(cv,L,hq('M-9 2 L9 2'),I[1]);}
function arm(s,F){const L=cv.layer(),A=SHD(s),E=elbow(A,F,s),d=[F[0]-E[0],F[1]-E[1]],l=Math.hypot(...d),t=[d[0]/l,d[1]/l];
 upperArm(L,A,E);foreArm(L,E,F,t);hand(L,F,s,t,Math.abs(Math.atan2(t[0],t[1]))<.61);cuff(L,F,t);elbowBall(L,E);return L;}

function pauldron(s){const L=cv.layer(),c=SHD(s);
 spike(L,[c[0]+3*s,c[1]-14],[c[0]+3*s,c[1]-46],3.9);spike(L,[c[0]+12*s,c[1]-9],[c[0]+36*s,c[1]-25],4.1);
 ball(L,c,21,2.7);
 // 아래 테두리 판: 홈 하나와 고른 리벳
 round(L,c,42,(i,j,d)=>{if(j<-6)return 0;const z=d-33;return z>=0&&z<1?I[0]:z>=1&&z<2?I[j<8?5:4]:0;});
 for(const a of [.12,.5,.88,1.26])for(const q of [a,Math.PI-a])stud(L,[c[0]+Math.cos(q)*18.6,c[1]+Math.sin(q)*18.6]);
 return L;}
function cannon(s,p){const L=cv.layer(),a=U(530*s,-2370),m=U(640*s,-2470),d=[m[0]-a[0],m[1]-a[1]],l=Math.hypot(...d),t=[d[0]/l,d[1]/l],at=v=>[a[0]+t[0]*v,a[1]+t[1]*v],bad=p.broken===s,mz=p.muzzle||[R.blood[6],R.blood[4]],n=[-t[1],t[0]];
 tube(cv,L,[at(-12),at(6)],9.4,bar({t:3.2,flat:1,fn:bands(36,[6,28])}));
 tube(cv,L,[at(4),at(bad?12:l+2)],6.6,bar({t:3,flat:1,fn:bands((bad?8:l-2)*N,bad?[]:[18])}));
 tube(cv,L,[at(5),at(8)],7.6,{r:'bone',t:1.9,a:1.6,edge:.3,wear:0,d:0,flat:1});
 if(!bad){tube(cv,L,[at(l-3),at(l+3.6)],7.6,bar({t:3.2,flat:1}));for(let u=-4.6;u<=4.6;u+=.2)for(let v=1;v<=2.9;v+=.2){const g=cv.dot([at(l+v)[0]+n[0]*u,at(l+v)[1]+n[1]*u]);plot(cv,L,Math.floor(g[0]),Math.floor(g[1]),mz[Math.abs(u)<2.2?0:1]);}}
 else for(const [u,v] of [[-4,15],[1,18],[4,13]])tube(cv,L,[[at(9)[0]+n[0]*u,at(9)[1]+n[1]*u],[at(v)[0]+n[0]*u*1.6,at(v)[1]+n[1]*u*1.6]],1.8,bar({t:2}));
 return L;}

// 눈: 0 감김 · 1 반쯤 · 2 평소 · 3 달아오름. g = 가운데 칸
const EYE={violet:[R.violet[3],R.violet[5],R.violet[6]],blood:[R.blood[3],R.blood[5],R.blood[7]],amber:[R.amber[3],R.amber[5],R.amber[6]],white:[B[2],B[5],R.cyan[5]]};
function eye(L,g,pal,k){for(let j=-10;j<=10;j++)for(let i=-10;i<=10;i++){const a=Math.abs(i),b=Math.abs(j),d=a+b,m=Math.max(a,b);
 const c=k===0?(b<1&&a<6?0:-1):k===1?(b>2||d>7?-1:b<1&&a<4?2:b<2&&d<6?1:0):k===2?(m>6||d>8?-1:m<4&&d<5?2:m<6&&d<7?1:0):(d>10?-1:d<6?2:d<9?1:0);
 if(c>=0)plot(cv,L,g[0]+i,g[1]+j,pal[c]);}}
function head(p){const L=cv.layer(),A=p.tilt||0,o=[0,-321],ro=([x,y])=>[o[0]+x*Math.cos(A)-(y-o[1])*Math.sin(A),o[1]+x*Math.sin(A)+(y-o[1])*Math.cos(A)],q=t=>P(t).map(ro);
 for(const s of [-1,1]){tube(cv,L,flip(s,bez([12,-370],[26,-384],[34,-402],[35,-432])).map(ro),v=>6.4*(1-v)+.5,{r:'bone',t:3.3,a:1.6,edge:.2,wear:0,d:0,gv:.9,fn:(x,y,u,v)=>{const z=v*140%11;return v>.12&&v<.62&&z<1?-1:0;}});
  fill(cv,L,side(s,P('M22 -361 L29 -358 L29 -345 L22 -342 Z')).map(ro),pl({t:2.8}));}
 // 투구: 왼쪽 면 밝게, 오른쪽 면 어둡게
 const t=P('M0 -384 Q18 -384 24 -364 L25 -330 L18 -322 L0 -314');
 fill(cv,L,t.concat(mir(t)).map(ro),pl({t:4,hi:2,fn:(x,y)=>{const u=ux(x),v=uy(y);return (u>1?-1:0)+(u<-17||u>15?-1:0)+(v>-328+Math.abs(u)*-.2?-.6:0)+(Math.hypot(u+11,(v+372)*1.2)<4.2?2:0);}}));
 fill(cv,L,q('M-2.5 -386 L2.5 -386 L2.5 -362 L-2.5 -362 Z'),pl({t:4.4,hi:1,fn:x=>ux(x)>0?-1:0}));
 // 눈구멍
 fill(cv,L,q('M-20 -364 L20 -364 L21 -355 L20 -346 L-20 -346 L-21 -355 Z'),pl({t:4,hi:1.6}));
 fill(cv,L,q('M-17 -361 L17 -361 L18 -355 L17 -349 L-17 -349 L-18 -355 Z'),flat({t:0,out:I[0],fn:(x,y)=>uy(y)>-350.6?1:0}));
 line(cv,L,q('M0 -345 L0 -317'),I[0]);line(cv,L,q('M-.5 -345 L-.5 -318'),I[7]);
 for(let k=0;k<3;k++){const x=5.5+k*4.5,y=-339+k;pair(L,[[x,y],[x,y+10]],I[0],I[0],{w:2});pair(L,[[x+1,y],[x+1,y+10]],I[4],I[5]);}
 studs(L,[[20.5,-341],[19.5,-328]]);
 if(p.eye!==null)for(const x of [-20,19])eye(L,[cv.CX+x,cv.CY-710],EYE[p.eye]||EYE.amber,2);
 return L;}

function shield(p){const L=cv.layer(),C=(p.shieldAt||U(-607,-1040)).map(v=>Math.round(v*N)/N),q=t=>P(t).map(([x,y])=>[x+C[0],y+C[1]]);
 fill(cv,L,q('M-29 -81 L29 -81 L45 -63 L45 63 L29 81 L-29 81 L-45 63 L-45 -63 Z'),pl({t:4,bev:4,bk:.9,hi:2,fn:(x,y,D,u)=>u>.3?-1:0}));
 fill(cv,L,q('M-25 -72 L25 -72 L36.5 -58 L36.5 58 L25 72 L-25 72 L-36.5 58 L-36.5 -58 Z'),flat({t:2.6,out:I[0],fn:(x,y,D,u)=>u>.3?-1:0}));
 fill(cv,L,q('M-23 -69 L23 -69 L34 -55 L34 55 L23 69 L-23 69 L-34 55 L-34 -55 Z'),pl({t:2,bk:-.8,hi:0,fn:(x,y,D,u,v)=>(ux(x)<C[0]?1:0)+(v<-.34?1:0)}));
 for(const y of [-47,47]){line(cv,L,q(`M-33 ${y} L${33-h} ${y}`),I[0],{w:2});line(cv,L,q(`M-33 ${y+1} L-${h} ${y+1}`),I[5]);line(cv,L,q(`M0 ${y+1} L${33-h} ${y+1}`),I[4]);}
 // 네 귀퉁이에서 보석으로 모이는 얕은 홈
 for(const a of [-1,1])for(const b of [-1,1]){const z=q(`M${31*a} ${42*b} L${15*a} ${17*b}`);line(cv,L,z,I[a<0?5:4],{dy:1});line(cv,L,z,I[0]);}
 for(const [x,y] of [[26,-76],[40.5,-60],[40.5,-30],[40.5,0],[40.5,30],[40.5,60],[26,76],[0,-76],[0,76],[24,-58],[24,58]])for(const a of x?[-1,1]:[1])stud(L,[C[0]+x*a,C[1]+y]);
 for(const [x,y,a,b] of [[14,-38,6,7],[17,-38,4,5],[-26,24,5,-6],[-39,18,3,6],[8,55,7,-3]])cut(L,q(`M${x} ${y} L${x+a} ${y+b}`),I[0],I[6]);
 // 보석: 큰 면 넷과 밝은 가운데 면
 const [g,z]=p.gem||(p.crystal?['violet',1.3]:['gem',0]),G=q('M0 -28 L17 0 L0 28 L-17 0 Z'),c=[C[0],C[1]],at=k=>G.map(a=>[lerp(c[0],a[0],k),lerp(c[1],a[1],k)]),M=at(.5);
 fill(cv,L,at(1.3),flat({t:4,fn:(x,y)=>(ux(x)>C[0]?-1:0)+(uy(y)>C[1]?-1:0)}));fill(cv,L,at(1.12),flat({t:0}));
 [0,1,2,3].forEach(i=>{const j=(i+1)%4,a=G[i],b=G[j];fill(cv,L,[a,b,M[j],M[i]],flat({r:g,t:[2.4,1.6,2.1,3.2][i]+z,out:null}));fill(cv,L,[M[i],M[j],c],flat({r:g,t:[3.4,2.4,3,4.4][i]+z*.8,out:null}));});
 const top=R[g].length-1,w=R[g][Math.min(top,Math.round(4.4+z))];line(cv,L,[G[3],G[0]],w);line(cv,L,[M[3],M[0]],w);
 return L;}

// 칼: observer.gd 의 _sword_runs 와 같은 치수 (게임에서는 그 함수가 각도마다 새로 그린다)
function sword(p){const L=cv.layer(),V=U(...(p.swordAt||[840,-2050])),a=p.swordAng??(97.8*Math.PI/180),d=[Math.cos(a),Math.sin(a)],n=[-d[1],d[0]],T=([u,v])=>[V[0]+n[0]*u+d[0]*v,V[1]+n[1]*u+d[1]*v],q=t=>P(t).map(T),lit=n[0]*-.5+n[1]*-.85>0?1:-1,tip=9+111;
 // 날: 빛 받는 쪽 은빛, 반대쪽 먹빛, 가운데 피홈
 fill(cv,L,q(`M-8 12 L8 12 L8 ${tip-14} L0 ${tip} L-8 ${tip-14} Z`),flat({t:6,out:I[0]}));
 for(const [e,t] of [[1,7],[-1,5]])fill(cv,L,q(`M0 13 L${7.5*lit*e} 13 L${7.5*lit*e} ${tip-14} L0 ${tip-1} Z`),flat({t,out:null}));
 for(const [e,t] of [[1,8],[-1,4]])fill(cv,L,q(`M${5.5*lit*e} 13 L${7.5*lit*e} 13 L${7.5*lit*e} ${tip-14} L0 ${tip-1} L0 ${tip-4.5} L${5.5*lit*e} ${tip-15} Z`),flat({t,out:null}));
 fill(cv,L,q(`M-1.5 13 L1.5 13 L1.5 ${tip-28} L0 ${tip-24} L-1.5 ${tip-28} Z`),flat({t:3,out:null}));line(cv,L,q(`M${-lit} 14 L${-lit} ${tip-28}`),I[2]);
 // 손잡이·날밑·머리
 tube(cv,L,[T([0,-15]),T([0,10])],3.2,bar({t:2.4,ring:6,rk:1}));
 fill(cv,L,q('M-22 7 L22 7 L22 13 L-22 13 Z'),flat({r:'bone',t:3,out:B[0]}));line(cv,L,q('M-21 8 L21 8'),B[4]);line(cv,L,q('M-21 8.5 L21 8.5'),B[4]);line(cv,L,q('M-21 12 L21 12'),B[2]);
 for(const u of [-17,17])line(cv,L,q(`M${u} 8 L${u} 12`),B[1]);fill(cv,L,q('M-5 6 L5 6 L5 14 L-5 14 Z'),flat({r:'bone',t:3,out:B[0]}));
 ball(L,T([0,-18]),5,3,'bone');
 return L;}

// 굴뚝 연기: 회색 두 단계 덩어리. f = 0..3
const puff=(L,c,r,lit)=>round(L,c,r,(i,j)=>I[lit&&Math.hypot(i+2,j+2)<r*.62?5:4]);
function smoke(p){const L=cv.layer(),f=p.smoke??0;for(const s of [-1,1])for(let k=0;k<6;k++)puff(L,[51*s+Math.sin(k*1.3+f+s)*4+k*.8*s,-332-k*8-f*2],(3.4+k*.75-(k>3?(k-3)*1.8:0))*N,k<4);return L;}

function assemble(p={}){const FL=U(-600,-1100),FR=U(...(p.handR||[600,-1100]));
 return [['halo',halo(p)],['cloak',cloak(p)],['smoke',smoke(p)],['legs',legs()],['torso',torso(p)],['core',core(p)],['arm_shield',arm(-1,FL)],['arm_sword',arm(1,FR)],
  ['pauldron_l',pauldron(-1)],['cannon_l',cannon(-1,p)],['pauldron_r',pauldron(1)],['cannon_r',cannon(1,p)],['head',head(p)],['shield',shield(p)],['sword',sword(p)]];}
module.exports={cv,assemble,N,U,SEG,HEART,hv,round,ball,bar,puff,lens,LENS,haloRing,cloak,legs,torso,core,heart,hall,facet,ridge,claws,upperArm,foreArm,cuff,elbowBall,hand,pauldron,cannon,head,eye,EYE,shield};
if(require.main===module){const G=assemble({}),C=cv.layer(),out=process.argv[2]||__dirname+'/../../../design/pixel/observer';for(const [,L] of G)over(C,L);X.png(out+'.png',cv.W,cv.H,X.toRGBA(C));
 require('fs').writeFileSync(out+'.svg',`<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${cv.W} ${cv.H}" width="${cv.W}" height="${cv.H}" shape-rendering="crispEdges">\n`+G.map(([id,L])=>X.svgLayer(L,cv.W,cv.H,id)).join('')+'</svg>\n');}
