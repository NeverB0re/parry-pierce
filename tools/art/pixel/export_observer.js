// 관측자 부위 도트 → art/pixel/observer.png (1칸 = 큰 도트 1개) + scripts/observer_dots.gd + scripts/dot_palette.gd
// 실행: node tools/art/pixel/export_observer.js   (observer.js 의 그림을 그대로 부위별로 잘라 낸다)
const fs=require('fs'),path=require('path'),X=require('./pix.js'),O=require('./observer.js');
const {R,plot,line,tube,fill}=X,{cv,U,ball,bar}=O,I=R.iron,B=R.bone,ROOT=path.resolve(__dirname,'../../..'),DEG=Math.PI/180;
const W=cv.W,H=cv.H,sprites=[],one={},seq={},AT=[0,-240];                // AT = 회전 부위를 그리는 자리 (칸 모서리)
const LY=f=>{const L=cv.layer();f(L);return L;};
// ax, ay = 기준 칸. 게임은 (기준 위치의 칸 + ox, oy) 에 왼쪽 위 모서리를 맞춘다
function trim(L,ax,ay,id){let x0=W,y0=H,x1=-1,y1=-1;for(let y=0;y<H;y++)for(let x=0;x<W;x++)if(L[y*W+x]){x0=Math.min(x0,x);x1=Math.max(x1,x);y0=Math.min(y0,y);y1=Math.max(y1,y);}
 if(x1<0)throw new Error('빈 그림: '+id);if(x0===0||y0===0||x1===W-1||y1===H-1)throw new Error('판을 벗어남: '+id);
 const w=x1-x0+1,h=y1-y0+1,d=new Uint8Array(w*h);for(let y=0;y<h;y++)d.set(L.subarray((y0+y)*W+x0,(y0+y)*W+x0+w),y*w);const s={id,w,h,d,ox:x0-ax,oy:y0-ay};sprites.push(s);return s;}
const fixed=(id,L)=>one[id]=trim(L,cv.CX,cv.CY,id);                    // 바닥 원점 기준, 움직이지 않는 부위
const pin=(id,L)=>one[id]=trim(L,cv.CX+AT[0],cv.CY+AT[1],id);            // AT 기준
const turn=(id,a0,a1,step,f)=>{const q=[];for(let a=a0;a<=a1+1e-6;a+=step)q.push(trim(LY(L=>f(L,[Math.cos(a*DEG),Math.sin(a*DEG)])),cv.CX+AT[0],cv.CY+AT[1],id+a));seq[id]={a0,step,f:q};};
const minus=(L,M)=>{const T=cv.layer();for(let i=0;i<T.length;i++)if(L[i]&&L[i]!==M[i])T[i]=L[i];return T;};
const WHITE=255;                                                        // 팔레트 밖 흰색: 게임에서 색을 곱하는 윤곽선
const near=(L,r)=>{const T=cv.layer();for(let y=r;y<H-r;y++)for(let x=r;x<W-r;x++){if(L[y*W+x])continue;let k=0;for(let j=-r;j<=r&&!k;j++)for(let i=-r;i<=r;i++)if(Math.abs(i)+Math.abs(j)<=r&&L[(y+j)*W+x+i]){k=1;break;}if(k)T[y*W+x]=WHITE;}return T;};

// 후광: 고리는 고정, 렌즈만 돈다. 렌즈 0 꺼짐 1 뼈색 2 밝은 뼈색 3 쏘기 직전 4 쏘는 중(금빛)
fixed('ring',O.haloRing());
const C0=[AT[0]+.5,AT[1]+.5],lensC=[[I[2],I[3]],O.LENS[0],[B[4],B[5]],O.LENS[1],O.LENS[2]];
lensC.forEach((m,k)=>pin('lens'+k,LY(L=>{if(k===4){ball(L,C0,8.4,2.4);const g=cv.dot(C0).map(Math.floor);for(let y=-3;y<=3;y++)for(let x=-3;x<=3;x++)if(Math.abs(x)+Math.abs(y)<5)plot(cv,L,g[0]+x,g[1]+y,Math.abs(x)+Math.abs(y)<3?R.amber[6]:R.amber[4]);}else O.lens(L,C0,m);})));
seq.cloak={a0:-2,step:1,f:[-2,-1,0,1,2].map(w=>trim(O.cloak({sway:w}),cv.CX,cv.CY,'cloak'+w))};
// 연기 덩어리: 크기 순서, 밝은 것과 어두운 것
const PUFF=[1.5,2.2,2.9,3.4,4.15,4.9,5.65];
for(const [id,lit] of [['puff_lit',1],['puff',0]])seq[id]={a0:0,step:1,f:PUFF.map((r,k)=>trim(LY(L=>{const g=cv.dot(C0).map(Math.floor);for(let j=-6;j<=6;j++)for(let i=-6;i<=6;i++)if(Math.hypot(i,j)<r)plot(cv,L,g[0]+i,g[1]+j,I[lit&&Math.hypot(i+1,j+1)<r*.62?5:4]);}),cv.CX+AT[0],cv.CY+AT[1],id+k))};
fixed('legs',O.legs());
const T0=O.torso({});fixed('torso',T0);
fixed('seam_dark',minus(O.torso({seam:[B[0],B[1]]}),T0));fixed('seam_lit',minus(O.torso({seam:[B[4],B[5]]}),T0));

// 심장: 면이 빠진 바탕 → 남은 면 → 면 사이 능선 → 안쪽 심 → 발톱
const none=new Set(),bare=O.core({facets:none}),deadBase=O.core({facets:none,core:0});
fixed('core',bare);fixed('core_dead',deadBase);
const facets=[],facetHot=[],ridges=[];
for(let i=0;i<12;i++){const L=O.core({facets:new Set([i])}),q=cv.layer(),h=cv.layer(),r=cv.layer(),blood=k=>R.blood.indexOf(k);
 const a=O.hv(1.09,i),b=O.hv(1.09,i+1),d=O.hv(.6,i+1),e=O.hv(.6,i);
 const m=[(a[0]+b[0])/2-O.HEART[0],(a[1]+b[1])/2-O.HEART[1]],l=-(m[0]*.5+m[1]*.85)/O.HS,t=3+Math.max(-1,Math.min(1,l*1.3));
 for(const [T,k] of [[q,0],[h,2]])fill(cv,T,[a,b,d,e],{r:'blood',t:t+k,bev:0,hi:0,wear:0,d:0,out:null});
 line(cv,r,[O.hv(1.02,i),O.hv(.66,i)],R.blood[O.hv(1,i)[1]<O.HEART[1]?5:4],{keep:false});
 // 원래 그림에서 능선이 놓인 칸만 (면 밖 칸은 버린다)
 facets.push(trim(q,cv.CX,cv.CY,'facet'+i));facetHot.push(trim(h,cv.CX,cv.CY,'facetH'+i));ridges.push(trim(r,cv.CX,cv.CY,'ridge'+i));}
seq.facet={a0:0,step:1,f:facets};seq.facet_hot={a0:0,step:1,f:facetHot};seq.ridge={a0:0,step:1,f:ridges};
seq.heart={a0:0,step:1,f:[0,1,2,3].map(k=>trim(LY(L=>O.heart(L,k)),cv.CX,cv.CY,'heart'+k))};
fixed('claws',LY(O.claws));
const rimOf=LY(L=>fill(cv,L,O.hall(1.3),{r:'bone',t:5,bev:0,hi:0,wear:0,d:0,out:null}));
fixed('heart_rim',near(rimOf,2));

// 팔: 마디마다 각도별로 그려 둔다 (칸이 기울지 않는다). 각도 범위 = observer.gd 의 _hand·_elbow 가 만드는 범위
const far=(t,k)=>[AT[0]+t[0]*k,AT[1]+t[1]*k],S=O.SEG;
turn('upper_l',108,124,2,(L,t)=>O.upperArm(L,AT,far(t,S)));turn('upper_r',-40,72,2,(L,t)=>O.upperArm(L,AT,far(t,S)));
turn('fore_l',68,86,2,(L,t)=>O.foreArm(L,far(t,-S),AT,t));turn('fore_r',-126,140,2,(L,t)=>O.foreArm(L,far(t,-S),AT,t));
turn('cuff_l',68,86,2,(L,t)=>O.cuff(L,AT,t));turn('cuff_r',-126,140,2,(L,t)=>O.cuff(L,AT,t));
pin('hand_l',LY(L=>O.hand(L,AT,-1,[0,1],true)));pin('hand_r',LY(L=>O.hand(L,AT,1,[0,1],true)));
turn('hand_turn',-128,142,6,(L,t)=>O.hand(L,AT,1,t,false));
pin('elbow',LY(L=>O.elbowBall(L,C0)));
fixed('shoulder_l',O.pauldron(-1));fixed('shoulder_r',O.pauldron(1));

// 어깨포: 온전 · 부서짐 · 포구 빛 · 손상 · 표적 윤곽선
const MZ=[[I[1],I[2]],[R.blood[6],R.blood[4]],[R.blood[7],R.blood[6]]];
for(const [n,s] of [['l',-1],['r',1]]){const C=O.cannon(s,{muzzle:MZ[0]});fixed('cannon_'+n,C);fixed('stump_'+n,O.cannon(s,{broken:s}));
 fixed('muzzle_'+n,minus(O.cannon(s,{muzzle:MZ[1]}),C));fixed('muzzle_hot_'+n,minus(O.cannon(s,{muzzle:MZ[2]}),C));fixed('cannon_rim_'+n,near(C,2));
 const a=U(530*s,-2370),m=U(640*s,-2470),l=Math.hypot(m[0]-a[0],m[1]-a[1]),t=[(m[0]-a[0])/l,(m[1]-a[1])/l],p=(u,v)=>[a[0]+t[0]*v-t[1]*u*s,a[1]+t[1]*v+t[0]*u*s];
 const cut=(L,q,c)=>line(cv,L,q.map(([u,v])=>p(u,v)),c);
 const w1=L=>{for(const [u,v] of [[-3,9],[1,13],[-5,-7]]){cut(L,[[u,v],[u+4,v+4]],I[0]);cut(L,[[u-1,v+1],[u+3,v+5]],I[7]);}};
 const w2=L=>{w1(L);cut(L,[[-7,-6],[-2,-3],[1,1],[6,3]],R.blood[4]);cut(L,[[-5,10],[-1,12],[1,15],[5,16]],R.blood[5]);};
 const w3=L=>{w2(L);const g=cv.dot(p(0,2)).map(Math.floor);for(let j=-3;j<=3;j++)for(let i=-3;i<=3;i++)if(Math.hypot(i,j)<3.3)plot(cv,L,g[0]+i,g[1]+j,Math.hypot(i,j)<1.5?R.blood[4]:Math.hypot(i,j)<2.4?R.blood[2]:I[0]);cut(L,[[-5,18],[0,17],[5,19]],R.blood[6]);};
 seq['cannon_hurt_'+n]={a0:1,step:1,f:[w1,w2,w3].map((w,k)=>{const L=Uint8Array.from(C);w(L);return trim(minus(L,C),cv.CX,cv.CY,'hurt'+n+k);})};}
// 떨어져 나간 포신: 가운데 기준
turn('debris',0,350,10,(L,t)=>{const at=k=>[AT[0]+t[0]*k,AT[1]+t[1]*k];tube(cv,L,[at(-9),at(9)],6.6,bar({t:2.6,flat:1}));tube(cv,L,[at(6),at(11)],7.6,bar({t:3,flat:1}));tube(cv,L,[at(-10),at(-8)],5,{r:'blood',t:2,a:1,edge:.3,wear:0,d:0,flat:1});});

// 머리: 눈은 따로 (색 = 다음 공격의 성질)
const HX=O.head({eye:null});fixed('head',HX);
for(const c of Object.keys(O.EYE))seq['eye_'+c]={a0:0,step:1,f:[0,1,2,3].map(k=>trim(LY(L=>O.eye(L,cv.dot(C0).map(Math.floor),O.EYE[c],k)),cv.CX+AT[0],cv.CY+AT[1],'eye'+c+k))};

// 방패: 보석만 갈아 끼운다
const G=128,sh=g=>O.shield({shieldAt:[AT[0]/X.K*O.BIG,AT[1]/X.K*O.BIG],gem:g}),S0=sh(null);pin('shield',S0);pin('shield_rim',near(S0,2));
for(const [id,q] of [['gem_violet',[['violet',.2],['violet',1.3],['violet',2.6]]],['gem_gold',[['amber',0],['amber',1.2],['amber',2.4]]]])seq[id]={a0:1,step:1,f:q.map((g,k)=>trim(minus(sh(g),S0),cv.CX+AT[0],cv.CY+AT[1],id+k))};

// 한 장으로 모은다: 키 큰 것부터 줄지어, 사이 1칸
const AW=1024,seen=new Map();let x=1,y=1,row=0;
for(const s of [...sprites].sort((a,b)=>b.h-a.h||b.w-a.w)){const key=s.w+'|'+s.h+'|'+Buffer.from(s.d).toString('latin1'),o=seen.get(key);if(o){s.x=o.x;s.y=o.y;continue;}
 if(x+s.w+1>AW){x=1;y+=row+1;row=0;}s.x=x;s.y=y;x+=s.w+1;row=Math.max(row,s.h);seen.set(key,s);}
const AH=y+row+1;if(AH>2048)throw new Error('그림판이 너무 크다 '+AH);
const px=new Uint8Array(AW*AH*4);for(const s of sprites)for(let j=0;j<s.h;j++)for(let i=0;i<s.w;i++){const c=s.d[j*s.w+i];if(!c)continue;const k=((s.y+j)*AW+s.x+i)*4,q=c===WHITE?[255,255,255]:X.RGB[c];px[k]=q[0];px[k+1]=q[1];px[k+2]=q[2];px[k+3]=255;}
fs.mkdirSync(ROOT+'/art/pixel',{recursive:true});X.png(ROOT+'/art/pixel/observer.png',AW,AH,px);
const rec=s=>`[${s.x},${s.y},${s.w},${s.h},${s.ox},${s.oy}]`,head='# 자동 생성: node tools/art/pixel/export_observer.js — 손으로 고치지 않는다\n';
let g=head+'extends RefCounted\n## 관측자 부위 도트: [그림판 x, y, 폭, 높이, 기준 칸에서의 왼쪽 위 x, y] (단위 = 큰 도트)\n\nconst SHEET := preload("res://art/pixel/observer.png")\nconst ONE := {\n'+Object.entries(one).map(([k,s])=>`\t"${k}": ${rec(s)},\n`).join('')+'}\n## 단계·각도별 그림: from = 첫 값, step = 간격 (각도는 도)\nconst SEQ := {\n'+Object.entries(seq).map(([k,s])=>`\t"${k}": {"from": ${s.a0}.0, "step": ${s.step}.0, "f": [${s.f.map(rec).join(', ')}]},\n`).join('')+'}\n## 연기 덩어리 반지름 (puff, puff_lit 의 순서)\nconst PUFF_R := ['+PUFF.map(v=>v.toFixed(2)).join(', ')+']\n';
fs.writeFileSync(ROOT+'/scripts/observer_dots.gd',g);
const hex=k=>X.RGB[k].map(v=>v.toString(16).padStart(2,'0')).join('');
fs.writeFileSync(ROOT+'/scripts/dot_palette.gd',head+'extends RefCounted\n## 공용 도트 팔레트 (docs/ART_PIXEL.md). 어두운 색 → 밝은 색\n\n'+Object.entries(R).map(([k,q])=>`const ${k.toUpperCase()} := [${q.map(c=>`Color("${hex(c)}")`).join(', ')}]\n`).join(''));
console.log('부위',sprites.length,'그림판',AW+'x'+AH);
module.exports={one,seq};
