// 관측자 → design/pixel/observer.svg · .png   (실행: node tools/art/pixel/observer.js)
// 큰 도트로 그린다: 이 파일의 1칸 = 기본 도트 2칸 = 게임 2/0.27 유닛. 원점 = 바닥 가운데, 위가 음수.
// 관절·판정 위치는 observer.gd 의 유닛 좌표를 U() 로 옮겨 쓴다.
const X=require('./pix.js');const {R,P,mir,vn,lerp,cl,fill,tube,bez,plot,line,over}=X;
const BIG=2,K=X.K/BIG;
const cv=new X.Canvas(350,490,175,483,1);
const U=(x,y)=>[x*K,y*K];
const I=R.iron,B=R.bone;
const HEART=U(0,-1790),HS=165*K,SHAPE=[[0,-.55],[.38,-.95],[.78,-.88],[1,-.5],[.95,-.05],[.5,.5],[0,1],[-.5,.5],[-.95,-.05],[-1,-.5],[-.78,-.88],[-.38,-.95]];
const HALO=U(0,-2485),HR=860*K;
const side=(s,p)=>s>0?p:mir(p), flip=(s,p)=>p.map(([x,y])=>[x*s,y]); // flip = 순서를 지키는 좌우 뒤집기 (굵기가 변하는 관)
// 단순한 덩어리: 얼룩·바둑판 없이 면마다 한 색, 빛 받는 모서리에만 밝은 한 줄
const pl=o=>Object.assign({r:'iron',t:3,bev:1,bk:.6,hi:1.6,wear:0,d:0,chip:.3},o);
const flat=o=>Object.assign({r:'iron',t:1,bev:0,hi:0,wear:0,d:0},o);
const bar=o=>Object.assign({r:'iron',t:3,a:2.6,edge:.3,wear:0,d:0},o);
function ball(L,c,r,t=2.6,ramp='iron'){const g=cv.dot(c),n=Math.ceil(r)+1,q=R[ramp];for(let j=-n;j<=n;j++)for(let i=-n;i<=n;i++){const x=Math.floor(g[0])+i,y=Math.floor(g[1])+j,d=Math.hypot(i,j);if(d>r)continue;
 if(d>r-1.05){plot(cv,L,x,y,q[0]);continue;}
 const h=Math.hypot(i+r*.34,j+r*.4)/r,e=Math.hypot(i+r*.2,j+r*.24)/r;
 plot(cv,L,x,y,q[cl(Math.round(h<.13?t+3.6:h<.27?t+2.3:e<.62?t+1:e<.93?t:t-1),1,q.length-1)]);}}
const spike=(L,a,b,w,t=3.6)=>tube(cv,L,[a,b],v=>w*(1-v)+1.1,{r:'bone',t,a:1.5,edge:.2,wear:0,d:0,gv:.8});
const seam=(L,pts,r='bone',c=2)=>line(cv,L,pts,R[r][c]);

// 좌우 한 쌍의 선: 오른쪽만 긋고 칸 단위로 뒤집는다. 좌표를 뒤집어 그으면 한 칸씩 밀려 끊긴다
function pair(L,pts,c,cLeft=c,o={}){const T=cv.layer();line(cv,T,pts,c,Object.assign({},o,{keep:false}));for(let i=0;i<T.length;i++)if(T[i]){const k=i-i%cv.W+cv.W-1-i%cv.W;if(L[i])L[i]=c;if(L[k])L[k]=cLeft;}}

const LENS=[[B[2],B[3]],[R.amber[2],R.amber[3]],[R.amber[4],R.amber[5]]];
function lens(L,c,m){ball(L,c,6.4,2.4);const g=cv.dot(c).map(Math.floor);for(let y=-1;y<=1;y++)for(let x=-1;x<=1;x++)plot(cv,L,g[0]+x,g[1]+y,x+y<0?m[1]:m[0]);}
const onHalo=(a,r)=>[HALO[0]+Math.cos(a)*r,HALO[1]+Math.sin(a)*r];
// 살: 하나 걸러 부러져 있다
function spokes(L,a0){const at=onHalo;for(let i=0;i<8;i++){const a=a0+i*Math.PI/4+.2,k=[.36,.62,.3,.55,.36,.3,.66,.42][i];tube(cv,L,[at(a,HR*k),at(a,HR-2)],2.2,bar({t:1.7,a:1.2}));}}
function halo(p){const L=cv.layer(),a0=p.halo??.196,at=onHalo;spokes(L,a0);
 // 마디마디 이어진 고리
 for(let i=0;i<16;i++){const a=a0+i*Math.PI/8,q=[];for(let k=0;k<=8;k++)q.push(at(a+k/8*Math.PI/8,HR));tube(cv,L,q,3.6,bar({t:2.2,a:1.7}));}
 for(let i=0;i<16;i++)lens(L,at(a0+i*Math.PI/8,HR),LENS[p.lens??0]);
 return L;}
// 게임용: 고리는 멈춰 있고 렌즈만 돈다
function haloRing(){const L=cv.layer(),q=[];spokes(L,.196);for(let i=0;i<=128;i++)q.push(onHalo(i/64*Math.PI,HR));tube(cv,L,q,3.6,bar({t:2.2,a:1.7}));return L;}

function cloak(p={}){const L=cv.layer(),w=p.sway||0;
 const r=P('M0 -318 L52 -316 L74 -298 L82 -240 L92 -160 L98 -112 L90 -92 L84 -104 L74 -84 L66 -98 L56 -88 L46 -112 L30 -104 L0 -110').map(([x,y])=>[x+(x>40?w*cl((y+250)/130,0,1):0),y]);
 fill(cv,L,r.concat(mir(r)),{r:'shade',t:1.9,bev:0,hi:0,wear:0,d:0,out:R.shade[0],fn:(x,y)=>{const u=(x-cv.CX)/(70+(y-165)*.1),w=Math.sin(u*15+(y-170)*.006*Math.sign(u));return w>.62?1.1:w<-.45?-1:0;}});
 return L;}

function leg(L,s){const q=t=>side(s,P(t));
 tube(cv,L,side(s,[[27,-142],[33,-104]]),10.5,bar({t:2.6}));
 tube(cv,L,side(s,[[33,-106],[38,-68]]),9.5,bar({t:2.6,flat:1}));
 line(cv,L,q('M28 -98 L33 -76'),I[1]);
 ball(L,[34*s,-105],8.6);
 // 정강이와 발: 아래로 넓어지는 각진 판
 fill(cv,L,q('M28 -66 L49 -66 L54 -30 L52 -14 L27 -14 L24 -32 Z'),pl({t:3.8,hi:2,fn:(x)=>(x-cv.CX-39*s)>1?-1.2:0}));
 line(cv,L,q('M39 -58 L40 -16'),I[1]);
 ball(L,[38.5*s,-69],10.4);
 fill(cv,L,q('M23 -16 L55 -16 L63 -6 L64 0 L19 0 L19 -7 Z'),pl({t:3,gy:-1.6,hi:2}));
 line(cv,L,q('M25 -8 L58 -8'),I[1]);line(cv,L,q('M26 -17 L53 -17'),B[2]);}
function legs(){const L=cv.layer();leg(L,-1);leg(L,1);return L;}

function torso(p){const L=cv.layer(),sm=p.seam||[B[2],B[3]];
 // 허리 뒤 천
 fill(cv,L,P('M-40 -165 L40 -165 L40 -128 L22 -122 L0 -112 L-22 -122 L-40 -128 Z'),flat({r:'shade',t:1,out:R.shade[0]}));
 // 굴뚝
 for(const s of [-1,1]){fill(cv,L,side(s,P('M46 -326 L56 -326 L56 -314 L46 -314 Z')),pl({t:2.4}));fill(cv,L,side(s,P('M44 -329 L58 -329 L58 -325 L44 -325 Z')),pl({t:3.2}));}
 // 몸통 한 덩어리: 가운데 능선 왼쪽이 밝고 오른쪽이 어둡다
 const b=P('M0 -324 L30 -325 L60 -317 L68 -298 L64 -268 L54 -220 L47 -184 L46 -169 L0 -169'),body=b.concat(mir(b));
 fill(cv,L,body,pl({t:3.6,bev:0,hi:2,fn:(x,y)=>{const u=x-cv.CX,v=y-cv.CY,a=Math.abs(u);let t=u>0?-1:0;if(v<-296+a*.12)t+=1;else if(a>30-(v+240)*.05)t-=1;if(v>-208)t-=u>0?0:.6;return t;}}));
 // 옆구리 판과 금색 솔기
 for(const [x0,y0,x1,y1] of [[34,-280,60,-271],[34,-263,57,-254],[32,-246,54,-237],[27,-229,50,-220]]){pair(L,[[x0,y0],[x1,y1]],I[0],I[0],{w:3});pair(L,[[x0+1,y0+3],[x1,y1+3]],sm[0]);pair(L,[[x0+2,y0-1],[x1-2,y1-1]],I[4],I[5]);}
 pair(L,P('M66 -296 L62 -262 L52 -214 L45 -172'),I[0],I[0],{w:2});pair(L,P('M65 -296 L61 -262 L51 -214 L44 -172'),sm[1]);
 // 배: 가로 띠 셋
 for(const [y,w] of [[-207,51],[-194,49],[-182,47]]){line(cv,L,[[-w,y],[w-1,y]],I[0]);line(cv,L,[[-w+1,y+1],[-2,y+1]],I[5]);line(cv,L,[[1,y+1],[w-4,y+1]],I[4]);}
 // 목 보호대
 // 가운데 능선과 전투 흠집
 line(cv,L,[[-1,-290],[-1,-272]],I[6],{gap:.1});line(cv,L,[[0,-290],[0,-272]],I[1]);
 for(const [x,y,a,b] of [[-44,-296,5,4],[-40,-296,3,2],[-20,-222,4,-3],[24,-292,4,3],[-12,-283,3,2],[37,-224,-4,3]]){line(cv,L,[[x,y],[x+a,y+b]],I[1]);line(cv,L,[[x,y+1],[x+a,y+b+1]],I[6],{gap:.4});}
 const g=P('M0 -296 Q24 -298 33 -318 L38 -327 L27 -331 L0 -331');fill(cv,L,g.concat(mir(g)),pl({t:4,bk:0,hi:2,fn:x=>x>cv.CX+4?-1:0}));
 const n=P('M0 -304 Q17 -305 24 -320 L26 -334 L0 -334');fill(cv,L,n.concat(mir(n)),flat({t:.6}));
 // 허리띠와 치마 갑옷
 for(const [x,w] of [[-36,17],[36,17],[-18,17],[18,17],[0,18]]){const k=(m,b)=>P(`M${x-w/2+m} -168 L${x+w/2-m} -168 L${x+w/2-m} ${b-9+m*.4} L${x+w/2-m-2} ${b-4} L${x+w/2-6} ${b} L${x-w/2+6} ${b} L${x-w/2+m+2} ${b-4} L${x-w/2+m} ${b-9+m*.4} Z`);
  fill(cv,L,k(0,-129),pl({t:4,bev:0,hi:2,fn:px=>px-cv.CX>x?-1:0}));fill(cv,L,k(3,-133),flat({t:2.6,out:null,fn:px=>px-cv.CX>x?-1:0}));}
 fill(cv,L,P('M-48 -175 L48 -175 L48 -165 L-48 -165 Z'),pl({t:3,hi:0}));line(cv,L,[[-46,-173],[46,-173]],B[4]);line(cv,L,[[-46,-172],[46,-172]],B[2]);
 for(const [x,y] of [[-54,-303],[-22,-287],[30,-286],[54,-303],[-40,-200],[40,-200]]){const d=cv.dot([x,y]);plot(cv,L,d[0],d[1],I[6]);plot(cv,L,d[0]+1,d[1]+1,I[0]);}
 return L;}

const hv=(k,i)=>[HEART[0]+SHAPE[i%12][0]*HS*k,HEART[1]+SHAPE[i%12][1]*HS*k],hall=k=>SHAPE.map((_,i)=>hv(k,i));
// 안쪽 심: 0 꺼짐 · 1 약함 · 2 평소 · 3 뛰는 순간
function heart(L,k){const [t,out,mid]=[[.8,1,0],[2.6,2,0],[4.6,4,.34],[5.6,5,.46]][k];fill(cv,L,hall(.62),flat({r:'blood',t,out:R.blood[out],fn:(x,y)=>(x-cv.CX)<0&&(y-cv.CY)<HEART[1]+2?.6:0}));
 if(mid)fill(cv,L,hall(mid),flat({r:'blood',t:7,out:R.blood[6]}));}
// 뼈 발톱
function claws(L){for(const s of [-1,1])for(const [x,y] of [[11,-263],[28,-254],[14,-224]]){const g=cv.dot([x*s,y]).map(Math.floor);for(let j=-2;j<=2;j++)for(let i=-3;i<=2;i++){if(Math.abs(i+.5)+Math.abs(j)>4)continue;plot(cv,L,g[0]+i,g[1]+j,Math.abs(i+.5)>2||Math.abs(j)>1?B[0]:i+j<0?B[4]:B[3]);}}}
// p.plates = 앞에서부터 남은 면 수, p.facets = 남은 면 번호 묶음(게임용), p.core = 심의 밝기 0..1
function core(p){const L=cv.layer(),v=hv,all=hall,n=p.plates??12,has=i=>p.facets?p.facets.has(i):i<n,c=p.core??1;
 // 심장으로 들어가는 관
 for(const s of [-1,1]){tube(cv,L,flip(s,bez([54,-298],[33,-299],[24,-289],[15,-266])),4.7,bar({t:3,a:1.8}));
  tube(cv,L,flip(s,[[35,-294.5],[31.5,-292]]),5,{r:'blood',t:4,a:1.6,edge:.3,wear:0,d:0,flat:1});
  tube(cv,L,flip(s,[[17.5,-272],[14.5,-265]]),5.4,{r:'bone',t:2.6,a:1.4,edge:.3,wear:0,d:0,flat:1});}
 // 붉은 빛이 번진 갑옷 → 검은 홈 → 얇은 뼈색 테
 if(c>0)fill(cv,L,all(1.36),flat({r:'blood',t:1,out:null}));
 fill(cv,L,all(1.25),flat({t:.6,out:I[0]}));
 fill(cv,L,all(1.16),flat({r:'blood',t:1,out:c>0?B[3]:I[5]}));
 // 바깥 면 12장 = 장갑
 for(let i=0;i<12;i++){const a=v(1.09,i),b=v(1.09,i+1),d=v(.6,i+1),e=v(.6,i);if(!has(i)){fill(cv,L,[a,b,d,e],flat({r:'blood',t:0,out:null}));continue;}
  const m=[(a[0]+b[0])/2-HEART[0],(a[1]+b[1])/2-HEART[1]],l=-(m[0]*.5+m[1]*.85)/HS;fill(cv,L,[a,b,d,e],flat({r:'blood',t:3+cl(l*1.3,-1,1),out:null}));}
 // 면 사이의 능선: 빛 받는 위쪽은 밝게, 아래쪽은 어둡게
 for(let i=0;i<12;i++)if(has(i)){const a=v(1,i);line(cv,L,[v(1.02,i),v(.66,i)],R.blood[a[1]<HEART[1]?5:4]);}
 heart(L,c>.5?2:c>0?1:0);claws(L);
 return L;}

const SHD=s=>[470*K*s,-2260*K],SEG=620*K;
function elbow(a,b,s){const dx=b[0]-a[0],dy=b[1]-a[1],l=Math.hypot(dx,dy),h=Math.sqrt(Math.max(0,SEG*SEG-l*l/4));let n=[dy/l,-dx/l];if(n[0]*s<0)n=[-n[0],-n[1]];return [(a[0]+b[0])/2+n[0]*h,(a[1]+b[1])/2+n[1]*h];}
const upperArm=(L,A,E)=>tube(cv,L,[A,E],11.5,bar({t:3.1}));
const foreArm=(L,E,F,t)=>tube(cv,L,[E,[F[0]-t[0]*7,F[1]-t[1]*7]],9.5,bar({t:2.8,flat:1}));
const cuff=(L,F,t)=>tube(cv,L,[[F[0]-t[0]*14,F[1]-t[1]*14],[F[0]-t[0]*7,F[1]-t[1]*7]],11,bar({t:3.3,flat:1}));
const elbowBall=(L,E)=>ball(L,E,11.6);
// t = 팔뚝 방향. up = 팔 기울기와 관계없이 반듯하게
function hand(L,F,s,t,up){const n=[-t[1],t[0]];
 // 손: 손등 판 아래로 같은 폭의 손가락 넷, 몸 쪽에 엄지. 팔이 35도 안쪽으로 기울면 손은 반듯하게 세워 칸이 깨지지 않게 한다
 const O0=up?F.map(Math.round):F,hq=p=>P(p).map(([x,y])=>up?[O0[0]+x*s,O0[1]+y]:[F[0]-n[0]*x*s+t[0]*y,F[1]-n[1]*x*s+t[1]*y]);
 [[-10,12],[-5,14],[0,14],[5,12]].forEach(([x,b])=>fill(cv,L,hq(`M${x} 2 L${x+5} 2 L${x+5} ${b-1} L${x+4} ${b} L${x+1} ${b} L${x} ${b-1} Z`),pl({t:3.4,hi:0,fn:(px,py,D)=>py-cv.CY>O0[1]+8?-1:0})));
 fill(cv,L,hq('M-14 -5 L-9 -5 L-9 6 L-10 7 L-13 7 L-14 6 Z'),pl({t:3.2,hi:0}));
 fill(cv,L,hq('M-10 -8 L10 -8 L11 -5 L11 4 L-11 4 L-11 -5 Z'),pl({t:3.8,hi:2}));
 line(cv,L,hq('M-9 1 L9 1'),I[2]);}
function arm(s,F){const L=cv.layer(),A=SHD(s),E=elbow(A,F,s),d=[F[0]-E[0],F[1]-E[1]],l=Math.hypot(...d),t=[d[0]/l,d[1]/l];
 upperArm(L,A,E);foreArm(L,E,F,t);hand(L,F,s,t,Math.abs(Math.atan2(t[0],t[1]))<.61);cuff(L,F,t);elbowBall(L,E);return L;}

function pauldron(s){const L=cv.layer(),c=SHD(s);
 spike(L,[c[0]+3*s,c[1]-14],[c[0]+3*s,c[1]-46],3.6);spike(L,[c[0]+12*s,c[1]-9],[c[0]+36*s,c[1]-25],3.8);
 ball(L,c,21,2.7);
 return L;}
function cannon(s,p){const L=cv.layer(),a=U(530*s,-2370),m=U(640*s,-2470),d=[m[0]-a[0],m[1]-a[1]],l=Math.hypot(...d),t=[d[0]/l,d[1]/l],at=v=>[a[0]+t[0]*v,a[1]+t[1]*v],bad=p.broken===s,mz=p.muzzle||[R.blood[6],R.blood[4]];
 tube(cv,L,[at(-12),at(6)],9.4,bar({t:3.2,flat:1}));
 tube(cv,L,[at(4),at(bad?12:l+2)],6.6,bar({t:3,flat:1}));
 tube(cv,L,[at(5),at(8)],7.6,{r:'bone',t:1.8,a:1.6,edge:.3,wear:0,d:0,flat:1});
 if(!bad){tube(cv,L,[at(l-3),at(l+3)],7.6,bar({t:3.2,flat:1}));const n=[-t[1],t[0]];for(let u=-4.4;u<=4.4;u+=.5)for(let v=1.2;v<=3.6;v+=.5){const g=cv.dot([at(l+v)[0]+n[0]*u,at(l+v)[1]+n[1]*u]);plot(cv,L,Math.floor(g[0]),Math.floor(g[1]),mz[Math.abs(u)<1.6?0:1]);}}
 else for(const [u,v] of [[-4,15],[1,18],[4,13]]){const n=[-t[1],t[0]];tube(cv,L,[[at(9)[0]+n[0]*u,at(9)[1]+n[1]*u],[at(v)[0]+n[0]*u*1.6,at(v)[1]+n[1]*u*1.6]],1.8,bar({t:2}));}
 return L;}

// 눈: 0 감김 · 1 반쯤 · 2 평소 · 3 달아오름
const EYE={violet:[R.violet[3],R.violet[5],R.violet[6]],blood:[R.blood[3],R.blood[5],R.blood[7]],amber:[R.amber[3],R.amber[5],R.amber[6]],white:[B[2],B[5],R.cyan[5]]};
function eye(L,g,pal,k){for(let j=-5;j<=5;j++)for(let i=-5;i<=5;i++){const d=Math.abs(i)+Math.abs(j),m=Math.max(Math.abs(i),Math.abs(j));
 if(k===0?(j||m>2):k===1?(Math.abs(j)>1||d>3):k===2?(m>3||d>4):d>5)continue;plot(cv,L,g[0]+i,g[1]+j,k===0?pal[0]:k===1?pal[j?0:m<2?2:1]:k===2?(m<2?pal[2]:m<3&&d<4?pal[1]:pal[0]):(d<3?pal[2]:d<5?pal[1]:pal[0]));}}
function head(p){const L=cv.layer(),A=p.tilt||0,o=[0,-321],ro=([x,y])=>[o[0]+x*Math.cos(A)-(y-o[1])*Math.sin(A),o[1]+x*Math.sin(A)+(y-o[1])*Math.cos(A)],q=t=>P(t).map(ro);
 for(const s of [-1,1]){tube(cv,L,flip(s,bez([12,-370],[26,-384],[34,-402],[35,-432])).map(ro),v=>6.2*(1-v)+.9,{r:'bone',t:3.3,a:1.6,edge:.2,wear:0,d:0,gv:.9});
  fill(cv,L,side(s,P('M22 -361 L29 -358 L29 -345 L22 -342 Z')).map(ro),pl({t:2.8}));}
 // 투구: 왼쪽 면 밝게, 오른쪽 면 어둡게
 const h=P('M0 -384 Q18 -384 24 -364 L25 -330 L18 -322 L0 -314');
 fill(cv,L,h.concat(mir(h)).map(ro),pl({t:4,hi:2,fn:(x,y)=>{const u=x-cv.CX,v=y-cv.CY;return (u>1?-1:0)+(u<-17||u>15?-1:0)+(v>-328+Math.abs(u)*-.2?-.6:0)+(Math.hypot(u+11,(v+372)*1.2)<4.2?2:0);}}));
 fill(cv,L,q('M-2 -386 L2 -386 L2 -362 L-2 -362 Z'),pl({t:4.2,hi:1}));
 // 눈구멍
 fill(cv,L,q('M-20 -364 L20 -364 L20 -346 L-20 -346 Z'),pl({t:4,hi:1}));
 fill(cv,L,q('M-17 -361 L17 -361 L17 -349 L-17 -349 Z'),flat({t:0,out:I[0]}));
 line(cv,L,q('M0 -345 L0 -317'),I[0]);line(cv,L,q('M-1 -345 L-1 -318'),I[6],{gap:.15});
 for(const s of [-1,1])for(let k=0;k<3;k++)line(cv,L,q(`M${(6+k*5)*s} -339 L${(6+k*5)*s} -330`),I[0]);
 if(p.eye!==null)for(const s of [-1,1]){const g=cv.dot(ro([9*s,-355])).map(Math.round);eye(L,[g[0]-(s<0?1:0),g[1]],EYE[p.eye]||EYE.amber,2);}
 return L;}

function shield(p){const L=cv.layer(),C=(p.shieldAt?U(...p.shieldAt):U(-607,-1040)).map(Math.round),q=t=>P(t).map(([x,y])=>[x+C[0],y+C[1]]);
 fill(cv,L,q('M-29 -81 L29 -81 L45 -63 L45 63 L29 81 L-29 81 L-45 63 L-45 -63 Z'),pl({t:4,bev:2,bk:.9,hi:2,fn:(x,y,D,u)=>u>.3?-1:0}));
 fill(cv,L,q('M-23 -69 L23 -69 L34 -55 L34 55 L23 69 L-23 69 L-34 55 L-34 -55 Z'),pl({t:2,bk:-.8,hi:0,fn:(x,y,D,u,v)=>(x-cv.CX<C[0]?1:0)+(v<-.34?1:0)}));
 for(const y of [-47,47]){line(cv,L,q(`M-33 ${y} L32 ${y}`),I[0]);line(cv,L,q(`M-32 ${y+1} L-2 ${y+1}`),I[5]);line(cv,L,q(`M1 ${y+1} L31 ${y+1}`),I[4]);}
 for(const [x,y] of [[-27,-73],[25,-73],[-41,-57],[39,-57],[-41,55],[39,55],[-27,71],[25,71]]){const d=cv.dot([x+C[0],y+C[1]]).map(Math.floor);plot(cv,L,d[0],d[1],I[7]);plot(cv,L,d[0]+1,d[1],I[5]);plot(cv,L,d[0],d[1]+1,I[1]);plot(cv,L,d[0]+1,d[1]+1,I[0]);}
 for(const [x,y,a,b] of [[14,-38,6,7],[17,-38,4,5],[-24,36,5,-6]]){line(cv,L,q(`M${x} ${y} L${x+a} ${y+b}`),I[0]);line(cv,L,q(`M${x+1} ${y} L${x+a+1} ${y+b}`),I[5]);}
 // 보석: 큰 면 넷과 밝은 가운데 면
 const [g,z]=p.gem||(p.crystal?['violet',1.3]:['gem',0]),G=q('M0 -28 L17 0 L0 28 L-17 0 Z'),c=[C[0],C[1]],M=G.map(a=>[lerp(c[0],a[0],.5),lerp(c[1],a[1],.5)]);
 fill(cv,L,G.map(a=>[lerp(c[0],a[0],1.16),lerp(c[1],a[1],1.16)]),flat({t:0}));
 [0,1,2,3].forEach(i=>{const j=(i+1)%4,a=G[i],b=G[j];fill(cv,L,[a,b,M[j],M[i]],flat({r:g,t:[2.4,1.6,2.1,3.2][i]+z,out:null}));fill(cv,L,[M[i],M[j],c],flat({r:g,t:[3.4,2.4,3,4.4][i]+z*.8,out:null}));});
 return L;}

function sword(p){const L=cv.layer(),V=U(...(p.swordAt||[840,-2050])),a=p.swordAng??(97.8*Math.PI/180),d=[Math.cos(a),Math.sin(a)],n=[-d[1],d[0]],T=([u,v])=>[V[0]+n[0]*u+d[0]*v,V[1]+n[1]*u+d[1]*v],q=t=>P(t).map(T),lit=n[0]*-.5+n[1]*-.85>0?1:-1,tip=9+111;
 // 날: 빛 받는 쪽 은빛, 반대쪽 먹빛, 가운데 피홈
 const hot=p.hot;
 fill(cv,L,q(`M-8 12 L8 12 L8 ${tip-14} L0 ${tip} L-8 ${tip-14} Z`),flat({t:6,out:I[0]}));
 fill(cv,L,q(`M0 13 L${7*lit} 13 L${7*lit} ${tip-14} L0 ${tip-2} Z`),flat(hot?{r:'blood',t:5,out:null}:{t:7,out:null}));
 fill(cv,L,q(`M0 13 L${-7*lit} 13 L${-7*lit} ${tip-14} L0 ${tip-2} Z`),flat(hot?{r:'blood',t:3,out:null}:{t:5,out:null}));
 line(cv,L,q(`M${6*lit} 14 L${6*lit} ${tip-15}`),hot?R.blood[7]:I[8],{gap:.12});
 line(cv,L,q(`M0 16 L0 ${tip-26}`),hot?R.blood[1]:I[3],{w:2});
 // 손잡이·날밑·머리
 tube(cv,L,[T([0,-15]),T([0,10])],3.2,bar({t:2.4,ring:4,rk:1}));
 fill(cv,L,q('M-22 7 L22 7 L22 13 L-22 13 Z'),flat({r:'bone',t:3.3,fn:(x,y,D,u)=>0,out:B[0]}));line(cv,L,q('M-20 9 L20 9'),B[4]);
 ball(L,T([0,-18]),5,3,'bone');
 return L;}

// 굴뚝 연기: 회색 세 단계 덩어리. f = 0..3
function smoke(p){const L=cv.layer(),f=p.smoke??0;for(const s of [-1,1])for(let k=0;k<6;k++){const x=51*s+Math.sin(k*1.3+f+s)*4+k*.8*s,y=-332-k*8-f*2,r=3.4+k*.75-(k>3?(k-3)*1.8:0);const g=cv.dot([x,y]).map(Math.floor);for(let j=-6;j<=6;j++)for(let i=-6;i<=6;i++)if(Math.hypot(i,j)<r)plot(cv,L,g[0]+i,g[1]+j,I[k<4&&Math.hypot(i+1,j+1)<r*.62?5:4]);}return L;}

function assemble(p={}){const FL=U(-600,-1100),FR=U(...(p.handR||[600,-1100]));
 return [['halo',halo(p)],['cloak',cloak(p)],['smoke',smoke(p)],['legs',legs()],['torso',torso(p)],['core',core(p)],['arm_shield',arm(-1,FL)],['arm_sword',arm(1,FR)],
  ['pauldron_l',pauldron(-1)],['cannon_l',cannon(-1,p)],['pauldron_r',pauldron(1)],['cannon_r',cannon(1,p)],['head',head(p)],['shield',shield(p)],['sword',sword(p)]];}
module.exports={cv,assemble,BIG,U,SEG,HS,HEART,hv,ball,bar,lens,LENS,haloRing,cloak,legs,torso,core,heart,hall,claws,upperArm,foreArm,cuff,elbowBall,hand,pauldron,cannon,head,eye,EYE,shield};
if(require.main===module){const G=assemble({}),C=cv.layer(),out=process.argv[2]||__dirname+'/../../../design/pixel/observer';for(const [,L] of G)over(C,L);X.png(out+'.png',cv.W,cv.H,X.toRGBA(C));
 require('fs').writeFileSync(out+'.svg',`<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${cv.W} ${cv.H}" width="${cv.W*BIG}" height="${cv.H*BIG}" shape-rendering="crispEdges">\n`+G.map(([id,L])=>X.svgLayer(L,cv.W,cv.H,id)).join('')+'</svg>\n');}
