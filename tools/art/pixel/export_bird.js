// 강철 새 게임용 그림판. 실행: node tools/art/pixel/export_bird.js  →  art/pixel/bird.png, scripts/bird_dots.gd
// 층: 고리 뒤쪽 → 불꽃 → 날개(왼·오른, 자세별) → 몸통 → 셀·코어 덧그림 → 고리 앞쪽. 추격은 불꽃 → 등
const fs=require('fs'),path=require('path'),ROOT=path.resolve(__dirname,'../../..');
const M=require('./bird_draft_lib.js'),B=require('./bird_c3.js'),{X,cv,W,H}=M,{front,back,wing,pt,GUNS,G_}=B;
const sprites=[],one={},seq={},r1=v=>Math.round(v*10)/10;
const trim=(L,sh=0)=>{let x0=W,y0=H,x1=-1,y1=-1;for(let y=0;y<H;y++)for(let x=0;x<W;x++)if(L[y*W+x]){if(x<x0)x0=x;if(x>x1)x1=x;if(y<y0)y0=y;if(y>y1)y1=y;}
 if(x1<0){x0=x1=cv.CX;y0=y1=cv.CY;}if(x0===0||y0===0||x1===W-1||y1===H-1)console.log('잘림',x0,y0,x1,y1);
 const w=x1-x0+1,h=y1-y0+1,d=new Uint8Array(w*h);for(let j=0;j<h;j++)for(let i=0;i<w;i++)d[j*w+i]=L[(y0+j)*W+x0+i];const s={w,h,d,ox:x0-cv.CX,oy:y0-cv.CY-sh};sprites.push(s);return s;};
const lay=f=>{const L=cv.layer();f(L);return L;},diff=(a,b,ok=()=>true)=>{const L=cv.layer();for(let i=0;i<a.length;i++)if(a[i]&&a[i]!==b[i]&&ok(i%W-cv.CX,Math.floor(i/W)-cv.CY))L[i]=a[i];return L;};
// ── 앞모습 ──
const body=o=>lay(L=>front(L,0,{only:'body',open:0,d:[1,1],nocell:[1,1],...o})),base=body({});
one.body=trim(base);
[0,1].forEach(i=>{const side=x=>i?x>0:x<0,n=[1,1],d=[1,1];n[i]=0;one['dead'+i]=trim(diff(body({nocell:n}),base,side));d[i]=0;one['cell'+i]=trim(diff(body({nocell:n,d}),base,side));});
const cc=pt('C',545,315),inCore=(x,y)=>Math.hypot(x-cc[0],y-cc[1])<32;
const full=body({open:1});one.lit=trim(diff(full,base,(x,y)=>!inCore(x,y)));
seq.core=[.2,.4,.6,.8,1].map(k=>trim(diff(body({open:k}),base,inCore)));
seq.ring_b=[];seq.ring_f=[];for(let i=0;i<4;i++){G_.rp=i/4;for(const k of ['b','f'])seq['ring_'+k].push(trim(lay(L=>front(L,0,{only:'r'+k}))));}G_.rp=0;
one.gone_b=trim(lay(L=>front(L,0,{only:'rb',gone:true})));one.gone_f=trim(lay(L=>front(L,0,{only:'rf',gone:true})));
const jf=f=>[1,2,3].map(n=>{G_.jf=n;const s=f();G_.jf=0;return s;});
seq.jet=jf(()=>trim(lay(L=>front(L,0,{only:'jet'}))));seq.jet_low=jf(()=>trim(lay(L=>front(L,0,{only:'jet',gone:true}))));
// 날개: 어깨를 축으로 통째로 돌고, 들수록 포신이 벌어진다. 음수 = 들어 올림
const POSE=[-.2,-.15,-.1,-.06,-.03,0,.03,.06,.1,.15],PV=[84,-92],SH=50,tips=[];
for(const [s,n] of [[-1,'wing_l'],[1,'wing_r']])seq[n]=POSE.map(a=>{G_.pv=[PV[0]*s,PV[1]];G_.sh=SH;B.setTilt(a*s);const L=lay(L=>wing(L,s));
 if(s>0)tips.push(GUNS.map(([m,x,y,u,v],i)=>{const p=pt(m,x,y),q=pt(m,u,v),e=a*.4*(3-i)/3,dx=q[0]-p[0],dy=q[1]-p[1],t=[p[0]+dx*Math.cos(e)-dy*Math.sin(e),p[1]+dx*Math.sin(e)+dy*Math.cos(e)],P=B.rot(p),Q=B.rot(t);P[1]-=SH;Q[1]-=SH;
  const at=k=>[P[0]+(Q[0]-P[0])*k,P[1]+(Q[1]-P[1])*k];return [...Q,Math.atan2(Q[1]-P[1],Q[0]-P[0]),...at(.38),...at(.6)].map((v,j)=>j===2?Math.round(v*1000)/1000:r1(v));}));
 B.setTilt(0);G_.pv=[0,0];G_.sh=0;return trim(L,SH);});
// ── 뒷모습: 기울기 다섯 ──
const BANK=[-.14,-.07,0,.07,.14];
for(const st of [0,1]){seq['back'+st]=[];seq['burn'+st]=[];for(const b of BANK){G_.jl=cv.layer();seq['back'+st].push(trim(lay(L=>back(L,st,b))));}
 for(const b of [BANK[0],0,BANK[4]])for(const n of [1,2]){G_.jf=n;G_.jl=cv.layer();back(cv.layer(),st,b);seq['burn'+st].push(trim(G_.jl));}G_.jf=0;G_.jl=null;}
// ── 줄 채우기 ──
const AW=2048,seen=new Map();let x=1,y=1,row=0;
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

const ONE := {
${Object.entries(one).map(([k,s])=>`\t"${k}": ${row_(s)},`).join('\n')}
}

const SEQ := {
${Object.entries(seq).map(([k,a])=>`\t"${k}": [${a.map(row_).join(', ')}],`).join('\n')}
}

# 날개 자세(라디안, 음수 = 들어 올림)와 자세마다 오른쪽 총열 일곱: [끝 x, y, 방향, 등불 시작 x, y, 등불 끝 x, y]
const POSE := [${POSE.map(v=>v.toFixed(2)).join(', ')}]
const GUNS := [
${tips.map(t=>'\t['+t.map(g=>'['+g.join(',')+']').join(', ')+'],').join('\n')}
]
`);
console.log(sprites.length+'장',AW+'x'+AH,JSON.stringify(Object.fromEntries(Object.entries(one).map(([k,s])=>[k,[s.w,s.h,s.ox,s.oy]]))));
// 조립 확인: 게임과 같은 순서로 겹쳐 본다
if(process.argv[2]){const C=cv.layer(),D=(s)=>{for(let j=0;j<s.h;j++)for(let i=0;i<s.w;i++){const c=s.d[j*s.w+i],a=cv.CX+s.ox+i,b=cv.CY+s.oy+j;if(c&&a>=0&&b>=0&&a<W&&b<H)C[b*W+a]=c;}};
 const go=(n,l)=>{C.fill(0);l.forEach(D);X.png(process.argv[2]+'/asm-'+n+'.png',W,H,M.shot(C,1));};
 go('front',[seq.ring_b[1],seq.jet[0],seq.wing_l[0],seq.wing_r[9],one.body,one.lit,seq.core[1],one.cell0,one.dead1,seq.ring_f[1]]);go('back',[seq.burn1[3],seq.back1[2]]);}
