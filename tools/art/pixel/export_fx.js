// 기체·탄·효과 도트 → art/pixel/fx.png (1칸 = 바탕 도트 1개) + scripts/fx_dots.gd, 색 변환표 → art/pixel/palette.png
// 실행: node tools/art/pixel/export_fx.js   (그림은 fx.js 한 곳에만 있다)
const fs=require('fs'),path=require('path'),X=require('./pix.js'),F=require('./fx.js');
const {R}=X,ROOT=path.resolve(__dirname,'../../..'),TAU=Math.PI*2,N=32,W=220,H=220,C=[110.5,110.5],cv=new X.Canvas(W,H,0,0,1),WHITE=255,sprites=[];
// 가운데 칸을 기준으로 잘라 둔다. 게임은 기준 칸의 한가운데를 위치에 맞춘다
function cut(L){let x0=W,x1=-1,y0=H,y1=-1;for(let y=0;y<H;y++)for(let x=0;x<W;x++)if(L[y*W+x]){x0=Math.min(x0,x);x1=Math.max(x1,x);y0=Math.min(y0,y);y1=Math.max(y1,y);}
 if(x1<0)throw new Error('빈 그림');if(!x0||!y0||x1===W-1||y1===H-1)throw new Error('그림이 판을 벗어났다');
 const w=x1-x0+1,h=y1-y0+1,d=new Uint8Array(w*h);for(let y=0;y<h;y++)for(let x=0;x<w;x++)d[y*w+x]=L[(y+y0)*W+x+x0];const s={w,h,d,ox:x0-110,oy:y0-110};sprites.push(s);return s;}
const make=f=>{const L=cv.layer();f(L);return cut(L);},turn=f=>Array.from({length:N},(_,k)=>f(k*TAU/N)),each=(n,f)=>Array.from({length:n},(_,k)=>f(k));
const at=(L,x,y)=>x<0||y<0||x>=W||y>=H?0:L[y*W+x];
// ---- 기체 ----
const hull=a=>{const L=cv.layer();F.ship(cv,L,C,a);return L;};
const SHIP=turn(a=>cut(hull(a))),MASK=turn(a=>cut(hull(a).map(v=>v?WHITE:0)));
// 회피 잔상: 실루엣의 가장자리 한 칸, 그리고 도트를 하나 걸러 뺀 실루엣 (반투명 대신 성기게 사라진다)
const part=(a,keep)=>{const S=hull(a);return cut(S.map((v,i)=>v&&keep(S,i%W,Math.floor(i/W))?WHITE:0));};
const RIM=turn(a=>part(a,(S,x,y)=>!(at(S,x-1,y)&&at(S,x+1,y)&&at(S,x,y-1)&&at(S,x,y+1)))),THIN=turn(a=>part(a,(S,x,y)=>(x+y)%2===0));
// 무적 테두리: 몸 바깥으로 흰 한 칸, 청록 한 칸, 어두운 한 칸
const EDGE=turn(a=>{const S=hull(a),L=cv.layer();for(let y=60;y<160;y++)for(let x=60;x<160;x++){if(at(S,x,y))continue;let d=9;for(let j=-3;j<=3;j++)for(let i=-3;i<=3;i++)if(at(S,x+i,y+j))d=Math.min(d,Math.hypot(i,j));if(d<1.5)L[y*W+x]=R.cyan[5];else if(d<2.5)L[y*W+x]=R.cyan[3];else if(d<3.2)L[y*W+x]=R.cyan[0];}return cut(L);});
const turnRows=(rows,map,k)=>{const L=cv.layer();const g=k===0?rows.map(r=>[...r].map(ch=>map[ch]||0)):F.rot(rows,map,k*TAU/N),h=g.length>>1,w=g[0].length>>1;g.forEach((r,y)=>r.forEach((v,x)=>{if(v)L[(110+y-h)*W+110+x-w]=v;}));return L;};
const CRACK=[0,1].map(s=>each(N,k=>{const A=turnRows(F.SHIP,F.CMAP,k),B=turnRows(F.cracked(s),F.CMAP,k);return cut(B.map((v,i)=>v!==A[i]?v:0));}));
const FLAME_LEN=[4,6,9,13,17,22],FLAME=FLAME_LEN.map(n=>turn(a=>make(L=>F.flame(cv,L,C,a,n,'cyan')))),RETRO=[24,31].map(n=>turn(a=>make(L=>F.retro(cv,L,C,a,n))));
// ---- 탄 ----
const HOMING=['enemy','mine'].map(p=>each(3,f=>turn(a=>make(L=>F.homing(cv,L,C,a,p,f)))));
const PURPLE=turn(a=>make(L=>F.purple(cv,L,C,a)));   // 패리 불가 길쭉한 다이아몬드 보라 탄 (비행 방향 회전)
const ONE={};const one=(n,f)=>ONE[n]=make(f);
// 외곽선을 뺀 속만 한 장 더 (탄이 겹칠 때 속을 덧그린다)
const core=L=>{const M=L.slice(),rim=[];for(let y=1;y<H-1;y++)for(let x=1;x<W-1;x++)if(L[y*W+x]&&!(at(L,x-1,y)&&at(L,x+1,y)&&at(L,x,y-1)&&at(L,x,y+1)))rim.push(y*W+x);const ink=L[rim[0]];for(const k of rim)if(L[k]===ink)M[k]=0;return M;};
const both=(n,f)=>{one(n,f);ONE[n+'_core']=make(L=>{f(L);L.set(core(L));});};
for(const [s,p] of [['','amber'],['_mine','cyan']]){both('bolt'+s,L=>F.bolt(cv,L,C,p));both('bolt_hot'+s,L=>F.bolt(cv,L,C,p,1));both('small'+s,L=>F.small(cv,L,C,p));one('shell'+s,L=>F.shell(cv,L,C,p));}
one('bomb',L=>F.bomb(cv,L,C));   // 모함 함포의 폭발탄 (피하는 포탄)
one('warning',L=>F.warn(cv,L,C));one('warning_violet',L=>F.warn(cv,L,C,'violet'));
// ---- 차례대로 바뀌는 효과 ----
const SEQ={wingman:each(2,f=>make(L=>F.wingman(cv,L,C,f))),shell_big:each(6,f=>make(L=>F.shellBig(cv,L,C,'amber',f))),shell_big_mine:each(6,f=>make(L=>F.shellBig(cv,L,C,'cyan',f)))};
const BOOM=[8,11,14,18,23,32,42,50];
for(const s of BOOM)for(const [n,p] of [['fire','fire'],['blue','cyan']])SEQ[`${n}_${s}`]=each(6,f=>make(L=>{F.boom(cv,L,C,s,f,s,p);if(s>=18&&f>0&&f<5)F.shards(cv,L,C,s>30?12:8,s*(.7+f*.24),f+s);}));
for(const s of BOOM)for(const [n,p] of [['slam','bone'],['slam_mine','cyan']])SEQ[`${n}_${s}`]=each(6,f=>make(L=>F.slam(cv,L,C,s,f,s,p)));
for(const [n,p] of [['hit','bone'],['hit_mine','cyan']])SEQ[n]=each(4,f=>make(L=>F.hit(cv,L,C,f,p)));
SEQ.parry=each(4,f=>make(L=>F.parry(cv,L,C,f,.45)));SEQ.parry_big=each(4,f=>make(L=>F.parry(cv,L,C,f,.75)));
SEQ.intercept=each(4,f=>make(L=>F.intercept(cv,L,C,f)));SEQ.twinkle=each(4,f=>make(L=>F.twinkle(cv,L,C,f)));
for(const s of [7,11,24])SEQ['smoke_'+s]=each(4,f=>make(L=>F.smoke(cv,L,C,s,f)));
for(const [r,q] of [[3,1],[5,4],[8,7]])for(const p of ['steel','bone'])SEQ[`chunk_${p}_${r}`]=each(8,f=>make(L=>F.chunk(cv,L,C,r,f*TAU/8,p,q+(p==='bone'?2:0))));   // 맞은 자리에서 튀는 껍질 조각 (여덟 방향으로 돈다)
// ---- 그림판 ----
const AW=1024,seen=new Map();let x=1,y=1,row=0;
for(const s of [...sprites].sort((a,b)=>b.h-a.h||b.w-a.w)){const key=s.w+'|'+s.h+'|'+Buffer.from(s.d).toString('latin1'),o=seen.get(key);if(o){s.x=o.x;s.y=o.y;continue;}
 if(x+s.w+1>AW){x=1;y+=row+1;row=0;}s.x=x;s.y=y;x+=s.w+1;row=Math.max(row,s.h);seen.set(key,s);}
const AH=y+row+1;if(AH>4096)throw new Error('그림판이 너무 크다 '+AH);
const px=new Uint8Array(AW*AH*4);for(const s of sprites)for(let j=0;j<s.h;j++)for(let i=0;i<s.w;i++){const c=s.d[j*s.w+i];if(!c)continue;const k=((s.y+j)*AW+s.x+i)*4,q=c===WHITE?[255,255,255]:X.RGB[c];px[k]=q[0];px[k+1]=q[1];px[k+2]=q[2];px[k+3]=255;}
X.png(ROOT+'/art/pixel/fx.png',AW,AH,px);
const rec=s=>Array.isArray(s)?'['+s.map(rec).join(', ')+']':`[${s.x},${s.y},${s.w},${s.h},${s.ox},${s.oy}]`,tab=o=>'{\n'+Object.entries(o).map(([k,s])=>`\t"${k}": ${rec(s)},\n`).join('')+'}';
fs.writeFileSync(ROOT+'/scripts/fx_dots.gd',`# 자동 생성: node tools/art/pixel/export_fx.js — 손으로 고치지 않는다
extends RefCounted
## 기체·탄·효과 도트: [그림판 x, y, 폭, 높이, 가운데 칸에서의 왼쪽 위 x, y] (단위 = 바탕 도트)

const SHEET := preload("res://art/pixel/fx.png")
const TURNS := ${N}                        # 한 바퀴를 나눈 각도 수
const SHIP := ${rec(SHIP)}
const MASK := ${rec(MASK)}
const EDGE := ${rec(EDGE)}
const RIM := ${rec(RIM)}
const THIN := ${rec(THIN)}
const CRACK := ${rec(CRACK)}
const FLAME_LEN := [${FLAME_LEN}]          # 불꽃 길이 단계 (도트)
const FLAME := ${rec(FLAME)}
const RETRO := ${rec(RETRO)}   # 역추진 불꽃 (짧음·긺이 번갈아 떨린다)
const HOMING := ${rec(HOMING)}
const PURPLE := ${rec(PURPLE)}
const ONE := ${tab(ONE)}
const SEQ := ${tab(SEQ)}
const BOOM := [${BOOM}]              # 폭발 크기 단계 (도트)
`);
// ---- 색 변환표: 64단계 RGB → 가장 가까운 전투 팔레트 색 (색조가 어긋나면 크게 깎아, 어두워진 분홍이 갈색이 되지 않게 한다) ----
const lin=v=>(v/=255)<=.04045?v/12.92:((v+.055)/1.055)**2.4;
const lab=([r,g,b])=>{r=lin(r);g=lin(g);b=lin(b);const l=Math.cbrt(.4122214708*r+.5363325363*g+.0514459945*b),m=Math.cbrt(.2119034982*r+.6806995451*g+.1073969566*b),s=Math.cbrt(.0883024619*r+.2817188376*g+.6299787005*b);return [.2104542553*l+.793617785*m-.0040720468*s,1.9779984951*l-2.428592205*m+.4505937099*s,.0259040371*l+.7827717662*m-.808675766*s];};
const use=['steel','amber','blood','violet','cyan','bone'].flatMap(k=>R[k]),labs=use.map(c=>lab(X.RGB[c])),lut=new Uint8Array(512*512*4);
const put=(r,g,b,c)=>{const k=((g+(b>>3)*64)*512+r+(b&7)*64)*4;lut.set([...X.RGB[c],255],k);};
for(let b=0;b<64;b++)for(let g=0;g<64;g++)for(let r=0;r<64;r++){const q=lab([r*4+2,g*4+2,b*4+2]);let m=1e9,v=0;labs.forEach((p,i)=>{const dc=(Math.hypot(p[1],p[2])-Math.hypot(q[1],q[2]))**2,ab=(p[1]-q[1])**2+(p[2]-q[2])**2,d=(p[0]-q[0])**2+2.2*dc+12*(ab-dc);if(d<m){m=d;v=use[i];}});put(r,g,b,v);}
for(const k of Object.keys(R))for(const c of R[k])put(...X.RGB[c].map(v=>v>>2),c);   // 팔레트 색 자신은 그대로
X.png(ROOT+'/art/pixel/palette.png',512,512,lut);
console.log('그림',sprites.length,'그림판',AW+'x'+AH);
module.exports={SHIP,EDGE,CRACK,FLAME,HOMING,PURPLE,ONE,SEQ};
