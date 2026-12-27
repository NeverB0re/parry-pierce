// 강철 새 게임용 그림판. 실행: node tools/art/pixel/export_bird.js  →  art/pixel/bird.png, scripts/bird_dots.gd
// 층: 고리 뒤쪽 → 불꽃 → 날개(왼·오른, 자세 × 접힘) → 몸통 → 머리 → 셀·코어 덧그림 → 고리 앞쪽. 몸 쪽 그림은 모두 기울기(TILT)별로 있다. 추격은 불꽃 → 등
const fs=require('fs'),path=require('path'),ROOT=path.resolve(__dirname,'../../..');
const M=require('./bird_draft_lib.js'),B=require('./bird_c3.js'),{X,cv,W,H}=M,{front,back,wing,feather,pt,GUNS,G_}=B;
const sprites=[],one={},seq={},r1=v=>Math.round(v*10)/10;
const trim=(L,sh=0)=>{let x0=W,y0=H,x1=-1,y1=-1;for(let y=0;y<H;y++)for(let x=0;x<W;x++)if(L[y*W+x]){if(x<x0)x0=x;if(x>x1)x1=x;if(y<y0)y0=y;if(y>y1)y1=y;}
 if(x1<0){x0=x1=cv.CX;y0=y1=cv.CY;}if(x0===0||y0===0||x1===W-1||y1===H-1)console.log('잘림',x0,y0,x1,y1);
 const w=x1-x0+1,h=y1-y0+1,d=new Uint8Array(w*h);for(let j=0;j<h;j++)for(let i=0;i<w;i++)d[j*w+i]=L[(y0+j)*W+x0+i];const s={w,h,d,ox:x0-cv.CX,oy:y0-cv.CY-sh};sprites.push(s);return s;};
const lay=f=>{const L=cv.layer();f(L);return L;},diff=(a,b,ok=()=>true)=>{const L=cv.layer();for(let i=0;i<a.length;i++)if(a[i]&&a[i]!==b[i]&&ok(i%W-cv.CX,Math.floor(i/W)-cv.CY))L[i]=a[i];return L;};
// ── 앞모습 ── 몸 쪽 그림은 기울기마다 한 벌 (seq 의 차례 = TILT 의 차례)
const TILT=[-.16,-.08,0,.08,.16],cc=pt('C',545,315);
for(const n of ['body','head','dead0','cell0','dead1','cell1','sho0','shod0','sho1','shod1','lit','gone_b','gone_f','ring_b','ring_f','jet','jet_low'])seq[n]=[];
for(const tilt of TILT){
 const body=o=>lay(L=>front(L,0,{only:'body',part:'trunk',open:0,d:[1,1],nocell:[1,1],sho:[2,2],tilt,...o})),base=body({}),c0=[cc[0]*Math.cos(tilt)-cc[1]*Math.sin(tilt),cc[0]*Math.sin(tilt)+cc[1]*Math.cos(tilt)],inCore=(x,y)=>Math.hypot(x-c0[0],y-c0[1])<32;
 seq.body.push(trim(base));seq.head.push(trim(lay(L=>front(L,0,{only:'body',part:'head',tilt}))));
 [0,1].forEach(i=>{const side=x=>i?x>0:x<0,n=[1,1],d=[1,1];n[i]=0;seq['dead'+i].push(trim(diff(body({nocell:n}),base,side)));d[i]=0;seq['cell'+i].push(trim(diff(body({nocell:n,d}),base,side)));});
 [0,1].forEach(i=>{for(const [n,v] of [['sho',0],['shod',1]]){const q=[2,2];q[i]=v;seq[n+i].push(trim(diff(body({sho:q}),base,x=>i?x>0:x<0)));}});
 seq.lit.push(trim(diff(body({open:1}),base,(x,y)=>!inCore(x,y))));
 if(!tilt)seq.core=[.2,.4,.6,.8,1].map(k=>trim(diff(body({open:k}),base,inCore)));
 for(let i=0;i<4;i++){G_.rp=i/4;for(const k of ['b','f'])seq['ring_'+k].push(trim(lay(L=>front(L,0,{only:'r'+k,tilt}))));}G_.rp=0;
 for(const k of ['b','f'])seq['gone_'+k].push(trim(lay(L=>front(L,0,{only:'r'+k,gone:true,tilt}))));
 for(const n of [1,2,3]){G_.jf=n;seq.jet.push(trim(lay(L=>front(L,0,{only:'jet',tilt}))));seq.jet_low.push(trim(lay(L=>front(L,0,{only:'jet',gone:true,tilt}))));}G_.jf=0;
}
// 날개: 어깨를 축으로 크게 돌고(음수 = 치켜듦), 접힘 단계마다 깃이 아래로 모인다. 차례 = 접힘 × 자세
const POSE=[-.62,-.5,-.39,-.29,-.2,-.12,-.05,.02,.09,.17,.26,.36,.47],FOLDS=[0,.5,1],PV=[84,-92],tips=[];
for(const [s,n] of [[-1,'wing_l'],[1,'wing_r']]){seq[n]=[];for(const f of FOLDS)for(const a of POSE){const SH=a<-.25?112:60;G_.pv=[PV[0]*s,PV[1]];G_.sh=SH;G_.fd=f;B.setTilt(a*s);
 if(s>0)tips.push(GUNS.map((_,i)=>{const [p,q]=feather(i,s),P=B.rot(p),Q=B.rot(q);P[1]-=SH;Q[1]-=SH;
  const at=k=>[P[0]+(Q[0]-P[0])*k,P[1]+(Q[1]-P[1])*k];return [...Q,Math.atan2(Q[1]-P[1],Q[0]-P[0]),...at(.38),...at(.6)].map((v,j)=>j===2?Math.round(v*1000)/1000:r1(v));}));
 const L=lay(L=>wing(L,s));B.setTilt(0);G_.pv=[0,0];G_.sh=0;G_.fd=0;seq[n].push(trim(L,SH));}}
// ── 뒷모습: 기울기 다섯 ──
const BANK=[-.14,-.07,0,.07,.14];
for(const st of [0,1]){seq['back'+st]=[];seq['burn'+st]=[];for(const b of BANK){G_.jl=cv.layer();seq['back'+st].push(trim(lay(L=>back(L,st,b))));}
 for(const b of [BANK[0],0,BANK[4]])for(const n of [1,2]){G_.jf=n;G_.jl=cv.layer();back(cv.layer(),st,b);seq['burn'+st].push(trim(G_.jl));}G_.jf=0;G_.jl=null;}
// ── 줄 채우기 ──
const AW=3072,seen=new Map();let x=1,y=1,row=0;
for(const s of [...sprites].sort((a,b)=>b.h-a.h||b.w-a.w)){const key=s.w+'|'+s.h+'|'+Buffer.from(s.d).toString('latin1'),o=seen.get(key);if(o){s.x=o.x;s.y=o.y;continue;}
 if(x+s.w+1>AW){x=1;y+=row+1;row=0;}s.x=x;s.y=y;x+=s.w+1;row=Math.max(row,s.h);seen.set(key,s);}
const AH=y+row+1,px=new Uint8Array(AW*AH*4);
for(const s of sprites)for(let j=0;j<s.h;j++)for(let i=0;i<s.w;i++){const c=s.d[j*s.w+i];if(!c)continue;const k=((s.y+j)*AW+s.x+i)*4,q=X.RGB[c];px[k]=q[0];px[k+1]=q[1];px[k+2]=q[2];px[k+3]=255;}
X.png(ROOT+'/art/pixel/bird.png',AW,AH,px);
const row_=s=>`[${s.x},${s.y},${s.w},${s.h},${s.ox},${s.oy}]`;
fs.writeFileSync(ROOT+'/scripts/bird_dots.gd',`# 자동 생성: node tools/art/pixel/export_bird.js — 손으로 고치지 않는다
# 칸마다 [그림판 x, y, 폭, 높이, 원점에서 왼쪽 위까지 x, y] (단위: 도트)
extends RefCounted

const SHEET := preload("res://art/pixel/bird.png")

const SEQ := {
${Object.entries(seq).map(([k,a])=>`\t"${k}": [${a.map(row_).join(', ')}],`).join('\n')}
}

# 몸의 기울기. 몸 쪽 그림(body·head·cell·dead·lit·gone)은 기울기 차례, ring 은 기울기×4장면, jet 은 기울기×3장면
const TILT := [${TILT.join(', ')}]
const PIVOT := Vector2(${PV[0]}, ${PV[1]})  # 오른쪽 날개의 어깨 축

# 날개 자세(라디안, 음수 = 들어 올림) × 접힘. wing_l·wing_r·GUNS 의 차례 = 접힘 번호 × 자세 수 + 자세 번호. 오른쪽 총열 일곱: [끝 x, y, 방향, 등불 시작 x, y, 등불 끝 x, y]
const POSE := [${POSE.map(v=>v.toFixed(2)).join(', ')}]
const FOLDS := [${FOLDS.join(', ')}]
const GUNS := [
${tips.map(t=>'\t['+t.map(g=>'['+g.join(',')+']').join(', ')+'],').join('\n')}
]
`);
console.log(sprites.length+'장',AW+'x'+AH);
// 조립 확인: 게임과 같은 순서로 겹쳐 본다
if(process.argv[2]){const C=cv.layer(),D=(s)=>{for(let j=0;j<s.h;j++)for(let i=0;i<s.w;i++){const c=s.d[j*s.w+i],a=cv.CX+s.ox+i,b=cv.CY+s.oy+j;if(c&&a>=0&&b>=0&&a<W&&b<H)C[b*W+a]=c;}};
 const go=(n,l)=>{C.fill(0);l.forEach(D);X.png(process.argv[2]+'/asm-'+n+'.png',W,H,M.shot(C,1));};
 const NP=POSE.length,wv=(n,i,f)=>seq[n][f*NP+i],sheet=(n,l,r,fl,fr,t)=>go(n,[seq.ring_b[t*4],seq.jet[t*3],wv('wing_l',l,fl),wv('wing_r',r,fr),seq.body[t],seq.head[t],seq.cell0[t],seq.cell1[t],seq.ring_f[t*4]]);
 sheet('up',0,0,0,0,2);sheet('mid',5,5,0,0,2);sheet('down',12,12,0,0,2);sheet('half',4,8,1,1,2);sheet('tuck',2,2,2,2,2);sheet('fold',9,9,2,2,2);go('back',[seq.burn1[3],seq.back1[2]]);}
