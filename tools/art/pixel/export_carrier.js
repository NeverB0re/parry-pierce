// 모함 게임용 그림판. 실행: node tools/art/pixel/export_carrier.js  →  art/pixel/carrier.png, scripts/carrier_dots.gd
const fs=require('fs'),path=require('path'),ROOT=path.resolve(__dirname,'../../..');
const M=require('./carrier_draft_lib.js'),C3=require('./carrier_c3.js'),{X,cv,put,poly,turn,box,hl,vl,I,E,V,A,B,W,H}=M,{lead,wing,cannon,whale,kit,G,top,bot}=C3,BR=X.R.brass,TAU=Math.PI*2,h2=X.h2;
const sprites=[],one={},seq={},TURNS=32,KINDS=['gun','rush','veil'];
const trim=L=>{let x0=W,y0=H,x1=-1,y1=-1;for(let y=0;y<H;y++)for(let x=0;x<W;x++)if(L[y*W+x]){if(x<x0)x0=x;if(x>x1)x1=x;if(y<y0)y0=y;if(y>y1)y1=y;}
 if(x1<0){x0=x1=cv.CX;y0=y1=cv.CY;}const w=x1-x0+1,h=y1-y0+1,d=new Uint8Array(w*h);for(let j=0;j<h;j++)for(let i=0;i<w;i++)d[j*w+i]=L[(y0+j)*W+x0+i];const s={w,h,d,ox:x0-cv.CX,oy:y0-cv.CY};sprites.push(s);return s;};
const lay=f=>{const L=cv.layer();f(L);return L;},diff=(a,b)=>{const L=cv.layer();for(let i=0;i<a.length;i++)if(a[i]&&a[i]!==b[i])L[i]=a[i];return L;};
const each=(L,f)=>{for(let y=0;y<H;y++)for(let x=0;x<W;x++){const c=L[y*W+x];if(c)f(x-cv.CX,y-cv.CY,c,y*W+x);}};
const ring=(L,c)=>{const o=cv.layer();for(let y=1;y<H-1;y++)for(let x=1;x<W-1;x++){const i=y*W+x;if(!L[i]&&(L[i-1]||L[i+1]||L[i-W]||L[i+W]))o[i]=c;}return o;};
// ── 선체 ──
G.crew=false;G.door=0;                                        // 평소에는 셔터가 닫혀 있다
const base=lay(L=>whale(L,{tail:0,nogun:1}));one.ship=trim(base);
seq.tail=[.75,1,1.3,1.1].map(k=>trim(diff(lay(L=>whale(L,{tail:k,nogun:1})),base)));
one.eye=trim(diff(lay(L=>whale(L,{tail:0,nogun:1,eye:1})),base));
one.dark=trim(diff(lay(L=>whale(L,{tail:0,nogun:1,dark:1})),base));
seq.bay=[.35,.7,1].map(k=>{G.door=k;const f=trim(diff(lay(L=>whale(L,{tail:0,nogun:1})),base));G.door=0;return f;});   // 열리는 셔터
// 터진 격납고: 들쭉날쭉한 구멍, 달궈진 테두리, 휜 골조, 둘레 그을음
const saw=(s,n,t)=>{const f=((t/TAU)%1+1)%1*n,i=Math.floor(f),k=f-i,a=h2(i%n,s,5),b=h2((i+1)%n,s,5);return a+(b-a)*k;};
const hole=(L,x,y,w,h,s)=>{const rx=w*1.02,ry=h*.78,q=(px,py)=>{const u=(px+.5-x)/rx,v=(py+.5-y-h*.5)/ry,d=Math.hypot(u,v);return d*30-(24+saw(s,17,Math.atan2(v,u))*9);};
 for(let j=-64;j<64;j++)for(let i=-84;i<84;i++){const px=x+i,py=Math.round(y+h/2)+j,k=(py+cv.CY)*W+px+cv.CX,d=q(px,py);if(!L[k])continue;
  if(d>0){const t=I.indexOf(L[k]);if(d<4&&t>1)L[k]=I[t-1];continue;}
  L[k]=d>-1.2?B[4]:d>-2.6?B[2]:d>-4?I[0]:Math.abs(j)%13===5?I[1]:I[0];}
 for(const [a,b,c,e] of [[-.55,-.7,-.3,.5],[.1,.8,.42,-.3],[.62,-.5,.3,.2]]){for(let t=0;t<=60;t++){const px=Math.round(x+(a+(c-a)*t/60)*rx),py=Math.round(y+h/2+(b+(e-b)*t/60)*ry);if(q(px,py)<-3){put(L,px,py,I[t>52?1:3]);put(L,px+1,py,I[t>52?0:2]);}}}
 for(let n=0;n<9;n++){const a=h2(n,s,6)*TAU,r=.25+h2(n,s,7)*.4,px=Math.round(x+Math.cos(a)*rx*r),py=Math.round(y+h/2+Math.sin(a)*ry*r);box(L,px,py,px+2,py+1,()=>-B[n%3?2:4],{out:0,hi:0});}};
const BAYS=[[-178,-10,54,52],[2,-10,56,52],[178,-10,50,52]];
seq.hole=BAYS.map((b,i)=>trim(diff(lay(L=>{whale(L,{tail:0,nogun:1});hole(L,...b,i+3);}),base)));
// 갈라짐: 가운데 톱니 선을 따라 금이 번지고, 그 선에서 두 쪽으로 나뉜다
const MX=2,jag=y=>{const f=(y+200)/15,i=Math.floor(f),k=f-i,n=j=>(j%2?1:-1)*(6+h2(j,9,3)*11);return Math.round(MX+n(i)+(n(i+1)-n(i))*k);};
const broken=lay(L=>{whale(L,{tail:0,nogun:1});hole(L,...BAYS[1],4);}),Y0=Math.floor(top(MX))-8,Y1=Math.ceil(bot(MX))+8;
seq.crack=[.18,.4,.62,.82,1].map((k,n)=>trim(lay(L=>{const m=(Y0+Y1)/2,ha=(Y1-Y0)/2*k,on=(x,y,c)=>{if(broken[(y+cv.CY)*W+x+cv.CX])put(L,x,y,c);};
 for(let b=0;b<7;b++){const y=Math.round(Y0+(b+.7)*(Y1-Y0)/7.4);if(Math.abs(y-m)>ha)continue;const s=b%2?1:-1,l=Math.round((14+h2(b,2,4)*26)*k),x0=jag(y);for(let i=0;i<l;i++){const yy=y+Math.round(Math.sin(i*.45+b)*2-i*.25*(b%3-1));on(x0+s*i,yy,i<l*.5?B[4]:B[2]);if(i<l*.5)on(x0+s*i,yy+1,B[2]);}}
 for(let y=Math.round(m-ha);y<=m+ha;y++){const x=jag(y),w=n>3?2:n>1?1:0;for(let i=-w-1;i<=w+1;i++)on(x+i,y,Math.abs(i)>w?B[2]:Math.abs(i)===w?B[4]:B[6]);}})));
// 이어진 덩어리 가운데 가장 큰 것만 (배 밑 포탑이 톱니에 잘려 공중에 뜨는 조각을 버린다)
const biggest=L=>{const seen=new Uint8Array(L.length);let best=[];for(let i=0;i<L.length;i++){if(!L[i]||seen[i])continue;const q=[i];seen[i]=1;for(let k=0;k<q.length;k++)for(const j of [q[k]-1,q[k]+1,q[k]-W,q[k]+W])if(L[j]&&!seen[j]){seen[j]=1;q.push(j);}if(q.length>best.length)best=q;}const o=cv.layer();for(const i of best)o[i]=L[i];return o;};
const half=s=>trim(biggest(lay(L=>each(broken,(x,y,c,i)=>{if(x<-72||x>=76||(Math.abs(x-MX)<24&&y>bot(x)+2))return;const d=(x-jag(y))*s;if(d<0)return;L[i]=d<1?B[5]:d<2?B[4]:d<4?B[2]:d<6?I[0]:c;}))));
one.split_l=half(-1);one.split_r=half(1);
one.guts=trim(lay(L=>{for(let x=-66;x<70;x++){const a=Math.ceil(top(x))+12,b=Math.floor(bot(x))-12;for(let y=a;y<b;y++){const r=((x+200)%17),f=(y-a)%31;put(L,x,y,f===0?I[2]:f===1?I[0]:r===0?I[2]:r===1?I[1]:f>25?I[1]:I[0]);}
  put(L,x,-38+Math.round(Math.sin(x*.12)*3),BR[2]);put(L,x,-37+Math.round(Math.sin(x*.12)*3),BR[1]);put(L,x,44+Math.round(Math.sin(x*.09+2)*4),BR[2]);if(h2(x,3,1)<.14){const y=Math.round(a+6+h2(x,4,1)*(b-a-14));box(L,x,y,x+2,y+1,()=>-B[3],{out:0,hi:0});}}}));
// ── 주포: 아래쪽 반 바퀴 49방향(96등분) ──
seq.gun=[...Array(49)].map((_,k)=>trim(lay(L=>cannon(L,[0,0],Math.PI/2-k/96*TAU))));
// ── 편대기: 32방향, 세 크기(본래·4분의 3·절반). X = 반파된 대장기, e = 1도트 윤곽 ──
const local=(x,y,a)=>[(x+.5)*Math.cos(a)-(y+.5)*Math.sin(a),(x+.5)*Math.sin(a)+(y+.5)*Math.cos(a)];
const BITE=[(u,v)=>u>15&&v>-5+Math.sin(u*.9)*2,(u,v)=>u>16+Math.sin(v*.8)*2&&v>-26,(u,v)=>u>17&&v>9+Math.sin(u)*2];
const wreck=(L,a,k,z)=>{const o=cv.layer(),bit=(x,y)=>{const [u,v]=local(x,y,a);return BITE[k](u/z,v/z);};
 each(L,(x,y,c,i)=>{if(bit(x,y))return;const e=[[1,0],[-1,0],[0,1],[0,-1]].some(([p,q])=>L[i+p+q*W]&&bit(x+p,y+q));o[i]=e?((x+y)%3?B[2]:B[4]):c;});
 for(const [u,v,r] of [[-6,-9,3.6],[8,3,3]]){const [[cx,cy]]=turn([0,0],a,[[u*z,v*z]]);for(let j=-5;j<=5;j++)for(let i=-5;i<=5;i++){const d=Math.hypot(i,j),x=Math.round(cx)+i,y=Math.round(cy)+j;if(d<=r*z&&o[(y+cv.CY)*W+x+cv.CX])put(o,x,y,d<r*z*.4?B[3]:I[0]);}}return o;};
G.flame=false;
// 편대기 철판: 모함(iron)보다 밝고, 편대마다 색조가 다르다. 모함 앞에서 묻히지 않게 (v0.230)
const HULL=[['#0c0a0b','#292524','#48413c','#6b6158','#908478','#b0a497','#cbc1b4','#e2dace','#f8f4ec'],
 ['#0e080b','#2f2025','#533a40','#7b585e','#a17c82','#c09ea2','#d9c0c1','#ecdcda','#fcf5f2'],
 ['#0b0914','#232038','#3e3a5e','#5d5888','#827cb0','#a59fcc','#c4bfe0','#dedaf0','#f7f4fe']].map(r=>r.map(c=>{X.PAL.push(c);X.RGB.push([1,3,5].map(i=>parseInt(c.substr(i,2),16)));return X.PAL.length-1;}));
const hull=(L,k)=>{for(let i=0;i<L.length;i++){const t=I.indexOf(L[i]);if(t>=0)L[i]=HULL[k][t];}return L;};
for(const [z,s] of [[1,''],[.75,'m'],[.5,'s']])KINDS.forEach((n,k)=>{G.z=z;const L_=[],X_=[],W_=[],eL=[],eX=[],eW=[];
 for(let i=0;i<TURNS;i++){const a=Math.PI/2-i/TURNS*TAU,l=hull(lay(L=>lead[n](L,[0,0],a)),k),w=hull(lay(L=>wing[n](L,[0,0],a)),k),x=wreck(l,a,k,z);L_.push(trim(l));X_.push(trim(x));W_.push(trim(w));if(z===1){eL.push(trim(ring(l,I[8])));eX.push(trim(ring(x,I[8])));eW.push(trim(ring(w,I[8])));}}
 seq['L'+k+s]=L_;seq['X'+k+s]=X_;seq['W'+k+s]=W_;if(z===1){seq['eL'+k]=eL;seq['eX'+k]=eX;seq['eW'+k]=eW;}});G.z=1;
// 분사 불꽃: 원점이 노즐. 길이 다섯 단계 × 32방향을 한 줄로 (길이*32 + 방향)
const flame=(q,w,ls)=>ls.flatMap(l=>[...Array(TURNS)].map((_,i)=>trim(lay(L=>{const k=kit(L,[0,0],Math.PI/2-i/TURNS*TAU);
 k.p([[-w,1],[w,1],[w*.62,-l*.55],[.3,-l],[-.3,-l],[-w*.62,-l*.55]],-q[3],{out:0,hi:0});k.p([[-w*.6,1],[w*.6,1],[w*.3,-l*.5],[0,-l*.74],[-w*.3,-l*.5]],-q[5],{out:0,hi:0});}))));
[A,E,V].forEach((q,k)=>{seq['F'+k]=flame(q,3.2,[5,9,14,20,27]);seq['f'+k]=flame(q,1.9,[3,5,8,11,15]);});seq.F1b=flame(E,5.4,[8,14,22,32,44]);
// ── 불·연기·순찰기 ──
seq.fire=[0,1,2,3,4,5].map(n=>trim(lay(L=>{const t=n/6*TAU,f=(w,h,c)=>{for(let y=-h;y<=3;y++){const k=(y+h)/(h+3),r=w*Math.sin(Math.pow(k,.75)*Math.PI*.86)+.2,o=Math.sin(t+y*.38)*(1-k)*3.2;for(let x=-12;x<=12;x++)if(Math.abs(x+.5-o)<=r)put(L,x,y,c);}},s=Math.sin(t)*3;
 f(8.5,24+s,B[2]);f(6.6,18+s,B[4]);f(4,11+s*.6,B[5]);f(2,5,B[6]);for(let i=0;i<2;i++){const y=-26-((n*3+i*9)%14);put(L,Math.round(Math.sin(t+i*2)*5),y,B[4]);put(L,Math.round(Math.sin(t+i*2)*5),y+1,B[2]);}})));
seq.smoke=[3,5,7,8.5,9.5,9,7,4.5,2.5].map((r,n)=>trim(lay(L=>{const bl=[[0,0,1],[-.7,.25,.62],[.72,.1,.66],[.1,-.62,.6]].map(([x,y,k],i)=>[x*r+Math.sin(n*.8+i)*1.2,y*r+Math.cos(n*.7+i),k*r]);
 for(let y=-22;y<=22;y++)for(let x=-24;x<=24;x++){let d=9,b=null;for(const q of bl){const e=Math.hypot(x+.5-q[0],y+.5-q[1])/q[2];if(e<d){d=e;b=q;}}if(d>1)continue;const l=((x-b[0])+(y-b[1]))/b[2];put(L,x,y,l<-.55?I[4]:l<.45?I[3]:I[2]);}})));
seq.tiny=[...Array(16)].map((_,i)=>trim(lay(L=>{const k=kit(L,[0,0],Math.PI/2-i/16*TAU);k.p([[-1,-4],[1,-4],[0,-7]],-A[4],{out:0,hi:0});k.p([[-4,-3],[4,-3],[1,0],[0,5],[-1,0]],-I[5],{out:0,hi:0});k.p([[-1,-3],[1,-3],[0,5]],-I[7],{out:0,hi:0});})));
// ── 줄 채우기 ──
const AW=2048,seen=new Map();let x=1,y=1,row=0;
for(const s of [...sprites].sort((a,b)=>b.h-a.h||b.w-a.w)){const key=s.w+'|'+s.h+'|'+Buffer.from(s.d).toString('latin1'),o=seen.get(key);if(o){s.x=o.x;s.y=o.y;continue;}
 if(x+s.w+1>AW){x=1;y+=row+1;row=0;}s.x=x;s.y=y;x+=s.w+1;row=Math.max(row,s.h);seen.set(key,s);}
const AH=y+row+1,px=new Uint8Array(AW*AH*4);
for(const s of sprites)for(let j=0;j<s.h;j++)for(let i=0;i<s.w;i++){const c=s.d[j*s.w+i];if(!c)continue;const k=((s.y+j)*AW+s.x+i)*4,q=X.RGB[c];px[k]=q[0];px[k+1]=q[1];px[k+2]=q[2];px[k+3]=255;}
X.png(ROOT+'/art/pixel/carrier.png',AW,AH,px);
const row_=s=>`[${s.x},${s.y},${s.w},${s.h},${s.ox},${s.oy}]`;
fs.writeFileSync(ROOT+'/scripts/carrier_dots.gd',`# 자동 생성: node tools/art/pixel/export_carrier.js — 손으로 고치지 않는다
# 칸마다 [그림판 x, y, 폭, 높이, 원점에서 왼쪽 위까지 x, y] (단위: 도트)
extends RefCounted

const SHEET := preload("res://art/pixel/carrier.png")

const ONE := {
${Object.entries(one).map(([k,s])=>`\t"${k}": ${row_(s)},`).join('\n')}
}

const SEQ := {
${Object.entries(seq).map(([k,a])=>`\t"${k}": [${a.map(row_).join(', ')}],`).join('\n')}
}
`);
console.log(sprites.length+'장',AW+'x'+AH,JSON.stringify(Object.fromEntries(Object.entries(one).map(([k,s])=>[k,[s.w,s.h,s.ox,s.oy]]))));
