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
// 관 위의 자리: v = 시작부터의 거리, u = 옆으로
const axis=(a,b)=>{const l=Math.hypot(b[0]-a[0],b[1]-a[1]),t=[(b[0]-a[0])/l,(b[1]-a[1])/l];return (v,u=0)=>[a[0]+t[0]*v-t[1]*u,a[1]+t[1]*v+t[0]*u];};
// 주름관: from~to 도트 사이에 5도트 간격 마디
const folds=(T,from,to)=>(x,y,u,v)=>{const z=v*T-from;if(z<0||z>=to-from)return 0;const k=z%5;return k<1?-2:k<2.4?1:k>3.8?-1:0;};
const sum=(...f)=>(...a)=>f.reduce((t,g)=>t+g(...a),0);
// 뼈색 띠: 관을 가로지르는 얇은 테
const hoop=(L,at,v,w,n=2)=>tube(cv,L,[at(v),at(v+n)],w,{r:'bone',t:2.7,a:1.7,edge:.3,wear:0,d:0,flat:1});
// 도장: 오른쪽 절반만 적고 뒤집는다. 오른쪽은 한 단계 어둡다
const crest=(L,y,rows,r='bone')=>rows.forEach((q,j)=>[...q].forEach((ch,i)=>{if(ch==='.')return;const c=+ch,g=Math.round(uyInv(y))+j;plot(cv,L,cv.CX+i,g,R[r][c>2?c-1:c]);plot(cv,L,cv.CX-1-i,g,R[r][c]);}));
const uyInv=y=>y*N+cv.CY;
const len=(a,b)=>Math.hypot(b[0]-a[0],b[1]-a[1])*N;
// 마감: 바깥으로 한 칸 삐져나온 점을 깎고, 윤곽선이 끊긴 곳을 그 재질의 가장 어두운 색으로 잇는다
const DARK=[];for(const q of Object.values(R))for(const c of q)DARK[c]=q[0];
function tidy(L){const W=cv.W,nb=i=>(L[i-1]?1:0)+(L[i+1]?1:0)+(L[i-W]?1:0)+(L[i+W]?1:0),each=f=>{const q=[];for(let i=W;i<L.length-W;i++)if(L[i]&&f(i))q.push(i);return q;};
 for(let n=0;n<3;n++){const q=each(i=>nb(i)<2);if(!q.length)break;for(const i of q)L[i]=0;}
 for(const i of each(i=>nb(i)<4))if(L[i]!==I[0]&&L[i]!==I[1])L[i]=DARK[L[i]];
 return L;}

const LENS=[[B[2],B[3]],[R.amber[2],R.amber[3]],[R.amber[4],R.amber[5]]];
function lens(L,c,m){ball(L,c,6.4,2.4);round(L,c,5.2,(i,j,d)=>d>4.1?I[0]:i+j<-1?m[1]:m[0]);}
const onHalo=(a,r)=>[HALO[0]+Math.cos(a)*r,HALO[1]+Math.sin(a)*r];
// 살: 안쪽 끝은 투구 뒤에서 모인다 (허공에서 끊기지 않게)
function spokes(L,a0){const at=onHalo;for(let i=0;i<8;i++){const a=a0+i*Math.PI/4+.2;tube(cv,L,[at(a,HR*.1),at(a,HR-2)],2.2,bar({t:1.9,a:1.4}));}}
// 고리: 가운데 홈과 고른 눈금
function haloRing(){const L=cv.layer(),q=[],q2=[];spokes(L,.196);for(let i=0;i<=128;i++){q.push(onHalo(i/64*Math.PI,HR));q2.push(onHalo(i/64*Math.PI,HR-10.5));}
 // 두 고리를 잇는 짧은 버팀대와 그 사이의 눈금
 for(let i=0;i<32;i++){const a=i*Math.PI/16+Math.PI/32;tube(cv,L,[onHalo(a,HR-9.5),onHalo(a,HR-2)],1.6,bar({t:2,a:1.2}));}
 tube(cv,L,q2,1.9,bar({t:2.2,a:1.5}));
 tube(cv,L,q,3.6,bar({t:2.4,a:1.7,fn:(x,y,u,v)=>{if(Math.abs(u)<.08)return -1.6;const z=v*96%1;return u<0&&u>-.8&&z<.066?-1.4:0;}}));
 for(let i=0;i<16;i++)for(const k of [-.07,.07]){const c=onHalo((i+.5)*Math.PI/8+k,HR);stud(L,c);}
 return tidy(L);}
function halo(p){const L=haloRing(),a0=p.halo??.196;for(let i=0;i<16;i++)lens(L,onHalo(a0+i*Math.PI/8,HR),LENS[p.lens??0]);return L;}

function cloak(p={}){const L=cv.layer(),w=p.sway||0;
 const r=P('M0 -318 L52 -316 L74 -298 L82 -240 L92 -160 L98 -112 L95 -101 L93 -105 L90 -92 L87 -100 L84 -104 L80 -92 L78 -95 L74 -84 L70 -93 L66 -98 L61 -91 L60 -95 L56 -88 L51 -101 L46 -112 L38 -105 L37 -108 L30 -104 L0 -110').map(([x,y])=>[x+(x>40?w*cl((y+250)/130,0,1):0),y]);
 fill(cv,L,r.concat(mir(r)),{r:'shade',t:1.9,bev:0,hi:0,wear:0,d:0,out:R.shade[0],fn:(px,py)=>{const x=px/N-175,y=py/N,u=x/(70+(y-165)*.1),q=Math.sin(u*15+(y-170)*.006*Math.sign(u));return q>.93?2:q>.62?1.1:q<-.93?-1.9:q<-.45?-1:0;}});
 // 밑단: 찢어진 가장자리를 따라가는 띠 한 줄. 가장자리까지의 거리로 재므로 가파른 곳에서도 굵기가 같다
 const low=[],T=Uint8Array.from(L);for(let x=0;x<cv.W;x++){let y=cv.H-1;while(y>0&&!T[y*cv.W+x])y--;low.push(y>cv.CY-240?y:0);}
 for(let y=cv.CY-250;y<cv.H;y++)for(let x=0;x<cv.W;x++){if(!T[y*cv.W+x])continue;let d=99;for(let i=-8;i<=8;i++)if(low[x+i])d=Math.min(d,Math.hypot(i,Math.max(0,low[x+i]+1-y)));
  if(d>=4.5&&d<7.5)L[y*cv.W+x]=R.shade[d<6.5?4:0];}
 return tidy(L);}

function leg(L,s){const q=t=>side(s,P(t)),z=p=>side(s,p);
 // 허벅지: 주름관 위에 덧댄 판
 tube(cv,L,flip(s,[[27,-142],[32.4,-107.6]]),10.5,bar({t:2.4,flat:1,fn:sum(bands(70,[14]),folds(70,17,35))}));
 // 무릎 아래 관과 옆 유압대
 tube(cv,L,flip(s,[[33,-106],[38,-68]]),9.5,bar({t:2.6,flat:1,fn:bands(78,[22,58])}));
 fill(cv,L,q('M29.5 -93 L40 -93 L41.5 -79 L32 -79 Z'),pl({t:3.6,bev:0,hi:2}));cut(L,q('M31.5 -86.5 L39.5 -86.5'),I[1],I[5]);
 for(const [x,y] of [[32.5,-90],[37.5,-90],[33.5,-83],[38,-83]])stud(L,[x*s,y]);
 // 위 관절: 뼈색 테를 두른 볼트
 ball(L,[34*s,-105],9.6);round(L,[34*s,-105],13,(i,j,d)=>d>11.9?I[0]:d>9.9?B[i+j<0?3:2]:I[0]);round(L,[34*s,-105],9,(i,j,d)=>d>7.9?I[0]:i+j<-4?I[6]:i+j<4?I[4]:I[3]);round(L,[34*s,-105],3.5,()=>I[1]);
 // 정강이: 앞 능선 판 + 옆 홈 + 뼈색 윗테
 fill(cv,L,q('M28 -66 L49 -66 L54 -30 L52 -14 L27 -14 L24 -32 Z'),pl({t:3.4,hi:2,fn:x=>ux(x)-39*s>1?-1:0}));
 fill(cv,L,q('M32 -62 L46 -62 L48 -34 L39.5 -22 L31 -34 Z'),pl({t:4.2,bev:0,hi:2,fn:x=>ux(x)-39*s>.5?-1.2:0}));
 line(cv,L,q('M39 -58 L39.5 -24'),I[1]);line(cv,L,z([[39,-58],[39.5,-24]]),I[7],{dx:-1});
 for(const [a,b] of [['M34 -47 L38 -44','M40.5 -44 L44.5 -47'],['M34 -42 L38 -39','M41 -39 L45 -42'],['M34 -37 L38 -34','M41 -34 L45.5 -37']])for(const p of [a,b])cut(L,q(p),I[0],I[5]);
 for(const x of [28.5,50])stud(L,[x*s,-38]);
 cut(L,q('M25 -29 L31 -29'));cut(L,q('M48 -29 L54 -29'));for(const x of [29,49.5])stud(L,[x*s,-21]);
 // 무릎받이: 둥근 관절 위에 각진 판과 짧은 뿔
 ball(L,[38.5*s,-69],10.4);
 fill(cv,L,q('M38.5 -82 L46 -76 L47 -66 L38.5 -56 L30 -66 L31 -76 Z'),pl({t:4,bev:0,hi:2,fn:(x,y)=>(ux(x)-38.5*s>0?-1:0)+(uy(y)>-67?-1:0)}));
 fill(cv,L,q('M38.5 -77 L42.5 -72 L42.5 -67 L38.5 -61.5 L34.5 -67 L34.5 -72 Z'),flat({r:'bone',t:3,out:B[0],fn:(x,y)=>(ux(x)-38.5*s>0?-1:0)+(uy(y)>-69?-.6:.6)}));
 // 발: 세 마디 발등과 뼈 발톱
 fill(cv,L,q('M23 -16 L55 -16 L63 -6 L64 0 L19 0 L19 -7 Z'),pl({t:3,gy:-1.6,hi:2}));
 cut(L,q('M21 -8 L61 -8'));cut(L,q('M22 -12 L58 -12'));line(cv,L,q('M26 -17 L53 -17'),B[2]);line(cv,L,q('M26 -16.5 L53 -16.5'),B[3]);
 for(const x of [24,34.5,45,55.5])fill(cv,L,q(`M${x-3} -5 L${x+3} -5 L${x+4} 0 L${x-4} 0 Z`),flat({r:'bone',t:2.6,out:B[0],fn:(px,py)=>(ux(px)>x*s?-.8:0)+(uy(py)<-3?.8:0)}));}
function legs(){const L=cv.layer();leg(L,-1);leg(L,1);return tidy(L);}

// vent = 갈비 틈으로 새는 심장 불빛 [위, 아래]
const SKULL=['44443333......','444443333332..','4444443333332.','44444433333332','44444433333332','44444433333322','44400000333322','44000000033322','44000000033322','40000000033322','34000000333322','33000003333220','00333333332220','0033333333220.','3333333322200.','333333332220..','303330332220..','.0.00.000000..','4044044020....','4044044020....','3033033020....','0000000000....'];
function torso(p){const L=cv.layer(),sm=p.seam||[B[2],B[3]],vt=p.vent||[R.blood[1],R.blood[2]];
 // 허리 뒤 천
 fill(cv,L,P('M-40 -165 L40 -165 L40 -128 L22 -122 L0 -112 L-22 -122 L-40 -128 Z'),flat({r:'shade',t:1,out:R.shade[0],fn:x=>{const a=Math.abs(ux(x))%9;return a<.6?-1:a>7?1:0;}}));
 // 굴뚝
 for(const s of [-1,1]){fill(cv,L,side(s,P('M46 -326 L56 -326 L56 -312 L46 -312 Z')),pl({t:2.6,fn:x=>ux(x)>51*s?-1:0}));fill(cv,L,side(s,P('M44 -329.5 L58 -329.5 L58 -325 L44 -325 Z')),pl({t:3.4,hi:2}));cut(L,side(s,P('M46.5 -321 L55 -321')));}
 // 몸통 한 덩어리: 가운데 능선 왼쪽이 밝고 오른쪽이 어둡다
 const b=P('M0 -324 L30 -325 L60 -317 L68 -298 L64 -268 L54 -220 L47 -184 L46 -169 L0 -169');
 fill(cv,L,b.concat(mir(b)),pl({t:3.6,bev:0,hi:2,fn:(x,y)=>{const u=ux(x),v=uy(y),a=Math.abs(u);let t=u>0?-1:0;if(v<-296+a*.12)t+=1;else if(a>30-(v+240)*.05)t-=1;if(v>-208)t-=u>0?0:.6;return t;}}));
 // 어깨 쪽 가슴판 이음과 리벳
 cut2(L,P('M27 -292 L46 -288 L64 -293'));studs(L,[[54,-302.5],[41,-299],[59,-311]]);
 // 갈비 틈: 안에서 심장 불빛이 새고, 아래턱은 뼈색
 for(const [x0,y0,x1,y1] of [[33,-280,59,-271],[33,-263,56,-254.5],[31,-246,53,-237.5],[26,-229,49,-220]]){const g=[[x0,y0],[x1,y1],[x1-1,y1+5],[x0+1,y0+5]];
  for(const q of [g,mir(g)])fill(cv,L,q,flat({t:0,out:I[0]}));
  pair(L,[[x0+.5,y0-h],[x1-.5,y1-h]],I[4],I[5]);
  pair(L,[[x0+2,y0+2.5],[x1-2,y1+2.5]],vt[0]);pair(L,[[x0+2,y0+3],[x1-2,y1+3]],vt[0]);pair(L,[[x0+2,y0+3.5],[x1-2,y1+3.5]],vt[1]);
  pair(L,[[x0+1.5,y0+5],[x1-1,y1+5]],sm[1]);pair(L,[[x0+1.5,y0+5+h],[x1-1,y1+5+h]],sm[0]);pair(L,[[x0+1.5,y0+6],[x1-1,y1+6]],I[1]);}
 studs(L,[[53.5,-264.5],[51,-247.5],[47.5,-230.5],[36,-270.5],[35,-253.5],[31,-236.5]]);
 pair(L,P('M66 -296 L62 -262 L52 -214 L45 -172'),I[0],I[0],{w:3});pair(L,P('M65 -296 L61 -262 L51 -214 L44 -172'),sm[1]);pair(L,P('M64.5 -296 L60.5 -262 L50.5 -214 L43.5 -172'),sm[0]);
 // 배: 겹쳐 내려가는 갑옷 띠 셋. 가운데는 아래로 뾰족한 등뼈 판
 for(const [y,w] of [[-207,51],[-194,49],[-182,47]]){line(cv,L,[[-w,y],[w-h,y]],I[0],{w:2});line(cv,L,[[-w+1,y+1],[-h,y+1]],I[6]);line(cv,L,[[0,y+1],[w-4,y+1]],I[4]);
  studs(L,[[w-8,y+(y===-207?7:6)],[25,y+(y===-207?7:6)]]);}
 pair(L,P('M35 -205.5 L33 -170'),I[1]);pair(L,P('M34.5 -205.5 L32.5 -170'),I[4],I[5]);
 for(const y of [-186,-197,-209]){const g=P(`M0 ${y} L15 ${y} L16 ${y+8} L0 ${y+17}`);fill(cv,L,g.concat(mir(g)),pl({t:3.8,bev:0,hi:2,fn:x=>ux(x)>0?-1:0}));}
 // 가운데 능선과 전투 흠집
 for(const [y0,y1] of [[-292,-272],[-222,-209]]){line(cv,L,[[-h,y0],[-h,y1]],I[6]);line(cv,L,[[0,y0],[0,y1]],I[1]);}
 for(const [x,y,a,c] of [[-20,-222,4,-3],[24,-290,4,3],[-15,-287,3,2],[-33,-190,5,-2]])cut(L,[[x,y],[x+a,y+c]],I[1],I[6]);
 // 목 보호대
 const g=P('M0 -296 Q24 -298 33 -318 L38 -327 L27 -331 L0 -331');fill(cv,L,g.concat(mir(g)),pl({t:4,bk:0,hi:2,fn:x=>ux(x)>4?-1:0}));
 {const e=P('M0 -298 Q23 -300 31.5 -318');pair(L,e,B[1]);pair(L,e,B[2],B[3],{dy:-1});}studs(L,[[8,-301.8],[17.5,-305],[25,-311.5]]);
 const n=P('M0 -304 Q17 -305 24 -320 L26 -334 L0 -334');fill(cv,L,n.concat(mir(n)),flat({t:.6,fn:(x,y)=>uy(y)>-309?1:0}));
 // 허리띠와 치마 갑옷
 for(const [x,w] of [[-36,17],[36,17],[-18,17],[18,17],[0,18]]){const k=(m,b)=>P(`M${x-w/2+m} -168 L${x+w/2-m} -168 L${x+w/2-m} ${b-9+m*.4} L${x+w/2-m-2} ${b-4} L${x+w/2-6} ${b} L${x-w/2+6} ${b} L${x-w/2+m+2} ${b-4} L${x-w/2+m} ${b-9+m*.4} Z`);
  fill(cv,L,k(0,-129),pl({t:4,bev:0,hi:2,fn:px=>ux(px)>x?-1:0}));fill(cv,L,k(2.5,-132.5),flat({t:2.8,out:I[1],fn:px=>ux(px)>x?-1:0}));
  line(cv,L,[[x-h,-164],[x-h,-138]],I[5]);line(cv,L,[[x,-164],[x,-138]],I[1]);stud(L,[x,-137]);
  line(cv,L,[[x-w/2+6,-130.5],[x-h,-130.5]],B[3]);line(cv,L,[[x,-130.5],[x+w/2-6-h,-130.5]],B[2]);
  cut(L,[[x-w/2+3,-152],[x+w/2-3.5,-152]],I[1],I[5]);stud(L,[x-4,-157]);stud(L,[x+4,-157]);}
 fill(cv,L,P('M-48 -175 L48 -175 L48 -165 L-48 -165 Z'),pl({t:3,hi:0}));
 for(const [y,c] of [[-174,B[4]],[-173.5,B[3]],[-173,B[2]],[-167,B[2]]])line(cv,L,[[-47,y],[47-h,y]],c);
 studs(L,[[43,-169.5],[36,-169.5],[29,-169.5],[22,-169.5]]);
 // 허리띠 장식: 뿔 달린 해골
 {const k=P('M0 -179 L14 -179 L17 -174 L17 -166 L13 -160 L0 -160');fill(cv,L,k.concat(mir(k)),pl({t:3,bev:0,hi:2,fn:x=>ux(x)>0?-1:0}));}
 for(const s of [-1,1])tube(cv,L,flip(s,bez([4,-172],[13,-172],[17,-178],[16,-187])),v=>3.4*(1-v)+.6,{r:'bone',t:3,a:1.6,edge:.2,wear:0,d:0});
 crest(L,-175.5,SKULL);
 return tidy(L);}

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
// 위팔: 덧댄 판 하나와 팔꿈치 위 주름관
const upperArm=(L,A,E)=>{const at=axis(A,E);tube(cv,L,[A,E],11.5,bar({t:2.8,fn:sum(bands(SEG*N,[56,60,112]),folds(SEG*N,115,148))}));
 tube(cv,L,[at(32),at(53)],7.4,bar({t:3.7,a:1.6,flat:1}));hoop(L,at,54.5,11.7,1.5);for(const v of [35.5,49.5])for(const u of [-3.4,3.4])stud(L,at(v,u));};
// 아래팔: 주름관 → 뼈색 테 사이에 낀 두꺼운 팔받침
const foreArm=(L,E,F,t)=>{const at=axis(E,[F[0]-t[0]*7,F[1]-t[1]*7]),T=(SEG-7)*N;tube(cv,L,[E,at(SEG-7)],9.5,bar({t:2.6,flat:1,fn:folds(T,22,48)}));
 tube(cv,L,[at(24),at(66)],11.4,bar({t:3.2,flat:1,fn:sum(bands((66-24)*N,[56,60]),(x,y,u,v)=>Math.abs(u)<.045&&v<.62?-1.8:0)}));hoop(L,at,24,11.9);hoop(L,at,63.5,11.9);
 for(const v of [29,49])for(const u of [-6,6])stud(L,at(v,u));for(const v of [35.5,39,42.5])for(const k of [-1,1])line(cv,L,[at(v,3*k),at(v,7.4*k)],I[0]);};
const cuff=(L,F,t)=>{tube(cv,L,[[F[0]-t[0]*14,F[1]-t[1]*14],[F[0]-t[0]*7,F[1]-t[1]*7]],11,bar({t:3.3,flat:1,fn:bands(14,[4,9])}));};
// 팔꿈치: 뼈색 테를 두른 볼트 관절
const elbowBall=(L,E)=>{ball(L,E,11.6);round(L,E,16,(i,j,d)=>d>14.9?I[0]:d>12.9?B[i+j<0?3:2]:I[0]);round(L,E,12,(i,j,d)=>d>10.9?I[0]:i+j<-6?I[6]:i+j<6?I[4]:I[3]);round(L,E,5,(i,j,d)=>d>3.9?I[0]:I[2]);};
// t = 팔뚝 방향. up = 팔 기울기와 관계없이 반듯하게
function hand(L,F,s,t,up){const n=[-t[1],t[0]];
 // 손: 손등 판 아래로 같은 폭의 손가락 넷, 몸 쪽에 엄지. 팔이 35도 안쪽으로 기울면 손은 반듯하게 세워 칸이 깨지지 않게 한다
 const O0=up?F.map(v=>Math.round(v*N)/N):F,hq=p=>P(p).map(([x,y])=>up?[O0[0]+x*s,O0[1]+y]:[F[0]-n[0]*x*s+t[0]*y,F[1]-n[1]*x*s+t[1]*y]);
 [[-10,12],[-5,14],[0,14],[5,12]].forEach(([x,b])=>{fill(cv,L,hq(`M${x} 2 L${x+5} 2 L${x+5} ${b-1.5} L${x+4} ${b} L${x+1} ${b} L${x} ${b-1.5} Z`),pl({t:3.4,hi:1.4,fn:(px,py)=>uy(py)>O0[1]+8?-1:0}));line(cv,L,hq(`M${x+1} 6 L${x+4} 6`),I[1]);line(cv,L,hq(`M${x+1} 10 L${x+4} 10`),I[1]);});
 fill(cv,L,hq('M-14 -5 L-9 -5 L-9 6 L-10 7 L-13 7 L-14 6 Z'),pl({t:3.2,hi:1.4}));
 fill(cv,L,hq('M-10 -8 L10 -8 L11 -5 L11 4 L-11 4 L-11 -5 Z'),pl({t:3.8,hi:2}));
 fill(cv,L,hq('M-7 -5.5 L7 -5.5 L8 -3 L8 0 L-8 0 L-8 -3 Z'),flat({t:2.8,out:I[1]}));
 line(cv,L,hq('M-9 2 L9 2'),I[1]);for(const x of [-5,5])stud(L,hq(`M${x} -2.5`)[0]);}
function arm(s,F){const L=cv.layer(),A=SHD(s),E=elbow(A,F,s),d=[F[0]-E[0],F[1]-E[1]],l=Math.hypot(...d),t=[d[0]/l,d[1]/l];
 upperArm(L,A,E);foreArm(L,E,F,t);hand(L,F,s,t,Math.abs(Math.atan2(t[0],t[1]))<.61);cuff(L,F,t);elbowBall(L,E);return tidy(L);}

function pauldron(s){const L=cv.layer(),c=SHD(s);
 // 공 아래로 늘어뜨린 겹판
 round(L,c,52,(i,j,d)=>{const a=Math.atan2(j,i*s);if(a<.1||a>2.5||d<38)return 0;const z=(a-.1)/.4%1*.4*d,e=a<.1+1.4/d||a>2.5-1.4/d;if(d>50.9||e||z<1)return I[0];return d>49.9?I[i<0?5:4]:d>47?I[i*.5+j*.4<8?4:3]:I[i<4?3:2];});
 spike(L,[c[0]+3*s,c[1]-14],[c[0]+3*s,c[1]-46],3.9);spike(L,[c[0]+12*s,c[1]-9],[c[0]+36*s,c[1]-25],4.1);
 ball(L,c,21,2.7);
 // 테두리: 뼈색 한 줄 → 리벳 띠 → 안쪽 돔
 round(L,c,42,(i,j,d)=>{if(j<-8)return 0;if(d>38.9&&d<=40.9)return B[i-j<4?3:2];const z=d-30;return d>37.9&&d<=38.9?I[0]:z>=0&&z<1?I[0]:z>=1&&z<2?I[j<8?5:4]:0;});
 for(const a of [-.06,.29,.64,.99,1.34])for(const q of [a,Math.PI-a])stud(L,[c[0]+Math.cos(q)*17.3,c[1]+Math.sin(q)*17.3]);
 // 돔을 나누는 이음
 for(const a of [.62,Math.PI/2,Math.PI-.62])cut(L,[[c[0]+Math.cos(a)*5,c[1]+Math.sin(a)*5],[c[0]+Math.cos(a)*14.6,c[1]+Math.sin(a)*14.6]],I[1],I[4]);
 return tidy(L);}
// 어깨포: 부술 수 있는 부위라 요새의 포대처럼 뼈색 포신이다
function cannon(s,p){const L=cv.layer(),a=U(530*s,-2370),m=U(640*s,-2470),d=[m[0]-a[0],m[1]-a[1]],l=Math.hypot(...d),t=[d[0]/l,d[1]/l],at=v=>[a[0]+t[0]*v,a[1]+t[1]*v],bad=p.broken===s,mz=p.muzzle||[R.blood[6],R.blood[4]],n=[-t[1],t[0]];
 tube(cv,L,[at(-12),at(6)],9.4,bar({t:3.2,flat:1,fn:bands(36,[6,28])}));
 tube(cv,L,[at(4),at(bad?12:l+2)],6.6,{r:'bone',t:2.1,a:1.7,edge:.3,wear:0,d:0,flat:1,fn:bands((bad?8:l-2)*N,bad?[]:[13,17])});
 tube(cv,L,[at(4),at(7.5)],8.4,bar({t:3.6,flat:1}));for(const u of [-5,0,5])stud(L,at(-3).map((v,i)=>v+n[i]*u));
 if(!bad){tube(cv,L,[at(l-4),at(l+3.6)],8.4,{r:'bone',t:2.7,a:1.7,edge:.3,wear:0,d:0,flat:1,fn:bands(15,[5])});// 포구: 칸마다 포신 기준 자리를 재서 반듯한 홈으로 판다 (어두운 테 한 줄)
  const c=cv.dot(at(l+1.7)),q=12;for(let y=Math.floor(c[1])-q;y<=c[1]+q;y++)for(let x=Math.floor(c[0])-q;x<=c[0]+q;x++){const i=x+.5-c[0],j=y+.5-c[1],v=Math.abs(i*t[0]+j*t[1]),u=Math.abs(i*n[0]+j*n[1]),k=y*cv.W+x;
   if(L[k]&&L[k]!==B[0]&&v<2.9&&u<11)L[k]=v<1.9&&u<10?mz[u<4.6?0:1]:B[0];}}
 else for(const [u,v] of [[-4,15],[1,18],[4,13]])tube(cv,L,[[at(9)[0]+n[0]*u,at(9)[1]+n[1]*u],[at(v)[0]+n[0]*u*1.6,at(v)[1]+n[1]*u*1.6]],1.8,bar({t:2}));
 return tidy(L);}

// 눈: 0 감김 · 1 반쯤 · 2 평소 · 3 달아오름. g = 가운데 칸
const EYE={violet:[R.violet[3],R.violet[5],R.violet[6]],blood:[R.blood[3],R.blood[5],R.blood[7]],amber:[R.amber[3],R.amber[5],R.amber[6]],white:[B[2],B[5],R.cyan[5]]};
function eye(L,g,pal,k){for(let j=-10;j<=10;j++)for(let i=-10;i<=10;i++){const a=Math.abs(i),b=Math.abs(j),d=a+b,m=Math.max(a,b);
 const c=k===0?(b<1&&a<6?0:-1):k===1?(b>2||d>7?-1:b<1&&a<4?2:b<2&&d<6?1:0):k===2?(m>6||d>8?-1:m<4&&d<5?2:m<6&&d<7?1:0):(d>10?-1:d<6?2:d<9?1:0);
 if(c>=0)plot(cv,L,g[0]+i,g[1]+j,pal[c]);}}
function head(p){const L=cv.layer(),A=p.tilt||0,o=[0,-321],ro=([x,y])=>[o[0]+x*Math.cos(A)-(y-o[1])*Math.sin(A),o[1]+x*Math.sin(A)+(y-o[1])*Math.cos(A)],q=t=>P(t).map(ro);
 for(const s of [-1,1]){tube(cv,L,flip(s,bez([12,-370],[26,-384],[34,-402],[35,-432])).map(ro),v=>6.4*(1-v)+.5,{r:'bone',t:3.3,a:1.6,edge:.2,wear:0,d:0,gv:.9,fn:(x,y,u,v)=>{const z=v*140%11;return v>.12&&v<.62&&z<1?-1:0;}});
  fill(cv,L,side(s,P('M22 -363 L30 -359 L30 -344 L22 -340 Z')).map(ro),pl({t:2.8}));stud(L,ro([26.5*s,-356]));stud(L,ro([26.5*s,-347]));
  // 뿔 뿌리를 잡는 고리
  tube(cv,L,flip(s,[[14,-372],[19.5,-377.5]]).map(ro),8,bar({t:3.8,flat:1}));}
 // 투구: 왼쪽 면 밝게, 오른쪽 면 어둡게
 const t=P('M0 -384 Q18 -384 24 -364 L25 -330 L18 -322 L0 -314');
 fill(cv,L,t.concat(mir(t)).map(ro),pl({t:4,hi:2,fn:(x,y)=>{const u=ux(x),v=uy(y);return (u>1?-1:0)+(u<-17||u>15?-1:0)+(v>-328+Math.abs(u)*-.2?-.6:0)+(Math.hypot(u+11,(v+372)*1.2)<4.2?2:0);}}));
 fill(cv,L,q('M-3.5 -388 L3.5 -388 L3.5 -362 L-3.5 -362 Z'),pl({t:4.4,hi:1,fn:x=>ux(x)>0?-1:0}));for(const y of [-384,-377,-370])stud(L,ro([0,y]));
 for(const s of [-1,1])for(const [x,y] of [[9,-376],[16.5,-370]])stud(L,ro([x*s,y]));
 // 눈구멍
 fill(cv,L,q('M-20 -364 L20 -364 L21 -355 L20 -346 L-20 -346 L-21 -355 Z'),pl({t:4,hi:1.6}));
 fill(cv,L,q('M-17 -361 L17 -361 L18 -355 L17 -349 L-17 -349 L-18 -355 Z'),flat({t:0,out:I[0],fn:(x,y)=>uy(y)>-350.6?1:0}));
 // 눈썹 테: 가운데가 처진 뼈색 두 줄
 for(const s of [-1,1])fill(cv,L,side(s,P('M0 -357 L6 -360.5 L21.5 -363 L22 -367 L5 -365.5 L0 -363 Z')),flat({r:'bone',t:s<0?3:2,out:B[0]}));
 fill(cv,L,q('M-2.5 -361 L2.5 -361 L2 -346 L-2 -346 Z'),pl({t:4,bev:0,hi:0,fn:x=>ux(x)>0?-1.4:0}));
 // 볼 판: 눈구멍 끝에서 턱으로 내려오는 이음
 pair(L,P('M20 -345 L15.5 -331 L9 -322'),I[0]);pair(L,P('M19.5 -345 L15 -331 L8.5 -322'),I[4],I[5]);
 pair(L,P('M23.5 -331 L17 -323.5 L1 -316.5'),B[2]);
 line(cv,L,q('M0 -345 L0 -317'),I[0]);line(cv,L,q('M-.5 -345 L-.5 -318'),I[7]);
 for(let k=0;k<3;k++){const x=4+k*4,y=-341+k*.5,e=[12,11,8][k];pair(L,[[x,y],[x,y+e]],I[0],I[0],{w:3});pair(L,[[x+h,y+3],[x+h,y+e-h]],p.breath??R.blood[2]);pair(L,[[x+1.5,y],[x+1.5,y+e]],I[4],I[5]);}
 studs(L,[[21,-339],[19.5,-330]]);
 if(p.eye!==null)for(const x of [-20,19])eye(L,[cv.CX+x,cv.CY-710],EYE[p.eye]||EYE.amber,2);
 return tidy(L);}

function shield(p){const L=cv.layer(),C=(p.shieldAt||U(-607,-1040)).map(v=>Math.round(v*N)/N),q=t=>P(t).map(([x,y])=>[x+C[0],y+C[1]]);
 fill(cv,L,q('M-29 -81 L29 -81 L45 -63 L45 63 L29 81 L-29 81 L-45 63 L-45 -63 Z'),pl({t:4,bev:4,bk:.9,hi:2,fn:(x,y,D,u)=>u>.3?-1:0}));
 fill(cv,L,q('M-25 -72 L25 -72 L36.5 -58 L36.5 58 L25 72 L-25 72 L-36.5 58 L-36.5 -58 Z'),flat({t:2.6,out:I[0],fn:(x,y,D,u)=>u>.3?-1:0}));
 fill(cv,L,q('M-23 -69 L23 -69 L34 -55 L34 55 L23 69 L-23 69 L-34 55 L-34 -55 Z'),pl({t:2,bk:-.8,hi:0,fn:(x,y,D,u,v)=>(ux(x)<C[0]?1:0)+(v<-.34?1:0)}));
 // 안쪽 뼈색 테
 {const o=P('M-23 -69 L23 -69 L34 -55 L34 55 L23 69 L-23 69 L-34 55 L-34 -55 Z').map(([x,y])=>[C[0]+x*.955,C[1]+y*.972]);for(let i=0;i<8;i++){const a=o[i],b=o[(i+1)%8];line(cv,L,[a,b],B[i>4||i===0?3:2]);}}
 // 위아래 덧판: 갈매기 홈 셋
 for(const e of [-1,1]){const pv=t=>P(t).map(([x,y])=>[x+C[0],y*e+C[1]]),g=pv('M-29.5 56 L-29.5 44 L-14 44 L0 36 L14 44 L29.5 44 L29.5 56 L21 66 L-21 66 Z');
  fill(cv,L,g,pl({t:3,bev:0,hi:2,fn:x=>ux(x)>C[0]?-1:0}));
  for(const k of [0,5,10]){const v=[pv(`M-${14-k*.4} ${50+k} L0 ${43+k}`),pv(`M${14-k*.4} ${50+k} L0 ${43+k}`)];for(const t of v)cut(L,t,I[0],I[5]);}
  for(const x of [-25,-19,19,25])stud(L,[C[0]+x,C[1]+49*e]);for(const x of [-20,20])stud(L,[C[0]+x,C[1]+60*e]);}
 // 보석으로 모이는 가새: 리벳 박힌 띠
 for(const a of [-1,1])for(const b of [-1,1]){const z=[[31,41],[27,43.5],[8,20],[13,16]].map(([x,y])=>[C[0]+x*a,C[1]+y*b]);fill(cv,L,a*b>0?z:z.reverse(),pl({t:a<0?3.4:2.6,bev:0,hi:1.6}));for(const k of [.2,.55])stud(L,[C[0]+lerp(29,11,k)*a,C[1]+lerp(41,19,k)*b]);}
 // 옆구리 받침: 테두리에서 보석 쪽으로 뻗은 판
 for(const a of [-1,1]){const z=[[32,-9],[23,-6],[19.5,0],[23,6],[32,9]].map(([x,y])=>[C[0]+x*a,C[1]+y]);fill(cv,L,a>0?z.reverse():z,pl({t:a<0?3.6:2.8,bev:0,hi:2}));stud(L,[C[0]+27*a,C[1]]);}
 // 테두리: 모서리 덧쇠
 for(const a of [-1,1])for(const b of [-1,1]){const z=[[25,-81],[29,-81],[45,-63],[45,-56],[37,-56],[37,-60],[26.5,-72.5],[25,-72.5]].map(([x,y])=>[C[0]+x*a,C[1]+y*b]);fill(cv,L,a*b>0?z:z.reverse(),flat({r:'bone',t:a<0?2.6:1.8,out:B[0],hi:1.2}));for(const [x,y] of [[29.5,-75.5],[40.5,-61.5]])stud(L,[C[0]+x*a,C[1]+y*b],'bone');}
 for(const y of [-44,-22,0,22,44])for(const a of [-1,1])stud(L,[C[0]+40.5*a,C[1]+y]);for(const y of [-76,76])for(const x of [-16,0,16])stud(L,[C[0]+x,C[1]+y]);
 for(const [x,y,a,b] of [[27,-22,3,4],[-30,20,3,4]])cut(L,q(`M${x} ${y} L${x+a} ${y+b}`),I[0],I[6]);
 // 보석: 큰 면 넷과 밝은 가운데 면
 const [g,z]=p.gem||(p.crystal?['violet',1.3]:['gem',0]),G=q('M0 -28 L17 0 L0 28 L-17 0 Z'),c=[C[0],C[1]],at=k=>G.map(a=>[lerp(c[0],a[0],k),lerp(c[1],a[1],k)]),M=at(.5);
 fill(cv,L,at(1.38),flat({t:4,fn:(x,y)=>(ux(x)>C[0]?-1:0)+(uy(y)>C[1]?-1:0)}));fill(cv,L,at(1.25),flat({r:'bone',t:3,out:B[0],fn:(x,y)=>(ux(x)>C[0]?-1:0)+(uy(y)>C[1]?-.4:.4)}));fill(cv,L,at(1.12),flat({t:0}));
 [0,1,2,3].forEach(i=>{const j=(i+1)%4,a=G[i],b=G[j];fill(cv,L,[a,b,M[j],M[i]],flat({r:g,t:[2.4,1.6,2.1,3.2][i]+z,out:null}));fill(cv,L,[M[i],M[j],c],flat({r:g,t:[3.4,2.4,3,4.4][i]+z*.8,out:null}));});
 const top=R[g].length-1,w=R[g][Math.min(top,Math.round(4.4+z))];line(cv,L,[G[3],G[0]],w);line(cv,L,[M[3],M[0]],w);
 // 보석을 문 발톱 넷
 for(const [x,y] of [[0,-31],[0,31],[-19,0],[19,0]]){const g=cv.dot([c[0]+x,c[1]+y]).map(Math.round);for(let j=-5;j<5;j++)for(let i=-5;i<5;i++){const a=Math.abs(i+.5),b=Math.abs(j+.5);if(a+b>7)continue;plot(cv,L,g[0]+i,g[1]+j,a>4||b>4||a+b>6?B[0]:i+j<-3?B[4]:i+j<2?B[3]:B[2]);}}
 return tidy(L);}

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
module.exports={cv,tidy,assemble,N,U,SEG,HEART,hv,round,ball,bar,puff,lens,LENS,haloRing,cloak,legs,torso,core,heart,hall,facet,ridge,claws,upperArm,foreArm,cuff,elbowBall,hand,pauldron,cannon,head,eye,EYE,shield};
if(require.main===module){const G=assemble({}),C=cv.layer(),out=process.argv[2]||__dirname+'/../../../design/pixel/observer';for(const [,L] of G)over(C,L);X.png(out+'.png',cv.W,cv.H,X.toRGBA(C));
 require('fs').writeFileSync(out+'.svg',`<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${cv.W} ${cv.H}" width="${cv.W}" height="${cv.H}" shape-rendering="crispEdges">\n`+G.map(([id,L])=>X.svgLayer(L,cv.W,cv.H,id)).join('')+'</svg>\n');}
